# ADR-045: The test clock moves forward on every read

- Status: Accepted (owner, 2026-10-18). Amendment 2026-11-22 (the run clock begins once per run): Accepted (owner, 2026-11-22)
- Date: 2026-10-18
- Amends: ADR-013 decision 9, item 2 (the clock is frozen by default)

## Context

The test clock stood still. `Today`, `Time` and `CurrentDateTime` answered one instant for the whole run, and only `Sleep(n)` moved it. The reason
was repeatability: a clock that follows the wall makes an outcome depend on machine load (a Base Application subscriber compares
`Format(xRec) <> Format(Rec)` after `Item.OnModify` sets "Last Time Modified" to `Time`).

Real BC never gives a test a predictable time between two reads, so a test can only rely on "later than". A frozen clock breaks
code that waits for time to pass without calling `Sleep` (retry loops that stop when `CurrentDateTime` passes a deadline; a partner
app's return-retry test expected three retries and got one). Owner decision: the fake clock moves forward by a fixed small step on
every read, and by n milliseconds on `Sleep(n)`.

## Decision

1. **One source.** The session keeps the clock: the host's instant (`Clock::now_utc_millis`, fixed at the first read of a run) plus a
   counter of milliseconds the session has moved it. `Today`, `Time`, `CurrentDateTime`, the .NET `DateTime.Now/UtcNow/Today` and
   `DateTimeOffset.Now/UtcNow` all read that one value.
2. **Step: 1 millisecond.** `DateTime` and `Time` have millisecond resolution, so 1 ms is the smallest step that makes two reads
   differ. A read answers the current instant, then moves the clock on by 1 ms. The first read of a session is therefore the host
   instant unchanged (the deterministic host still starts at 2024-01-15T12:00:00Z).
3. **`Sleep(n)`** adds n ms to the same counter and does not wait. `Sleep(0)` moves nothing. A negative n stays refused (not pinned).
   Between two reads around `Sleep(n)` the difference is n + 1 ms.
4. **What does not move the clock.** Internal readers: system stamps (`SystemCreatedAt` and friends, still strictly increasing by
   themselves), the default `WorkDate`, record link creation time, report and page header times. They read the current instant
   without stepping, so a stamp written between two AL reads lies between them.
5. **`ALRUNNER_REAL_CLOCK=1` stays.** It makes the host answer the machine clock; the session step and `Sleep` offset still apply on
   top (a 1 ms step per read, negligible against a moving wall clock).
6. **Repeatability is kept.** The result depends only on the number of reads and the sleeps, not on load. The date can still roll
   over during a run, as before.

## Consequences

- Code that loops until time has passed now ends. Two reads never compare equal; `A = B` between two reads is no longer true.
- `Format(Time)` changes at a second boundary after 1000 reads. The Item workflow case above compares `Format` at seconds; it can
  now see a change that the frozen clock hid. The Microsoft buckets Tests-ERM and Tests-SCM were run before and after (see the pull
  request); changed outcomes are listed there.
- Corpus tests that pin only "later" or "at least n ms" pass unchanged.

## Conformance

- Corpus pins that must still pass (all rely on order, not on equality or exact differences):
  `corpus:"W5 Session Facts Tests"/Clock_ReadingsAgree` (and corpus:"W5 Session Facts Tests"/Identity_Relations, Sleep moves the clock by at least n), `corpus:"PA Misc Contracts"/Clock_TodayTimeNow_Consistency`,
  `corpus:"Test Session Functions"`, `corpus:"Probe System Field Stamps"/Insert_StampsBothFieldsWithTheUtcClock_SystemIdIsSetBeforeOnInsert, corpus:"Probe System Field Stamps"/Modify_StampsOnlyWhenAStoredFieldChanges_BlobCountsByContent`, `corpus:"Test Record Link Columns"/RecordLinkColumns_AddLink_StampsCreatedWithTheCurrentDateTime`,
  `corpus:"Test Record SystemId"/Record_Modify_AfterKeySetToAnotherRow_TargetGetsAFreshSystemModifiedAt, corpus:"Test Record SystemId"/InsertTwoRowsApart, corpus:"Test Record SystemId"/InsertTwoRows, corpus:"Test Record SystemId"/AssertRowsKeepTheirSystemIds, corpus:"Test Record SystemId"/Record_Rename_MovesSystemModifiedAtPastItsPreRenameValue, corpus:"Test Record SystemId"/Record_Rename_StampsSystemModifiedByWithUserSecurityId, corpus:"Test Record SystemId"/Record_Rename_KeepsSystemCreatedAtAndSystemId, corpus:"Test Record SystemId"/RecordRef_Rename_MovesSystemModifiedAtPastItsPreRenameValue, corpus:"Test Record SystemId"/Record_Modify_WithNoFieldChanged_LeavesSystemModifiedAt, corpus:"Test Record SystemId"/Record_Modify_FieldAssignedItsCurrentValue_LeavesSystemModifiedAt, corpus:"Test Record SystemId"/Record_Modify_WithAChangedField_MovesSystemModifiedAt, corpus:"Test Record SystemId"/Record_Rename_ToTheSameKey_MovesSystemModifiedAt`, `corpus:"Test xRec Stamp Fields"/XRecStamp_Modify_RecModifiedAtNotYetRestampedInOnModify`, `corpus:"W6 System Field Stamps"`.
- `crates/al-vm/tests/store/hostvalues.rs`: `every_read_of_the_clock_is_one_millisecond_later_than_the_last`,
  `sleep_moves_the_clock_by_the_time_waited`, `sleep_of_zero_is_allowed_and_a_negative_wait_is_refused`.
- `crates/al-vm/tests/dotnet.rs`: `datetime_now_is_the_host_clock_and_needs_no_dotnet_host`.

## Amendment: the run clock starts at noon UTC of the day (2026-10-19)

### Decided without owner review (2026-10-19)

1. **The host instant is 12:00:00.000 UTC of the UTC day the run first reads the clock**, not the wall time of that read
   (`al-testrun/src/host.rs`, `run_clock_start`). The date stays the wall clock's, so `Today` is today; only the time of
   day is fixed. A run that reads a kept install baseline still starts where that baseline's run started
   (`SystemClock::begin_at`); the baseline cache key holds the day, so that is the same noon. `ALRUNNER_REAL_CLOCK=1`
   is unchanged.
2. **Why.** Item 6 above held only within a run. The instant came from the wall clock, so `Time` differed between runs,
   and between selections: the kept baseline is keyed by the selection, so each selection replayed the instant of its
   own first run. Microsoft's test libraries seed the session's random generator from the clock
   (`Any.SetDefaultSeed` and `LibraryRandom.Init` call `Randomize(Time - 000000T)`), and the seed stays in force for the
   rest of the codeunit. `Job Posting.PurchaseOrderFCYWithJob` (Tests-Job, codeunit 136309) failed with a rounding
   difference or passed depending on which other codeunits were selected: an earlier test of its codeunit
   (`PostingPurchaseOrderWithItemTracking`, through `CreateNoSeries`) calls `Any.SetDefaultSeed`. The ms phase of the
   instant also decided at which read `Format(Time)` crosses a second. Both broke ADR-043 condition 1.
3. **Why noon.** Any fixed time of day works; noon is the deterministic host's time of day (2024-01-15T12:00:00Z), and it
   keeps the UTC date for every time zone between UTC-12 and UTC+12.
4. **What BC does.** BC's `Time` is the wall clock, so a test that seeds from it draws other numbers in each run on BC
   too. Microsoft's runner limits that to one test method: `ALTestRunner Reset Environment` (130453) runs
   `Reset State Before Test Run` (130301), which calls `LibraryRandom.SetSeed(1)`, before every test method. This runner
   does not do that yet (branch per-test-reset); until it does, the seed of one test reaches the later tests of its
   codeunit, but now in the same way in every run.

## Amendment: the clock catches up with the last system stamp (2026-10-27)

### Status: Accepted (owner, 2026-10-27)

1. **A stamp later than the clock moves the clock to the stamp.** Stamps are strictly increasing (item 4), so more writes than
   milliseconds between two reads put the stamps ahead of the clock: a partner app's test inserted a row and read
   `CurrentDateTime() - SystemCreatedAt` as negative. Item 4 says a stamp written between two reads lies between them, and
   `SystemCreatedAt` is the current time (corpus:"Probe System Field Stamps"/Insert_StampsBothFieldsWithTheUtcClock_SystemIdIsSetBeforeOnInsert). The clock now answers at least the last
   stamp (`Session::stamp_millis`). A stamp still never steps the clock past itself, so a run with few writes is unchanged.
2. **A stamp is a value the SQL datetime column holds.** The column keeps 1/300 s (corpus:"LT P130 Date Filters"/BT_DateTimeAndTime_MillisecondsAfterWrite, corpus:"LT P130 Date Filters"/BT_DateTimeFilter_999Milliseconds), so a stamp's
   millisecond part is one of 0, 3, 7, 10, 13, 17, ... (the next such value at or after the instant above). Whether a record's
   buffer holds a stamp rounded is not pinned; with such a value it reads the same either way, so a stamp copied into a
   DateTime field and read back is still equal.
3. **Repeatability is kept.** The clock depends on the number of reads, sleeps and writes, not on load.

## Amendment: after a catch-up the clock lands just past the stamp, by a seeded offset (2026-10-31)

### Status: Accepted (owner, 2026-10-31)

1. **What is wrong.** The 2026-10-27 amendment moves the clock onto each stamp, and a stamp lies on the 1/300 s grid of the SQL
   datetime column. Every write therefore moves the clock 0 to 3 ms forward onto that grid, so a `Time`, `DateTime` or
   `CurrentDateTime` read right after a write is always a value the column holds as it is, and a round trip through a Time or
   DateTime field never changes it. On BC the clock is the wall clock: measured on BC 28.5 and BC 29.0 (al-runner issue 6524,
   20 samples of Insert, read the clock, Modify, Get), 11 and 16 of 20 values came back changed. A test that compares a kept
   clock value with the value read back fails on BC most of the time and passed here every time. It also happens with
   `ALRUNNER_REAL_CLOCK=1`, because the catch-up offset is added on top of the wall clock.
2. **Change (owner decision).** The stamp stays as it is: strictly increasing, on the column's grid, at or after the clock
   (item 2 of the 2026-10-27 amendment). After a write, the clock lands just past the stamp: 0, 1 or 2 ms after it, an offset
   drawn from the run seed (ADR-061). Grid milliseconds end in 0, 3 or 7, so they are at least 3 ms apart: an offset of 1 or
   2 ms is never on the grid, and 0 is. So about two thirds of the clock reads right after a write are off the grid and
   change in a round trip through a Time or DateTime field, close to BC's measured 55 to 80 %. The clock never reads earlier
   than the last stamp.
3. **Where the offset comes from.** Each write draws one offset from a key and a count: the key is FNV-1a (64 bit) over
   `"{run_seed}|{codeunit}|{method}|clock"` (`al_host::seed::clock_key`), set when a test method begins, as the Guid key is
   (ADR-061 section 2), with the count back at 0. A session outside a test method uses the key of the run seed with codeunit 0
   and an empty method. The draw does not use the session's `Random`, so `Random` numbers do not change. The same run seed
   gives the same clock values; `--seed N --test X` gives X the clock values of the full run.
4. **What this replaces.** The sentence "A stamp still never steps the clock past itself, so a run with few writes is
   unchanged" of item 1 of the 2026-10-27 amendment no longer holds: every write now moves the clock 0 to 5 ms forward (before:
   0 to 3 ms). That sentence was already only half true, because the move onto the grid changed runs with few writes too.
