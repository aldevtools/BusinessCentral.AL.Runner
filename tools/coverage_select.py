#!/usr/bin/env python3
"""coverage_select.py: from a git diff, the tests most likely to fail, by the coverage map of tools/coverage_map.py.

  coverage_select.py [--base REV] [--head REV] [--budget-rust 60] [--budget-corpus 30] [--map FILE] [--run] [--json]

The map (~/.cache/al-runtime/coverage-map/map.sqlite, not committed) says which Rust functions each test executed.
The selection is a local pre-check. The full run stays with PR CI.

Rules, in this order:
  1. A changed line inside a function selects that function, at both ends of the diff (old lines in BASE, new in HEAD).
     A changed comment or blank line selects nothing; an attribute selects the function below it.
  2. A changed line outside every function (const, static, type, field, use, macro_rules) selects every function of
     that file, at a lower weight (FILE_WEIGHT): the map does not know who reads a const or expands a macro.
  3. A changed function the map does not hold (new, renamed, or never executed) falls back to rule 2 for its file.
  4. A build file (Cargo.toml, Cargo.lock, build.rs, rust-toolchain*, .cargo/) cannot be selected for: `full` names
     the crates whose whole test run is needed (`*` = the workspace).
  5. A test is ranked by the sum of the inverse frequency of the changed functions it executes: a function that most
     tests execute adds almost nothing. The sum is divided by the square root of the test's seconds (a long test
     executes much and would win every time). The best tests are taken until the time budget is used.
  6. Always selected, outside the budget: the text rules (ALWAYS), which read files and not code, and every test of
     a test file the diff adds or changes (also tests the map does not hold yet).
Python 3 only, no dependency. Run it in a checkout of the repository.
"""
import argparse
import array
import json
import math
import os
import re
import sqlite3
import subprocess
import sys
import zlib

MAP = os.path.expanduser("~/.cache/al-runtime/coverage-map/map.sqlite")
FILE_WEIGHT = 0.3
# Tests that read files and not code: the diff of any file can turn them red, so coverage cannot select them.
# Every entry here costs its seconds on every run: add one only for a test that failed without executing changed code.
ALWAYS = [
    ("al-test-cli", "suite", "citations::"),
    ("al-test-cli", "suite", "codemap::"),
    ("al-test-cli", "suite", "readable_messages::"),
    ("al-test-cli", "suite", "refusal_keys::"),
    ("al-test-cli", "suite", "awaiting_assumptions::"),
    ("al-test-cli", "file_size_ratchet", ""),
    ("al-test-cli", "fn_length_ratchet", ""),
    ("al-test-cli", "os_access_ratchet", ""),
    ("al-version", "no_version_literals", ""),
    # Tests of memory use and of the build's identity: any change can move them, no function names them.
    ("alrunner-cli", "cli", "memory::"),
    ("al-testrun", "lib", "compile_cache::build_identity_tests::"),
]
BUILD_FILE = re.compile(r"(^|/)(Cargo\.toml|Cargo\.lock|build\.rs|rust-toolchain(\.toml)?)$|^\.cargo/")
FN = re.compile(r"\bfn\s+([A-Za-z_][A-Za-z0-9_]*)")


def blank_comments_and_strings(text):
    """The text with comments, strings and char literals replaced by spaces (newlines kept), so braces can be counted."""
    out, i, n = [], 0, len(text)
    while i < n:
        c = text[i]
        two = text[i:i + 2]
        if two == "//":
            j = text.find("\n", i)
            j = n if j < 0 else j
        elif two == "/*":
            depth, j = 1, i + 2
            while j < n and depth:
                if text[j:j + 2] == "/*":
                    depth, j = depth + 1, j + 2
                elif text[j:j + 2] == "*/":
                    depth, j = depth - 1, j + 2
                else:
                    j += 1
        elif c == '"' or (c in "rb" and re.match(r'(br|r|b)#*"', text[i:i + 12]) and not (i and (text[i - 1].isalnum() or text[i - 1] == "_"))):
            m = re.match(r'(br|r|b)?(#*)"', text[i:i + 12])
            raw, hashes, j = "r" in (m.group(1) or ""), m.group(2), i + m.end()
            end = '"' + hashes
            while j < n:
                if not raw and text[j] == "\\":
                    j += 2
                elif text.startswith(end, j):
                    j += len(end)
                    break
                else:
                    j += 1
        elif c == "'":
            m = re.match(r"'(\\.[^']*|[^\\'])'", text[i:i + 12])
            if not m:  # a lifetime
                out.append(c)
                i += 1
                continue
            j = i + m.end()
        else:
            out.append(c)
            i += 1
            continue
        out.append("".join(ch if ch == "\n" else " " for ch in text[i:j]))
        i = j
    return "".join(out)


