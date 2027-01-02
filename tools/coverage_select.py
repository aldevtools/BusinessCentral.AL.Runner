#!/usr/bin/env python3
"""coverage_select.py: from a git diff, the tests most likely to fail, by the coverage map of tools/coverage_map.py.

  coverage_select.py [--base REV] [--head REV] [--budget-rust 30] [--map FILE] [--usable | --run]

The map (~/.cache/al-runtime/coverage-map/map.sqlite, not committed) says which Rust functions each test executed.
The selection selects Rust tests only, no corpus codeunits.

Contract (owner, 2026-12-22): this is a local pre-check. It aims to catch about 95 % of failures and MAY miss one,
because PR CI runs the full suite on every pull request. So a gap does not force the full suite: the selection runs,
and one line names the gap ("not covered by the selection, left to CI: ..."). Exit 3, the caller runs the full
tests, only when there is no usable map (no file, wrong format, a program of OWN without a mapped test) or a git,
build or test-list command failed. A program of rule 7 beyond OWN that the map lacks is a gap, not exit 3. Judge a change to this tool against that, not against the full suite.

Rules, in this order:
  1. A changed line inside a function selects that function, at both ends of the diff (old lines in BASE, new in HEAD).
     A changed comment or blank line selects nothing; an attribute selects the function below it.
  2. A changed line outside every function (const, static, type, field, use, macro_rules) selects every function of
     that file, at a lower weight (FILE_WEIGHT): the map does not know who reads a const or expands a macro.
  3. A changed function the map does not hold (new, renamed, or never executed) falls back to rule 2 for its file.
  4. Named as not covered: a build file (Cargo.toml, Cargo.lock, build.rs, rust-toolchain*, .cargo/), a file that
     rule 8 does not cover, a Rust file outside crates/X/tests/ that rule 2 or 3 needs and of which the map holds no
     function, a hole in the map (a test not measured or not mapped, an unread profile, a test that failed while
     measured), and a module prefix that the built program lists no test for.
  5. A test is ranked by the sum of the inverse frequency of the changed functions it executes: a function that most
     tests execute adds almost nothing. The sum is divided by the square root of the test's seconds (a long test
     executes much and would win every time). The best tests are taken until the time budget is used. The al-test-cli
     programs share --budget-rust; the programs of rule 7 share CRATE_BUDGET.
  6. Always selected, outside the budget: the text rules (ALWAYS), which read files and not code, every test of
     a test file the diff adds or changes (also tests the map does not hold yet), and every test that names a changed
     text (also through a constant or a helper of its file), under tests/ or, for a unit test, under src/ (there only
     helpers of its outermost inline module). A changed text is a string of 20 characters or more at
     most NEAR lines from a changed line, inside its function, in a crate's src/ (also through a constant; a changed line of a const or static item takes the
     whole item; a literal that goes on after a backslash is one text): the refusal
     texts and assumption ids that the change removes, edits or whose condition it edits. A test names it when one of its strings holds a part of it between two {} holes,
     or is held by it. The map ranks these tests low, because most tests of a program run the function that refuses.
  7. It builds the al-test-cli programs (OWN) and, when the diff touches a crate of CRATE_PROGRAMS, the programs listed
     there: all of al-vm's and the runner's suite for al-vm, al-testrun's unit tests and suite for al-testrun, al-builtins'
     unit tests for al-builtins (all of them run, IF_BUILT: the map does not measure them yet). Only these
     are ranked. A test of another program (IF_BUILT, a changed test file) runs only when the diff touches its crate and
     the program is already built from these sources.
  8. A file that is not Rust, or a Rust fixture, executes in no function. Its readers are searched in the Rust sources
     of HEAD (a string that resolves to the file; for a script also a script that calls it), and READERS names the
     modules that read a folder. A test module with a string that is only the file's name runs too; it proves no reader.
     No reader and no row of READERS: not covered (rule 4).
Python 3 only, no dependency. Run it in a checkout of the repository.
"""
import argparse
import array
import functools
import json
import math
import os
import re
import sqlite3
import subprocess
import sys
import time
import zlib

MAP = os.path.expanduser("~/.cache/al-runtime/coverage-map/map.sqlite")
FILE_WEIGHT = 0.3
# Tests that read files and not code: the diff of any file can turn them red, so coverage cannot select them.
# Every entry here costs its seconds on every run: add one only for a test that failed without executing changed code.
OWN = [("al-test-cli", t) for t in ("lib", "suite", "outside_session_state")]
# Rule 7: the programs of a crate whose tests see a change there first. al-testrun's suite runs AL through the VM.
VM = [("al-vm", t) for t in ("lib", "base_access_refused", "dotnet", "host", "language", "left_stamp_globals", "pages_ui",
                             "reporting", "session_born_restricted", "store")]