5. **What still holds.**
   - A stamp written between two reads lies between them, and the clock never reads earlier than the last stamp (item 4;
     corpus:"Probe System Field Stamps"/Insert_StampsBothFieldsWithTheUtcClock_SystemIdIsSetBeforeOnInsert).
   - Stamps are strictly increasing (corpus:"Test Record SystemId"/Record_Modify_AfterKeySetToAnotherRow_TargetKeepsItsOwnSystemCreatedAt, corpus:"Test xRec Stamp Fields"/XRecStamp_Modify_RecModifiedAtNotYetRestampedInOnModify).
   - `SystemCreatedAt = SystemModifiedAt` on insert, and a stamp copied into a DateTime field reads back equal: the stamp
     itself does not change.
   - The rounding of a value written to a Time or DateTime column does not change (corpus:"LT P130 Date Filters"
     `BT_DateTimeAndTime_MillisecondsAfterWrite`, `RH_TimeKey_Milliseconds_ModifyRenameDelete`).
   - `ALRUNNER_REAL_CLOCK=1` keeps its meaning; the catch-up offset is added on top of the wall clock as before.
6. **What does not match BC, and why it is accepted.** On BC whether a read right after a write is on the grid depends on the
   wall clock; here it depends on the run seed. The share is about two thirds instead of BC's 55 to 80 % (70 % if the
   millisecond is uniform). A test that compares an unsaved clock value with a stored one (the test bug of issue 6524) fails
   here in most runs, as on BC, and a failing seed can be repeated.
