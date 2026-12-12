# Oracle

`oracle.toml` lists one `[[version]]` table per BC major (ADR-015). Each table
points to the JUnit report the corpus CI produced against a real BC service
tier, and to the ratchet for that major. The JUnit is the ground truth the
pass rate is measured against: every `<testcase>` in it passed on real BC.

| Field | Value |
|---|---|
| Corpus repo | aldevtools/BusinessCentral.AL.Language.Tests (until 2026-10-21 StefanMaron/BusinessCentral.AL.Language.Tests), branch `master` (the default branch; until 2026-10-19 the side branch `al-runtime-rs`, whose commits are all on `master`) |
| Corpus pin | `600cb7324e0473968dfc2b2ebc419cfde9fd4bcf` (the `corpus` submodule; must equal `corpus_commit` in `oracle.toml`). It is not on `master`: it is the branch `pin-8fcde9a6-gzip-split`, the old pin `8fcde9a6` plus a cherry-pick of master commit `92aeb923` (corpus PR 1491, the split of codeunit 75290; see below) |

| Major | Oracle leg | Corpus commit of the run | Workflow run | Artifact | Artifact id | Cases |
|---|---|---|---|---|---|---|
| 27 | 27.5 | `600cb73` (the pin) | 48538196226 | `junit-test-results-27.5` | 16435858867 | 50035 |
| 28 | 28.5 | `600cb73` (the pin) | 48538196226 | `junit-test-results-28.5` | 16411623946 | 50314 (+26 `OnRun`) |
| 29 | 29.0 | `600cb73` (the pin) | 48538196226 | `junit-test-results-29.0` | 16412040981 | 50489 (+26 `OnRun`) |

The files come from the green full run of corpus PR 706 ("full run: the pull request has the label full-run"), whose head `f64dfd8` has the same tree
(`cff97a3c`) as the pin `2be1140`.
Every file has 0 failures. Each run published two artifacts with the same name; the
oracle is the large one (the main suite, `junit-al-language.xml`). The small one is
the OnPrem suite (`junit-al-language-onprem.xml`, 72 cases): it is the oracle of the
`onprem` test app below.

## Other test apps

`[[version.suite]]` tables in `oracle.toml` add a test app with its own oracle file, its own
not-passing list (`metrics/<major>/not-passing-<name>.txt`, ADR-065) and its own report line. They are not part of the
overall count.

| Name | App | Oracle file | From | Cases |
|---|---|---|---|---|
| `onprem` (27, 28, 29) | `tests/al-language-onprem` | `<major>/junit-onprem.xml` | the small artifact of the same CI run as the main oracle (ids 11957600568, 11957362118, 11956862735), copied unchanged | 72 |
| `isolation-function` (28 only) | `tests/al-language-isolation-probe` | `28/xunit-isolation-function.xml` | the Windows nightly of 2026-12-09, BC 28.4, run 48342560972, artifact 16320308151, corpus master 5701b067 | 64 |
| `isolation-codeunit` (28 only) | the same app | `28/xunit-isolation-codeunit.xml` | the same artifact | 64 (T5 fails on BC, on purpose) |
| `testlibraries` (27, 28, 29) | `tests/al-language-testlibraries` | `<major>/junit-testlibraries.xml` | the TestLibraries artifact (`junit-al-language-testlibraries.xml`) of the same CI run as the main oracle, job "BC TestLibraries <ver> / test", copied unchanged | 37 (BC 29: 40, one skipped on purpose) |

