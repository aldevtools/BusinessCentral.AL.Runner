# ADR-084: The platform layer is always present

- Status: Accepted (owner, 2026-12-01)
- Date: 2026-12-01

Owner answers on acceptance (2026-12-01):

1. Accepted as written.
2. Under `--no-deps`, a `System.app` missing from the cache is fetched from the feed, by the same code path as a full
   run. `--no-download` means cache only.
3. A run that finds no `System.app`, in any mode, stops with an error that names the missing file. No run without the
   platform layer.
4. The corpus bump of PR 9764 follows this ADR without waiting for ADR-083.

## Context

Owner, 2026-12-01: "We have to distinguish between objects and tables that are served by the platform, then what is
served by the system app, and so on. So each layer adds stuff, and we basically just have to mimic exactly that."

Real BC always has the platform layer, even with no app installed: the system tables (Integer, Field, AllObj, Windows
Language, Company, ...), the platform enums and interfaces, and the platform codeunits with no AL body. The runner
reads the declaration of every one of them from one file only: `System.app`, Microsoft's platform symbol package
(ADR-013 decision 4). `--no-deps` loads no package at all (`crates/al-test-cli/src/main.rs:1596`), so `System.app` is
missing too. A `--no-deps` run models a BC that cannot exist.

Measured on the corpus bump of PR 9764 (BC 29, `--no-deps`, head binary, log `~/.cache/al-runtime/bump-r6/`):

- Run as-is: 0 of 36 472 tests pass. A corpus subscriber reads `Windows Language` (2000000045) in `CompanyOpen`,
  and the table is "outside the workspace", so the whole run is refused.
- With only that subscriber removed: 27 738 pass. 2 893 tests are refused as "outside the workspace". For 947 of them
  the object named is declared in BC 29's `System.app` (Integer 217, Field 97, AllObj 83, Tenant Media 49, Feature Key
  34, Page Metadata 33, Windows Language 32, ITestContext 32, ...; 58 names). 906 of the 947 are tables with a native
  provider in `al-builtins/src/platform.rs:91`.
- The other 1 946 name objects of higher layers (Temp Blob 1 368, Permissions Mock 201, Table Filter 53, ...). They are
  correctly refused under `--no-deps`.

`al-runner` asks for `System` as a required dependency only when a project's `app.json` has a `platform` floor
(`crates/alrunner-cli/src/apps.rs:201-212`); a project without one runs without `System.app` (follow-up issue 9930).
`al-test-cli --no-deps` drops it. One more gap: the implicit `System` root is optional, and only added when
`app.json` has a `platform` floor; a missing `System.app` is "a note, not an error" (`crates/al-deps/src/select.rs:255-276`).

## Decision

### 1. The layers, in BC's order

Each layer adds only what BC's layer adds. A run has a prefix of this list plus the apps under test. No object of a
higher layer leaks down, and no object of a loaded layer is missing.

| # | Layer | What it adds | Runner owner today |
|---|---|---|---|
| 1 | Platform | `System.app`: system tables (schema as AL), platform enums, interfaces, event publishers (Global Triggers). Native: table rows, codeunits with no body, builtins. Seeded rows (Company, User, Published Application). | Load: `al-deps/src/select.rs:13` (`SYSTEM_APP_ID`), `select.rs:264` (implicit root). Visibility: `al-sema/src/workspace.rs:1845-1850` (implicit dependency of every app), `workspace.rs:1176` (`platform_table`), `workspace.rs:1184` (unprovided table refused). Rows: `al-builtins/src/platform.rs:91` (`REGISTRY`), `al-vm/src/platform/mod.rs:276` (`Providers`). Events: `al-vm/src/globaltriggers.rs:85`. |
| 2 | System Application | Its objects, events and install code. | `al-deps/src/select.rs:19` (`MICROSOFT_PLATFORM_APP_IDS`), `al-deps/src/artifact.rs` (`Cdn`), install: `al-testrun/src/install.rs:105` (`plan`). |
| 3 | Base Application (with Business Foundation) | Objects, events, install code, Company-Initialize data; the demo database for runs that use it. | As layer 2; data: `al-vm/src/baseline.rs` (`Baseline`), `al-deps/src/demo.rs:45` (ADR-020). |
| 4 | Other Microsoft apps (test libraries, Test Runner, `extra_apps`) | Objects, events, install code. | `al-testrun/src/deps.rs:307` (`load_corpus`), `deps.rs:360` (`with_test_environment`). |
| 5 | Partner and dependency apps | Objects, events, install code, in dependency order (ADR-082). | `al-testrun/src/install_orders.rs:41` (`split_microsoft`), `install_orders.rs:90` (`install_partner_apps`). |
| 6 | Apps under test | Objects, tests, their install code. | `AppKind::Workspace` (`al-sema/src/workspace.rs:104`), `al-test-cli/src/main.rs:1589`. |

### 2. What `--no-deps` means

`--no-deps` means: no app layers (2 to 5). Layer 1 is always loaded. The same rule holds for every other mode that
drops layers (for example `--deps` with folders only, or a project whose `app.json` has no `platform` floor). `System` becomes a required implicit root of every run, with or without a `platform` floor. A run that cannot
find `System.app` stops with an error that names the fetch command. It never runs without the platform layer.

Name resolution keeps ADR-013's rule (`workspace.rs:1341`): an app that declares a dependency that is not loaded
still refuses a missing name as "outside the workspace". An app with no declared dependency now has every layer it
can see, so a missing name there is a compile diagnostic, as in BC.

