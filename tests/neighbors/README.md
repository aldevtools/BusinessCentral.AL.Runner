# Neighbor apps

A neighbor app shows what a change does to the shapes next to the one its evidence pins. It runs on a binary of
`main` and on the head binary of the pull request. Every test whose outcome differs needs an entry that says why.
`tools/neighbor-diff.sh` runs it, locally and in the CI job `neighbor check` (owner decision 2026-11-21).

## The rule

A pull request that changes a file the al-runner binary is built from (`tools/binary-inputs.txt`: crate sources, build
scripts, manifests, `Cargo.lock`, and the files crates include, such as `docs/language-catalog.json` and
`tools/dotnet-sidecar/`) adds or changes a folder `tests/neighbors/<topic>/`. A pure rename does not count. `<topic>` is
the branch name or the issue. The folder holds exactly one of:

- **A neighbor app**: `app.json`, `src/*.al` and `differences.tsv`, and optionally `flags.txt`: run options both
  binaries get, one per line (`#` starts a comment), for example `--strict-order`. Each run starts in a fresh copy of the app
  folder, so a relative path there (for example `--files-dir files`) names a folder of the app.
- **`none.txt`**: one line that says why no neighbor app applies, for example "comments only".
  The reviewer checks the reason. A change of comments only, or a tooling change no AL code sees, takes this form.

CI fails when the rule fails, and when a test differs and has no entry. A stale entry (an entry whose test no longer differs) fails for a folder the pull request adds or changes. For a folder given as an argument in a local run that the pull request does not change, it is printed as a note. In CI (`--changed`) every folder that runs is a changed one, so a stale entry always fails there.
Delete the folder once the fix has merged: the merge train deletes the folders that are already on `main`.
A text that says `<topic> of runner PR <N>` names the pull request that added the folder. Later pull requests may have
changed it; its last version is in git history, before the commit that deleted it.

## The app

- One test per neighbor shape: each fact the new condition does not read (other caller, type, record state, trigger,
  extension, subscriber, sequence, object kind), each new refusal, and each reader of a new mark. Name each test for
  its shape.
- Keep it small and self-contained. Depend on Microsoft's apps only when the shape needs them.
- No Microsoft code. The legal guard checks it.
- It is not a pin. A behavior is still pinned by the corpus or runs through an assumption entry (`CLAUDE.md`, rule 3).

## Dependency apps

A neighbor app that needs another app of its own puts it in `deps/<name>/` (`app.json` and `src/*.al`).
`tools/neighbor-diff.sh` packs each one with `tools/pack_deps.py` into
`<publisher>_<name>_<version>.Source.zip` in a temporary folder and passes it as `--dep`, on the main and on the head
run, in CI as well. Never commit a `.zip`, `.app` or `.alpackages` folder (the legal guard fails the pull request),
and do not put a dependency folder in `.alpackages`: the runner compiles a plain folder there into the app itself.

## differences.tsv

One line per test that differs, `classname::name`, a tab, and the entry. Lines starting with `#` are comments.
The key is the one the table prints in its first column. An optional third column, after a second tab, names the BC
version the row applies to: a major (`27`) or a major.minor (`29.1`), matched against the build of the run. A row
without it applies on every run. Use the column when a change differs on some versions only (a version guard):
the row then counts, and is judged stale, only on runs of that version.

```
# key	entry
LT PR Tests::PartRefill_ListHost_Last	ASSUMED part-left-view-test-filter (corpus PR 1450)
DO Tests::MaxDecimalTimesTen	PINNED corpus:"LT PnB Runtime Errors"/Arithmetic_ErrorTexts#'decimalOverflow'
LT PR Tests::PartRefill_SecondFilter	REFUSED First() on a part whose view no longer started with the rows it holds
LT PR Tests::PartRefill_Guarded	REFUSED First() on a part	29.1
```

An entry is one of. The check reads every fact it states; an entry that does not hold counts as missing.

- `PINNED token`: a pinned citation token (`corpus:...`, ADR-065 amendment 2) of the corpus case that pins the head
  result, then nothing or optional text for the reader after a space. The token has the full form: an optional kind,
  the object name in double quotes (not a `"<placeholder>"`), an optional member and cell; anything else after
  `PINNED corpus:` is a malformed entry. The head result is a clean pass or fail (no assumption id). The al-test-cli
  test `every_citation_by_name_resolves_at_the_pinned_corpus` resolves the tokens of every `differences.tsv` at the
  pin. A corpus bump rewrites them (`--rewrite-citations`) and the bump bot commits that rewrite; a folder whose only
  change is such a rewrite keeps its stale entries as notes. A pending token (`corpus-pr<N>:`) is no entry. Write new
  rows this way.
- `PINNED file:line`: the old form, accepted while open pull requests still write it. `file` is relative to the corpus
  root (`corpus/`): letters, digits, `_`, `.`, `-` and `/`, no leading `/`, no `..`, and it stays under `corpus/`
  after symlinks. That file has the line. The head result is a clean pass or fail.
- `ASSUMED id[,id]`: the assumption registry entries the head result runs through (the file name of
  `crates/al-builtins/src/assumptions/<id>.rs`), comma separated, no spaces. The head result carries those ids, and
  every id it carries that main's result did not carry is named. Text after the ids (the open probe pull request) is
  for the reader; the check does not read it.
- `REFUSED text`: the head refuses this shape on purpose, with a message that starts with `text`. The pull request
  body lists every shape that main answered and head now refuses, with the reason.
- `SKIPPED text`: the test runner codeunit of the run skipped the test on the head (its `OnBeforeTestRun` answered
  false: `status: skipped` in `--output-json`), clean, with a message that starts with `text`. A refusal with the same
  text does not match it, and a SKIPPED head does not match `REFUSED`. A skip flagged by an assumption is
  `SKIPPED ASSUMED id[,id] text`, the ids as for `ASSUMED`.

