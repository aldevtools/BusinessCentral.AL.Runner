#!/usr/bin/env python3
"""The JUnit files of a corpus CI run: one row per file, the one table of the bump tools (issue 9979).

Each artifact junit-test-results-<leg> of a corpus CI run holds one JUnit file; its name says which corpus CI job wrote
it. tools/corpus_bump.sh reads the roles from here (`corpus_bump_suites.py roles`), and corpus_bump_edit.py and
corpus_bump_pr.py import ROLES. A new corpus CI job is one new row; a file no row names is refused.

    corpus_bump_suites.py roles   prints per row: the JUnit file name, the oracle file name, the label

Per row: the JUnit file name, the corpus test app it reports, the oracle file name of a major (oracle/<major>/<file>),
the suite of oracle.toml (None for the main oracle, the version's own `junit`), and the suite table a bump adds to a
version that lacks it (None: the suite is already in oracle.toml, or it needs fields no bump can know).
"""
import sys
from collections import namedtuple

Role = namedtuple("Role", "xml app oracle suite add")

# A plain suite of the main environment: the bump writes its run and artifact; nothing else.
_PLAIN = '''[[version.suite]]
name = "{name}"
app = "corpus/{app}"
workflow_run = {run}
artifact_id = {artifact}
oracle = "{major}/{oracle}"
baseline = "metrics/{major}/not-passing-{name}.txt"
'''

ROLES = [
    Role("junit-al-language.xml", "tests/al-language", "junit.xml", None, None),
    Role("junit-al-language-onprem.xml", "tests/al-language-onprem", "junit-onprem.xml", "onprem", None),
    Role("junit-al-language-onprem-dotnet.xml", "tests/al-language-onprem-dotnet", "junit-dotnet.xml",
         "onprem-dotnet", None),
    # The TestLibraries job runs with Microsoft's Tests-TestLibraries and Data Archive installed (oracle.toml
    # `extra_apps`, `extra_dirs`): the suite is in oracle.toml already.
    Role("junit-al-language-testlibraries.xml", "tests/al-language-testlibraries", "junit-testlibraries.xml",
         "testlibraries", None),
    # The Isolation Disabled job (corpus tests/al-language-isolation-disabled, test runner 130451). It runs in the main
    # environment under its own runner, so it needs no pass of its own.
    Role("junit-al-language-isolation-disabled.xml", "tests/al-language-isolation-disabled",
         "junit-isolation-disabled.xml", "isolation-disabled", _PLAIN + "runner = 130451\n"),
    # The TryWrites job (corpus tests/al-language-trywrite-allowed) runs BC with the server setting
    # DisableWriteInsideTryFunctions=false: the suite runs in a pass of its own with that setting.
    Role("junit-al-language-trywrite-allowed.xml", "tests/al-language-trywrite-allowed", "junit-trywrite-allowed.xml",
         "trywrite-allowed", _PLAIN + '# The corpus job "BC TryWrites" (corpus .github/workflows/ci.yml, job '
         'test-trywrite-allowed, `server_settings`).\nserver_settings = ["DisableWriteInsideTryFunctions=false"]\n'),
    # The Install Session job (corpus ci.yml job test-install-session, "BC Install Session <ver>", corpus PR 1704): it
    # publishes the apps of the main job, then the test app tests/al-language-install-session (it depends on the main
    # app and XApp A). No runner, extra app or server setting: a plain suite of the main environment, like onprem.
    Role("junit-al-language-install-session.xml", "tests/al-language-install-session", "junit-install-session.xml",
         "install-session", _PLAIN),
]
BY_XML = {r.xml: r for r in ROLES}
BY_SUITE = {r.suite: r for r in ROLES if r.suite}


def suite_table(role, major, run, artifact):
    """The [[version.suite]] table a bump adds for `role` to the version of `major`."""
    return role.add.format(name=role.suite, app=role.app, run=run, artifact=artifact, major=major, oracle=role.oracle)


def label(role):
    """The role's name in the bump's output: its suite, `oracle` for the main oracle."""
    return role.suite or "oracle"


if __name__ == "__main__":
    if sys.argv[1:] != ["roles"]:
        sys.exit("usage: corpus_bump_suites.py roles")
    for r in ROLES:
        print(r.xml, r.oracle, label(r))