7. **Options not chosen.** Leave the clock on the stamp: hides the bug of issue 6524 in every run. Land 1 ms past the stamp
   after every write: shows the bug in every run, more often than BC does.
8. **Tests.** `crates/al-vm/tests/store/hostvalues.rs`: the reporter's repro (20 samples; at least one Time and one DateTime
   come back changed) and 3000 reads right after a write with a fixed seed (share off the grid between 62 and 71 %, the same
   values for the same seed, other values for another seed).

## Amendment: the run clock starts at 12:34:56.789 UTC of the day (2026-11-15)

### Status: Accepted (owner, 2026-11-15)

1. **The host instant is 12:34:56.789 UTC of the UTC day the run first reads the clock**, not 12:00:00.000 (item 1 of the
   2026-10-19 amendment). One constant owns it: `RUN_CLOCK_TIME_OF_DAY` in `al-testrun/src/host.rs`, read by
   `run_clock_start` and by the stability mode's `clock.timeOfDay` default (ADR-058). Everything else of the 2026-10-19
   amendment holds: the date stays the wall clock's, the time of day is the same in every run, a kept install baseline
   starts where its run started, and `ALRUNNER_REAL_CLOCK=1` is unchanged. Stepping (1 ms per read, n ms per `Sleep(n)`)
   and the catch-up rules of the later amendments do not change.
   (The day and the kept baseline's start are replaced by the amendment of 2026-11-22 below, Accepted (owner,
   2026-11-22).)
