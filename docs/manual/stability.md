---
title: "Stability mode"
weight: 55
---

Stability mode runs your tests again under changes that real Business Central can
also show. A test that passes in the normal run and fails in a changed run depends
on something it should not depend on: an earlier test, a fixed seed, today's date.

## Run it

```bash
al-runner test ./MyApp ./MyApp.Test --stability microsoft
```

The preset `microsoft` has five variants:

1. The base variant: a normal run.
2. Another seed for `Library - Random`.
3. Each test alone, on a fresh session.
4. The test methods of each codeunit in reverse order.
5. The work date one year later.

All variants share one compile. A run costs about five times the test phase of a
normal run, plus one compile.

`al-runner test --stability-print-preset microsoft` prints the preset as JSON. Save
it as a starting point for your own file, then run `--stability my-config.json`.

`--stability` without a value runs the preset `all`: every safe dimension this runner
applies, one at a time (19 variants: the base and one for each of 18 dimensions, `isolation.singleInstance`
and `order.installs` included; the data axes are not part of any preset). `--stability-print-preset all` prints it. The
value after `--stability` is read as a preset when it is `microsoft` or `all`, and
as a config file when it is an existing file, whatever its name. A folder is never a
config file, so an app folder after `--stability` is still the app folder. A name
ending in `.json` that does not exist is an error ("config file not found"). Anything
else is the next argument.

## The config file

```json
{
  "format": 1,
  "dimensions": {
    "order.methods": ["declared", "reverse", "shuffle:7"],
    "isolation.alone": [false, true],
    "random.librarySeed": { "range": [2, 1000000], "samples": 3 },
    "workDate.offset": ["+0D", "+1Y"],
    "clock.date": ["+0D", "2028-02-29"],
    "clock.timeOfDay": ["12:34:56.789", "23:59:59.500"]
  },
  "strategy": "oneAtATime",
  "masterSeed": 4711,
  "runs": 1,
  "selection": { "codeunits": [50100], "tests": [], "excludeTests": [] }
}
```

- **dimensions.** Each name is one thing that changes. Its value is a list, or a
  range of numbers (`range` and `samples`). The first value should be the normal
  one. It is the base variant.
- **strategy.**
  - `oneAtATime` (default): the base variant, then one variant for each other value
    of each dimension, with all other dimensions at their normal value. A flip then
    names one dimension.
  - `matrix`: every combination. The runner prints how many before it starts and
    stops above 1000 unless you pass `--stability-max N`.
  - `sample`: `runs` variants, with values drawn at random.
- **masterSeed.** Seeds the random draws. Without it, the runner picks one from the
  clock and prints it, so you can repeat the run.
- **selection.** The same choices as `--codeunit`, `--filter` and `--exclude-test`.
  The command line wins over the file.

### Matrix axes

A config can also name the BC versions, countries, environments and company lists
to run on. Every combination is a cell, and every cell runs all variants:

```json
{
  "format": 1,
  "matrix": {
    "bcVersion": ["28.5", "29.0"],
    "country": ["w1", "us"],
    "environment": ["saas", "onprem"],
    "companies": [null, ["CRONUS International Ltd.", "Second Company"]]
  },
  "dimensions": { "order.methods": ["declared", "reverse"] }
}
```

| Axis | Values | How the cells run |
|---|---|---|
| `bcVersion` | Versions as `--bc-version` takes them: `"29.0"`, `"29"` or a full build | One process per cell, as `--bc-version 28.5,29.0` |
| `country` | Country codes such as `"w1"`, `"us"` | One process per cell, as `--country w1,us` |
| `companies` | `null` for one company (the default), `"all"`, or a list of company names with the session company first | One process per cell, as `--companies` |
| `environment` | `"saas"`, `"onprem"` | Inside the cell's process. The environments share one compile; each gets its own install baseline. |

- Each cell compiles once. All variants of a cell share that compile.
- A cell is compared only with its own base variant. A test that fails on BC 28.5
  and passes on BC 29.0 in the base variants is a difference between cells, not a
  flip.