CRATE_PROGRAMS = {"al-vm": VM + [("al-testrun", "suite")], "al-testrun": [("al-testrun", "lib"), ("al-testrun", "suite")],
                  "al-builtins": [("al-builtins", "lib")]}
CRATE_BUDGET = 60  # seconds, a budget of their own, so that the al-test-cli selection keeps its whole budget
TEXT_MIN, TEXT_MAX = 20, 300  # a shorter string names no refusal; a longer one in a test is AL source
NEAR = 10  # lines around a changed line that can hold the refusal whose condition it is
HOLE = re.compile(r"\{[^{}]*\}")
ITEM = re.compile(r"\b(?:const|static)\s+([A-Z_][A-Z0-9_]*)\s*:")
# coverage-map-refresh.sh (outside the repository) measures these and the programs of CRATE_PROGRAMS.
# The ratchets and the version-literal check are not here: tools/prepush.sh runs them.
# The modules that search every tracked file, so any change can turn them red.
EVERY_FILE = ("legal_guard", "no_microsoft_source_in_repo")
ALWAYS = [("al-test-cli", "suite", m + "::")
          for m in ("citations", "codemap", "readable_messages", "refusal_keys", "awaiting_assumptions") + EVERY_FILE]
# It scans the Rust sources for session state, and prepush does not run it.
ALWAYS.append(("al-test-cli", "outside_session_state", ""))
# A suite file without a `mod` line compiles into no test, so only this test sees it.
ALWAYS.append(("al-test-cli", "suite", "every_file_of_the_suite_is_a_module"))
IF_BUILT = [
    # A table check: the declared .NET result types against the registry. It reads tables, no changed function.
    ("al-vm", "dotnet", "the_declared_result_types_match_the_registry"),
    # Tests of memory use and of the build's identity: any change can move them, no function names them.
    ("alrunner-cli", "cli", "memory::"),
    ("al-testrun", "lib", "compile_cache::build_identity_tests::"),
    ("al-builtins", "lib", ""),
]
# Rule 8, the suite modules that read a kind of file without naming the file: they walk a folder, or join its parts.
# A row with no module means: only the readers that the search finds. So a text file or script that no source names is
# read by the EVERY_FILE modules alone. A file that matches no row and has no reader needs the whole suite.
READERS = [
    (r"^\.github/", ("ci_bc_artifacts", "ci_compile_cache", "ci_neighbors", "ci_per_version_legs", "ci_strict_order",
                     "corpus_bump_bot", "no_workflow_pushes_main")),
    (r"^tests/neighbors/", ("neighbor_diff", "neighbor_rule")),
    (r"^docs/codemap(\.md$|/)", ("codemap",)),
    (r"^docs/probes-needed\.md$", ("refusal_keys",)),
    (r"^docs/language-catalog\.json$|^tools/language-catalog/", ("language_catalog_current",)),
    (r"^metrics/", ("awaiting_assumptions",)),  # the ratchet tables there are tools/prepush.sh's
    (r"^oracle/|^corpus$", ("awaiting_assumptions", "citations", "ci_per_version_legs", "isolation_probe")),
    (r"^tools/|^docs/|^\.claude/|\.md$|(^|/)(LICENSE|NOTICE|\.gitignore)$", ()),
]
STRING = re.compile(r'''"((?:[^"\\\n]|\\.)*)"''')
BUILD_FILE = re.compile(r"(^|/)(Cargo\.toml|Cargo\.lock|build\.rs|rust-toolchain(\.toml)?)$|(^|/)\.cargo/")
RUST_FIXTURE = re.compile(r"crates/[^/]+/tests/fixtures/")
FN = re.compile(r"\bfn\s+([A-Za-z_][A-Za-z0-9_]*)")
# A backslash at a line end inside a literal: Rust drops it, the newline and the indentation after it.
CONTINUED = re.compile(r"(?<!\\)((?:\\\\)*)\\\n[ \t\r\n]*")
ATTRS = r"(?:#\[[^\]]*\]\s*)*(?:pub(?:\([^)]*\))?\s+)?"
TEST = re.compile(r"#\[\s*(?:\w+::)*test\s*\]\s*" + ATTRS + r"(?:async\s+)?(fn)\s+\w")
OPENER = re.compile(r'''//|/\*|["']|(?:br|r|b)#*"''')  # what can start a comment or a literal
STRING_END = re.compile(r'''(?:\\.|[^"\\])*+"''', re.S)  # the rest of a literal that is not raw
NOT_NEWLINE = re.compile(r"[^\n]")
MOD = re.compile(r"\bmod\s+(\w+)\s*\{")
PATH_MOD = re.compile(r'#\[path\s*=\s*"([^"]+)"\]\s*' + ATTRS + r"(mod)\s+(\w+)\s*;")


