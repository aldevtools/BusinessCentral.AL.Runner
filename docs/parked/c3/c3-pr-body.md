# DRAFT, NOT READY: the flag diff blocks it (see "Numbers"). Do not open the PR with this body as is.

Title: Install-time assumption ids ride on the rows install code wrote after the hit (row marks)

## What changed

- A row now holds the assumption ids that the install routine writing it had hit so far (`Stored::assumed`, a `HitSet`,
  al-data `memory/row_writes.rs`). A routine runs inside `al_builtins::assumptions::carrying`; a nested routine also
  carries the outer routine's ids, and a later routine carries none of an earlier one's.
- Every store read that returns, counts or meets a row adds that row's ids to the test (`MemStore::note_assumed`,
  `note_all_assumed`, `Stored::add_assumed`): Get, Next, Count/IsEmpty/CalcFields counts, an Insert that meets the key,
  Modify, Delete, Rename (both keys), DeleteAll, and the virtual-table listings through `stored_rows_read`.
- The ids survive commit, rollback, company copy/rename, export/import, the frozen store, the Baseline bytes (by id
  string; an unknown id rebuilds the baseline, MAGIC 0x0e) and the login image.
- Deleted: `Session::install_hits`, `Baseline::install_hits`, the first-hit stamps (`with_first_hit_stamps`,
  `memory::last_stamp`), and the table-level propagation of the previous head.
- Scope: covers the cause (install-time ids reached every reader of a whole table; now only readers of the rows written
  after the hit).

## Deviations from the plan (s5)

- `temp_blob_share` readers (`row_field_holds`, `field_holders_from_last`, `count_field_holders_from_last`) add the
  ids of the rows they report.
- A Get on a virtual table goes through the same `note_assumed` as a stored table.
- 4 call sites in al-vm `platform/mod.rs` moved from `stored_rows` to `stored_rows_read` (the plan named one).
- Plan test 8 (`a_test_reading_another_row_of_the_same_table_carries_nothing`) was not shown red at f57f6a6513.

## Numbers (head 381292e976 = 5db0a2f143 + origin/main 198be5d4a0)

Flag diff, corpus main suite plus side suites, head vs main 9b89116af4 (`.worktrees/flagdiff-main`; the al-test-cli
binary of 198be5d4a0 was not at hand; the commits between them touch page part filters only):

| BC | clean -> flagged | flagged gains ids | flagged -> clean | lost pass | new pass |
|---|---|---|---|---|---|
| 27 | 24713 | 2945 | 0 | 0 | 0 |
| 28 | 24727 | 3115 | 0 | 0 | 0 |
| 29 | 24744 | 3246 | 0 | 0 | 0 |

The plan predicted 49 (30 real + 19 not). Almost every clean pass now carries
`allobjwithcaption-tabledata-columns,install-platform-tables-as-session`. Likely cause: the test session's login
(`runtime/run.rs`, `clear_hits` at :383, then `test_session_company_open`, `take_hit_bits` at :436) reads rows that
Microsoft's install code wrote after its AllObj read; those login hits become the test's marks. The neighbor app did
not show it (probably no raised login there). Lists: scratchpad `c3-flagdiff/diff-{27,28,29}.txt`.

`--baseline-diff` 27/28/29 (finish-pr): ok. Cost (BC 29, load 20-31, two runs each): wall main 22.8/21.9 s, head
23.9/34.9 s; peak RSS main 6.97/6.94 GB, head 6.88/6.74 GB.

## The 31 honest flags (plan, BC 29; 27 and 28 the same)

| Test | Id | Removed by |
|---|---|---|
| 60293 RetenPolAllowedTables_IsAllowedTable_BaseAppRegisteredChangeLogEntry_IsTrue, _GetDefaultDateFieldNo_ChangeLogEntry_IsSystemCreatedAt | install-platform-tables-as-session | corpus PRs 1608, 1730, 1752, 1756, 1760 (merged, not pinned) |
| 84840 Item41, Item42, Item43 | install-platform-tables-as-session | same five corpus PRs |
| 93333 Y64 x4 (AllObjTableData_PerCompany, _PerDatabase, SetupValidate_ReporterShape, LoadPackageData) | install-platform-tables-as-session | same five corpus PRs |
| 94170 Y79 x13 | install-platform-tables-as-session | same five corpus PRs |
| 91420 Y8_UnrelatedApps_SeeEarlierInstallRows | same-app-table-ext-order-by-id | corpus PR 1739 (merged, not pinned) |
| 94430 Y85 x6, 94700 Y88 x2 | package-data-dateformula-brackets | no probe yet |

Known gap: 60293 `RetenPolAllowedTables_IsAllowedTable_UnregisteredTable_IsFalse` (a Get that finds no row carries no id).

## The 16 lost passes (System Application subscribers)

68391 x2, 68394, 69503, 69970, 69971, 69973, 69974, 69975, 79851, 85446, 92173, 92177, 92178, 92179, 92180: each
inserts or copies a company; System Application's `UpdateUpgradeTagsOnInsertCompany` Gets the per-database Upgrade
Tags rows install code wrote after its AllObj read. The rows hold constants. Row marks cannot see that.

## Issue 10287

`Install_InSessionCompany_Direct` and `TestSession_UserLogin_SessionCompany` left this neighbor app: both give main's
"no row"; only main's `ran-after-refused-step` flag differs. They are the repro of issue 10287.

## Self-check

1. Fact table: the new condition is "a read returns, counts or meets a row whose `assumed` set is not empty"; facts read:
   the row's set (by equality to the interned set). Neighbor rows: before/after the hit, filtered out, absence.
2. Neighbor diff 27/28/29: 21 of 22 tests differ, 0 without an entry (finish log
   `~/.cache/al-runtime/finish/fix-bump-install-user-login/10-neighbor-diff.log`). Tables to paste.
3. Other sites: every `Stored::marked/modified/new`, `Table::of_rows*` caller, `replace_all`, the 4 `stored_rows_read`
   sites, `committed_get` (no add, reads a row already read), export/freeze (no add). Login reads: NOT covered by the
   design (see Numbers).
4. Entry clauses: no entry text changed for row marks; `install-user-login-other-company` unchanged; probes-needed
   regenerated by finish-pr prepush.
5. Corpus bump: no bump.
6. Main kept: none refused that main answered.
7. Marks: see "What changed" (copy paths keep, Delete/DeleteAll/rollback clear). Clean -> flagged: 24.7k, BLOCKS.
8. Tests: al-builtins, al-data, al-testrun, al-vm ok (finish-pr); al-test-cli (no corpus_harness): see hand-back.
9. Text: this body is a draft.
10. Numbers: no cap raised; baseline-diff 27/28/29 ok; flag diff above.
11. Simplify: `Stored::add_assumed` (3 copies), `note_all_assumed` (2 loops), `app_has_id` (2 copies) applied; borrow
    split lines and `login_image/rows.rs::sets` left (other crate, private helper).

https://claude.ai/code/session_01MifNJNPViEXwK4p83TH2DQ
