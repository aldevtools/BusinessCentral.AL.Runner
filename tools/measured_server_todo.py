#!/usr/bin/env python3
"""The to-do line of a corpus bump about metrics/measured-server.txt (al-runner issue 12168; deleted with it, 12171).

Usage: measured_server_todo.py ROOT PIN

Prints the line when the file under ROOT names another corpus commit than PIN, the bump's new one, and nothing
otherwise. No bump writes the file: a person or the bump agent states the value. tools/corpus_bump.sh prints this and
tools/corpus_bump_report.py puts it into the bump bot's pull request text.
"""
import os
import sys

FILE = "metrics/measured-server.txt"
TEST = "measured_server::tests::the_measured_identifier_belongs_to_the_corpus_pin"


def todo(root, pin):
    try:
        with open(os.path.join(root, FILE), encoding="utf-8") as f:
            words = [l.split() for l in f if l.strip() and not l.lstrip().startswith("#")]
    except FileNotFoundError:
        return ""
    if words and words[0][0] == pin:
        return ""
    return (f"{FILE}: the al-test-cli test `{TEST}` (CI job `test`) fails until its line is `{pin} <identifier>`. "
            "The identifier is what the BC servers of the corpus CI answer to Session.ApplicationIdentifier() at that "
            "commit; check every major (27.5, 28.5, 29.0): one value is right only when all three answer it")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("usage: measured_server_todo.py ROOT PIN")
    line = todo(sys.argv[1], sys.argv[2])
    if line:
        print(line)