class NoSelection(Exception):
    """The selection cannot be trusted: the caller runs the full tests."""


@functools.lru_cache(maxsize=None)  # one file is read as blanked code by several readers
def blank_comments_and_strings(text, keep_strings=False, join=False):
    """The text with comments, strings and char literals replaced by spaces (newlines kept), so braces can be counted.
    With `keep_strings` only comments are blanked, and every line of a literal stays non-empty. With `join` too, a literal
    that goes on after a backslash is one text on its first line, and empty lines follow it, so lines keep numbers."""
    out, i, n = [], 0, len(text)
    while i < n:
        m = OPENER.search(text, i)
        k = m.start() if m else n
        out.append(text[i:k])
        i = k
        if i >= n:
            break
        c, raw = text[i], False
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
            if raw:
                end = text.find('"' + hashes, j)
                j = n if end < 0 else end + 1 + len(hashes)
            else:
                end = STRING_END.match(text, j)
                j = end.end() if end else n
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
        if keep_strings and two not in ("//", "/*"):
            literal = text[i:j] if raw or not join else CONTINUED.sub(r"\1", text[i:j])
            # also a blank line inside a literal is part of its value
            out.append(literal.replace("\n", '"\n"') + "\n" * (text.count("\n", i, j) - literal.count("\n")))
        else:
            out.append(NOT_NEWLINE.sub(" ", text[i:j]))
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


def git(repo, *args, ok=(0,)):
    p = subprocess.run(["git", "-C", repo, "-c", "core.quotepath=false", *args], capture_output=True, text=True, errors="replace")
    if p.returncode not in ok:
        why = (p.stderr.strip().splitlines() or [f"exit {p.returncode}"])[0]
        raise NoSelection(f"git {args[0]} failed: {why}")
    return p.stdout


def line_of(text, pos):
    return text.count("\n", 0, pos) + 1


def const_items(clean):
    """[(name, first line, last line)] of the const and static items; `clean` is the text with strings blanked."""
    out = []
    for m in ITEM.finditer(clean):
        j, depth = m.end(), 0
        while j < len(clean) and (depth > 0 or clean[j] != ";"):
            depth += 1 if clean[j] in "([{" else -1 if clean[j] in ")]}" else 0
            j += 1
        out.append((m.group(1), line_of(clean, m.start()), line_of(clean, j)))
    return out


def rust_mods(clean):
    """[(name, first line, last line)] of the inline modules, an outer one before the modules inside it."""
    out = []
    for m in MOD.finditer(clean):
        j, braces = m.end(), 1
        while j < len(clean) and braces:
            braces += {"{": 1, "}": -1}.get(clean[j], 0)
            j += 1
        out.append((m.group(1), line_of(clean, m.start()), line_of(clean, j - 1)))
    return out


def literal_lines(text):
    """The lines of Rust source without comments, a literal that goes on over lines as one text."""
    return blank_comments_and_strings(text, keep_strings=True, join=True).split("\n")


def part(lines, a=1, b=None):
    return "\n".join(lines[a - 1:b])


def named_in(code):
    """The string literals of `code` (from literal_lines) that can name a refusal."""
    return {t for t in STRING.findall(code) if len(t) >= TEXT_MIN}


def changed_texts(text, fns, lines):
    """Rule 6: the strings at most NEAR lines from a changed line, inside its function, of the whole const or static
    item that holds a changed line, and of the constants of the file that such a line names."""
    code, consts = literal_lines(text), const_items(blank_comments_and_strings(text))
    near, items = set(), set()
    for ln in lines:
        holding = [(a, b) for _name, a, b in fns if a <= ln <= b]
        a, b = max(holding) if holding else (ln, ln)
        near.update(range(max(a, ln - NEAR), min(b, ln + NEAR, len(code)) + 1))
        items.update((a, b) for _name, a, b in consts if a <= ln <= b)
    body = "\n".join(code[i - 1] for i in sorted(near))
    words = set(re.findall(r"\w+", body))
    items.update((a, b) for name, a, b in consts if name in words)
    return named_in(body).union(*(named_in(part(code, a, b)) for a, b in items))


