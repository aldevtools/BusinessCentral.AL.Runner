#!/usr/bin/env python3
"""The two CI steps of the old citation ratchet (crates/al-test-cli/tests/old_citation_ratchet.rs).

  docs-only   Exit 0 and print the reason when a changed docs file can move the count of `docs`, so that every job runs.
              Prints nothing when none can. Reads PR (pull request number), GH_REPO, HEAD_SHA, BASE_SHA, GH_TOKEN.
  base-table  Reads metrics/old-citations.toml at BASE_SHA (the commit the pull request is tested against) and appends
              OLD_CITATION_BASE_TABLE to GITHUB_ENV: the file, or `absent` when the API answered 404. Any other answer
              fails the step, so a failed read cannot pass the comparison.

The parser of old citations is crates/al-test-cli/src/citation_old.rs. `MAY_CITE` is a superset of what it reads
(a `File.al` text, or a `:line` that continues one), so a file that does not match it holds no old citation.
Tests: python3 tools/tests/test_old_citation_gate.py
"""
import os
import re
import subprocess
import sys

MAY_CITE = re.compile(r"\.al($|[^A-Za-z0-9_])|:[0-9]")
TABLE = "metrics/old-citations.toml"


class ReadFailed(Exception):
    """A read that gave neither the content nor a verified absence."""


def full_run_reason(rows, read):
    """The reason to run every job, or None. `rows` are (filename, status, previous_filename or filename);
    `read(path, side)` returns the text of a file at `head` or `base` or raises ReadFailed. Only a file under docs/
    is counted: both names of a rename are looked at, each on its own side."""
    for filename, status, old in rows:
        sides = []
        if status != "removed" and filename.startswith("docs/"):
            sides.append((filename, "head"))
        if status != "added" and old.startswith("docs/"):
            sides.append((old, "base"))
        for path, side in sides:
            try:
                text = read(path, side)
            except ReadFailed:
                return f"could not read {path} ({side})."
            if MAY_CITE.search(text):
                return f"{path} ({side}) may hold old corpus citations, and the old citation ratchet counts them."
    return None


def base_table(fetch):
    """`fetch()` returns (http status, text). ("table", text) on 200, ("absent", None) on 404, else ReadFailed."""
    status, text = fetch()
    if status == 200:
        return ("table", text)
    if status == 404:
        return ("absent", None)
    raise ReadFailed(f"HTTP status {status}")


def gh_raw(repo, path, sha):
    """(status, text) of a file at a commit through `gh api --include`; status 0 when no answer was read."""
    p = subprocess.run(
        ["gh", "api", "--include", "-H", "Accept: application/vnd.github.raw+json", f"repos/{repo}/contents/{path}?ref={sha}"],
        capture_output=True, text=True)
    return parse_response(p.stdout)


def parse_response(out):
    """(status, body) of the text `gh api --include` prints; (0, "") when no status line and blank line were read.
    The blank line is `\\r\\n\\r\\n` or `\\n\\n`, depending on the version of the cli."""
    parts = re.split(r"\r?\n\r?\n", out, maxsplit=1)
    head, body = parts[0], parts[1] if len(parts) == 2 else None
    m = re.match(r"HTTP/\S+ (\d+)", head)
    return (int(m.group(1)), body) if m and body is not None else (0, "")


def main(argv):
    env = os.environ
    repo = env["GH_REPO"]
    if argv[1:] == ["docs-only"]:
        out = subprocess.run(
            ["gh", "api", "--paginate", f"repos/{repo}/pulls/{env['PR']}/files?per_page=100", "--jq",
             r'.[] | [.filename, .status, (.previous_filename // .filename)] | @tsv'],
            capture_output=True, text=True, check=True).stdout
        rows = [tuple(line.split("\t")) for line in out.splitlines() if line]
        shas = {"head": env["HEAD_SHA"], "base": env["BASE_SHA"]}

        def read(path, side):
            status, text = gh_raw(repo, path, shas[side])
            if status != 200:
                raise ReadFailed(path)
            return text

        reason = full_run_reason(rows, read)
        if reason:
            print(reason)
        return 0
    if argv[1:] == ["base-table"]:
        kind, text = base_table(lambda: gh_raw(repo, TABLE, env["BASE_SHA"]))
        if kind == "table":
            path = os.path.join(env["RUNNER_TEMP"], "old-citations-base.toml")
            with open(path, "w") as f:
                f.write(text)
        else:
            path = "absent"
        with open(env["GITHUB_ENV"], "a") as f:
            f.write(f"OLD_CITATION_BASE_TABLE={path}\n")
        return 0
    print(__doc__, file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
