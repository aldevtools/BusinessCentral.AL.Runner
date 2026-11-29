"""Whether a unified diff (`git diff -U0`, on standard input) changes its files only in their corpus citation tokens by
name (ADR-065 amendment 2; the form `Citation`'s Display in crates/al-test-cli/src/citation.rs writes): each hunk
replaces as many lines as it removes, each line holds a token, and each removed line equals its replacement once the
tokens are cut out. So a file the citation rewrite of a corpus bump wrote, with no other change on a token's line.
Exit 0 when it does, 1 otherwise (an empty diff is no rewrite). Read by tools/corpus_bump_bot.sh (`citations_only`)
and tools/neighbor-diff.sh (`stale_mode`)."""
import re
import sys

TOKEN = re.compile(r"""corpus(-pr[0-9]+)?:([a-z]+:)?"[^"]*"(/("[^"]*"|[A-Za-z_][A-Za-z0-9_]*))?(#'([^']|'')*')?""")


def citations_only(diff):
    hunks, cur = [], None
    for line in diff.splitlines():
        if line.startswith("@@"):
            cur = ([], [])
            hunks.append(cur)
        elif cur is not None and line.startswith("-"):
            cur[0].append(line[1:])
        elif cur is not None and line.startswith("+"):
            cur[1].append(line[1:])
    return bool(hunks) and all(
        len(old) == len(new)
        and all(TOKEN.search(a) and TOKEN.search(b) and TOKEN.sub("", a) == TOKEN.sub("", b) for a, b in zip(old, new))
        for old, new in hunks
    )


if __name__ == "__main__":
    sys.exit(0 if citations_only(sys.stdin.read()) else 1)