def test_strings(text, unit=False):
    """{test name inside the file: the strings it can name}: its body, and the functions and constants of the file it
    names. With `unit` (a file of src/) the functions are those of the test's outermost inline module only: a unit
    test that calls the code next to it does not name that code's texts."""
    clean = blank_comments_and_strings(text)
    code, blanked = literal_lines(text), clean.split("\n")
    fns, mods, consts = rust_fns(text), rust_mods(clean), const_items(clean)
    tests = {line_of(clean, m.start(1)) for m in TEST.finditer(clean)}
    out, scopes = {}, {}
    for fn, line, _end in fns:
        if line not in tests:
            continue
        holding = [m for m in mods if m[1] <= line <= m[2]]
        scope = holding[0][1:] if unit and holding else (1, len(blanked))
        if scope not in scopes:
            spans = {}
            for name, a, b in consts + [f for f in fns if scope[0] <= f[1] <= scope[1]]:
                spans.setdefault(name, []).append((a, b))
            uses = {n: {w for a, b in v for w in re.findall(r"\w+", part(blanked, a, b))} & set(spans) for n, v in spans.items()}
            own = {n: {t for a, b in v for t in named_in(part(code, a, b)) if len(t) <= TEXT_MAX} for n, v in spans.items()}
            scopes[scope] = uses, own
        uses, own = scopes[scope]
        seen, todo = set(), [fn]
        while todo:
            name = todo.pop()
            if name not in seen:
                seen.add(name)
                todo.extend(uses[name])
        out["::".join([m[0] for m in holding] + [fn])] = set().union(*(own[n] for n in seen))
    return out


def blobs(repo, head, paths):
    """{path: text} of files of `head`, read by one git process."""
    asked = "".join(f"{head}:{f}\n" for f in paths).encode()
    p = subprocess.run(["git", "-C", repo, "cat-file", "--batch"], input=asked, capture_output=True)
    if p.returncode != 0:
        raise NoSelection(f"git cat-file failed: exit {p.returncode}")
    out, data, at = {}, p.stdout, 0
    for path in paths:
        end = data.index(b"\n", at)
        size = int(data[at:end].split()[-1])
        out[path], at = data[end + 1:end + 1 + size].decode(errors="replace"), end + size + 2
    return out


def src_prefix(path, declared):
    """The test name prefix of a file under crates/X/src/: by its `#[path]` declaration, else by its path."""
    if path in declared:
        by, mods = declared[path]
        return src_prefix(by, declared) + "".join(m + "::" for m in mods)
    rest = re.sub(r"(/mod)?\.rs$", "", path.split("/src/", 1)[1])
    return "" if rest in ("lib", "main") else rest.replace("/", "::") + "::"


def path_modules(texts):
    """{file: (declaring file, [module names])} of the `#[path = "..."] mod x;` declarations in `texts`."""
    out = {}
    for by, text in texts.items():
        if "#[path" not in text:
            continue
        kept, mods = part(literal_lines(text)), rust_mods(blank_comments_and_strings(text))
        for m in PATH_MOD.finditer(kept):
            line = line_of(kept, m.start(2))
            target = os.path.normpath(os.path.join(os.path.dirname(by), m.group(1)))
            out[target] = by, [n for n, a, b in mods if a <= line <= b] + [m.group(3)]
    return out


def naming_tests(repo, head, texts, wanted_programs):
    """{(package, target, test name)}: the tests of HEAD that hold one of `texts` or a part of it (rule 6): those under
    tests/, and the unit tests under src/ of a package whose lib program is wanted."""
    parts = sorted({p for t in texts for p in HOLE.split(t) if len(p) >= TEXT_MIN})
    out = set()
    if not parts:
        return out
    joined = "\0".join(parts)
    dirs = sorted({f"crates/{p}/tests" for p, _t in wanted_programs} | {f"crates/{p}/src" for p, t in wanted_programs if t == "lib"})
    found = git(repo, "grep", "-l", "-F", "-e", "test]", "-e", "#[path", head, "--", *dirs, ok=(0, 1)).splitlines()
    sources = blobs(repo, head, [hit.split(":", 1)[1] for hit in found if hit.endswith(".rs")])
    declared = path_modules({p: t for p, t in sources.items() if p.split("/")[2] == "src"})
    for path, text in sources.items():
        unit = path.split("/")[2] == "src"
        where = (path.split("/")[1], "lib", src_prefix(path, declared)) if unit else test_prefix(path)
        if not where or where[:2] not in wanted_programs or RUST_FIXTURE.match(path):
            continue
        for test, named in test_strings(text, unit).items():
            if any(t in joined or any(p in t for p in parts) for t in named):
                out.add((*where[:2], where[2] + test))
    return out


def programs(crates):
    """The test programs a selection can take from when the diff touches `crates` (rule 7)."""
    return list(dict.fromkeys(OWN + [p for c in sorted(crates) for p in CRATE_PROGRAMS.get(c, ())]))