2. **Why.** Noon is a value test authors write as a constant. A test that compares `Time` with `120000T` passed in every
   run here, while on BC it passes only when the test runs at noon (al-runner issue 8161, found by mutation testing). A
   time with odd seconds and milliseconds is one no test writes by chance, so such a test now fails here as it does on BC
   nearly every time.
3. **Time zones.** A local time of day from this start keeps the UTC date for offsets from UTC-12:34 to UTC+11:25
   (noon kept it from UTC-12:00 to UTC+11:59). An offset from UTC+11:30 to UTC+11:59 now reads the next day where noon read
   the same day. The deterministic host of the unit tests (`al-host`, 2024-01-15T12:00:00Z) is a separate value and is not
   changed.
4. **What does not match BC.** The same as before: BC's `Time` is the wall clock. No corpus case depends on the start
   (the corpus harness starts each oracle codeunit's clock at its suite timestamp).

## Amendment: the run clock begins once per run (2026-11-22, issue 8457)

### Status: Accepted (owner, 2026-11-22)

1. **The host instant is 12:34:56.789 UTC of the UTC day the run begins** (`al-testrun` `RunClock::begin`), fixed for
   the whole run: every session of the run, the install baseline's key and its file read that one value. A run is one
   command-line invocation, or one request of `al-runner serve`. A server kept past midnight begins its next request on
   the new day, as a new server would, and a request that runs across midnight keeps the day it began.
2. **What this replaces.** "Fixed at the first read of a run" (decision 1), "the UTC day the run first reads the
   clock" (item 1 of the 2026-10-19 and 2026-11-15 amendments) and "a kept install baseline starts where its run
   started" (the same items). The start was one value per process, set at the process's first clock read, so a server
   kept past midnight answered `Today`, `WorkDate` and `CurrentDateTime` with the day of its first request, and a
   baseline file could carry that day to another process (issue 8457). A run no longer moves its clock to the instant
   of a kept baseline: it takes the baseline only when the baseline's instant equals its own start (ADR-022, amendment
   of 2026-11-22).