Suite-level baseline: a head whose install baseline newly runs through an assumption (JUnit property
`baseline_assumptions`) shows as the row `<baseline>`; it needs an `ASSUMED` entry like a test.

A malformed row (not 2 or 3 columns, a version that is not `27`-`29` or `29.1`) and a duplicate key are errors.

An entry that applies to a run but whose test shows no difference there is stale and fails the check. Delete it,
or give it the version column.

A difference is another status (pass, fail, not run, missing), another set of assumption ids (a clean pass that
became flagged), or another failure message. Another refusal text is not a difference.

## Axis table

A pull request whose head newly serves a shape (a `PINNED` or `ASSUMED` row in a `differences.tsv`) ships one axis
table in each neighbor folder that has such a row: two files, `probe-facts.tsv` and `axes.tsv`. An axis is one fact of the probe
fixture that BC could see: a property, a count, a position, a sibling's state, a trigger, an open mode, the kind of
app. The table says, per axis, what the probe measured and what the gate serves. `tools/axis_table.py` compares
the two (`tools/neighbor-diff.sh --plan` and `--changed` run it, so does the CI job `neighbor check`). A value the
gate serves without a probe cell fails before review. A pull request with several gates uses one folder per gate. A
folder that holds several gates puts the gate's name in front of each axis name. A review-round folder
(`<topic>-review-r<N>`) may use the table of `<topic>`.

`probe-facts.tsv` comes from the probe writer's hand-over, unchanged. One row per value: axis, value, cell.

```
# axis	value	cell
UseLax	true	corpus-pr1650:"XPL Tests"/Lax_On
UseLax	false	corpus-pr1650:"XPL Tests"/Lax_Off
MinOccurs	Once	corpus-pr1650:"XPL Tests"/Lax_On
MinOccurs	Zero	NOT MEASURED the port does not compile on BC 27
element count	2	corpus-pr1650:"XPL Tests"/Lax_On
```

- The cell is the citation of the probe test that ran with this value: `corpus:...` when the probe is pinned,
  `corpus-pr<N>:...` while its pull request is open.
- An axis with one measured value was held constant. An axis with two or more was flipped.
- `NOT MEASURED reason` in the cell column: the probe names this value and did not measure it. Every line of the
  probe header's "Not measured" list is such a row.

`axes.tsv` comes from the implementer. One row per axis: axis, kind, then the values or the reason. A comment line
names the gate: its owner file and function.

```
# gate: al-vm/src/xmlport/lax_order.rs, lax_order_measured
UseLax	rule
MinOccurs	cells	Once
element count	cells	2
app of the port	no-shape	BC does not tell the app of a port apart (CLAUDE.md rule 3)
```

- `rule`: the gate serves every value of the axis (it does not read the fact, or it computes the answer from it).
  The probe measured at least two values, and lists none as not measured.
- An open axis is a count, position, window, length or size (by a word of its name: `RowCount`, `element_position`,
  `counts`), or any axis with a number as a value. Two
  values do not measure it. A `rule` on it names in the third column the measured ends and one value inside
  (`1|2|20`), each with a measured cell. For numbers the check compares the smallest and largest measured one; for
  other values the reviewer checks that the ends are named. Without that, serve `cells`. The check cannot tell another open set (types,
  names) apart from a closed one: the reviewer reads each such `rule`.
- `cells`: the gate compares the fact by equality with exactly these values (`a|b`). Each has a measured cell.
  Every other value keeps main's result.
- `no-shape`: the gate does not read the fact, and the fact is no shape: depth, hop count, the app of a
  pass-through hop (`CLAUDE.md`, rule 3), or a fact BC cannot see. The reason is required, the check prints it, and
  the reviewer judges it.

The folders that served a shape without a table when the check landed (2026-12-27) need none: those on `main`, in
pull requests then open and in local branches without one. They are listed in
`tools/axis-table-exempt.txt`, and a folder named `<line>-...` (a review round) counts too. The list only shrinks.

The check reads a cell for its form only. It does not look the citation up in the corpus (issue 12250).

The check fails on: a `rule` over a fact held constant or over a value listed as not measured; a served value without
a cell; a `rule` on an open axis that names fewer than three values or lacks the smallest or largest measured number; a probe fact without a row; a served axis that `probe-facts.tsv` does not have; one file without the other;
a malformed row. The gate in the code is this table: one allowlist lookup in one owner module, each `cells` value by
equality with its citation. The reviewer reads the gate against `axes.tsv`, row by row.

## Run it

```
bash tools/neighbor-diff.sh --changed                # what CI runs: the folders your branch changes
bash tools/neighbor-diff.sh path/to/app [--bc-version 28] # any app folder
```

Default BC version: 29, and CI runs BC 29 only. A change that a BC version decides (a version guard, a major-gated
table) runs the app locally on 27, 28 and 29 (`--bc-version 27 --bc-version 28 --bc-version 29`), and the pull request
body has all three tables. Each run prints one table per app and version. Paste the tables into the pull request body.
Logs and JUnit files: the folder the last line names. Exit 0: every difference has an entry. Exit 1: one has none,
an entry is stale, the entries file is malformed, the rule fails, or the runs are not compared: a test stopped by a
memory or time limit on either side, no test ran on either side, or nothing passed on either side and nothing differs. Exit 2: a build or a run failed.

The main binary is the merge base of your branch and `origin/main`. Merge `origin/main` first. It comes from the
local cache, from the CI artifact of `main` (needs `gh`), or a local build, in that order.
