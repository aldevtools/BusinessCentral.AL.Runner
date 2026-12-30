#!/usr/bin/env python3
"""Shared helpers of the context tools (ci-digest.py, pr-state.py, issue-card.py): one place for the gh call, its
small on-disk cache and the default repositories. Needs Python 3 (standard library) and the gh CLI, logged in.

Cache: ~/.cache/al-runner-tools/gh/ (or $XDG_CACHE_HOME). A cached answer is reused for `ttl` seconds; ttl 0 reads
fresh. Not a command: import it from a tool in this folder.
"""
import hashlib
import json
import os
import re
import subprocess
import sys
import time

RUNNER_REPO = "aldevtools/BusinessCentral.AL.Runner"
CORPUS_REPO = "aldevtools/BusinessCentral.AL.Language.Tests"
CACHE = os.path.join(os.environ.get("XDG_CACHE_HOME") or os.path.expanduser("~/.cache"), "al-runner-tools", "gh")
ANSI = re.compile(r"\x1b\[[0-9;]*[A-Za-z]|\^\[\[[0-9;]*[A-Za-z]")


def gh(args, ttl=0):
    """Text output of `gh ARGS`. Raises RuntimeError with gh's message when gh fails."""
    key = os.path.join(CACHE, hashlib.sha1("\0".join(args).encode()).hexdigest())
    if ttl and os.path.exists(key) and time.time() - os.path.getmtime(key) < ttl:
        with open(key, encoding="utf-8") as f:
            return f.read()
    try:
        p = subprocess.run(["gh"] + args, capture_output=True, text=True, errors="replace")
    except FileNotFoundError:
        raise RuntimeError("the gh CLI is not installed (https://cli.github.com)")
    if p.returncode != 0:
        raise RuntimeError((p.stderr.strip() or p.stdout.strip() or f"gh exited {p.returncode}")[:300])
    if ttl:
        os.makedirs(CACHE, exist_ok=True)
        with open(key, "w", encoding="utf-8") as f:
            f.write(p.stdout)
    return p.stdout


def gh_json(args, ttl=0):
    return json.loads(gh(args, ttl) or "null")


def pick_repo(argv):
    """(repo, argv without --repo/--corpus). --corpus selects the corpus repository, --repo OWNER/NAME any other."""
    argv = list(argv)
    repo = RUNNER_REPO
    if "--corpus" in argv:
        argv.remove("--corpus")
        repo = CORPUS_REPO
    if "--repo" in argv:
        i = argv.index("--repo")
        repo = argv[i + 1]
        del argv[i:i + 2]
    return repo, argv


def fail(msg, code=2):
    print(f"{os.path.basename(sys.argv[0])}: {msg}", file=sys.stderr)
    sys.exit(code)