def rust_fns(text):
    """[(name, first line, last line)] of every function with a body, nested ones included. Lines count from 1."""
    clean = blank_comments_and_strings(text)
    line_of = [0]
    for m in re.finditer("\n", clean):
        line_of.append(m.end())
    import bisect

    def line(pos):
        return bisect.bisect_right(line_of, pos)

    out = []
    for m in FN.finditer(clean):
        j, depth = m.end(), 0
        while j < len(clean):  # the body's `{`, or `;` of a declaration without one
            ch = clean[j]
            if ch in "(<[":
                depth += 1
            elif ch in ")]" or (ch == ">" and clean[j - 1] != "-"):
                depth -= 1
            elif depth <= 0 and ch in "{;":
                break
            j += 1
        if j >= len(clean) or clean[j] == ";":
            continue
        k, braces = j, 0
        while k < len(clean):
            if clean[k] == "{":
                braces += 1
            elif clean[k] == "}":
                braces -= 1
                if braces == 0:
                    break
            k += 1
        out.append((m.group(1), line(m.start()), line(k)))
    return out


def fn_at(fns, ln):
    """The innermost function that holds line `ln`, or None."""
    best = None
    for name, a, b in fns:
        if a <= ln <= b and (best is None or a >= best[1]):
            best = (name, a, b)
    return best[0] if best else None


def git(repo, *args):
    p = subprocess.run(["git", "-C", repo, *args], capture_output=True, text=True, errors="replace")
    return p.stdout if p.returncode == 0 else ""


def diff_hunks(repo, base, head):
    """{file: ([old line...], [new line...])} of `git diff -U0 base head`; a pure deletion marks its neighbor line."""
    out, old_f, new_f = {}, None, None
    for ln in git(repo, "diff", "-U0", "--no-renames", base, head).splitlines():
        if ln.startswith("--- "):
            old_f = ln[6:] if ln != "--- /dev/null" else None
        elif ln.startswith("+++ "):
            new_f = ln[6:] if ln != "+++ /dev/null" else None
        elif ln.startswith("@@"):
            m = re.match(r"@@ -(\d+)(?:,(\d+))? \+(\d+)(?:,(\d+))?", ln)
            a, an, b, bn = int(m.group(1)), int(m.group(2) or 1), int(m.group(3)), int(m.group(4) or 1)
            f = new_f or old_f
            o, nw = out.setdefault(f, ([], []))
            if old_f:
                o.extend(range(a, a + an))
            if new_f:
                nw.extend(range(b, b + bn) if bn else [max(b, 1)])
            out[f + "\0state"] = (old_f is not None, new_f is not None)
    return out