def diff_hunks(repo, base, head):
    """{file: ([old line...], [new line...])} of `git diff -U0 base head`; a pure deletion marks its neighbor line."""
    out, old_f, new_f = {}, None, None
    status = git(repo, "diff", "--name-status", "-z", "--no-renames", base, head).split("\0")
    for how, name in zip(status[::2], status[1::2]):  # a binary file has no hunk, so the names come from here
        out[name], out[name + "\0state"] = ([], []), (how != "A", how != "D")
    for ln in git(repo, "diff", "-U0", "--no-renames", base, head).splitlines():
        if ln.startswith("--- "):
            old_f = ln[6:].rstrip("\t") if ln != "--- /dev/null" else None
        elif ln.startswith("+++ "):
            new_f = ln[6:].rstrip("\t") if ln != "+++ /dev/null" else None
        elif ln.startswith("@@"):
            m = re.match(r"@@ -(\d+)(?:,(\d+))? \+(\d+)(?:,(\d+))?", ln)
            a, an, b, bn = int(m.group(1)), int(m.group(2) or 1), int(m.group(3)), int(m.group(4) or 1)
            f = new_f or old_f
            o, nw = out.setdefault(f, ([], []))
            if old_f:
                o.extend(range(a, a + an))
            if new_f:
                nw.extend(range(b, b + bn) if bn else [max(b, 1)])
    return out


def script_names(repo, head, path):
    """The names under which a test can reach a script: its own, and that of every script of tools/ that calls it."""
    names, todo = {os.path.basename(path)}, [os.path.basename(path)]
    while todo and path.startswith("tools/"):
        for hit in git(repo, "grep", "-l", "-F", "-w", "-e", todo.pop(), head, "--", "tools", ":!tools/tests", ok=(0, 1)).splitlines():
            name = os.path.basename(hit.split(":", 1)[1])
            if name.endswith((".sh", ".py")) and name not in names:
                names.add(name)
                todo.append(name)
    return names


def reads(path, hit, literal, names):
    """Whether the string `literal` in the Rust file `hit` names the file `path`."""
    if path.startswith(("tools/", ".github/")):
        return any(re.search(r"(^|[/ ])" + re.escape(n) + r"($|[ :])", literal) for n in names)
    crate = re.match(r"(crates/[^/]+)/", hit)
    for start in (os.path.dirname(hit), crate.group(1) if crate else "", ""):
        full = os.path.normpath(os.path.join(start, literal))
        if full == path or (path.startswith(full + "/") and "/fixtures/" in full):
            return True
    if "/" in literal and path.endswith("/" + literal.lstrip("./")):
        return True
    # join("fixtures").join(name): a fixture's own name or folder, in the tests of its crate
    own = re.match(r"(crates/[^/]+/tests/)fixtures/(.+)", path)
    return bool(own and hit.startswith(own.group(1)) and literal in (own.group(2).split("/")[0], os.path.basename(path)))


def named_readers(repo, head, files):
    """({file: {Rust file of HEAD with a string that resolves to it}}, {file: {... with a string that is only its name}})
    for the files that are read and not executed."""
    names, terms = {}, {}
    for f in files:
        names[f] = script_names(repo, head, f) if f.startswith(("tools/", ".github/")) else set()
        fixture = re.match(r"crates/[^/]+/tests/fixtures/([^/]+)", f)
        terms[f] = names[f] | {os.path.basename(f)} | ({fixture.group(1)} if fixture else set())
    found, mentioned = {f: set() for f in files}, {f: set() for f in files}
    every = sorted(set().union(*terms.values())) if terms else []
    if not every:
        return found, mentioned
    by_term = {}
    for f in files:
        for term in terms[f]:
            by_term.setdefault(term, []).append(f)
    out = git(repo, "grep", "-n", "-I", "-F", *[a for t in every for a in ("-e", t)], head, "--", "crates", ok=(0, 1))
    for line in out.splitlines():
        _rev, hit, _ln, text = line.split(":", 3)
        if not hit.endswith(".rs") or text.lstrip().startswith("//"):
            continue
        for literal in STRING.findall(text):
            # only the files whose name is a part of this string: a large diff has thousands of lines to look at. A path
            # component can hold spaces; a command line splits at them.
            for f in {f for part in literal.split("/") + re.split(r"[/ :]", literal) for f in by_term.get(part, ())}:
                if reads(f, hit, literal, names[f]):
                    found[f].add(hit)
                elif literal == os.path.basename(f):
                    mentioned[f].add(hit)
    return found, mentioned