3. **Where one run runs its program more than once** (the strict second pass, a narrowing redo, the variants of a
   stability run), the clock is begun once and passed on, so every pass sees the same start.
4. **`ALRUNNER_REAL_CLOCK=1`** is read when the run begins, not at each read. Its meaning is unchanged.
5. **What does not change.** The time of day (`RUN_CLOCK_TIME_OF_DAY`), the date of the wall clock, stepping (1 ms per
   read, n ms per `Sleep(n)`) and the catch-up rules. Within one UTC day every run starts at the same instant as before;
   the answers differ only when midnight passes between a process's first clock read and a later run in it, or
   between the start of a run and its first clock read.
6. **Tests.** `crates/al-testrun/tests/run_clock_day.rs`: a process whose earlier run began yesterday answers today as a
   fresh process does; a baseline file a kept process wrote today holds today's instant; three requests of one server,
   the first begun yesterday.

## Amendment: a codeunit that starts from what another left starts no earlier than its last stamp (2026-12-11)

Accepted by supervisor, 2026-12-18.
Stamps stay strictly increasing over the codeunits that carry data (item 4 above, "later than"): `Session::restore_baseline` of a
baseline that a test codeunit left (`Baseline::codeunit_left`) keeps its last stamp and moves the clock up to it. A baseline of
install code keeps the clamp (the install's Sleep calls moved its clock ahead). Pin: the case DLW_G1B_AfterDisabledA of the corpus bump 1210
(LgnDisabledLoginWrites.al:470-493). Tests: `a_session_that_starts_from_what_a_codeunit_left_starts_no_earlier_than_its_last_stamp`, `a_baseline_install_code_left_does_not_move_the_start_of_the_next_session`, `a_session_that_takes_over_no_codeunit_data_keeps_its_start_time`, `a_restored_session_does_not_stamp_ahead_of_the_clock`.

## Amendment: a corpus codeunit starts at the run clock's time of day of its oracle day (2026-12-23, issue 11268)

### Status: Accepted (2026-12-23)

1. **The clock of a corpus codeunit starts at 12:34:56.789 UTC of the UTC day real BC ran its suite**
   (`RunOptions::codeunit_clock`, by `run_clock_start`, the one owner of the time of day). Before, it started at the second
   the oracle's JUnit `timestamp` names. This replaces the words in brackets of item 4 of the 2026-11-15 amendment.
2. **Why the day stays.** The oracle holds values derived from `Today` on the day BC ran.
3. **Why the second goes.** It says when BC's queue reached the codeunit. It is not part of the test, and item 4 of the
   2026-11-15 amendment already says that no corpus case depends on the start. The second made every session's clock, and
   with it the login key of ADR-073, another one: 590 sessions of the record area had 368 clock starts and 368 keys, while
   every session counter (row version, Guid draws, clock draws) was the same in all of them.
4. **What does not change.** A run without an oracle (`al-runner`), the day, stepping, and the catch-up rules.
5. **A second reason: install code and tests stay on one day.** A corpus codeunit starts at 12:34:56.789 also because
   the install lead of 12 hours then stays on the same day. The install clock rule of 2026-12-21 (issue 11009: install code runs on the
   run clock minus 12 hours) is not built yet. It holds with this start: 12 hours before 12:34:56.789 is 00:34:56.789 of the
   same day. Keep it so when the rule is built. With the oracle's second, a suite BC ran before noon would have had its
   install time on the previous day. The design of that rule assumes one run start for the install code and the tests; a
   corpus codeunit on another day than the run is not covered by it (that was so before this amendment). Test: `twelve_hours_before_a_codeunit_clock_is_the_same_day`.
6. **Evidence:** full corpus on BC 29 (all passes), one run each, user instructions. As CI runs it (replay on, 4000 starts):
   main's clock start 3,822 G, this one 1,951 G (-49 %). Replay off: 5,641 G and 5,643 G. Outcomes and failure texts of the
   main app (50,489 tests) and of the seven other apps: 0 differ between the old and the new clock start, and 0 between
   replay off and on. BC 27, 28 and 29: 0 differ against the reports of main's CI run (main app). Check mode on BC 29
   (`ALRUNNER_LOGIN_REPLAY_CHECK=1`): 5,605 replays compared with their run, 0 differ. On `--area record` (590 sessions):
   750.5 G off, 398.4 G on (-47 %). Test: `test_codeunits_the_oracle_ran_at_other_times_of_one_day_share_a_start`.

## Amendment: install code logs in before the test session (2026-12-24, issue 11009)

### Status: Accepted (2026-12-24)

### What changed

1. Install code logs in 1 hour (`INSTALL_LEAD_MS`) before the session that runs the tests. It does not log in before a
   stamp that the data already holds.
2. After the install code, the test session logs in where it was made: at the run clock's start.
3. Install code that runs longer than the lead moves the login and the clock of the tests later, by whole steps of 1 hour.
   The run prints one line that says so. A baseline records when its install code ended (`Baseline::install_end`), so a
   restored session and a codeunit that starts from what another codeunit left shift the same way.
4. In a run over an oracle (`RunOptions::clock_starts`) the install code belongs to the start of the earliest codeunit:
   12:34:56.789 of the earliest day the oracle names, not the second BC ran that suite at. So install rows are older than
   every test session. A codeunit the oracle does not name starts there too, on the day of the install code, and not on the
   day of the run: a row in which install code stored `Today` holds that codeunit's `Today`, as in a run without an
   oracle. When an oracle run went over midnight, the codeunits of the second day read a later `Today` than the install
   code, as they did on Business Central.
5. `SystemCreatedAt` and `SystemModifiedAt` of a row that install code wrote are refused only where the run order of the
   install routines is not pinned (unknown, or resting on an assumption). `SystemRowVersion` keeps the earlier rule:
   refused for every app with two or more install routines in one part.
6. This replaces one sentence of the amendment of 2026-12-11: a baseline that install code left keeps the clamp on its
   last stamp, but it now moves the start of the next session when the install code ran longer than the lead.

### Why

On Business Central an app is installed before the session that runs its tests logs in (assumption `install-logs-in-before-tests`, corpus PR 2395). Before this change, install rows could be as new as the test session or newer. Tests that compare the stamps of
install rows with their own session were refused or failed.

### Measured install times

Time on the session clock, BC 29.0.54011.56262, 2026-12-24:

| Run | Install phase |
|---|---|
| Corpus app | 21.3 s |
| Microsoft Tests-SCM | 2.3 s |
| Microsoft Tests-ERM | 2.3 s |
| Legacy lane, which builds the demo company | 289.0 s |

If a later run measures an install phase above 30 minutes, look at the 1 hour lead again.

1 hour leaves room above the longest run. It also stays on the day of the session for a start at 12:34:56 and for the
earliest start of the corpus runs on Business Central (08:03).

### Price

A run whose install code takes longer than 1 hour on the session clock (in practice: long `Sleep` calls) does not start
its tests at 12:34:56.789.

### Rejected

Running the install code again with a longer lead: it doubles the install time, and a session that runs the install code
itself cannot do it.