def changed(repo, base, head):
    """What the diff changes: {"fns": {(file, fn)}, "files": {file}, "full": {crate}, "tests": {(pkg, target, prefix)},
    "other": [file]}. `files` are the files with a change outside every function."""
    res = {"fns": set(), "files": set(), "full": set(), "tests": set(), "other": []}
    hunks = diff_hunks(repo, base, head)
    for f, (old, new) in list(hunks.items()):
        if f.endswith("\0state"):
            continue
        had, has = hunks[f + "\0state"]
        m = re.match(r"crates/([^/]+)/", f)
        if BUILD_FILE.search(f):
            res["full"].add(m.group(1) if m else "*")
            continue
        t = test_prefix(f)
        if t:
            res["tests"].add(t)
        if not f.endswith(".rs"):
            res["other"].append(f)
            continue
        for rev, lines, there in ((base, old, had), (head, new, has)):
            if not there or not lines:
                continue
            text = git(repo, "show", f"{rev}:{f}")
            fns, code = rust_fns(text), blank_comments_and_strings(text).splitlines()
            for ln in lines:
                src = code[ln - 1].strip() if ln <= len(code) else ""
                if not src:  # a comment or blank line changes no behavior
                    continue
                name = fn_at(fns, ln)
                step = ln
                while not name and src.startswith("#[") and step < len(code):  # an attribute belongs to the function below it
                    step += 1
                    src, name = code[step - 1].strip(), fn_at(fns, step)
                if name:
                    res["fns"].add((f, name))
                else:
                    res["files"].add(f)
    return res


def test_prefix(path):
    """(package dir, target, test name prefix) of a file under crates/X/tests/, else None."""
    m = re.match(r"crates/([^/]+)/tests/([^/]+?)(\.rs)?(?:/(.*))?$", path)
    if not m or m.group(2) in ("fixtures", "support", "neighbors"):
        return None
    crate, target, rest = m.group(1), m.group(2), m.group(4) or ""
    if not rest.endswith(".rs"):  # a fixture below a module folder: the module is the first folder
        rest = rest.split("/")[0] if "/" in rest else ""
    else:
        rest = re.sub(r"(/mod)?\.rs$", "", rest)
        rest = "" if rest == "main" else rest
    return (crate, target, rest.replace("/", "::") + ("::" if rest else ""))


class Map:
    """The coverage map: tests with their seconds, and for each function the tests that executed it."""

    def __init__(self, path=MAP):
        self.db = sqlite3.connect(f"file:{path}?mode=ro", uri=True)
        self.tests = {i: (pkg, target, name, secs) for i, pkg, target, name, secs in self.db.execute("select id,pkg,target,name,secs from test")}
        self.count = {}
        for pkg, target, _n, _s in self.tests.values():
            self.count[(pkg, target)] = self.count.get((pkg, target), 0) + 1
        self.meta = dict(self.db.execute("select k,v from meta"))

    def rows(self, where, args):
        for fid, file, name, blob in self.db.execute(f"select id,file,name,tests from func where {where}", args):
            ids = array.array("I")
            ids.frombytes(zlib.decompress(blob))
            yield fid, file, name, ids


def select(mp, ch, budget, kind="rust", jobs=None):
    """(chosen [(score, test id)], always [test id], scores {test id: score}). `kind` is "rust" or "corpus"."""
    jobs = jobs or float(mp.meta.get("jobs_" + kind, 8))
    is_kind = (lambda t: t[0] == "corpus") if kind == "corpus" else (lambda t: t[0] != "corpus")
    score, seen = {}, set()

    def add(where, args, weight):
        hit = False
        for fid, _file, _name, ids in mp.rows(where, args):
            hit = True
            if (fid, weight) in seen:
                continue
            seen.add((fid, weight))
            per = {}
            for t in ids:
                key = mp.tests[t][:2]
                per[key] = per.get(key, 0) + 1
            for t in ids:
                key = mp.tests[t][:2]
                idf = math.log(mp.count[key] / per[key])
                if idf > 0:
                    score[t] = score.get(t, 0.0) + weight * idf
        return hit

    files = set(ch["files"])
    for f, name in sorted(ch["fns"]):
        if not add("file=? and name=?", (f, name), 1.0):
            files.add(f)
    for f in sorted(files):
        add("file=?", (f,), FILE_WEIGHT)
    always = []
    for i, (pkg, target, name, _s) in mp.tests.items():
        if any(pkg == p and target == t and name.startswith(pre) for p, t, pre in list(ch["tests"]) + ALWAYS):
            always.append(i)
    always_set = set(always)
    ranked = sorted(((s, t) for t, s in score.items() if is_kind(mp.tests[t]) and t not in always_set), key=lambda x: -x[0] / math.sqrt(max(mp.tests[x[1]][3], 0.05)))
    chosen, used = [], 0.0
    for s, t in ranked:
        cost = mp.tests[t][3] / jobs
        if used + cost > budget and chosen:
            continue
        if used + cost > budget and mp.tests[t][3] > budget:
            continue
        chosen.append((s, t))
        used += cost
        if used >= budget:
            break
    return chosen, [t for t in always if is_kind(mp.tests[t])], score


