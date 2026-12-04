# fix-bump-install-user-login (bump prep, symptom 3: User Login 9008 read in install, other company)
Worktree .worktrees/fix-bump-install-user-login, branch pushed at 16ee781f8a (no PR). State: STOPPED at the flag ratchet (owner rule).

## Done
- 8807710022 gate on "other company than the session company"; a2a31cdd37 probes-needed.
- ae5a735d8c flag propagation (item 1) as designed: al-vm/src/install_hits.rs (new owner: Session::carrying_install_hits,
  Session::install_assumed moved from records.rs, set/in_install_scope moved from lib.rs to keep lib.rs <= 3000),
  Session field install_hits (HashMap<u32, HitBits>), Baseline field (capture, restore, bytes by id, MAGIC 0x0d,
  shared.rs, install_left list, session_fields plain, holds_what_it_started_from), HitBits::assumptions (al-builtins).
  Collection sites: install.rs run_watched (apps under test), install.rs company_open (baseline Company Triggers),
  baseline_roots.rs run_root_in_company (dependency roots). Records only on Ok. 3 Rust tests in install_hits.rs (red shown, green).
- 00f8165011: version literal removed from the assumption text; probes-needed regenerated.
- finish-pr (no push) at 16ee781f8a: prepush, tests al-builtins/al-testrun/al-vm, baseline-diff 27/28/29 all ok;
  neighbor-diff FAIL only on TestSession_UserLogin_SessionCompany (clean "fail: no row" vs main's flagged fail; no entry kind fits).

## Why stopped: flag ratchet
Comparison: head vs head-with-collection-reverted (same code otherwise), --baseline-diff --junit, scratch
~/.cache/claude-tmp/claude-1000/s/698928507341/scratchpad/flagdiff-fix-bump-install-user-login/ (compare.py, clean-to-flagged-29.txt).
- All three collection sites: 71 clean passes -> flagged, 7 flagged passes gain ids, on each of BC 27, 28, 29 (main suite;
  onprem, dotnet, testlibraries, trywrite, isolation suites: 0). Ids: install-platform-tables-as-session 60,
  allobjwithcaption-tabledata-columns 29, package-data-dateformula-brackets 12, same-app-table-ext-order-by-id 10.
- Apps under test only (run_watched), BC 29: 43 clean -> flagged, 7 gain ids (allobjwithcaption drops out; dependency
  roots cause the ChangeCompany/CopyCompany/Retention-policy rows).
## Open decision for the owner (via orchestrator)
Accept the flagged passes as true (rows rest on the assumption), narrow the collection (e.g. per routine reach instead of
per run), or drop propagation. Item 2 (login Own mode) stays out. No kind in tests/neighbors/README.md for "known gap tracked elsewhere".

## s4 (2026-12-04): narrowed as decided; STOPPED again: real flagged passes > 0 and 26 not-real ones need a redesign
- WIP commit f57f6a6513 (local, not pushed): al-builtins `with_first_hit_stamps` (stamp of each mark's first set, via
  `assume` and `add_hit_bits`), al-data `memory::last_stamp`, `carrying_install_hits` carries id A only to
  `tables_changed_since(stamp of A)`; wrap moved to one site per routine (install.rs `run_install_code`, covers routines,
  install-session and baseline Company Triggers subscribers) + baseline_roots (now also carries when rows stay: other
  signal, keep_prefix). Rust tests red->green (al-builtins first_hit_stamps..., al-vm only_tables_written_after_the_hit...).
  Entry text cites corpus PR 1943; probes-needed regenerated. Neighbor app: 2 new rows (UL Order Tests) not yet run.
- Flag diff head(r3) vs nocollect base, BC 27/28/29 identical: 57 clean->flagged (was 71), 5 flagged gain ids.
  Table: scratchpad/flagdiff-fix-bump-install-user-login/classify-29.md. 31 clean REAL, 26 clean NOT-REAL:
  16 = System Application company insert/delete subscribers (Upgrade Tags) and CopyCompany touch install rows;
  10 = test reads its own rows in a table where MS installers wrote other rows after an AllObj read (table granularity).
- Not done: neighbor-diff, crate tests of al-testrun/al-test-cli, finish-pr, PR. Debug instrumentation removed.

## s6 (2026-12-04): STOPPED, flag diff 24.7k clean->flagged per version; redesign needed (not pushed)
- Commits (local, not pushed): 0e91edea99 neighbor entries (PINNED tokens: "Test Install Trigger Seed" 60620 cases,
  "LT Y85 Package Data"/Y85_PerCompany_EveryCompanyHasTheRows; two session-company cells removed), 5db0a2f143 simplify,
  381292e976 merge origin/main 198be5d4a0. finish-pr (no push) PASS: summary ~/.cache/al-runtime/finish/fix-bump-install-user-login-381292e9766c.md
- Flag diff vs main 9b89116af4: clean->flagged 27: 24713, 28: 24727, 29: 24744; flagged gain ids 2945/3115/3246; no
  lost/new passes. Almost all with allobjwithcaption-tabledata-columns,install-platform-tables-as-session.
  Lists: scratchpad c3-flagdiff/diff-{27,28,29}.txt. Likely cause: the test session's login (run.rs:383-436) reads
  rows MS install code wrote after its AllObj read; login hits become test marks.
- PR body draft: handoffs/c3-pr-body.md.

### Draft comment for issue 10287 (not posted)
Repro for this issue, from the neighbor app of the row-marks branch (fix-bump-install-user-login), BC 27, 28 and 29:
- `UL Tests::TestSession_UserLogin_SessionCompany`: the test session reads User Login (9008) in its own company and gets
  "no row". Real BC returns one row for the current user (corpus PR 1639, `TestSession_Control_UserLoginRows`).
- `UL Tests::Install_InSessionCompany_Direct`: per-company install code in the session company reads User Login and logs
  "no row".
Both give the same value on main and on the branch; only main's `ran-after-refused-step` flag differs. I took both
out of the branch's neighbor app, so the fix for this issue should add them back as its own neighbor rows.
