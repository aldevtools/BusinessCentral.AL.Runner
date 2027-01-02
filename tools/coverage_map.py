#!/usr/bin/env python3
"""coverage_map.py: builds the coverage map that tools/coverage_select.py reads: which Rust functions each test executes.

  1. Build instrumented test binaries into an own target folder (about 4 minutes, through the build queue), with these
     variables; the build scripts are instrumented too, so LLVM_PROFILE_FILE must point away from the checkout:
       CARGO_TARGET_DIR=~/.cache/al-runtime/coverage-map/target RUSTFLAGS="-C instrument-coverage"
       CARGO_PROFILE_DEV_DEBUG=0 CARGO_INCREMENTAL=0 LLVM_PROFILE_FILE=/dev/null
     and this command (add --message-format=json and keep the output in a file). These are the programs a selection may run:
       cargo test -p al-test-cli -p al-vm -p al-testrun --lib --test suite --test outside_session_state \\
         --test base_access_refused --test dotnet --test host --test language --test pages_ui --test reporting \\
         --test session_born_restricted --test store --no-run
  2. coverage_map.py build.json [...] [--only PKG:TARGET] [--jobs 12]
     Runs every test in its own process and records the functions it executed.

A function is named (source file, function name): the file and first line come from `llvm-cov export`, the name from the
source at that line, so the selector finds it again by parsing the source of another commit. Closures count as their
enclosing function. Raw profiles go to /dev/shm, one folder per test, and are deleted as soon as they are read.
The map is ~/.cache/al-runtime/coverage-map/map.sqlite; a new run replaces only the targets it measured. It works on a
copy and renames it at the end: a failed command or an empty result leaves the old map.
For each target it records how many tests were listed (ignored ones left out), measured and mapped, which had a profile
that could not be read and which failed. The selector names such a hole as not covered. A trial (--limit) writes to the
map path with `.trial` added, never to the path itself.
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


def must(cmd, **kw):
    """sh(), and the build fails when the command does."""
    p = sh(cmd, **kw)
    if p.returncode != 0:
        raise RuntimeError(f"{cmd[0]} {cmd[1] if len(cmd) > 1 else ''} failed (exit {p.returncode}): {p.stderr.strip()[-300:]}")
    return p


def symbol_index(binary, profraw, root, cache):
    """{mangled symbol: (file relative to root, function name)} of one binary, from `llvm-cov export`."""
    tmp = os.path.join(SHM, f"export-{os.getpid()}")
    must(["llvm-profdata", "merge", "-sparse", profraw, "-o", tmp + ".profdata"])
    with open(tmp + ".json", "wb") as f:
        rc = subprocess.run(["llvm-cov", "export", "--skip-expansions", "--skip-branches", "-instr-profile", tmp + ".profdata", binary], stdout=f, stderr=subprocess.DEVNULL).returncode
    if rc != 0:
        raise RuntimeError(f"llvm-cov export failed (exit {rc}) for {binary}")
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
    if not out:
        raise RuntimeError(f"no function of the checkout in the coverage of {binary}")
    return out


def run_unit(cmd, tag, cwd, timeout):
    """Runs one test process; (seconds, executed symbols, exit code, unread profiles). Its raw profiles are read and
    deleted. A profile that llvm-profdata cannot read is counted (a killed child leaves a cut one)."""
    d = os.path.join(SHM, tag)
    os.makedirs(d, exist_ok=True)
    env = dict(os.environ, LLVM_PROFILE_FILE=os.path.join(d, "%p-%m.profraw"), GIT_CONFIG_PARAMETERS="'commit.gpgsign=false'")
    t = time.time()
    try:
        rc = subprocess.run(["nice", "-n", "10", *cmd], cwd=cwd, env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=timeout).returncode
    except subprocess.TimeoutExpired:
        rc = -1
    secs, syms, unread = time.time() - t, set(), 0
    for f in os.listdir(d):
        p = sh(["llvm-profdata", "show", "--all-functions", "--covered", os.path.join(d, f)])
        if p.returncode == 0:
            syms.update(COVERED.findall(p.stdout))
        else:
            unread += 1
    shutil.rmtree(d, ignore_errors=True)
    return secs, syms, rc, unread


def first_profile(cmd, cwd):
    d = os.path.join(SHM, f"first-{os.getpid()}")
    os.makedirs(d, exist_ok=True)
    subprocess.run(cmd, cwd=cwd, env=dict(os.environ, LLVM_PROFILE_FILE=os.path.join(d, "x.profraw")), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    return os.path.join(d, "x.profraw")


def open_db(path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    db = sqlite3.connect(path)
    db.executescript("""create table if not exists meta(k text primary key, v text);
        create table if not exists test(id integer primary key, pkg text, target text, name text, secs real, rc int);
        create table if not exists func(id integer primary key, file text, name text, tests blob);
        create index if not exists func_file on func(file, name);""")
    return db


def store(db, pkg, target, results, index, meta, listed=None):
    """Replaces the rows of (pkg, target): `results` is [(test name, secs, symbols, rc, unread profiles)], `listed` the
    number of tests of the program when `results` can hold fewer."""
    known = sum(1 for _n, _s, syms, _rc, _u in results if any(s in index for s in syms))
    if known * 2 < len(results) or not known:
        raise RuntimeError(f"{pkg}:{target}: only {known} of {len(results)} tests show an executed function")
    old = [r[0] for r in db.execute("select id from test where pkg=? and target=?", (pkg, target))]
    per_fn = {}
    for fid, file, name, blob in db.execute("select id,file,name,tests from func"):
        ids = array.array("I")
        ids.frombytes(zlib.decompress(blob))
        per_fn[(file, name)] = set(ids) - set(old)
    db.execute("delete from test where pkg=? and target=?", (pkg, target))
    for name, secs, syms, rc, _unread in results:
        tid = db.execute("insert into test(pkg,target,name,secs,rc) values(?,?,?,?,?)", (pkg, target, name, secs, rc)).lastrowid
        for key in {index[s] for s in syms if s in index}:
            per_fn.setdefault(key, set()).add(tid)
    db.execute("delete from func")
    db.executemany("insert into func(file,name,tests) values(?,?,?)",
                   ((f, n, zlib.compress(array.array("I", sorted(t)).tobytes())) for (f, n), t in per_fn.items() if t))
    record = {"listed": len(results) if listed is None else listed, "measured": len(results), "mapped": known,
              "unread": sorted(n for n, *_x, unread in results if unread), "failed": sorted(r[0] for r in results if r[3])}
    for k, v in dict(meta, **{f"target:{pkg}:{target}": json.dumps(record)}).items():
        db.execute("insert or replace into meta values(?,?)", (k, str(v)))
    db.commit()


def measure(units, jobs, cwd, timeout, label):
    """[(name, secs, symbols, rc, unread)] of units = [(name, command)], `jobs` processes at once."""
    out, t0 = [], time.time()
    with cf.ThreadPoolExecutor(jobs) as ex:
        futs = {ex.submit(run_unit, cmd, f"{os.getpid()}-{i}", cwd, timeout): name for i, (name, cmd) in enumerate(units)}
        for n, fut in enumerate(cf.as_completed(futs), 1):
            out.append((futs[fut], *fut.result()))
            if n % 200 == 0 or n == len(units):
                print(f"  {label}: {n}/{len(units)} units, {time.time() - t0:.0f} s", flush=True)
    return out


def test_names(exe):
    """The tests a full run of the program executes: every listed one but the ignored."""
    def listed(*more):
        out = must([exe, "--list", "--format", "terse", *more]).stdout
        return [ln[:-6] for ln in out.splitlines() if ln.endswith(": test")]

    ignored = set(listed("--ignored"))
    return [n for n in listed() if n not in ignored]


def out_path(path, limit):
    """Where the map goes: a trial never writes the path a selection reads."""
    return path + ".trial" if limit else path


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("json", nargs="+", help="the --message-format=json output of the instrumented build")
    ap.add_argument("--only", action="append", default=[], help="PKG:TARGET, may repeat")
    ap.add_argument("--jobs", type=int, default=12)
    ap.add_argument("--timeout", type=int, default=900)
    ap.add_argument("--map", default=cs.MAP)
    ap.add_argument("--limit", type=int, default=0, help="measure only the first N tests of a binary (a trial)")
    a = ap.parse_args()
    a.map = out_path(a.map, a.limit)
    root = os.path.realpath(must(["git", "rev-parse", "--show-toplevel"]).stdout.strip())
    meta = {"commit": must(["git", "rev-parse", "HEAD"]).stdout.strip(), "built": time.strftime("%Y-%m-%d %H:%M")}
    exes = cs.executables(ln for jf in a.json for ln in open(jf, errors="replace"))
    if not any(is_test for *_x, is_test in exes):
        raise RuntimeError("the build output names no test program")
    os.makedirs(SHM, exist_ok=True)
    os.makedirs(os.path.dirname(os.path.abspath(a.map)), exist_ok=True)
    new = f"{a.map}.tmp-{os.getpid()}"
    if os.path.exists(a.map):
        shutil.copyfile(a.map, new)
    db = open_db(new)
    try:
        measure_all(a, db, exes, root, meta)
        db.close()
        os.replace(new, a.map)
    finally:
        os.path.exists(new) and os.remove(new)
        shutil.rmtree(SHM, ignore_errors=True)
    return 0


def measure_all(a, db, exes, root, meta):
    cache, index = {}, {}
    for pkg, target, exe, is_test in exes:  # the symbols of every binary a test can start, the plain bins too
        arg = ["--list"] if is_test else ["--version"]
        index.update(symbol_index(exe, first_profile([exe, *arg], root), root, cache))
    print(f"{len(index)} symbols in {len(exes)} binaries", flush=True)
    for pkg, target, exe, is_test in exes:
        if not is_test or (a.only and f"{pkg}:{target}" not in a.only):
            continue
        listed = test_names(exe)
        names = listed[:a.limit] if a.limit else listed
        cwd = os.path.join(root, "crates", pkg)
        t0 = time.time()
        res = measure([(n, [exe, "--exact", n, "--test-threads", "1"]) for n in names], a.jobs, cwd, a.timeout, f"{pkg}:{target}")
        wall = time.time() - t0
        store(db, pkg, target, res, index, dict(meta, jobs_rust=a.jobs), listed=len(listed))
        print(f"{pkg}:{target}: {len(res)} tests, {sum(1 for r in res if r[3])} not ok, {wall:.0f} s", flush=True)


if __name__ == "__main__":
    sys.exit(main())
