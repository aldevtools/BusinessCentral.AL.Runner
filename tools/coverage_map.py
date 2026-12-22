#!/usr/bin/env python3
"""coverage_map.py: builds the coverage map that tools/coverage_select.py reads: which Rust functions each test executes.

  1. Build instrumented test binaries into an own target folder (about 10 minutes, through the build queue):
       CARGO_TARGET_DIR=~/.cache/al-runtime/coverage-map/target RUSTFLAGS="-C instrument-coverage" \
       CARGO_PROFILE_DEV_DEBUG=0 CARGO_INCREMENTAL=0 cargo test --no-run -p al-test-cli --lib --test suite \
       --message-format=json > build.json
  2. coverage_map.py rust build.json [build2.json ...] [--only PKG:TARGET] [--jobs 12]
     Runs every test in its own process and records the functions it executed.
  3. coverage_map.py corpus --binary TARGET/release/al-test-cli --root CHECKOUT [--bc-version 29] [--jobs 12]
     Runs every corpus codeunit in its own process (the counters of a process cannot be reset between codeunits
     without a change of runtime code).

A function is named (source file, function name): the file and first line come from `llvm-cov export`, the name from the
source at that line, so the selector finds it again by parsing the source of another commit. Closures count as their
enclosing function. Raw profiles go to /dev/shm, one folder per test, and are deleted as soon as they are read.
The map is ~/.cache/al-runtime/coverage-map/map.sqlite; a new run replaces only the targets it measured.
Python 3 only; needs llvm-profdata and llvm-cov of the rustc LLVM version on PATH.
"""
import argparse
import array
import concurrent.futures as cf
import json
import mmap
import os
import re
import shutil
import sqlite3
import subprocess
import sys
import time
import zlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import coverage_select as cs  # noqa: E402

SHM = "/dev/shm/al-coverage-map"
FUNC = re.compile(rb'"filenames":\["((?:[^"\\]|\\.)*)"[^\]]*\](?:,"mcdc_records":\[[^\]]*\])?,"name":"((?:[^"\\]|\\.)*)","regions":\[\[(\d+),')
COVERED = re.compile(r"^(\S+)$", re.M)


def sh(cmd, **kw):
    return subprocess.run(cmd, capture_output=True, text=True, errors="replace", **kw)


def executables(json_files):
    """[(package, target, path, is test binary)] from cargo's --message-format=json lines."""
    out = {}
    for jf in json_files:
        for ln in open(jf, errors="replace"):
            if not ln.startswith('{"reason":"compiler-artifact"'):
                continue
            m = json.loads(ln)
            if not m.get("executable"):
                continue
            pkg = re.search(r"[/#]([A-Za-z0-9_-]+)[@#][0-9]", m["package_id"]) or re.search(r"/([^/#]+)#", m["package_id"])
            kind, name, test = m["target"]["kind"][0], m["target"]["name"], m["profile"]["test"]
            target = "lib" if kind == "lib" else f"bin:{name}" if kind == "bin" else name
            out[m["executable"]] = (pkg.group(1), target, m["executable"], test)
    return list(out.values())


def symbol_index(binary, profraw, root, cache):
    """{mangled symbol: (file relative to root, function name)} of one binary, from `llvm-cov export`."""
    tmp = os.path.join(SHM, f"export-{os.getpid()}")
    sh(["llvm-profdata", "merge", "-sparse", profraw, "-o", tmp + ".profdata"])
    with open(tmp + ".json", "wb") as f:
        subprocess.run(["llvm-cov", "export", "--skip-expansions", "--skip-branches", "-instr-profile", tmp + ".profdata", binary], stdout=f, stderr=subprocess.DEVNULL)
    out = {}
    with open(tmp + ".json", "rb") as f:
        if os.path.getsize(tmp + ".json"):
            mm = mmap.mmap(f.fileno(), 0, access=mmap.ACCESS_READ)
            for m in FUNC.finditer(mm):
                path = m.group(1).decode()
                if not path.startswith(root + "/"):
                    continue
                rel = path[len(root) + 1:]
                if rel not in cache:
                    try:
                        cache[rel] = cs.rust_fns(open(path, errors="replace").read())
                    except OSError:
                        cache[rel] = []
                name = cs.fn_at(cache[rel], int(m.group(3)))
                if name:
                    out[m.group(2).decode()] = (rel, name)
            mm.close()
    for ext in (".json", ".profdata"):
        os.path.exists(tmp + ext) and os.remove(tmp + ext)
    return out


def run_unit(cmd, tag, cwd, timeout):
    """Runs one test process; (seconds, executed symbols, exit code). Its raw profiles are read and deleted."""
    d = os.path.join(SHM, tag)
    os.makedirs(d, exist_ok=True)
    env = dict(os.environ, LLVM_PROFILE_FILE=os.path.join(d, "%p-%m.profraw"), GIT_CONFIG_PARAMETERS="'commit.gpgsign=false'")
    t = time.time()
    try:
        rc = subprocess.run(["nice", "-n", "10", *cmd], cwd=cwd, env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=timeout).returncode
    except subprocess.TimeoutExpired:
        rc = -1
    secs, syms = time.time() - t, set()
    for f in os.listdir(d):
        p = sh(["llvm-profdata", "show", "--all-functions", "--covered", os.path.join(d, f)])
        syms.update(COVERED.findall(p.stdout))
    shutil.rmtree(d, ignore_errors=True)
    return secs, syms, rc


