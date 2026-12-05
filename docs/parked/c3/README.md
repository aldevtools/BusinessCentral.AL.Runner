# C3 row marks for install-written rows: PARKED (owner, 2026-12-04 ~15:00)
Resume only on the owner's word. This folder lives in the parked branch itself (durable copy). Branch fix-bump-install-user-login, local only, head 381292e976
(worktree .worktrees/fix-bump-install-user-login). No PR. ADR-086 (value assumption marks) stays Proposed:
local commit f42c964f55 in .worktrees/adr-value-marks (branch not pushed).

## Why row marks failed
- Flag diff head vs main 9b89116af4: clean->flagged BC27 24713, BC28 24727, BC29 24744 (plan predicted 49).
  0 pass->not-pass. Under the flag ratchet all ~24.7k are lost passes. Lists (out of git, ~/.cache/al-runtime/c3-parked/docs/parked/c3/): c3-flagdiff/diff-{27,28,29}.txt.
- Ids gained: allobjwithcaption-tabledata-columns + install-platform-tables-as-session (almost all).

## Login proof (step 1, proved)
- Flagged corpus test codeunit 50893 Record_Validate_GroupTwoEnumMismatch_RejectsTarget reads no marked row.
- At login, install::login_work_date runs Base App LogInManagement, which Gets Company Information (PK "", CRONUS),
  a row Base App install code wrote while carrying both ids. It sets WorkDate from it (memoized with the hits, install.rs:1852).
- Paths into each test: company_open_marks -> mark_test_start_assumptions (run.rs:1121); global setup replay
  (single_unmeasured.rs:82 held_reads_in / reads_again).
- Neighbor app ran no Base App login, so it looked clean.
- Traces (out of git, same folder): c3trace/ (cu50893.err, nb.err, ana.py).
- A separate login scope alone does not help: WorkDate, SingleInstance LogInManagement globals and the global-setup
  cache carry values derived from the marked row -> needs per-value marks (ADR-086).

## Owner-accepted lists (wait with C3; yes applies only to these exact tests)
- 31 honest flags and 16 System Application subscriber lost passes: c3-honest-flags-table.md and c3-pr-body.md.
- Any change to either list -> new list to the owner (via supervisor) before a PR.

## Open on the branch
- al-test-cli outside_session_state test fails (new CARRYING / HIT_SETS thread-locals not listed).
- Issue 10287 comment draft in fix-bump-install-user-login.md (not posted).
- Issue 10287 comment draft in fix-bump-install-user-login.md (not posted).

## 2026-12-04 16:00 separate-suite check (owner-ordered)
4 install-session probes each make the whole run refuse: IS9 (corpus PR 1589, own app tests/al-language-install-session), WLI (1609), UL9 (1639), CMFK (1730, XApp A/B/D, not movable). Removing three still loses 2.8k-7.9k passes, all flagged. The install-session suite alone, with the refusal gone, gives 4 wrong values (event order; rows 2 vs 1). Worktree .worktrees/check-1730-suite (local).

## Binaries (moved out of git, 2026-12-04)
The two flag-diff binaries `c3-flagdiff/head-bin` and `c3-flagdiff/main-bin` (52 MB each) are not in this branch.
They are kept outside git at `~/Documents/Repos/SMC/al-runtime-artifacts/c3/` (sha256 head-bin 32d766bb…23ff, main-bin 37b121c1…85f).

## Stage 1 (ADR-086 accepted, staged)
Stage 1 result: `stage1-report.md` (clean->flagged 3587/3583/3780 on BC 27/28/29, 0 lost). Waiting for the owner on step 2.
