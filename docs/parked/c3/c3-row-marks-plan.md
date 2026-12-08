# C3 row marks: plan for fix-bump-install-user-login (owner approved option 1, 2026-12-04)

Branch `fix-bump-install-user-login`, worktree `.worktrees/fix-bump-install-user-login`, on top of WIP f57f6a6513.
Goal: an install-time assumption id reaches a test only through a row the install code wrote after the hit, and only when
the test's read returns, counts or meets that row. Today it reaches every reader of the whole table.
Line numbers are those at f57f6a6513.

## 0. Decisions the implementer must not reopen; one open point for the coordinator

- The mark lives on the row, inside the store. It does not live in a side map keyed by (company, table, key). The store
  already carries a hidden per-row value through every copy path (`Stored`, al-data `memory/row_writes.rs:30-60`, the
  write mark of issue 10020). A side map would need a second copy of the Insert, Modify, Rename, Delete, company copy,
  company rename, company delete, commit and rollback rules.
- The mark is set when the row is written, not after the routine ends. While a routine runs inside
  `Session::carrying_install_hits`, every row it writes takes the marks the routine has hit so far. This replaces the
  first-hit stamps of f57f6a6513. A routine that stops is rolled back by its caller, and the marks go with the rows. A
  routine that keeps its prefix (`keep_prefix`) keeps the rows and their marks. The `ran.is_ok()` test is gone.