def commands(mp, ids, ch, root="."):
    """The command lines that run the tests `ids`, the changed test files and the always-run rules."""
    groups = {}
    for t in ids:
        pkg, target, name, _s = mp.tests[t]
        groups.setdefault((pkg, target), set()).add(name)
    cmds, corpus = [], sorted(groups.pop(("corpus", "29"), ()))
    prefixes = {}
    for pkg, target, pre in list(ch["tests"]) + ALWAYS:
        prefixes.setdefault((pkg, target), set()).add(pre)
    for key in sorted(set(groups) | set(prefixes)):
        pkg, target = key
        tgt = ["--lib"] if target == "lib" else ["--bin", target[4:]] if target.startswith("bin:") else ["--test", target]
        pres = sorted(prefixes.get(key, ()))
        names = sorted(n for n in groups.get(key, ()) if not any(n.startswith(p) for p in pres))
        if "" in pres:
            cmds.append(["cargo", "test", "-p", pkg, *tgt])
            continue
        if names:
            cmds.append(["cargo", "test", "-p", pkg, *tgt, "--", "--exact", *names])
        if pres:
            cmds.append(["cargo", "test", "-p", pkg, *tgt, "--", *pres])
    if corpus:
        cmd = ["./target/release/al-test-cli", "--root", root, "--bc-version", "29"]
        for c in corpus:
            cmd += ["--codeunit", c]
        cmds.append(cmd)
    return cmds


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--base", default="origin/main")
    ap.add_argument("--head", default="HEAD")
    ap.add_argument("--budget-rust", type=float, default=60)
    ap.add_argument("--budget-corpus", type=float, default=30)
    ap.add_argument("--map", default=MAP)
    ap.add_argument("--run", action="store_true", help="run the commands; exit 1 when one fails")
    ap.add_argument("--json", action="store_true")
    a = ap.parse_args()
    repo = git(".", "rev-parse", "--show-toplevel").strip() or "."
    if not os.path.exists(a.map):
        print(f"coverage_select: no map at {a.map}: run the full crate tests (tools/coverage_map.py builds the map)")
        return 3
    base = git(repo, "merge-base", a.base, a.head).strip() or a.base
    ch, mp = changed(repo, base, a.head), Map(a.map)
    rust, always, _ = select(mp, ch, a.budget_rust, "rust")
    corpus, _, _ = select(mp, ch, a.budget_corpus, "corpus")
    cmds = commands(mp, [t for _s, t in rust + corpus] + always, ch)
    secs = lambda ts: sum(mp.tests[t][3] for t in ts)
    if a.json:
        print(json.dumps({"map_commit": mp.meta.get("commit"), "full": sorted(ch["full"]), "unmapped": ch["other"], "commands": cmds}))
    else:
        print(f"coverage_select: map of {mp.meta.get('commit', '?')[:12]} ({mp.meta.get('built', '?')}); {len(ch['fns'])} changed functions, "
              f"{len(ch['files'])} files changed outside a function")
        print(f"  rust: {len(rust)} tests by coverage ({secs(t for _s, t in rust):.0f} test-seconds), {len(always)} always-run; "
              f"corpus: {len(corpus)} codeunits ({secs(t for _s, t in corpus):.0f} s)")
        if ch["full"]:
            print(f"  build file changed: run the whole test run of: {' '.join(sorted(ch['full']))}")
        for c in cmds:
            print("  " + " ".join(c if len(c) < 14 else c[:12] + [f"... ({len(c) - 12} more)"]))
    if a.run:
        for c in cmds:
            if subprocess.run(c, cwd=repo).returncode != 0:
                print("coverage_select: FAILED: " + " ".join(c[:8]))
                return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
