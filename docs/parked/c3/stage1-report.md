# C3 stage 1 report (ADR-086 login slice), 2026-12-04

Branch `fix-bump-install-user-login`, head 9f58b6a73a (local, not pushed; finish-pr not run yet).
Measured binary: code of ae0b70063a (9f58b6a73a only moves 4 lines into a helper and adds a neighbor app).
Main: `.worktrees/flagdiff-main` ed6eb36ca8 (= origin/main; the branch merged it).

## Counts (full corpus + side suites, incl. BC 28 isolation suites)

| BC | passes main / head | clean -> flagged | flagged, gain ids | lost passes | gained passes |
|---|---|---|---|---|---|
| 27.5 | 27659 / 27659 | 3587 | 433 | 0 | 0 |
| 28.5 | 27843 / 27843 | 3583 | 435 | 0 | 0 |
| 29.0 | 27991 / 27991 | 3780 | 536 | 0 | 0 |

- Ids on clean -> flagged: ~99% `allobjwithcaption-tabledata-columns` + `install-platform-tables-as-session`; the rest
  `package-data-dateformula-brackets` (8), `same-app-table-ext-order-by-id` (4-5), `cross-app-table-ext-trigger-order` (1).
- Compared to row marks alone (parked): 24.7k -> 3.6-3.8k. The owner accepted 31 + 16.
- Under the flag ratchet all 3.6-3.8k count as lost passes.

## Id lists
`~/.cache/claude-tmp/claude-1000/s/698928507341/scratchpad/c3s1-measure/`: `diff-{27,28,29}.txt` (clean-to-flagged,
flagged-gain-ids, flagged-to-clean, lost-pass, new-pass, and the 31+16 status), `c2f-{v}.ids` (ids only).

## The 31 + 16 lists
- 45 of 47 flagged on head on all three versions (same ids as the parked table).
- Left the list (clean on head, all versions): 60293 RetenPolAllowedTables_IsAllowedTable_UnregisteredTable_IsFalse,
  84840 Item43_ModuleInfoVersions_DuringInstall.
- Joined: none of the lists; but 3.5k+ other tests are newly flagged (above).

## Codeunit 50893 (the login proof)
- Its last 2 flags came from an eager runner read, not AL code: TestPage SetValue on an Enum control read the work date
  to build its format. Same pattern in Evaluate and Date filters. Fixed at all three: the mark reaches the test only
  where the text takes the work date. 50893 is now 3/3 clean.

## Read versus assert (deviation, kept for stage 1)
- Stage 1 flags a test when code reads a marked value, not when it reaches an assert.
- Sample trace, BC 29 (15 codeunits): the flags come from
  1. Global Triggers setup takes at every DeleteAll/Delete (GlobalSetup::take, held setup replay), e.g. 88980 (133 tests), 60119, 60148;
  2. SingleInstance global reads of login state (60148, 69852, 70270, 74520);
  3. reads of install/login-written rows (93333, 70535, 69852);
  4. AL WorkDate reads and `W` filters (74658, 70317, 74657).
- How many are read-only (never asserted): not countable without ADR-086 step 2. Setup takes (group 1) and global
  reads (group 2) rarely reach an assert; my estimate is most of the 3.6-3.8k, unmeasured.

## Judgment
- Counts are consistent: same pass sets, no lost or gained passes, versions differ only by version-specific tests.
- They do not look acceptable as a release: the read rule plus a setup take at every DeleteAll flags about 13% of
  the passing corpus. Without step 2 (track to the assert) or an owner rule that a Global Triggers setup take is not a
  value use, stage 1 cannot reach the accepted 31 + 16. Slice not widened.

## Not done
- finish-pr.sh not run; neighbor app `tests/neighbors/c3-stage1-login-marks/` not run (differences.tsv empty).
- Branch holds docs/parked/c3/c3-flagdiff/*-bin (52 MB each) from the park commit: must not be pushed as is.