- **Open point (absence reads).** A row mark cannot stand for a row that a different answer would have written. A read
  that finds no row carries no id. Of the 31 REAL rows, one is such a read and loses its flag:
  `60293 RetenPolAllowedTables_IsAllowedTable_UnregisteredTable_IsFalse` (a Get of table 18 in "Retention Policy
  Allowed Table" finds no row). The alternative rule: a read that finds no row in a table holding marked rows carries
  the table's ids. That rule keeps the 31 flagged, but most of the 26 stay flagged too (see section 5). Implement plain
  row marks as approved. Report this test as a known gap in the PR body unless the coordinator decides otherwise.

## 1. Where the marks live and how they survive

| Holder | What | Survives through |
|---|---|---|
| al-data `Stored` (row_writes.rs:30) | new field `assumed: HitSet` (a `u32` index into the interned sets, 0 = none) next to `mark: RowMark` | the table maps: commit, rollback, snapshot, clone, `copy_company` (memory.rs:1292, clones the table), `rename_company` (:1259, moves the table), `drop_company` (:1239, drops it), frozen maps (`FrozenStore` shares `committed`) |
| al-builtins `assumptions.rs` | `HitSet(u32)` and a process-wide interner `HitSet::of(HitBits)`, `HitSet::bits()`; append-only `RwLock<Vec<HitBits>>` plus a `HashMap` for dedupe | process lifetime; a `HitSet` is `Copy + Send + Sync`, so the frozen store's SAFETY argument (frozen.rs:40-60, ADR-069 risk 2) does not change |
| al-data `ExportedTable` (export.rs:12) | new field `assumed: Vec<(u32, HitBits)>`: the row index in `rows` and its bits, only for marked rows | `export_committed` and `export_current` (:44, :50, `export` :56), `from_exported` (:127), `committed_table` (:153), `with_committed_tables` (:170). That covers the Baseline bytes and the login image (login_image.rs:297, login_image/rows.rs:103, :138, :169) |
| al-data `FrozenStore` `Held` (frozen.rs:38) | the held table's marks, `Vec<(u32, HitBits)>` in the same row order as `bytes` | `freeze` (:186-205) writes them, `thaw` (:227-234) puts them back through `Stored` |
| al-vm `Baseline::to_bytes` / `from_bytes` (baseline.rs:118, :237) | per exported table, after its rows: the count of marked rows, then per row its index and its assumption ids as strings (`Info::id`, the registry order is not stable across builds); an unknown id on read: `from_bytes` gives `None` (the baseline is rebuilt). Bump `MAGIC` (:92) to `0x0e` | disk cache, shared baseline check bytes (shared.rs:33) |

Delete these, which the row marks replace:

- al-vm `Session::install_hits` (lib.rs:1280-1281, :1487), `Baseline::install_hits` (baseline.rs:42-44, bytes
  :213-218 and :326-333, capture :464, `holds_what_it_started_from` :531-535, restore :626, test :702, :735), the
  `SharedBaseline` field (shared.rs:27, :82, :111), `install_left.rs:290`, `session_fields.rs:155`.
- al-builtins `with_first_hit_stamps`, `FIRST_HITS` and the first-stamp part of `set_hits` (assumptions.rs:176-222), and
  its test `first_hit_stamps_name_the_time_each_mark_was_first_set` (:357-391). `HitBits::assumptions` stays.
- al-data `memory::last_stamp` (memory.rs:156-159).
- The install-hits half of `Session::install_assumed` (install_hits.rs:47-54). Keep the `InstallFacts::assumed` half:
  those ids come from the install plan, not from a hit.

## 2. Functions that change

### Writing the mark (al-builtins, al-data)

1. al-builtins `assumptions.rs`: a carrying scope.
   - `pub fn carrying<T>(run: impl FnOnce() -> T) -> (T, HitBits)`. On entry it pushes the enclosing scope's
     `carried()` on a thread-local stack and takes `HITS` (the routine starts with none of its own). On exit it pops,
     gives the routine's hits, and puts back `before | hits`.
   - `pub fn carried() -> HitBits`: `EMPTY` outside a scope, else `HITS | top of the stack`. A routine nested in
     another carries the outer routine's hits too, and a routine that runs after another does not carry the first
     one's.
   - `HitSet` and the interner (section 1).
2. al-data `memory.rs`: the store reads `al_builtins::assumptions::carried()` at each write that puts a row on a key.
   One helper, `fn carried_set() -> HitSet`, in `memory/row_writes.rs` next to `Stored`, with these rules:
   - `Stored::marked` (row_writes.rs:47), used by `insert` (memory.rs:1485) and `rename` (:1617): `assumed =
     carried_set()`. Rename keeps the old row's set as well: `old | carried`.
   - `Stored::modified` (row_writes.rs:56), used by `modify` (:1503): `assumed = old.assumed | carried`. A Modify in a
     test (no scope) keeps the old set.
   - `replace_all` (replace.rs:16, only caller platform/coverage.rs:259, a platform table): `carried_set()` per row,
     for the same reason.
   - `Stored::new` (rows from bytes, backing, export): no set. The importers put the sets back (section 1).
3. al-vm `install_hits.rs` `Session::carrying_install_hits` (:29-42): its body becomes
   `al_builtins::assumptions::carrying(|| run(self)).0`. The table loop, `tables_changed_since` and `ran.is_ok()` go.
   The two callers stay as they are: al-testrun `install.rs:2290` (`run_install_code`) and `baseline_roots.rs:129`.
   Rename the module header (install_hits.rs:1-6) to say "rows", not "tables".

### Reading the mark (al-data only: one place, every reader goes through it)

A read adds the set of each row it returns, counts or meets with `al_builtins::assumptions::add_hit_bits`. Rows a filter
leaves out add nothing. One helper, `MemStore::note_assumed(&self, table: &Table, key: &Key)`, in `row_writes.rs`. A
store-wide `has_assumed: bool` skips the key lookup when no row of the store holds a set. It is set by any write with a
set and by the importers, and is never cleared. It may be a superset, so it can cost time but never change a result.

| Reader | File:line | What adds the set |
|---|---|---|
| `get` | memory.rs:1494 | the row found |
| `next` | memory.rs:1647 (`step`, scan.rs:171) | the row returned |
| `count`, `count_up_to`, `exists` (IsEmpty, Count, CalcFields counts) | memory.rs:1675, band.rs:88, band.rs:80 | each row that passes the filters, up to `limit` |
| `insert` | memory.rs:1481 (`contains_key`) | the row an AlreadyExists meets |
| `modify`, `delete`, `rename` | memory.rs:1503, :1595, :1617 | the row found, and for rename the row at the new key that blocks it |
| `delete_all` | memory.rs:1679 | each row it deletes (`doomed`) |
| `committed_get` | memory.rs:909 | none: its callers (query_cache.rs:906, :1275, records/stale_rule.rs:84) read a row version of a row the test already read through `get`/`next` |
| `stored_rows` | memory.rs:771 | none for tenant_layout_cfg.rs:232 and pages/hidden_part_journal.rs:504 (runtime checks); platform/mod.rs:566 (`tenant_media_listing`) hands the rows to AL: it adds the sets of the rows it lists (`MemStore::assumed_of_rows(cx, t)`) |
| `row_field_holds`, `field_holders_from_last`, `count_field_holders_from_last` | memory.rs:781, :798, :851 | the rows they report (temp_blob_share.rs:367-378) |
| export, freeze, order and alt caches, `has_rows`, `nonempty_tables`, `committed_rows` | | none: no AL read |

Then remove the install-hits half of `Session::install_assumed`. Its two callers (records.rs:728 `unseeded_read`,
records/op_inner.rs:113 `record_op_inner`) keep the call for `InstallFacts::assumed`.

A read inside an install routine adds the set to that routine's hits, so the routine's later writes carry it. That is a
chain of measured steps, and it carries every id of its steps.

### Other sites to grep before you start (self-check item 3)

- Every `Stored::marked`, `Stored::modified` and `Stored::new` caller in al-data (`grep -n "Stored::" crates/al-data`).
  Each must be one of the rows of section 2. A new caller without a rule is a lost mark.
- Every `Table::of_rows` caller (row_writes.rs:72): export.rs:131, :184, frozen.rs:229. Each must put the sets back.
- Every reader of a `Row` that leaves the store without passing a reader above: al-vm caches that serve rows across a
  read (`query_cache.rs`, the record buffers' `unpinned_buffer`). The mark is added at the first store read in the same
  test, so a cache within a test is fine. A cache that lives across tests would serve an unmarked read. Check that none does.
- `with_committed_tables` (export.rs:170): the login image rebuilds tables from `ExportedTable`. The sets must come back.

## 3. Rust tests to write first (red), in this order

al-builtins (`assumptions.rs` tests):
1. `carried_hits_are_the_routines_and_the_enclosing_routines`: outside a scope `carried()` is empty. Inside, it holds
   the hits so far. A nested scope also holds the outer ones. A second scope after the first holds none of the first's.
   On exit the thread's marks are `before | hits`.
2. `a_hit_set_reads_back_its_bits`: `HitSet::of(b).bits() == b`, the same bits give the same set, and EMPTY gives 0.

al-data (new `memory/row_writes.rs` tests, beside `replace_all_drops_the_marks` :294):
3. `a_row_written_while_carrying_holds_the_set_and_a_read_of_it_adds_it`: rows inserted before and after an `assume`
   inside `carrying`; then outside the scope `get`, `next`, `count` and `exists` of the second row add the id, and the
   same reads of the first row add nothing. This is the red one: today there is no row mark at all.
4. `a_filter_that_leaves_the_marked_row_out_adds_nothing`: Count and Find with a filter that excludes the marked row.
5. `modify_keeps_and_joins_rename_moves_delete_drops`: a Modify in a test keeps the set, a Modify while carrying B joins
   A|B, a Rename moves it, Delete and DeleteAll remove it (and add it on the way), an Insert that meets the marked key
   adds it.
6. `the_set_survives_every_copy`: commit, rollback to a snapshot taken after the write, `copy_company`,
   `rename_company`, `export_committed` then `from_exported`, `committed_table` then `with_committed_tables`, and
   `FrozenStore::freeze` then `thaw`, the latter both for a shared table and a held table (frozen/tests.rs has the held
   fixture, :32).

al-vm (`install_hits.rs` tests, rewritten from the four at :70-165):
7. `a_test_reading_the_row_written_after_the_hit_carries_it` (through `Baseline` bytes, as `marks_of_read` does).
8. `a_test_reading_another_row_of_the_same_table_carries_nothing`: the install routine writes row 1, hits, writes row 2.
   A test that Gets row 1 carries nothing; one that Gets row 2 carries the id. This is the red test against f57f6a6513:
   the table-level marks give row 1's reader the id.
9. Keep `install_code_that_stopped_marks_no_row` (rows rolled back) and `install_code_without_a_hit_marks_no_row`.
10. `a_routine_after_the_hit_routine_carries_nothing` (sequential scopes), and `the_shared_baseline_keeps_the_marks`
    (`Baseline::freeze` then `SharedBaseline::thaw`, baseline/shared.rs).
11. baseline.rs bytes test (:692-735): replace the `install_hits` field with a marked row. Unknown id in the bytes gives
    `from_bytes == None`.
12. login_image tests (login_image/tests.rs): a marked row keeps its set after the login image is applied.

Neighbor app: extend `tests/neighbors/fix-bump-install-user-login/` with one test per reader row of section 2 (Get,
FindSet, Count, IsEmpty, Insert collision, Modify, DeleteAll, CalcFields count) over an install table with a row written
before and one after a hit. Add one test for the absence read (a Get that finds no row in that table): its row reads
"main's behavior: flagged; head: clean, known gap" until the coordinator decides.

## 4. Gates after green

`cargo test -p al-builtins -p al-data -p al-vm -p al-testrun -p al-test-cli` (whole binaries), clippy, fmt,
`tools/neighbor-diff.sh --changed`, flag diff head against the no-collection base on BC 27, 28 and 29 (scratch
`flagdiff-fix-bump-install-user-login/compare.py`), then `--baseline-diff` on 27, 28, 29. Expect section 5. Classify
any difference by the read that adds the set (instrument `note_assumed` behind a debug env var, remove before commit).
Cost check: a full corpus run's wall time and peak memory against main (`Stored` grows by 4 bytes, padded to 8).

## 5. Expected effect on the 57 clean-to-flagged rows (BC 29; 27 and 28 had the same list)

Prediction from reading the tests and System Application's Upgrade Tag code (`UpgradeTagImpl.Codeunit.al`). The run in
section 4 decides.

**31 REAL: 30 stay flagged, 1 drops.**
- Stay: 60293 BaseAppRegisteredChangeLogEntry and GetDefaultDateFieldNo (Get of the Change Log Entry row Base App wrote
  after its AllObj read); 84840 Item41, Item42, Item43, 93333 Y64 x4, 94170 Y79 x13 (they read the Seen rows install code
  wrote after its AllObj/ModuleInfo read); 94430 Y85 x6 and 94700 Y88 x2 (rows LoadPackageData wrote after the
  DateFormula hit: the hit fires before the first row of the table is written, package_data/mod.rs:95-101); 91420
  Y8_UnrelatedApps (rows written in the assumed extension order).
- Drops: 60293 `UnregisteredTable_IsFalse`. An absence read, see section 0.

**26 NOT-REAL: 7 drop, 19 stay.**
- Drop (7, table granularity): 60405 AppCanRegisterItsOwnTable and AppCannotRegisterATableItDoesNotOwn (Gets of their
  own table id find no row or their own row); 60490 TableEventSubscriberInAnotherApp (a Get of ALT Base in the allowed
  list finds no row); 74078 InstallRun_UpgradeTagAndCompanyInitialize (Gets of its own fixture tag); 84835
  Item44_HasAndSetUpgradeTag (Gets of its own tag, per company and ''); 93511 Y66 States and ReporterShape (a Get of
  its own allowed table row, a Count filtered to its own table).
- Stay (3 of the table-granularity 10): 84835 Item44_SetAllUpgradeTags_WithSubscriber and Item44_NewCompany (both reach
  `SetAllUpgradeTags`, whose `EnsurePerDatabaseUpgradeTagsExist` Gets each per-database tag `(Tag, '')`, the rows
  install code wrote); 93349 Y65_Reporter_ApplyRetentionPolicy (`FindOrCreateRetentionPeriod` finds the "1 Week"
  Retention Period row install code wrote).
- Stay (all 16 System Application subscriber rows): the Company `OnAfterInsertEvent` subscriber
  `UpdateUpgradeTagsOnInsertCompany` calls `SetAllUpgradeTags`, which Gets the marked per-database Upgrade Tags rows
  (constants). These are the lost passes in table 2 of `c3-honest-flags-table.md`. The Company delete subscriber's
  DeleteAll (Company = the deleted company) meets only test rows, but every one of these tests also inserts or copies a
  company.

Net: 57 becomes 49 (30 + 19). One REAL flag is lost (the absence read). A row with a different outcome than predicted
gets one line in the PR body, naming the read that adds the set or the read that no longer does.
