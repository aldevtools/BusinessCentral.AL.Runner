# ADR-082: Install order: dependency order, one fixed order for independent apps, checked by stability mode

- Status: Accepted (owner, 2026-12-01)
- Date: 2026-12-01
- Supersedes: ADR-079 (decisions 1 to 6, its clarifications and amendments: footprints, units, subset runs, the limits
  `MAX_INTERACTING`, `MAX_INPUTS` and `MAX_UNIT_RUNS`). ADR-046 amendment 7 decision 3 (every order of up to three
  interacting partner apps tried and compared) and amendment 8 item 1 (the watched subscriber run). The refusal of
  ADR-046 amendment 6 item 2 for code of an app "whose install order is not known".
- Keeps: ADR-046 amendments 6 and 7 decisions 1, 2 and 4 (Microsoft's application apps, then the test-toolkit apps,
  then the partner apps, then the apps under test; one app's install ends before the next begins).
- Source: al-runner issue 6924 (11,695 of 12,219 tests not run for "install order", 20 apps tied in one unit).
- Number: 081 is taken by the open pull request "daily corpus bumps" (PR 9778).

## Owner decision (2026-12-01)

> "Dependency order is important. Let's go with that how it's stated. And for anything that is independent of each
> other, we install by whatever we find easiest. And we add this as a stability mode feature to test if the
> installation order matters. And that way we package this problem into a feature and we're good."

## Context

BC keeps no install order for two apps with no dependency path between them (measured on 27.5, 28.5 and 29.0; owner,
2026-10-30). ADR-079 therefore proved, for each run, that every order leaves the same database, and refused what it
could not prove. The proof has limits (three apps per tangle, three inputs per unit, 48 runs per unit). Issue 6924's
suite of 23 partner apps stops there: one telemetry subscriber ties every install to every other, and most tests do
not run, although they pass on BC.

A real pipeline does not install at random. It installs one app at a time in an order the pipeline decides.
BcContainerHelper sorts each publish list so that every app comes after its dependencies:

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


## Decision

### 1. Dependency order

Each app installs after the apps it depends on. The runner sorts the apps of a run as `Sort-AppFilesByDependencies`
does (steps 2 and 3 above): the apps in list order, each app's dependencies first, in app.json order, depth-first, an
app already added skipped. The list is `Program::apps` in its order, which is the runner's own, not a pipeline's (a pass
that keeps or grows the compile of another pass has the kept apps first in `Program::apps` and sorts by `AppInfo::list_position`,
the place the same pass has when compiled from source, ADR-063 as built point 1, al-runner issue 11002): the
dependency apps in their compile order (`al-testrun/src/compile_cache.rs`, `dependency_order`: every app after the
apps it depends on; Microsoft's base apps first, then Microsoft's other apps, then the rest, each group by app name and
then app id), then the apps given on the command line in the order given. So two independent dependency apps install
in app-name order; their folder, package file name and app id do not change it. The group order of ADR-046 amendments 6 and 7
stays (application apps, test-toolkit apps, partner apps, apps under test); within a group, the sort decides.

Owner: `al-testrun/src/install.rs`, `InstallView` (the sort and what each install sees) and `plan` (the routines in
that order).

Corpus passes (December 27, 2026): the corpus apps are workspace apps, so they install in the order `al-test-cli` lists
them, with and without the compile cache. The expected values were recorded in the order the corpus CI job publishes
the apps, so `al-test-cli` reads that order from the job's `app_dirs` in the corpus `.github/workflows/ci.yml`: the job
that tests the main app, or the pass's first suite app. Apps the job does not list go last. Without such a job the shared
apps stand in the runner's own rule order (`deps::corpus_publish_dirs`), the suite's extra apps last, and one line on
stderr says so.

### 2. Independent apps: one fixed order, each install once

Two apps with no dependency path between them install in the order the sort gives (list order). Each app's install
runs once. While an app installs, the apps before it are installed (their subscribers and table extensions run, and
`NavApp.GetModuleInfo` finds them); the apps after it are not.

There is no order proof, no limit on the number of apps, and no refusal or flag because the installs of two
unrelated apps meet. Such a run reports its results as ordinary, clean passes (not flagged; owner confirmation,
2026-12-01). The reason: there is no one true order. Pipelines order independent apps differently (by sort order, by
app id, and Linux and Windows hosts differ). And the order should not matter: when installing independent apps in
another order gives another result, that is a bug in the apps. It makes pipelines flaky and can break customer
environments, where any order must work. A pass that a different order of independent
apps would turn into a failure is what decision 3 finds.

### 3. Stability mode: `order.installs`

ADR-058 gets the dimension `order.installs` with the values `declared` (a normal run) and `reverse`, and `shuffle` /
`shuffle:SEED` as `order.methods` has them. Both reorder only the partner's apps. Microsoft's apps, the apps they
depend on and the test-toolkit apps keep their place in the declared order, also against the partner apps: a partner
pipeline never installs them (they come installed in the artifact database), so a result that changes when two of them
change places would not be a bug in the partner's apps. The order is built with Kahn's algorithm over the declared
order (`al-testrun/src/install_ranks.rs`, `arranged_ranks`): of the partner apps whose dependencies are placed, it
always takes next the one with the highest declared rank (`reverse`) or a seeded draw (`shuffle`). `reverse` flips each
pair of independent partner apps that dependency order allows; it cannot flip every pair. Example: B depends on A, C
depends on neither, declared A, C, B. Reverse gives C, A, B: the pair A/C flips, the pair C/B keeps its order, because
flipping both would need B before A. When the order of a variant is the declared order (no two independent partner
apps), the variant is not run again: it reuses the results of the variant with the declared order, and the run says so
on stderr (`variant N: order.installs cannot change an outcome in this run`). The variant keys its own install baseline (`Perturb::host_key`) and reports the tests whose result changes, as the other
variants do. This is how a developer finds many such bugs in the apps and fixes them; a pair that keeps its order in `reverse` can
still hide one (`shuffle` with several seeds tries other orders). Its class is safe: BC can install independent apps in either order. It is part of the preset `all`, not
of `microsoft`.

### 4. Deleted

The order-proof code that decisions 1 and 2 make dead: `install_proof.rs`, `install_subsets.rs`, the orders and
proof parts of `install_orders.rs`, and the "order not known" view of `InstallView`. Draft PR 9832 (a higher
`MAX_INPUTS`) is closed once this lands.

## Open questions

- A dependency cycle among the apps given on the command line (A depends on B, B on A) is not refused. The resolver
  refuses cycles among dependency packages only; the declared sort breaks a cycle at the app it meets again, and runs
  (main ran it too, in another order). BC's publish most likely refuses such a pair; no probe measures it yet. No
  refusal is added for a shape main runs (owner rule, 2026-11-30). Follow-up: al-runner issue 9862.

## Consequences

- Issue 6924's suite installs each app once and runs its tests. Tests that depend on the order of two independent
  apps' installs pass or fail as they do in that one order; `--stability` with `order.installs` names them.
- A run's result can depend on the order of the APPs on the command line, where two of them are independent, and on
  the names of two independent dependency apps (decision 1). The same command line and apps give the same result.
- Install runs get cheaper: no captures, rewinds or repeated installs.
- A partner login that changes isolated storage is judged on a replay of the install run, which logs in after each
  partner app and company step (`al-testrun` `runtime/login_points.rs`). A codeunit served beside two independent partner
  apps is a flagged pass (`partner-login-isolated-storage`). Of two independent apps the replay knows the run's order only:
  an install write of an app that the publishing tool could put first is not seen before that app's place.

## Conformance

- Corpus cases that pin install order (`LT Install Order Subscribers`, `LT Y79 Install Unrelated`) keep their
  results: they pin dependency-ordered apps, which decision 1 keeps.
- Rust tests in `al-testrun/tests/install_order*.rs` and `alrunner-cli` stability tests cover decisions 1 to 3.