- Versions and countries are found the same way as for `--bc-version` and `--country`
  lists. All cells are checked before the first one starts.
- With several company names, the database holds all of them, as a multi-company
  database in Business Central does. Without the axis, the database holds one company.
- `--matrix-parallel` and `--matrix-memory` work as for any matrix run.
- A config that names an axis cannot be combined with the same option on the command
  line: `bcVersion` with `--bc-version` or `--matrix`, `country` with `--country` or
  `--matrix`, `environment` with `--environment`, `companies` with `--companies`.
- A config without matrix axes still works with `--bc-version 28.5,29.0` or
  `--country w1,us`: each cell runs all variants.

### Dimensions

| Dimension | What changes |
|---|---|
| `order.methods` | Order of the test methods in a codeunit: `declared`, `reverse`, `shuffle` or `shuffle:SEED` |
| `order.installs` | Install order of the partner's apps with no dependency path between them: `declared` (the order of the sort of the app list, as a normal run), `reverse` (each such pair the other way where dependency order allows; some pairs keep their order), `shuffle` or `shuffle:SEED`. Dependency order stays; Microsoft's apps and the test-toolkit apps keep their place. When no two partner apps can change places, the variant reuses the base results and says so. In the preset `all`, not `microsoft`. |
| `order.codeunits` | Order of the test codeunits. It changes results only with `--isolation disabled`. Otherwise every codeunit starts from the same database and the report says so. |
| `isolation.alone` | `true` runs each test alone, on a fresh session |
| `isolation.singleInstance` | `fresh` judges each test codeunit with fresh SingleInstance state: see "Order dependence through SingleInstance state" below. `carried` (the default) is what Business Central does. |
| `random.librarySeed` | The seed `Library - Random` gets before each test |
| `random.hostSeed` | The seed of the session's `Random` before AL calls `Randomize` |
| `guid.seed` | The seed of `CreateGuid` and new SystemIds |
| `workDate.offset` | The work date each test codeunit starts with, such as `+1Y`, `-3M`, `+45D` |
| `clock.date` | The date of the run clock: an offset or a fixed date such as `2028-02-29` |
| `clock.timeOfDay` | The time of day the clock starts at. A normal run starts at 12:34:56.789 UTC. |
| `clock.stepMs` | Milliseconds the clock moves per read. It must be above 0. |
| `identity.userId` | `UserId`. Letters and digits, up to 50 characters. |
| `identity.userSecurityId`, `identity.sessionId`, `identity.serviceInstanceId`, `identity.tenantId` | The other identity values |
| `company.name` | The session company's name: letters, digits and spaces, up to 30 characters. With test data, the restored company keeps its name. |

### Which changes are allowed

Every dimension has a class. The class answers one question: could real Business
Central be in this state?

- **safe.** Yes, and AL Runner behaves like Business Central there. The dimensions
  above are safe.
- **pin first.** Yes, but AL Runner's behavior there is not measured yet. Time zone,
  language and region, and user or company names with special characters are in
  this class. The config is refused with the name of the missing measurement.
- **never.** No. Business Central defines the value: the sequence after
  `Randomize(n)`, record order, trigger order, the order of event subscribers,
  error texts, rounding. A failure under such a change would say nothing about your
  test. The config is refused with the reason.

A config with an unknown name, a "never" or "pin first" dimension, or a dimension
this build has not built yet stops with exit 2 before anything compiles.

## Read the report

After the last variant the runner prints a report like this one (the exact wording of the base line can differ):

```text
Stability (microsoft, 5 variants):
  29.0-w1/0  base
  29.0-w1/1  random.librarySeed=811203
  29.0-w1/2  isolation.alone=true
  29.0-w1/3  order.methods=reverse
  29.0-w1/4  workDate.offset=+1Y

Tests whose outcome changed:
  Codeunit50100.PostInvoice  (base: pass)
    pass -> fail under 29.0-w1/2  isolation.alone=true
      Item 'A' does not exist.

Variants with the most flips:
     1  29.0-w1/2  isolation.alone=true

Stability: 120 tests, 119 stable, 1 flipped, 0 changed to or from not run; master seed 4711, config sha256:...
```

