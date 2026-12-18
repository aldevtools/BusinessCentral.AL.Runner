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

## Amendment: a codeunit that starts from what another left starts no earlier than its clock (2026-12-11, revised 2026-12-17)

Decided without owner review (orchestrator call of 2026-12-11, recorded in `docs/owner-review.md`; revert if you see it as a clock-semantics change).
Real BC never has the clock behind carried data: every value a later codeunit reads from an earlier one (a row's SystemCreatedAt, a time
in a table row, in IsolatedStorage or in a SingleInstance codeunit, the time after the earlier codeunit's last `Sleep`, `Today`) is not after its
own `CurrentDateTime` or `Today`, and `Sleep` moves the clock by at least its duration (corpus pull request 2364, CarryClock.al, local BC 27.5, 28.5, 29.0).
So `Baseline::clock_at` holds the instant the earlier session's clock had reached, and `Session::restore_baseline` starts the clock no earlier
than it and keeps the last stamp. Only the carries the probe measured set it: the hub's Disabled carry (`carry_disabled`) and the OnRun carry under runner
130450 (`left_after_tests`). The SingleInstance codeunits the walk moves on to the next codeunit (`MovedSingles`) carry the clock the same way, on every route but the two
below, so the hub with Codeunit or Function isolation gets it too (CCK Hub Cu B, CCK Hub Fn B). Every other baseline keeps the clamp of item 4: an install baseline
(its `Sleep` calls moved its clock ahead), a test runner of our own with `TestIsolation = Disabled` (not measurable in the corpus CI) and the discovery pass, a real midnight crossing (only "Today is not before the earlier Today" is measured).
The OnRun carry reads the clock when the codeunit's tests end, after their last `Sleep`; the SingleInstance walk carries it only from a session that holds a single instance. A session whose clock the carry moved marks the assumption `carried-clock-not-behind` where AL code reads the clock (`Today`, `Time`, `CurrentDateTime`, the .NET clock members), not on a system stamp or an internal reading: a later codeunit that reads no clock stays a clean pass. The pin of the stamp shape
is the case DLW_G1B_AfterDisabledA of the corpus bump 1210 (LgnDisabledLoginWrites.al:470-493). Test:
`a_session_that_starts_from_data_a_carry_left_starts_no_earlier_than_its_clock`.