### 3. Where the platform symbols come from

- **Per major.** `System.app` of the build that `oracle/oracle.toml` pins for the leg (`bc_build`), chosen by the same
  build query a full run uses (`al-test-cli/src/main.rs:1601`, ADR-013 Layer A). Measured sizes: BC 27.5 520 KB
  (261 objects), 28.5 624 KB (285), 29.0 688 KB (320).
- **Unmeasured versions.** The schema always comes from the real `System.app` of the chosen build, never from another
  build. The native row values follow the nearest-measured resolver of `al-version` (PR 9886, issue 9879) as they do
  today. A version with no published build fails the build query as a full run does now.
- **Local.** The artifact cache, `<cache>/artifacts/<build>/apps/System.app` (`al-deps/src/cache.rs:34`). On a miss,
  a range read of that one entry from Microsoft's feed, as for a full run; `--no-download` makes it cache-only.
- **CI.** The action `.github/actions/bc-artifacts` already fills the cache with `System.app` of every pinned build
  (release-tests job, `ci.yml:898`; corpus job, `ci.yml:500`). The `test` job fills only BC 27 (`ci.yml:406`) but runs
  `--no-deps --bc-version 29` in `tests/suite/awaiting_assumptions.rs:303`; it fills all majors instead.
- **Cache (ADR-022).** `System.app` is compiled once per build into the compile cache like any dependency app;
  objects decode lazily and only reached objects are compiled (`workspace.rs:1144`, `restrict_to`).
- Nothing from Microsoft is committed (ADR-013, hard rule 7).

### 4. Effect on counts

Only `--no-deps` results move. Full runs already load `System.app`.

- BC 29, bump pin of PR 9764: the whole-run refusal goes away (0 to about 27 738 passes before this change's own
  gains). Up to 947 tests leave "outside the workspace"; each reaches a pass, a fail or its next refusal (a higher-layer
  object, an unprovided platform table such as Agent).
- Main's pin: the same 947-class moves, without the whole-run part. BC 27 and 28 are measured by the implementation.
- Moved numbers: `corpus_harness` expectations, `metrics/<major>/not-passing*.txt` (lines pruned, never added),
  `metrics/awaiting-pending.txt`.
- **Lost passes must be 0.** The implementation shows `--baseline-diff` on BC 27, 28 and 29. Risks it must measure:
  apps with no declared dependency (`al-language-internals-fixture`, `al-language-xapp-n`, `-xapp-t`) now treat an
  unresolved name as known-absent; platform event subscribers now bind; seeded platform rows now exist; compile cost
  per object (perf budget, no cap raised).

### 5. Relation to ADR-083

Both are right and independent. This ADR fixes the model: the platform layer exists in every run. ADR-083 (PR 9921)
decides what happens to tests after a refusal that remains. Neither waits for the other. Bump PR 9764 waits only for
this one, because its blocker is a missing platform table, not a remaining refusal.

### 6. Rejected alternatives

- **Exclude corpus folders under `--no-deps`.** Hides the 947 tests instead of running them, and the next platform
  table use in a new folder breaks the run again.
- **Hand-written platform table stubs.** A second copy of Microsoft's declarations, wrong as soon as a major changes a
  field. Breaks ADR-013 decision 7 ("anything that exists as AL will need to be taken as AL").
- **Load `System.app` only when a run reaches a platform object.** The visibility rule of `workspace.rs:1850` and the
  absence rule of `workspace.rs:1341` would then depend on reach. One fixed layer is simpler.

### 7. Seams that change

- `al-test-cli --no-deps`: loads layer 1 (`main.rs:1596`). The flag's meaning changes from "no Microsoft apps" to
  "no app layers". `--no-deps` runs need the artifact cache or the network.
- Corpus resolution: `System` is a required root of every corpus run, not an optional note. The corpus loaders add
  it (al-testrun `deps::load_app_dir` and `deps::load_platform`); the resolver's implicit root in `al-deps`
  (`select.rs:255-276`) stays optional for its other callers (`al-runner`: issue 9930).
- CI `test` job: the artifact cache holds every pinned major.
- `PLATFORM_APP_ID` (`al-sema/src/workspace.rs:1845`) and `SYSTEM_APP_ID` (`al-deps/src/select.rs:13`) are one id
  twice; the implementation keeps one.

## Consequences

- `--no-deps` matches a real BC with no apps installed. Platform-table tests run in the fast loop.
- A fresh checkout needs the artifact cache (or the network) for `--no-deps` and `corpus_harness`, as the tests of
  `al-testfiles` already do.
- Layers 2 to 5 keep their owners. The table in section 1 is the map for later layer work.

## Conformance

- A Rust test in `al-test-cli`: a `--no-deps` run of a codeunit that reads `Integer` and `Windows Language` resolves
  both, and an object of System Application stays "outside the workspace".
- Rust tests in `al-testrun` (the owner of the corpus loaders): a corpus run without `System.app` is an error, with
  and without a `platform` floor; a corpus app with no Microsoft dependency gets `System.app` from the artifact cache
  with downloads off; the platform layer of `--no-deps` is the `System.app` of the run's build alone.
- `corpus_harness` (`--no-deps`, release-tests job) passes with the pruned lists; `--baseline-diff` on 27, 28, 29 shows
  0 lost passes.