def add_readers(repo, head, res):
    """Rule 8 for every file of res["other"]: its readers into "tests" and "files", else into "unknown"."""
    found, mentioned = named_readers(repo, head, res["other"])
    for f in res["other"]:
        rows = [modules for pattern, modules in READERS if re.search(pattern, f)]
        for module in [m for modules in rows for m in modules]:
            res["tests"].add(("al-test-cli", "suite", module + "::"))
        # a bare name proves no reader of a source; a test module that holds it is cheap to run too
        for hit in found[f] | {h for h in mentioned[f] if test_prefix(h)}:
            target = test_prefix(hit)
            if not target:
                res["files"].add(hit)  # a source that includes or names the file: rule 2
            elif not hit.endswith("/suite/main.rs"):
                res["tests"].add(target)
        if not rows and not found[f]:
            res["unknown"].append(f)


def changed(repo, base, head):
    """What the diff changes: {"fns": {(file, fn)}, "files": {file}, "full": {build file}, "tests": {(pkg, target, prefix)},
    "other": [file], "unknown": [file], "crates": {crate}}. `files` are the files with a change outside every function,
    "other" the files that are read and not executed, "unknown" those of them that no rule covers, "named" the tests of
    rule 6 that name a changed text."""
    res = {"fns": set(), "files": set(), "full": set(), "tests": set(), "other": [], "unknown": [], "crates": set()}
    texts = set()
    hunks = diff_hunks(repo, base, head)
    for f, (old, new) in list(hunks.items()):
        if f.endswith("\0state"):
            continue
        had, has = hunks[f + "\0state"]
        m = re.match(r"crates/([^/]+)/", f)
        if m:
            res["crates"].add(m.group(1))
        if BUILD_FILE.search(f):
            res["full"].add(f)
            continue
        t = test_prefix(f)
        if t and has:  # a deleted file has no test to list
            res["tests"].add(t)
        if not f.endswith(".rs") or RUST_FIXTURE.match(f):
            res["other"].append(f)
            continue
        for rev, lines, there in ((base, old, had), (head, new, has)):
            if not there or not lines:
                continue
            text = git(repo, "show", f"{rev}:{f}")
            fns, code = rust_fns(text), blank_comments_and_strings(text, keep_strings=True).splitlines()
            if re.match(r"crates/[^/]+/src/", f):
                texts |= changed_texts(text, fns, set(lines))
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
    add_readers(repo, head, res)
    res["named"] = naming_tests(repo, head, texts, programs(res["crates"]))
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

    def missing(self):
        """Why the map cannot be used at all, or None."""
        ran = set()
        for _fid, _file, _name, ids in self.rows("1", ()):
            ran.update(self.tests[t][:2] for t in ids if t in self.tests)
        for pkg, target in OWN:
            if f"target:{pkg}:{target}" not in self.meta:
                return f"the map has no record of what it measured of {pkg} {target} (not measured, or an old map)"
            if (pkg, target) not in ran:
                return f"the map holds no mapped test of {pkg} {target}"
        return None

    def holes(self, wanted_programs=OWN):
        """What a measurement of the programs left out, one text per program with a hole."""
        out = []
        for pkg, target in wanted_programs:
            if f"target:{pkg}:{target}" not in self.meta:
                out.append(f"the tests of {pkg} {target} (not in the map)")
                continue
            r = json.loads(self.meta[f"target:{pkg}:{target}"])
            if r["measured"] != r["listed"] or r["mapped"] != r["listed"] or r["unread"] or r["failed"]:
                out.append(f"tests of {pkg} {target} with a hole in the map ({r['listed']} listed, {r['measured']} measured, "
                           f"{r['mapped']} mapped, {len(r['unread'])} unread profiles, {len(r['failed'])} failed)")
        return out

    def holds(self, file):
        """Whether the map holds a function of `file`."""
        return self.db.execute("select 1 from func where file=? limit 1", (file,)).fetchone() is not None


def gaps(mp, ch):
    """What the selection cannot follow: files and holes of the map."""
    # A file of crates/X/tests/ is followed by its module prefix. Every other changed Rust file needs its functions.
    blind = {f for f in ch["files"] | {f for f, _n in ch["fns"]} if not test_prefix(f) and not mp.holds(f)}
    return sorted(ch["full"] | set(ch["unknown"]) | blind) + mp.holes(programs(ch["crates"]))


def name_gaps(names):
    """One line for what is left to CI."""
    if names:
        more = f" and {len(names) - 8} more" if len(names) > 8 else ""
        print(f"coverage_select: not covered by the selection, left to CI: {', '.join(names[:8])}{more}", flush=True)