def first_profile(cmd, cwd):
    d = os.path.join(SHM, f"first-{os.getpid()}")
    os.makedirs(d, exist_ok=True)
    subprocess.run(cmd, cwd=cwd, env=dict(os.environ, LLVM_PROFILE_FILE=os.path.join(d, "x.profraw")), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    return os.path.join(d, "x.profraw")


def corpus_codeunits(folder):
    """The ids of the test codeunits below `folder`, from the source text."""
    ids = set()
    for d, _dirs, files in os.walk(folder):
        for f in files:
            if f.endswith(".al"):
                text = open(os.path.join(d, f), errors="replace").read()
                for m in re.finditer(r"(?im)^codeunit\s+(\d+)\b(?=[^{]*\{[^}]{0,400}?Subtype\s*=\s*Test\s*;)", text):
                    ids.add(m.group(1))
    return sorted(ids, key=int)


def open_db(path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    db = sqlite3.connect(path)
    db.executescript("""create table if not exists meta(k text primary key, v text);
        create table if not exists test(id integer primary key, pkg text, target text, name text, secs real, rc int);
        create table if not exists func(id integer primary key, file text, name text, tests blob);
        create index if not exists func_file on func(file, name);""")
    return db


def store(db, pkg, target, results, index, meta):
    """Replaces the rows of (pkg, target): `results` is [(test name, secs, symbols, rc)]."""
    old = [r[0] for r in db.execute("select id from test where pkg=? and target=?", (pkg, target))]
    per_fn = {}
    for fid, file, name, blob in db.execute("select id,file,name,tests from func"):
        ids = array.array("I")
        ids.frombytes(zlib.decompress(blob))
        per_fn[(file, name)] = set(ids) - set(old)
    db.execute("delete from test where pkg=? and target=?", (pkg, target))
    for name, secs, syms, rc in results:
        tid = db.execute("insert into test(pkg,target,name,secs,rc) values(?,?,?,?,?)", (pkg, target, name, secs, rc)).lastrowid
        for key in {index[s] for s in syms if s in index}:
            per_fn.setdefault(key, set()).add(tid)
    db.execute("delete from func")
    db.executemany("insert into func(file,name,tests) values(?,?,?)",
                   ((f, n, zlib.compress(array.array("I", sorted(t)).tobytes())) for (f, n), t in per_fn.items() if t))
    for k, v in meta.items():
        db.execute("insert or replace into meta values(?,?)", (k, str(v)))
    db.commit()


def measure(units, jobs, cwd, timeout, label):
    """[(name, secs, symbols, rc)] of units = [(name, command)], `jobs` processes at once."""
    out, t0 = [], time.time()
    with cf.ThreadPoolExecutor(jobs) as ex:
        futs = {ex.submit(run_unit, cmd, f"{os.getpid()}-{i}", cwd, timeout): name for i, (name, cmd) in enumerate(units)}
        for n, fut in enumerate(cf.as_completed(futs), 1):
            secs, syms, rc = fut.result()
            out.append((futs[fut], secs, syms, rc))
            if n % 200 == 0 or n == len(units):
                print(f"  {label}: {n}/{len(units)} units, {time.time() - t0:.0f} s", flush=True)
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("kind", choices=["rust", "corpus"])
    ap.add_argument("json", nargs="*")
    ap.add_argument("--only", action="append", default=[], help="PKG:TARGET, may repeat")
    ap.add_argument("--jobs", type=int, default=12)
    ap.add_argument("--timeout", type=int, default=900)
    ap.add_argument("--map", default=cs.MAP)
    ap.add_argument("--binary")
    ap.add_argument("--root", default=".")
    ap.add_argument("--bc-version", default="29")
    ap.add_argument("--limit", type=int, default=0, help="measure only the first N units (a trial)")
    a = ap.parse_args()
    root = os.path.realpath(sh(["git", "rev-parse", "--show-toplevel"]).stdout.strip() or ".")
    meta = {"commit": sh(["git", "rev-parse", "HEAD"]).stdout.strip(), "built": time.strftime("%Y-%m-%d %H:%M")}
    os.makedirs(SHM, exist_ok=True)
    db, cache, index = open_db(a.map), {}, {}
    if a.kind == "rust":
        exes = executables(a.json)
        for pkg, target, exe, is_test in exes:  # the symbols of every binary a test can start, the plain bins too
            arg = ["--list"] if is_test else ["--version"]
            index.update(symbol_index(exe, first_profile([exe, *arg], root), root, cache))
        print(f"{len(index)} symbols in {len(exes)} binaries", flush=True)
        for pkg, target, exe, is_test in exes:
            if not is_test or (a.only and f"{pkg}:{target}" not in a.only):
                continue
            names = [ln[:-6] for ln in sh([exe, "--list", "--format", "terse"]).stdout.splitlines() if ln.endswith(": test")]
            names = names[:a.limit] if a.limit else names
            cwd = os.path.join(root, "crates", pkg)
            t0 = time.time()
            res = measure([(n, [exe, "--exact", n, "--test-threads", "1"]) for n in names], a.jobs, cwd, a.timeout, f"{pkg}:{target}")
            wall = time.time() - t0
            store(db, pkg, target, res, index, dict(meta, jobs_rust=a.jobs))
            print(f"{pkg}:{target}: {len(res)} tests, {sum(1 for r in res if r[3])} not ok, {wall:.0f} s", flush=True)
    else:
        index.update(symbol_index(a.binary, first_profile([a.binary, "--version"], root), root, cache))
        lst = corpus_codeunits(os.path.join(a.root, "corpus", "tests"))
        lst = lst[:a.limit] if a.limit else lst
        res = measure([(c, [a.binary, "--root", a.root, "--bc-version", a.bc_version, "--codeunit", c]) for c in lst],
                      a.jobs, root, a.timeout, "corpus")
        store(db, "corpus", a.bc_version, res, index, dict(meta, jobs_corpus=a.jobs))
        print(f"corpus: {len(res)} codeunits", flush=True)
    shutil.rmtree(SHM, ignore_errors=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
