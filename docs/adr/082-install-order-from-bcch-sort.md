# ADR-082: Install order of partner apps from the pipeline's publish list, sorted as BcContainerHelper sorts it

- Status: Proposed
- Date: 2026-12-01
- Amends: ADR-079 (decisions 1 to 6 and its amendments stay, but only for a run that gives no install order; option 4
  "let the user state the install order" is reopened), ADR-046 amendment 7 (the owner decision of 2026-11-02 "there is
  no flag to state an order").
- Source: al-runner issue 6924 (11,695 of 12,219 tests not run for "install order", 20 main apps tied); owner direction
  2026-11-30: "If we end up with the exact order bcch uses we need no proofs."
- Number: 081 is taken by the open pull request "daily corpus bumps" (PR 9778).

## Context

BC keeps no install order for two apps with no dependency path between them (ADR-079, Context). So today the runner
proves that every order gives the same database (ADR-079), and refuses what it cannot prove. The proof is bounded by
`MAX_INTERACTING` (3 apps per tangle), `MAX_INPUTS` (3 inputs per unit) and `MAX_UNIT_RUNS` (48 runs per unit)
in `al-testrun/src/install_orders.rs:30-47`, checked in `install_subsets.rs:222`, `:251-262`, `:414` and `:568`.
Waldo's suite (issue 6924) stops there: the install of his Base app reads from five apps.

But a real pipeline does not pick an order at random. It calls `Install-NAVApp` once per app, one after the other,
in an order the pipeline decides. When the runner knows that order, it can install each app once in that order, as
the corpus run already does for its own apps (`host::publish_order_known`, `install.rs:1077-1135`). Then no proof and
no limit is needed.

### BcContainerHelper's sort (read from 6.1.20-preview3028768, `AppHandling/`)

`Sort-AppFilesByDependencies.ps1`:

1. Reads the app.json of every file in the list, in list order (`:46-78`). A file with the same id and version as an
   earlier one is dropped (`:72-76`).
2. First adds every app named `Application` (`:156`), then every app of the list in list order (`:157`).
3. Adding an app (`AddAnApp`, `:84-90`): skip it when an app with the same id and version is already added (`:85`).
   Else add its dependencies first (`:87`), then the app itself (`:88`).
4. Adding the dependencies (`AddDependencies`, `:113-139`): each `dependencies` entry in app.json order (`:115-118`),
   depth-first. A dependency in the list is added (`AddDependency`, `:92-101`); with several versions of it in the list,
   the highest (`:94-99`). A dependency not in the list is skipped and reported as unresolved (`:102-110`).
   `application` and `platform` count only with `-includeSystemDependencies` (`:120-137`), which the publish path does
   not pass.
5. Apps already installed in the container with the same or a newer version are dropped (`-excludeInstalledApps`,
   `:159-177`); the publish path passes the installed apps (`Publish-NavContainerApp.ps1:131-153`).

`Sort-AppFoldersByDependencies.ps1` (used for an AL-Go/Run-AlPipeline project's own folders) is the same walk
(`:102-159`), with two differences: an app counts as added by id alone (`:104`), and an app with `application` gets
Base Application, System Application and Business Foundation appended to its dependencies (`:80-88`). Those three are
not in a list of partner folders, so they are skipped as unresolved and the order is the same.

`Publish-NavContainerApp.ps1` sorts the files of one call (`:153`), then per file publishes (`:338`), syncs (`:364`)
and installs (`:385`) before it goes to the next file (`:154`). So one call installs its apps one at a time in the
sorted order.

### How Run-AlPipeline calls it

`Run-AlPipeline.ps1` installs in three calls, one after the other:

1. The dependency apps (`installApps`): one publish call with the whole list (`:1657-1688`), sorted as above.
2. The project's own apps: `Sort-AppFoldersByDependencies` of `appFolders` (`:1526`), compiled in that order
   (`:1928`, `:2536-2544`), then published one app per call in that order (`:2702-2736`).
3. The test apps: `Sort-AppFoldersByDependencies` of `appFolders + testFolders + bcptTestFolders` without the
   `appFolders` (`:1527`), then one publish call with `appsBeforeTestApps + testApps + bcptTestApps` (`:2760-2777`),
   sorted again at `Publish-NavContainerApp.ps1:153`.

### How AL-Go fills that list (AL-Go 935c7265, local clone)

- `appFolders` and `testFolders` come from the project settings, in settings order (`AL-Go-Helper.ps1:592-594`). When
  the settings list none, AL-Go finds every folder with an app.json under the project with `Get-ChildItem -Recurse`
  (`:597-633`); that order is the file system's listing order (not checked further). Folders are only filtered, never
  reordered (`:637-661`). `RunPipeline.ps1:239-240` and `:618-619` pass them to Run-AlPipeline.
- The order of `installApps` (dependency apps from other projects or from `appDependencyProbingPaths`) was not traced.

### Two properties that make the sort usable

- **The sort keeps an order that already puts every app after its dependencies.** Each app's dependencies are then
  added before it is reached (step 3), so each app is appended at its own place. So a user who gives the order the
  pipeline logged gets that order back.
- **Several publish calls in a row give the sort of their lists one after the other.** An app of a later call never is
  a dependency of an app of an earlier call (else the earlier install fails). So sorting the lists of the calls joined
  together gives the sort of each call's list, one after the other. The runner needs no notion of calls.

### What the runner receives today

- `al-runner test APP... [--dep PATH] [--package-cache DIR]`: the APPs are the apps under test, in command-line order
  (`alrunner-cli/src/run.rs:1086`, `:1501`); Waldo passes `tests/*.app`, a shell glob in file-name order.
  The dependency apps are not listed by the user: the resolver walks the APPs' dependencies
  (`al-deps/src/select.rs:219-283`): the `System` and `Application` floors first, then each dependency of the combined
  project (`alrunner-cli/src/apps.rs:182-222`: every APP's app.json dependencies, in APP order, first one kept),
  depth-first, dependencies before dependents. That walk has the shape of BcContainerHelper's, but its start list is
  the test apps' dependencies, not the list the pipeline publishes. A `--package-cache` folder is searched, not
  listed: its file order plays no part.
- `Program::apps` holds the APPs, then the dependency apps in that walk's order (`run.rs:1501-1517`). The install plan
  goes by that index (`install.rs:198-200`). Two partner apps with no dependency path have no known order
  (`InstallView::of_ordered`, `install.rs:1100-1135`), except for the apps under test of the corpus run, where
  `listed_order` takes the index order.

So the runner cannot rebuild the pipeline's order from what it receives today. It needs the list.

### Waldo's pipeline is not known to be BcContainerHelper's

Issue 6924's first report names the reference: "a BC 29.0 BE sandbox container (Windows, ALOps)", and a later answer
says the pipeline "publishes and installs all test apps into one container at the same time (a batch publish of
everything in the app list)". ALOps' publish task has its own code; its sort is not available locally. Whether it
gives BcContainerHelper's order is unknown. We ask Waldo (draft comment in the orchestration handoffs).

## Decision

### 1. The install order comes from the run, not from a proof

A run may name the apps in the order its pipeline hands them to the publish step: `--install-order FILE` (and the
same list as a `serve` request field, ADR-028). The runner sorts that list with BcContainerHelper's rule (Context,
steps 1 to 4) and installs the partner apps in the result, each once. Two partner apps with no dependency path between
them then have a known order: the earlier one is installed while the later one installs, the later one is not
(as `listed_order` does today, generalized from the index to the sorted list). The footprint recorder, the influence
graph, the subset runs and their limits do not run.

This rests on ADR-079 facts 1 to 3 (pinned): each app installs in its own session, one app's install ends before the
next one begins, and a subscriber or table extension of an app runs during another app's install exactly when its
app installed first. The order itself is a fact of the user's pipeline, which the user gives. No BC behavior is
guessed, so no probe is needed. The sort is cited by BcContainerHelper version and `file:line` in the code, as
`TEST_TOOLKIT_APP_IDS` cites `HelperFunctions.ps1` today.

### 2. What the list names, and what each entry may be

One app per line: a file path, a file name, or an app id. The runner matches each entry to an app of the run by id
(the file's manifest for a path or name). Because the sort keeps an order that already puts every app after its
dependencies, the list may be either the pipeline's input list or the install order the pipeline logged. Each
publish call's list may follow the previous one in one file.

### 3. What the order covers

- Microsoft's apps keep ADR-046 amendment 6: they are in the container before the pipeline publishes anything, so
  BcContainerHelper drops them (`-excludeInstalledApps`). A Microsoft app in the list is skipped for the order.
- The test-toolkit apps keep their place (installed with the container, `TEST_TOOLKIT_APP_IDS`).
- The partner apps, dependency apps and apps under test alike, follow the sorted list.

### 4. Open questions for the owner

Each has options; the recommended one is marked.

**Q1. Default when no order is given.**
- (a, recommended) Keep ADR-079 as it is today: the proof with its limits. Nothing changes for a run without the
  flag, so no pass is lost and no wrong order is used silently.
- (b) Default to BcContainerHelper's sort of what the runner receives (APPs in command-line order, then the
  dependency apps in the resolver's order). Every suite runs, but the result is right only when the pipeline really
  publishes that list. Waldo's ALOps pipeline may not, and a wrong order is a silent wrong result, against hard rule 4.
- (c) Refuse every unordered pair without the flag. Stricter than today: loses the passes the proof gives now.

**Q2. The proof code (`install_proof.rs`, `install_subsets.rs`, the footprint recorder) once the flag exists.**
- (a, recommended) Keep it as the path for runs without the flag (Q1 a). Close the limit raise in PR 9832
  ("waldo-install-unit-limit", ADR-079 amendment 3) without merging: the flag replaces it for Waldo.
- (b) Delete it and refuse unordered pairs without the flag (Q1 c). Less code, but lost passes for every user who
  does not give the order.

**Q3. A partner app of the run that the list does not name.**
- (a, recommended) Stop the run before compile with an error that names the apps. The user's list is wrong or
  incomplete, and guessing a place would be a wrong result.
- (b) Give only the named apps a known order; an unnamed app keeps the ADR-079 proof against the others. Runs more
  suites, but mixes both paths in one group, which the proof was not built for.

**Q4. A sorted list that puts an app under test before a partner dependency app.**
The runner installs every dependency app before the company is built and before the apps under test
(`baseline.rs:390-410`, ADR-046). Run-AlPipeline gives that shape (test apps in the last call), but a single batch
publish of all apps (as Waldo describes ALOps) can interleave a test app between two main apps.
- (a, recommended for step 1) Stop the run with an error that names the two apps and says the runner installs
  dependency apps first. Then build interleaving in a later step if a real pipeline needs it.
- (b) Install the apps under test at their sorted place among the dependency apps. Matches the pipeline exactly, but
  changes the baseline flow (company build, held apps, `run_apps_under_test`) in the same pull request.
- (c) Ignore the list for the apps under test and keep today's model (dependency apps first). Wrong for a pipeline
  that interleaves, without a signal.

**Q5. The flag's shape.**
- (a, recommended) `--install-order FILE` with the list, sorted by the runner.
- (b) `--install-order bcch`, a switch: the runner sorts its own input (APPs, then the resolver's dependency order).
  Simpler to type, but the runner's input is not the pipeline's list (Context), so it fits only a user who passes the
  apps the same way.
- (c) Both: (a) as the authoritative list, (b) as a shortcut documented with that limit.

### 5. Reuse keys

The sorted order decides the install baseline. It joins the baseline key (`runtime/baseline_key.rs`) and the login
key (`login_replay.rs` `RunSettings`, which holds `publish_order_known` today), so two runs with different orders
never share a baseline or a login start.

## Consequences

- Waldo's suite (issue 6924), once he gives the list, installs each of its 73 apps once. The "reads from 5 apps" stop
  and the 48-run bound no longer apply to it. Whether its tests then run also depends on the other open install
  reasons (the CHF test app install, issue 9476).
- Runs without the flag do not change (Q1 a). The corpus run keeps `publish_order_known` and its listed order
  (corpus `.github/workflows/ci.yml` `app_dirs`): its list is already in dependency order, so the sort would give the
  same order, and step 3 may express it through the same code.
- The existing neighbor apps under `tests/neighbors/install-order-footprint/` and `waldo-install-6924/` run without the
  flag and keep their outcomes. New neighbor apps cover the flag (Migration).
- **Risk: a pipeline that publishes in another order.** ALOps, a custom script, a manual install or an AppSource
  install may not follow BcContainerHelper's sort. With the flag, the user states the list; when they give the
  order the pipeline logged, the sort keeps it, whatever the tool. The risk is a list that does not match what the
  pipeline did. The runner cannot check that; the help text and the JUnit properties name the order used.
- **Risk: BcContainerHelper changes its sort.** The code cites the version it was read from. A change shows as a
  different order in the pipeline log; the cited version tells the reader what the runner models.
- **Risk: apps the pipeline installs that the runner does not load.** An app in the list outside the closure of the
  APPs is skipped, as today (ADR-076 `--installed-app` loads such apps). Its install code does not run in the runner.
  That gap exists today and does not change.
- Easier to change: a run with the flag never enters the proof (716 + 186 lines of `install_subsets.rs` and
  `install_proof.rs`) or the footprint recorder.

## Conformance

- Rust tests of the sort in `al-testrun`, one per Context step: list order, dependencies first in app.json order,
  already-added apps skipped, a dependency outside the list skipped, the highest of two versions, an `Application` app
  first, a list already in dependency order kept, two publish calls joined.
- Neighbor apps `tests/neighbors/install-order-bcch/`: Waldo's shape (one app reading from five unordered apps; main
  refuses, head with the flag runs), the same apps with the reversed list (the other result), an app the list does not
  name (Q3), an app under test sorted before a dependency app (Q4), and the same apps without the flag (main's result).
- `--baseline-diff` on BC 27, 28 and 29: no change (the corpus run does not use the flag).

## Migration

1. Owner decides Q1 to Q5 and accepts this ADR.
2. The sort and the flag: `--install-order FILE`, the sort as one function next to `InstallView`, `listed_order`
   generalized to a rank per app, the reuse keys. Red first: the Rust sort tests and the neighbor app of Waldo's shape.
3. The corpus run passes its `app_dirs` through the same rank instead of the index (no outcome change).
4. Close PR 9832 ("waldo-install-unit-limit") once Waldo's run with the flag is measured.
