//! What a test codeunit under runner 130450 leaves for the later codeunits besides what its OnRun trigger wrote: the numbers
//! its tests took from older number sequences. The codeunit's rollback does not give them back, while it drops the tests'
//! new sequences and their isolated storage writes (testlibraries the file header of corpus:"LT Y35 A0 Prepare",
//! C302_B2_TestWritesStorage corpus:"LT Y35 B2 Reads Test"/C302_B2_TestWritesStorage). And in the walk of one BC session
//! the AutoIncrement counters its tests moved up (`counters_start`, `counters_left`; corpus:"LT AIL Next"/
//! Append_NextCodeunit_KeyFollowsThePreviousCodeunit).

use super::run::{CARRIED, Carried};

/// What the `OnRun` trigger of a codeunit under runner 130450 left, right after it ran (`run.rs`): `start` is the state
/// captured before it, `baseline` the one the codeunit's session started from, and `changes_from` the store's change
/// counter before OnRun. OnRun ran outside the codeunit isolation: the later codeunits start from what it left, committed
/// and open, whatever the tests do (corpus:"LT RQ Codeunit B"/RQ_C11_NextCodeunitSees #else).
pub(super) fn onrun_left(
    session: &mut al_vm::Session,
    start: &al_vm::Baseline,
    baseline: Option<&al_vm::Baseline>,
    skipped_installs: &[al_vm::SkippedInstall],
    changes_from: u64,
) -> Carried {
    let everything = session.storage_or_sequences_differ(start);
    let as_started = baseline.is_some_and(|b| {
        b.workspace_installs.as_deref() == Some(skipped_installs) && session.holds_what_it_started_from(b)
    });
    let mut left = session.capture_baseline();
    left.workspace_installs = Some(skipped_installs.to_vec());
    // The rows OnRun wrote are in the session company only.
    left.install_rows = Some(session.install_rows());
    Carried {
        baseline: Some(left),
        tables: session.store_mut().tables_changed_since(changes_from),
        unfinished: None,
        unknown: Default::default(),
        unbounded: false,
        storage_by_reach: false,
        // Isolated storage and number sequences carry as the rows do, committed and open
        // (corpus:"LT Y35 B1 Reads OnRun"/C301_B1_OnRunCommittedStorage,
        // corpus:"LT Y35 B1 Reads OnRun"/C301_B1_OnRunSequences, corpus:"LT Y35 B1 Reads OnRun"/C301_B1_OnRunOpenWrites): a later codeunit whose reach can touch them
        // starts from this baseline (`corpus.rs`, `Carried::everything`).
        storage_why: None,
        everything,
        after_refused: None,
        as_started,
    }
}

/// Sets [`CARRIED`] to what the codeunit leaves ([`left_after_tests`], with the AutoIncrement counters its tests moved,
/// [`with_counters`]), when it leaves something known. `given`: the state its session started from.
pub(super) fn carry_left(
    session: &al_vm::Session,
    obj: &al_ir::Object,
    onrun_left: Option<Carried>,
    start: Option<al_vm::Baseline>,
    (given, counters): (Option<&al_vm::Baseline>, Option<al_vm::AutoIncrementCounters>),
    skipped_installs: &[al_vm::SkippedInstall],
) {
    let has_onrun = has_onrun(obj);
    let left = left_after_tests(session, obj, onrun_left, start, skipped_installs);
    if let Some(left) = with_counters(left, has_onrun, given, counters) {
        CARRIED.with(|c| *c.borrow_mut() = Some(left));
    }
}

/// A session opened the company: it takes the AutoIncrement counters the test codeunit before left
/// (`Baseline::auto_increment_left` of `given`, the state it started from). BC runs the login once in the session of a
/// walk (AutoIncrementAfterLogin.al:499-507 "login calls in the session" 1), and the runner runs it again for each
/// codeunit on the data the first login ran on, so its rows take the keys BC's one login took; the counters the earlier
/// tests moved come after it, as the single instances do (`run.rs` `start_singles`). Returns the counters from which
/// [`counters_left`] measures what this codeunit's tests moved, for a codeunit of the shape the pin measures: a member
/// of the walk of one BC session (`in_walk`) under Codeunit isolation (corpus:"LT AIL First", corpus:"LT AIL Next": no
/// isolation property, runner 130450). Under Function isolation: not measured, main's result (nothing carried).
pub(super) fn counters_start(
    session: &mut al_vm::Session,
    given: Option<&al_vm::Baseline>,
    in_walk: bool,
    isolation: super::TestIsolation,
) -> Option<al_vm::AutoIncrementCounters> {
    if let Some(left) = given.and_then(|b| b.auto_increment_left.as_ref()) {
        session.raise_auto_increment_counters(left);
    }
    (in_walk && isolation == super::TestIsolation::Codeunit).then(|| session.auto_increment_counters())
}