The `isolation-disabled` suite (`tests/al-language-isolation-disabled`, test runner 130451, `TestIsolation = Disabled`;
oracle `<major>/junit-isolation-disabled.xml`, artifact `junit-al-language-isolation-disabled.xml`) is not in the table
yet: `tools/corpus_bump.sh` adds it to `oracle.toml` with the first bump whose corpus pin holds the app (the app is not
there before, and the runner reads every suite's app). `metrics/<major>/not-passing-isolation-disabled.txt` exist and are
empty; the bump that adds the suite lists its cases that do not pass (`--list-new-cases`). It runs in the main environment under its own runner, so it adds no compile pass.

The `install-session` suite (`tests/al-language-install-session`, corpus PR 1704, job "BC Install Session <ver>";
oracle `<major>/junit-install-session.xml`, artifact `junit-al-language-install-session.xml`) is not in the table yet
either: the bump adds it the same way, with the first pin that holds the app (runner issue 9979). The job publishes the
main job's apps, then this test app, so it runs in the main environment like `onprem`.
`metrics/<major>/not-passing-install-session.txt` exist and are empty until then. Every JUnit file a corpus CI run
uploads has one row in `tools/corpus_bump_suites.py`; the bump refuses a file without a row.

The `testlibraries` suite names `extra_apps` in `oracle.toml`: Microsoft's Tests-TestLibraries and Data
Archive, which the corpus job installs although no test app declares them (corpus `.github/workflows/ci.yml`,
job `test-testlibraries`). They change what AL code sees (the test runner runs codeunits 130301 and 130302 of
Tests-TestLibraries around every test, and Backup Management sets the database trigger flags), so a suite with
`extra_apps` runs in an environment of its own: a second compile and run of that version, with those apps loaded
from the artifact (compiled from their source, ADR-013) and without the main app's tests. The main app and the other
suites keep the main job's environment. Its list is `metrics/<major>/not-passing-testlibraries.txt`.

The isolation probe never runs in the Linux CI legs: it needs two custom test runners
(`-testRunnerCodeunitId`), which only the Windows nightly provides. Its files are BcContainerHelper
XUnit, not JUnit, and come from the nightly on corpus master at `5701b067`, whose
`tests/al-language-isolation-probe` is identical to the pin's (the CLI checks the corpus diff of the app, ADR-007). There is no isolation oracle for
BC 27 and 29. The control suite fails `T5` on real BC; the report
shows that the runtime fails it too.

All three legs come from one corpus commit. The corpus workflow now defines `BC29PLUS` on
dispatch, so the 29.0 run on the pin is usable. The CLI still accepts a `corpus_commit` inside a
`[[version]]` table for an older commit, when the corpus diff since then adds files under
`tests/` and changes none (ADR-007). No table uses it today.

Layout:

```text
oracle/oracle.toml        the pin and the [[version]] tables
oracle/<major>/junit.xml  JUnit of the newest minor of that major (the oracle leg)
metrics/<major>/not-passing.txt  the cases of that major the runtime does not pass yet (ADR-065)
```

The oracle leg of a major is its newest minor: 27.5, 28.5, 29.0. Every JUnit
file must come from the CI run of the pinned corpus commit, or of the older commit its
`[[version]]` table names (ADR-007). The runner of the
28.x and 29.0 legs adds an `OnRun` pseudo-case per test codeunit; the reader
skips them (ADR-015 1.6).

To bump: move the submodule, download the matching run's
`junit-test-results-<version>` artifact **by artifact id** (two artifacts share
each name), copy it unchanged to `oracle/<major>/junit.xml` (the large one) and
`oracle/<major>/junit-onprem.xml` (the small one), and update `oracle.toml`. Never edit a
JUnit or XUnit file.

The OnPrem DotNet app (`corpus/tests/al-language-onprem-dotnet`) is the suite `onprem-dotnet`. Its oracle is
`oracle/<major>/junit-dotnet.xml` (the smallest of the three `junit-test-results-<leg>` artifacts of a run) and its
not-passing list is `metrics/<major>/not-passing-dotnet.txt`.

## The GZip Trailer split on top of 8fcde9a6

Corpus PR 1491 split codeunit 75290 "GZZ GZip Trailer" into 75290, 75294 and 75295 with the same tests and expected
values (`tests/rename-map.tsv`). The pin `90e21a84` is `8fcde9a6` plus that one commit (draft corpus PR 1510, not for
merge). In the three JUnit files above, the suites of codeunits 75290, 75294 and 75295 come from that PR's green CI run
44996706204 (artifacts 14745765768, 14744569609, 14745218680 for BC 27.5, 28.5 and 29.0), put in with
`tools/corpus_bump_pr.py merge`. That run tested the PR merged into master; the three test files are the same there. Every
other suite is still from run 44570648530. The next bump to `master` replaces this section.
