#!/usr/bin/env python3
"""codemap-owner.py: the code map line that owns a source file, or the lines that match a word. The code map is
docs/codemap.md and docs/codemap/<crate>.md.

  codemap-owner.py PATH...      PATH like crates/al-vm/src/engine/call.rs (or src/engine/call.rs inside a crate)
  codemap-owner.py WORD...      any word without a slash: the codemap lines that contain it (case-insensitive)
  --header [N]                  also print the first N lines (default 30) of the file's //! header, found by a path

A PATH matches a codemap entry of its crate by the file name, by a directory entry that is a prefix of the path, or by
a directory entry that lists the file after `Files:`. Run it in a checkout of the repository. Python 3 only.
"""
import glob
import os
import re
import subprocess
import sys

ENTRY = re.compile(r"^- `([^`]+)`: (.*)$")


def root():
    p = subprocess.run(["git", "rev-parse", "--show-toplevel"], capture_output=True, text=True)
    return p.stdout.strip() if p.returncode == 0 else os.getcwd()


def maps(top):
    """[(path from the root, text)] of docs/codemap.md and of every docs/codemap/*.md."""
    out = []
    for name in ["docs/codemap.md"] + sorted(glob.glob("docs/codemap/*.md", root_dir=top)):
        path = os.path.join(top, name)
        if os.path.exists(path):
            with open(path, encoding="utf-8") as f:
                out.append((name, f.read()))
    return out


def parse(text, name="docs/codemap.md"):
    """[(line number, crate, entry path, line, map file)] of one code map file's entries."""
    out, crate = [], ""
    for n, line in enumerate(text.splitlines(), 1):
        if line.startswith("### "):
            crate = line[4:].strip()
        m = ENTRY.match(line)
        if m and crate:
            out.append((n, crate, m.group(1), line, name))
    return out


def search(files, word):
    """[(path, line number, line)] that contain the word, in crate order: the index head first. The head of a crate
    file (above its "### " heading) is about the map, not about a module, so it is not searched."""
    found = []
    for name, text in files:
        crate = ""
        for n, line in enumerate(text.splitlines(), 1):
            if line.startswith("### "):
                crate = line[4:].strip()
            if (crate or name == "docs/codemap.md") and word.lower() in line.lower():
                found.append((crate, name, n, line))
    return [hit[1:] for hit in sorted(found, key=lambda hit: hit[0])]


def split_path(path):
    """(crate, path inside src) of crates/<crate>/src/<rest>; crate is '' when the path does not say it."""
    m = re.match(r"^(?:\./)?crates/([^/]+)/(?:src/)?(.*)$", path)
    if m:
        return m.group(1), m.group(2)
    return "", re.sub(r"^src/", "", path)


def owners(entries, path):
    crate, rel = split_path(path)
    base = os.path.basename(rel)
    hits = []
    for n, c, p, line, name in entries:
        if crate and c != crate:
            continue
        files = re.search(r"Files: (.*)$", line)
        listed = files and f"`{base}`" in files.group(1)
        if p == rel or (p.endswith("/") and rel.startswith(p) and (listed or rel == p)) or (not crate and p == base):
            hits.append((n, c, p, line, name))
    exact = [h for h in hits if h[2] == rel]
    return exact or sorted(hits, key=lambda h: -len(h[2]))[:1]


def header(path, n):
    crate, rel = split_path(path)
    for cand in ([path] if os.path.exists(path) else []) + ([f"crates/{crate}/src/{rel}"] if crate else []):
        if os.path.isfile(cand):
            with open(cand, encoding="utf-8", errors="replace") as f:
                lines = [l.rstrip() for l in f.readlines()[:200] if l.startswith("//!")]
            return cand, lines[:n]
    return None, []


def main(argv):
    n_header = 0
    if "--header" in argv:
        i = argv.index("--header")
        n_header = 30
        if i + 1 < len(argv) and argv[i + 1].isdigit():
            n_header = int(argv[i + 1])
            del argv[i + 1]
        del argv[i]
    if not argv or "-h" in argv or "--help" in argv:
        print(__doc__.strip())
        return 2
    files = maps(root())
    if not files:
        print("codemap-owner: docs/codemap.md not found; run it inside the repository", file=sys.stderr)
        return 2
    entries = [e for name, text in files for e in parse(text, name)]
    status = 0
    for q in argv:
        if "/" in q or q.endswith(".rs"):
            hits = owners(entries, q)
            if not hits:
                print(f"{q}: no codemap entry; search the crate's mod.rs or lib.rs header, or: codemap-owner.py WORD")
                status = 1
            for n, c, p, line, name in hits:
                print(f"{q}: {name}:{n} [{c}] {line[:300]}")
            if n_header:
                f, lines = header(q, n_header)
                for l in lines:
                    print(f"  {l}")
                if f is None:
                    print("  (file not found here: no header)")
        else:
            found = search(files, q)
            for name, i, l in found[:15]:
                print(f"{q}: {name}:{i} {l[:300]}")
            if not found:
                print(f"{q}: no codemap line contains it")
                status = 1
    return status


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