How to read it:

- **Variant ids** have the shape `<cell>/<number>@<run seed>`. The cell is
  `<BC version>-<country>`, then `-companies<n>` (the n-th value of the `companies`
  axis) and `-<environment>` when the config names those axes, for example
  `29.0-w1-companies2-onprem`. Number 0 is the base variant of its cell. The line
  next to the id lists every value that changed.
- **A flip** is a test that passes in the base variant and fails in another one. The
  line names the variant and the dimension. With `oneAtATime`, that dimension is the
  cause.
  - `isolation.alone`: the test needs data an earlier test created.
  - `order.methods`: a test depends on the order of the others.
  - `order.installs`: a test depends on the install order of two partner apps that do not depend on each other.
    Any order must work in a pipeline and in a customer's environment, so fix the apps.
  - `workDate.offset` or `clock.date`: the test assumes today's date.
  - `random.librarySeed`: the test assumes a particular random value.
- **Changed to or from not run** is listed apart. It is not a finding by itself. A
  test refused in the base variant is refused in every variant.
- **Order-dependent tests** have a list of their own, "Tests that rely on SingleInstance
  state an earlier test codeunit left", also in `--output-json` as `orderDependent`
  (kept for one release; it now also holds the tests of `readsCarried`, see "Order
  dependence through SingleInstance state").
  Their result depends on whether Business Central runs their codeunit alone or after
  the codeunit that left the state. A stability run always runs in Business Central's
  order, as `--strict-order` does (ADR-070): each Business Central session runs its test
  codeunits one after the other, with the state carried.
  With `--test-suites FILE` only a dependence within one suite counts: a codeunit that
  relies on state a codeunit of another suite left is not listed.
  With `order.codeunits` they are the ones most likely to flip. See "Business Central's
  order" in the results chapter.
- A flip that only happens where an unprobed assumption ran is marked "relies on an
  unprobed assumption". The runtime may be wrong there, not the test.

### Order dependence through SingleInstance state

Business Central runs all test codeunits of a run in one session. The globals of a
`SingleInstance = true` codeunit that one test codeunit left are still there in the
next one. Test isolation rolls back the database, not these globals. So a test can
pass only because another codeunit ran first. The same test fails as soon as its
codeunit starts fresh: run alone from the test tool, in another selection, in
another order, or in a run per app or per test suite.

The report has a section "Order dependence (SingleInstance state)" with two parts:

- **Breaks with fresh SingleInstance state.** The flips under
  `isolation.singleInstance = fresh`, one block per test codeunit. Each block names
  the SingleInstance codeunit, its app (marked "in a dependency app" when it is not
  one of your apps), the global, and the earlier test codeunit that wrote it last.
  Each test says "passes only after earlier codeunits" (it fails with fresh state)
  or "fails only after earlier codeunits" (it passes with fresh state), with its
  outcome in both runs. Fix the test so that it sets up what it reads. For a cache
  in a dependency app you cannot change the code, but your test can still set up
  the state it reads.
- **Other flips in the default isolated run.** A flip under the dimension whose
  codeunit read no carried SingleInstance value. Its reason is "took numbers from
  sequence S after test codeunit X" when the default run gave the test a numbers
  hint, else "cause not known".
- **Reads carried state, outcome unchanged.** Test codeunits that read such a value
  and keep their outcome. "checked" means the run had a `fresh` variant; "not
  checked" means it did not. This part is in every stability run, also with the
  `microsoft` preset, and costs no extra run. The console shows at most 50 lines;
  `--output-json` lists all as `readsCarried`. A codeunit that fails in both runs
  with another message is listed here with both messages ("fails either way, with
  another message"). A test stopped by the time limit in either run is "not
  compared (time limit)".

How it is checked (ADR-070 decision 7): two plain runs. The `fresh` variant is the
default run (every test codeunit starts with fresh SingleInstance state and the
install code's NumberSequence values, nothing runs again); every other variant runs
in Business Central's order (`--strict-order`). Every test of the `fresh` variant
is compared with the base variant, so a flip can have any cause; the reason says
which one is known. Nothing runs twice. To run this check alone, use a config with
only `{"isolation.singleInstance": ["carried", "fresh"]}`.

### With matrix axes

The matrix report lists each cell's exit code, then a table per cell and the tests
that changed within each cell:

```text
Stability per cell
  cell                       variants  tests  stable  flipped  to/from not run
  28.5-w1-companies1-saas    2         2      1       1        0
  28.5-w1-companies1-onprem  2         2      1       1        0
  ...

Tests whose outcome changed within a cell (8):
  Codeunit50710.SecondNeedsFirst  pass -> fail under 28.5-w1-companies1-saas/1@5  order.methods=reverse
  ...
```

Each cell writes its own JUnit file (`results.28.5-w1-companies2.xml` for
`--junit results.xml`). The `--output-json` document has one entry per cell process;
its `run.stability` object lists that process's cells under `cells`, and every flip
names its `cell`.

## Repeat one variant

Run one variant as a normal run, with its id and the same config:

```bash
al-runner test ./MyApp ./MyApp.Test --stability my-config.json --stability-replay 29.0-w1/2
```

Or give the printed values, without a config:

```bash
al-runner test ./MyApp ./MyApp.Test --stability-replay "order.methods=reverse workDate.offset=+1Y"
```

With matrix axes in the config, the id also picks the cell. The runner then runs only
that cell, in one process:

```bash
al-runner test ./MyApp ./MyApp.Test --stability my-config.json --stability-replay 28.5-w1-companies2-onprem/1@5
```

Add `--filter` to repeat one test. The result is the same as in the full run, because
the runtime is deterministic. The replay runs in the order its variant had: the
`fresh` value of `isolation.singleInstance` in the default isolated order, every
other variant in Business Central's order, whatever `--strict-order` says.

## Exit codes and output

- Exit 1 when a test changes between pass and fail. `--stability-allow-flips` keeps
  the exit code of the base variant, for reports only.
- `--junit FILE` writes one test suite per variant. The variant's values are its
  properties, with `orderMode`: `isolated` for the `fresh` value of
  `isolation.singleInstance`, `bc` for every other variant. A flipped test fails with `outcome changed from pass under <id>`. Under
  `isolation.singleInstance` the message adds the reason in one line ("reads Flag of
  My Cache (app My App) that My Setter Test (50100) left", "took numbers from
  sequence S after test codeunit X", or "cause not known"). In the base variant's
  test suite, each test of a codeunit in `readsCarried` has the property
  `singleInstanceCarried` with the same line.
- `--output-json FILE` adds a `stability` object with the variants, the flips, the
  summary and `readsCarried`. A flip under `isolation.singleInstance` has a `reason`
  (`kind`: `passesOnlyAfterEarlierCodeunits` or `failsOnlyAfterEarlierCodeunits`;
  `reads`: the SingleInstance codeunit with `app`, `publisher` and `dependencyApp`,
  the `global` and its `lastWriter`; `isolation` when it read carried globals). A
  flip whose codeunit read none has `reads: []` and `cause`: the numbers it took or
  "cause not known".

## Limits

- Not with `--affected`, `--recipe`, `--explain`, `serve` or
  `ALRUNNER_REAL_CLOCK=1`.
- A replay runs one cell. It cannot be combined with a version or country list or
  `--matrix`.
- Differences between cells are not flips. The matrix report lists the tests whose
  base outcome differs between the cell processes (version, country, companies). It
  does not compare the environment cells of one process with each other.