def select(mp, ch, budget, jobs=None):
    """(chosen [(score, test id)], always [test id], scores {test id: score})."""
    jobs = jobs or float(mp.meta.get("jobs_rust", 8))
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
    always, allowed = [], set(programs(ch.get("crates", ())))
    for i, (pkg, target, name, _s) in mp.tests.items():
        if (pkg, target, name) in ch.get("named", ()) or any(
                pkg == p and target == t and name.startswith(pre) for p, t, pre in list(ch["tests"]) + ALWAYS):
            always.append(i)
    always_set = set(always)
    ranked = sorted(((s, t) for t, s in score.items() if t not in always_set and mp.tests[t][:2] in allowed), key=lambda x: -x[0] / math.sqrt(max(mp.tests[x[1]][3], 0.05)))
    own = [(s, t) for s, t in ranked if mp.tests[t][:2] in OWN]
    crate = [(s, t) for s, t in ranked if mp.tests[t][:2] not in OWN]
    return best(mp, own, budget, jobs) + best(mp, crate, CRATE_BUDGET, jobs), always, score


def best(mp, ranked, budget, jobs):
    """The tests of `ranked`, best first, until `budget` seconds are used."""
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
    return chosen


def wanted(mp, ids, ch):
    """{(package, target): (test names, name prefixes)} of the tests to run: the chosen ones, the changed test files, the
    tests that name a changed text and the always-run rules. A program outside programs() among them runs only when
    built_program finds it."""
    out = {}
    for pkg, target, prefix in list(ch["tests"]) + ALWAYS + [e for e in IF_BUILT if e[0] in ch["crates"]]:
        out.setdefault((pkg, target), (set(), set()))[1].add(prefix)
    for pkg, target, name in ch.get("named", ()):
        out.setdefault((pkg, target), (set(), set()))[0].add(name)
    for t in ids:
        pkg, target, name, _s = mp.tests[t]
        out.setdefault((pkg, target), (set(), set()))[0].add(name)
    return out


def build_command(want, crates=()):
    """One build of the programs of `want` that programs() allows."""
    built = [p for p in programs(crates) if p in want]
    cmd = ["cargo", "test", "--no-run", "--message-format=json-render-diagnostics", "-p", "al-test-cli"]
    for pkg in sorted({p for p, _t in built} - {"al-test-cli"}):
        cmd += ["-p", pkg]
    cmd += ["--lib"] if any(t == "lib" for _p, t in built) else []
    for t in dict.fromkeys(t for _p, t in built if t != "lib"):
        cmd += ["--test", t]
    return cmd


def built_program(repo, pkg, target):
    """The test program of (pkg, target) when one is built and newer than every source under crates/, else None."""
    deps = os.path.join(os.environ.get("CARGO_TARGET_DIR") or os.path.join(repo, "target"), "debug", "deps")
    name = re.escape(pkg.replace("-", "_") if target == "lib" else target)
    found = []
    for f in os.listdir(deps) if os.path.isdir(deps) else []:
        exe = os.path.join(deps, f)
        if re.fullmatch(name + r"-[0-9a-f]{16}", f) and os.access(exe, os.X_OK) and os.path.exists(exe + ".d"):
            with open(exe + ".d", errors="replace") as d:
                if f"crates/{pkg}/" in d.read():
                    found.append(exe)
    if not found:
        return None
    exe = max(found, key=os.path.getmtime)
    sources = [os.path.join(repo, "Cargo.lock"), os.path.join(repo, "Cargo.toml")]
    sources += [os.path.join(top, f) for top, _d, files in os.walk(os.path.join(repo, "crates")) for f in files]
    newest = max((os.path.getmtime(f) for f in sources if os.path.exists(f)), default=0)
    return exe if os.path.getmtime(exe) > newest else None


def executables(lines):
    """[(package, target, path, is test binary)] from cargo's --message-format=json lines."""
    out = {}
    for ln in lines:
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


def picked(listed, names, prefixes):
    """The tests of one binary to run: of the names it lists, those chosen or below a prefix."""
    return [n for n in listed if n in names or any(n.startswith(p) for p in prefixes)]