/// The session's AutoIncrement counters at the codeunit's end, when a test moved one up since `from`
/// ([`counters_start`]): the rollback of the tests does not give them back, and the next test codeunit goes on from
/// them (AutoIncrementAfterLogin.al:22-24 "between test codeunits (nothing resets the counter: rolled back inserts,
/// asserterror and failed tests included)", :499-507).
pub(super) fn counters_left(
    session: &al_vm::Session,
    from: Option<al_vm::AutoIncrementCounters>,
) -> Option<al_vm::AutoIncrementCounters> {
    let from = from?;
    session
        .auto_increment_moved_up_since(&from)
        .then(|| session.auto_increment_counters())
}

/// `left` with the counters the codeunit's tests moved ([`counters_left`]) on the state it leaves. A codeunit that
/// leaves the state it was given (`baseline: None`), or one without an OnRun trigger that leaves nothing else, leaves a
/// copy of `given` with them: the store and the counters there stay the ones the session's login ran on. One whose OnRun
/// did not run to its end leaves nothing known, as before.
fn with_counters(
    left: Option<Carried>,
    has_onrun: bool,
    given: Option<&al_vm::Baseline>,
    counters: Option<al_vm::AutoIncrementCounters>,
) -> Option<Carried> {
    let Some(counters) = counters else { return left };
    let mut left = match left {
        Some(left) => left,
        None if !has_onrun => Carried::nothing(),
        None => return None,
    };
    if left.baseline.is_none() {
        left.baseline = given.cloned();
    }
    match left.baseline.as_mut() {
        Some(b) => b.auto_increment_left = Some(counters),
        // No state given (a run without a baseline) and nothing else left: nothing to put them on.
        None if left.tables.is_empty() && !left.everything => return None,
        None => {}
    }
    Some(left)
}

fn has_onrun(obj: &al_ir::Object) -> bool {
    (obj.routines.iter()).any(|r| r.is_trigger && r.name.eq_ignore_ascii_case("OnRun"))
}

/// What the codeunit leaves: `onrun_left`, or for a codeunit without an OnRun trigger the state it started from (`start`),
/// with the numbers its tests took. `None`: it leaves nothing known (its OnRun did not run to its end).
fn left_after_tests(
    session: &al_vm::Session,
    obj: &al_ir::Object,
    onrun_left: Option<Carried>,
    start: Option<al_vm::Baseline>,
    skipped_installs: &[al_vm::SkippedInstall],
) -> Option<Carried> {
    let has_onrun = has_onrun(obj);
    let onrun_left_was_none = onrun_left.is_none();
    let mut left = match onrun_left {
        Some(left) => left,
        None if !has_onrun => {
            // The install code already ran for this state, as for what an OnRun left (`run.rs`).
            let mut baseline = start?;
            baseline.workspace_installs = Some(skipped_installs.to_vec());
            baseline.install_rows = Some(session.install_rows());
            Carried {
                baseline: Some(baseline),
                tables: Default::default(),
                unfinished: None,
                unknown: Default::default(),
                unbounded: false,
                storage_why: None,
                everything: false,
                storage_by_reach: false,
                after_refused: None,
                as_started: false,
            }
        }
        None => return None,
    };
    let Some(b) = left.baseline.as_mut() else {
        return Some(left);
    };
    match session.carry_numbers_taken(b) {
        // No number taken: a codeunit without an OnRun trigger leaves the state it was given (`baseline: None`, which the
        // chain fills with that state, `corpus.rs`), not its session's. A codeunit the baseline rule check runs on an
        // empty store would otherwise hand that store to the later codeunits.
        None if onrun_left_was_none => left.baseline = None,
        // An OnRun that left exactly the state the codeunit started from (`Carried::as_started`), and no number taken:
        // the codeunit leaves the state it was given, as one without an OnRun trigger does. A session started from it
        // starts as one started from what OnRun left (`Session::holds_what_it_started_from`), so the later codeunits see
        // the same; the carry chain can then tell that it left nothing (`chain.rs`).
        None if left.as_started => left.baseline = None,
        None => {}
        Some(true) => left.everything = true,
        Some(false) => {
            left.everything = true;
            left.storage_why.get_or_insert_with(|| {
                format!(
                    "an earlier codeunit under runner 130450, {}, deleted a number sequence it had taken numbers from \
                     or restarted: what the later codeunits see of it is not pinned",
                    obj.name
                )
            });
        }
    }
    Some(left)
}
