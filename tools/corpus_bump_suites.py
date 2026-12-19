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


def _with_fixtures(job, why, fixture, names):
    """A plain suite whose corpus CI job alone publishes the fixture apps tests/al-language-<fixture>-<name>, in the
    job's `app_dirs` order: the suite names them in `extra_dirs`, so no other pass publishes them."""
    dirs = "".join(f'  "corpus/tests/al-language-{fixture}-{n}",\n' for n in names.split())
    return (_PLAIN + f'# The corpus job "{job}" (corpus .github/workflows/ci.yml, `app_dirs`): {why}\n'
            + "extra_dirs = [\n" + dirs + "]\n")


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
    # app and XApp A). Its company-open subscribers reach every session of the environment it is installed in, so the suite
    # runs in a pass of its own (oracle.toml `own_environment`).
    Role("junit-al-language-install-session.xml", "tests/al-language-install-session", "junit-install-session.xml",
         "install-session", _PLAIN + "# The corpus job \"BC Install Session\" (corpus .github/workflows/ci.yml, job test-install-session) alone installs "
         "this app; its subscribers reach every session.\nown_environment = true\n"),
    # The Login Session job (corpus ci.yml job test-login-session, "BC Login Session <ver>", corpus PR 1869). Its
    # fixture apps hold global OnAfterLogin and GetDatabaseTableTriggerSetup subscribers that change every session of
    # the job, so the suite runs in a pass of its own with them.
    Role("junit-al-language-login-session.xml", "tests/al-language-login-session", "junit-login-session.xml",
         "login-session", _with_fixtures("BC Login Session", "it alone publishes the login-matrix fixture apps.",
                                         "login", "a b c d e f")),
    # The Implied App job (corpus ci.yml job test-implied-app, "BC Implied App <ver>", corpus PR 1947). Its fixture
    # apps set `platform` and `application` in shapes no other app has.
    Role("junit-al-language-implied-app.xml", "tests/al-language-implied-app", "junit-implied-app.xml",
         "implied-app", _with_fixtures("BC Implied App", "it alone publishes the implied-dependency fixture apps.",
                                       "implied", "a b d e e4 c e5 p e5p h e6 e8 e2a e2b h4 p4")),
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