def run_selection(repo, want, crates=()):
    """Builds and runs the tests of `want`. Every binary runs also after a failure; 0 when all passed."""
    t0 = time.time()
    buildable = programs(crates)
    others = {k: built_program(repo, *k) for k in sorted(want) if k not in buildable}  # before the build touches anything
    more = set(crates) & set(CRATE_PROGRAMS)
    build = subprocess.run(build_command(want, more) if more else build_command(want), cwd=repo, stdout=subprocess.PIPE, text=True, errors="replace")
    if build.returncode != 0:
        print("coverage_select: no selection: the test build failed: run the full tests", flush=True)
        return 3
    built, total, failed, crates = time.time() - t0, 0, [], set()
    left = [f"{p} {t}" for (p, t), exe in others.items() if not exe]
    if left:
        print(f"coverage_select: left to CI, not built from these sources: {', '.join(left)}")
    bins = [(p, t, exe) for p, t, exe, is_test in executables(build.stdout.splitlines()) if is_test and (p, t) in want]
    bins += [(p, t, exe) for (p, t), exe in others.items() if exe]
    absent = [f"{p} {t}" for p, t in buildable if (p, t) in want and (p, t) not in {x[:2] for x in bins}]
    if absent:
        print(f"coverage_select: no selection: the build gave no program for {', '.join(absent)}: run the full tests")
        return 3
    runs = []
    for pkg, target, exe in sorted(bins):  # every list before the first run: a broken program runs nothing
        cwd = os.path.join(repo, "crates", pkg)
        env = dict(os.environ, CARGO_MANIFEST_DIR=cwd)
        listed = subprocess.run([exe, "--list", "--format", "terse"], cwd=cwd, env=env, capture_output=True, text=True)
        if listed.returncode != 0:
            print(f"coverage_select: no selection: {pkg} {target} cannot list its tests (exit {listed.returncode}): run the full tests")
            return 3
        tests = [ln[:-6] for ln in listed.stdout.splitlines() if ln.endswith(": test")]
        chosen, prefixes = want[(pkg, target)]
        unlisted = [p for p in sorted(prefixes) if not any(n.startswith(p) for n in tests)] + sorted(chosen - set(tests))
        name_gaps([f"{pkg} {target} {n} (lists no test)" for n in unlisted])
        names = picked(tests, chosen, prefixes)
        if names:
            runs.append((pkg, target, exe, cwd, env, names))
    if want and not runs:
        print("coverage_select: no selection: no program holds a selected test: run the full tests")
        return 3
    for pkg, target, exe, cwd, env, names in runs:
        total += len(names)
        crates.add(pkg)
        print(f"coverage_select: {pkg} {target}: {len(names)} tests", flush=True)
        if subprocess.run(["nice", "-n", "10", exe, "--exact", *names], cwd=cwd, env=env).returncode != 0:
            failed.append(f"{pkg} {target}")
    print(f"coverage_select: ran {total} tests of {len(crates)} crates ({' '.join(sorted(crates))}); "
          f"build {built:.0f} s, run {time.time() - t0 - built:.0f} s; CI runs all")
    if failed:
        print("coverage_select: FAILED: " + ", ".join(failed))
    return 1 if failed else 0


def age(built):
    """How old the map is, from its `built` stamp."""
    try:
        hours = (time.time() - time.mktime(time.strptime(built, "%Y-%m-%d %H:%M"))) / 3600
    except (TypeError, ValueError):
        return "age unknown"
    return f"{hours:.0f} h old" if hours < 48 else f"{hours / 24:.0f} days old"


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--base", default="origin/main")
    ap.add_argument("--head", default="HEAD")
    ap.add_argument("--budget-rust", type=float, default=30)
    ap.add_argument("--map", default=MAP)
    ap.add_argument("--usable", action="store_true", help="only exit 0 when a selection can replace the full run, else 3")
    ap.add_argument("--run", action="store_true", help="build and run the selection; exit 1 when a test fails")
    a = ap.parse_args()
    try:
        return selection(a)
    except Exception as e:  # any failure means the selection cannot be trusted
        why = str(e) if isinstance(e, NoSelection) else f"{type(e).__name__}: {e}"
        print(f"coverage_select: no selection: {' '.join(why.split())}: run the full tests")
        return 3


def selection(a):
    repo = git(".", "rev-parse", "--show-toplevel").strip()
    if not os.path.exists(a.map):
        print(f"coverage_select: no map at {a.map}: run the full tests (tools/coverage_map.py builds the map)")
        return 3
    base = git(repo, "merge-base", a.base, a.head).strip()
    ch = changed(repo, base, a.head)
    mp = Map(a.map)
    why = mp.missing()
    if why:
        print(f"coverage_select: {why}: run the full tests")
        return 3
    if a.usable:
        return 0
    chosen, always, _ = select(mp, ch, a.budget_rust)
    want = wanted(mp, [t for _s, t in chosen] + always, ch)
    print(f"coverage_select: map of {mp.meta.get('commit', '?')[:12]}, {age(mp.meta.get('built'))}; budget {a.budget_rust:.0f} s; "
          f"{len(ch['fns'])} changed functions, {len(ch['files'])} files changed outside a function")
    print(f"coverage_select: {len(chosen)} tests by coverage ({sum(mp.tests[t][3] for _s, t in chosen):.0f} test-seconds), "
          "plus always-run and changed test files; CI runs all", flush=True)
    name_gaps(gaps(mp, ch))
    if a.run:
        return run_selection(repo, want, ch["crates"])
    print("  " + " ".join(build_command(want, ch["crates"])))
    return 0


if __name__ == "__main__":
    sys.exit(main())
