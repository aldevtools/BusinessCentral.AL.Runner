#!/usr/bin/env python3
"""The JUnit files of a corpus CI run: one row per file, the one table of the bump tools (issue 9979).

Each artifact junit-test-results-<leg> of a corpus CI run holds one JUnit file; its name says which corpus CI job wrote
it. tools/corpus_bump.sh reads the roles from here (`corpus_bump_suites.py roles`), and corpus_bump_edit.py and
corpus_bump_pr.py import ROLES. A new corpus CI job is one new row; a file no row names is refused.

    corpus_bump_suites.py roles   prints per row: the JUnit file name, the oracle file name, the label

Per row: the JUnit file name, the corpus test app it reports, the oracle file name of a major (oracle/<major>/<file>),
the suite of oracle.toml (None for the main oracle, the version's own `junit`), and the suite table a bump adds to a
version that lacks it (None: the suite is already in oracle.toml, or it needs fields no bump can know; a function of the
major where the corpus job differs by BC version).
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


def _own_environment(job, why):
    """A plain suite that runs in a pass of its own (oracle.toml `own_environment`): what its app does reaches every
    session of the environment of the corpus job `job`."""
    return _PLAIN + f'# The corpus job "{job}" (corpus .github/workflows/ci.yml): {why}\nown_environment = true\n'


def _with_settings(job, settings, on_27=None):
    """A plain suite whose corpus CI job runs BC with the service-tier settings `settings` (`server_settings`, the
    job's text). `on_27`: BC 27's OData address, where the job gives that version another one."""
    def table(major):
        text = settings
        if on_27 and major == "27":
            text = text[:text.index("PublicODataBaseUrl=")] + "PublicODataBaseUrl=" + on_27
        entries = "".join(f'  "{s}",\n' for s in text.split(";"))
        return (_PLAIN + f'# The corpus job "{job}" (corpus .github/workflows/ci.yml, `server_settings`).\n'
                + "server_settings = [\n" + entries + "]\n")
    return table


def _geturl(name, add):
    """The row of a GetUrl job: its test app, suite and files are named after it."""
    return Role(f"junit-al-language-{name}.xml", f"tests/al-language-{name}", f"junit-{name}.xml", name, add)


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
    # The GetUrl jobs (corpus ci.yml jobs test-https-geturl, test-geturl-shapes-a, -b, -c, test-geturl-bounds and
    # test-geturl-service-objects): what GetUrl builds depends on the service tier's public base addresses.
    _geturl("https-geturl", _with_settings(
        "BC HttpsUrls",
        "PublicWebBaseUrl=https://web.example.com/BC/;PublicWinBaseUrl=https://win.example.com:8443/BC/;"
        "PublicSOAPBaseUrl=https://soap.example.com:7047/BC/WS/;"
        "PublicODataBaseUrl=https://odata.example.com:7048/BC/OData/")),
    _geturl("https-geturl-shapes-a", _with_settings(
        "BC GetUrl Shapes A",
        "PublicWebBaseUrl=https://s-web.test:1/;PublicWinBaseUrl=https://s-win.test:79/BC/;"
        "PublicSOAPBaseUrl=https://s-soap.test:9/BC;PublicODataBaseUrl=https://s-odata.test:43/BC")),
    _geturl("https-geturl-shapes-b", _with_settings(
        "BC GetUrl Shapes B",
        "PublicWebBaseUrl=https://b..web.test/;PublicWinBaseUrl=https://win./BC/;"
        "PublicSOAPBaseUrl=https://.soap.test/BC;PublicODataBaseUrl=https://odata.test../BC",
        on_27="https://odata.test/BC")),
    _geturl("https-geturl-shapes-c", _with_settings(
        "BC GetUrl Shapes C",
        "PublicWebBaseUrl=https://c-web.test./;PublicWinBaseUrl=https://c..win.test/BC/;"
        "PublicSOAPBaseUrl=https://soap.test../BC;PublicODataBaseUrl=https://.odata.test/BC",
        on_27="https://c-odata.test/BC")),
    # A first label of 256 and 257 characters.
    _geturl("https-geturl-bounds", _with_settings(
        "BC GetUrl Bounds",
        f"PublicWebBaseUrl=https://{'a' * 256}/;PublicWinBaseUrl=https://{'a' * 257}/;"
        "PublicSOAPBaseUrl=https://1.2.3.256/;PublicODataBaseUrl=https://127.1/")),
    _geturl("geturl-service-objects", _PLAIN),
    _geturl("https-geturl-bounds-b", _with_settings(
        "BC GetUrl Bounds B",
        f"PublicWebBaseUrl=https://{'a' * 64}.{'a' * 192}/;PublicWinBaseUrl=https://loopback/;"
        "PublicSOAPBaseUrl=https://0377.1/;PublicODataBaseUrl=https://1.2.65535/")),
    # The Login Narrowed job (corpus ci.yml job test-login-narrowed, "BC Login Narrowed <ver>"): it publishes the apps
    # of the main job, then tests/al-language-login-narrowed, whose OnAfterLogin and Global Triggers subscribers are
    # global (its app.json).
    Role("junit-al-language-login-narrowed.xml", "tests/al-language-login-narrowed", "junit-login-narrowed.xml",
         "login-narrowed", _own_environment("BC Login Narrowed", "it alone installs this app, whose login "
                                            "subscribers are global.")),
    # The Subscriber Order and Subscriber Cells jobs (corpus ci.yml jobs test-subscriber-order and
    # test-subscriber-cells): their fixture apps hold global subscribers.
    Role("junit-al-language-subord-app.xml", "tests/al-language-subord-app", "junit-subord-app.xml",
         "subord-app", _with_fixtures("BC Subscriber Order", "it alone publishes the subscriber-order fixture apps.",
                                      "subord", "lg e0 f0 h0 s0 b0 e1 nz na e2 e3 e4 e5 f5 h5 s5 b5")),
    Role("junit-al-language-subcell-test.xml", "tests/al-language-subcell-test", "junit-subcell-test.xml",
         "subcell-test", _with_fixtures("BC Subscriber Cells", "it alone publishes the subscriber-cells fixture apps.",
                                        "subcell", "anchor z1 p1 ma z2 e1 mb z3 mc p2 z4 md")),
    # The de-DE job (corpus ci.yml job test-de-de, "BC de-DE <ver>"): input `session_locale: de-DE`, and the app's install
    # code sets language and locale 1031 on "User Personalization" (corpus tests/al-language-de-de/DeDeInstall.al).
    Role("junit-al-language-de-de.xml", "tests/al-language-de-de", "junit-de-de.xml",
         "de-de", _own_environment("BC de-DE", "it alone installs this app, with a de-DE session (input "
                                   "session_locale), which oracle.toml cannot express.")),
]
BY_XML = {r.xml: r for r in ROLES}
BY_SUITE = {r.suite: r for r in ROLES if r.suite}


def suite_table(role, major, run, artifact):
    """The [[version.suite]] table a bump adds for `role` to the version of `major`."""
    add = role.add(major) if callable(role.add) else role.add
    return add.format(name=role.suite, app=role.app, run=run, artifact=artifact, major=major, oracle=role.oracle)


def label(role):
    """The role's name in the bump's output: its suite, `oracle` for the main oracle."""
    return role.suite or "oracle"


if __name__ == "__main__":
    if sys.argv[1:] != ["roles"]:
        sys.exit("usage: corpus_bump_suites.py roles")
    for r in ROLES:
        print(r.xml, r.oracle, label(r))
