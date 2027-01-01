//! The call of a test codeunit's OnRun (`call_test_onrun`), and the second run of it. BC's runner 130450 runs OnRun twice,
//! and the tests find what the second run did (`runs_twice`; runner issue 12196). We run it once, except for a codeunit
//! that one run does not answer for (`carry_after.rs` `After::one_run`, [`pass`]): [`serve`] runs that one again from what
//! its first OnRun left (`ended`, `take_left`), and its tests get the results of that run. What later codeunits find comes
//! from the first run ([`OnRunEnd::undo_tests`]), except the number sequences: both runs count ([`count_second`]).

use super::carry_after::{After, Refused};
use super::corpus::observed_detail;
use super::*;

/// Which run of its OnRun the run of a test codeunit holds.
#[derive(Clone, Copy, Default, PartialEq, Eq)]
pub(super) enum OnRunPass {
    /// The only one: every codeunit that can not need a second one ([`pass`]).
    #[default]
    Only,
    /// BC's first run. What it leaves is kept ([`take_left`]).
    First,
    /// BC's second run: it starts from what the first left ([`serve`]).
    Second,
}

thread_local! {
    /// What the OnRun of the last run on this thread left, when that run was [`OnRunPass::First`]; taken right after the
    /// run. A baseline holds `Rc`s and stays on its thread, while a `UnitResult` goes from a worker thread to the caller
    /// (as `run.rs` `CARRIED`).
    static ONRUN_LEFT: std::cell::RefCell<Option<OnRunLeft>> = const { std::cell::RefCell::new(None) };
}

/// What the first run of OnRun left.
pub(super) struct OnRunLeft {
    pub baseline: al_vm::Baseline,
    /// What it did with the single instances; `None` without notes.
    pub singles: Option<al_vm::single_track::SingleOut>,
}

/// The call of a test codeunit's OnRun, one of the runner's steps and counted as the codeunit's own. The websocket
/// runner's discovery run of this OnRun is what the local reading of a dialog in it measured (assumption
/// `unhandled-ui-in-test-onrun`); a codeunit on the hub gets no discovery run.
pub(super) fn call_test_onrun(
    session: &mut Session,
    scratch: &Scratch,
    object: usize,
    on_run: usize,
    instance: std::rc::Rc<std::cell::RefCell<al_builtins::value::Instance>>,
) -> Result<(al_builtins::value::Value, Vec<al_builtins::value::Value>), Signal> {
    if scratch.onrun_pass == OnRunPass::Second {
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::TestCodeunitOnrunSecondRun);
    }
    session.in_counted_runner_step(|s| {
        if scratch.driver == TestDriver::BcLinux && !scratch.hub {
            s.in_test_onrun(|s| s.call(object, on_run, instance, Vec::new()))
        } else {
            // Where a NumberSequence.Insert and its Commit ran decides what the next codeunit finds (`numbers_taken.rs`).
            s.at_sequence_site(al_vm::SequenceSite::OnRun, |s| {
                s.call(object, on_run, instance, Vec::new())
            })
        }
    })
}

/// Whether BC runs the OnRun of test codeunit `oi` twice, and its tests find what the second run did: runner 130450
/// does, the TestRunnerHub runs it once (corpus PR 2941, content commit b2e47712b7d6, OnRunIsoRerunCarry.al:17-20). Which
/// of the two BC runs a codeunit on follows from its handlers and TestPermissions alone, not from the isolation it declares.
pub(super) fn runs_twice(lowered: &Lowered, oi: usize) -> bool {
    let mut routines = lowered.program.objects[oi].routines.iter();
    routines.any(|r| r.is_trigger && r.name.eq_ignore_ascii_case("OnRun"))
        && !super::corpus::on_hub(lowered, oi, false, true)
}

/// How things were as the OnRun of a test codeunit ran to its end ([`ended`]).
pub(super) struct OnRunEnd {
    /// The rollbacks the session had made (`Session::rollbacks_made`).
    pub rollbacks: u64,
    /// The isolated storage the first run of OnRun left.
    isolated: al_vm::IsolatedLeft,
    /// The tables and number sequences as the first run of OnRun left them.
    lasting: al_vm::LastingMark,
}

/// The [`OnRunEnd`] of the run whose tests just ended, for the rule of what later codeunits find. `None`, and main's
/// answer for them, when something other than a test changed isolated storage after OnRun (a data source: whether BC
/// rolls that back is not measured, so [`OnRunEnd::undo_tests`] must not), or when a test read (`Get`, `Contains`) an isolated storage key that OnRun changed and the tests left a
/// changed table or number sequence: the test found the value of the first run, BC's that of the second (runner issue
/// 12196), so what it left can differ from BC's.
pub(super) fn served_end<'a>(session: &mut Session, scratch: &'a Scratch) -> Option<&'a OnRunEnd> {
    scratch.onrun_end.as_ref().filter(|end| {
        !session.isolated_changed_outside_tests_since(&end.isolated)
            && !(scratch.per_test.tests_read(&end.isolated.changed()) && session.lasting_changed_since(&end.lasting))
    })
}

impl OnRunEnd {
    /// On runner 130450 BC rolls back every change a test makes to isolated storage, whether the test passes or fails, with
    /// or without a Commit (assumption `disabled-test-isolated-key-next-codeunit`; corpus PR 2941, OnRunIsoSeqCarry.al:27).
    /// Puts the isolated storage of a codeunit under RequiredTestIsolation = Disabled back to what OnRun left, and with it
    /// what the codeunit changed (`storage`) and what it can have changed otherwise than BC (`changeable`). Returns the keys
    /// that its tests changed or can have changed: a later call that names one rests on this.
    pub(super) fn undo_tests(
        &self,
        session: &mut Session,
        start: &al_vm::Baseline,
        storage: &mut al_vm::StorageSet,
        changeable: &mut al_vm::StorageKinds,
    ) -> al_vm::IsoScope {
        session.restore_isolated(&self.isolated);
        let left = session.storage_set_differ(start);
        let isolated = al_vm::StorageKind::IsolatedStorage;
        *changeable = changeable.without(isolated);
        storage.kinds = storage.kinds.without(isolated) | left.kinds.without(al_vm::StorageKind::Sequences);
        std::mem::replace(&mut storage.iso, left.iso)
    }
}

/// The OnRun of a test codeunit ran to its end and what it wrote is committed (`run.rs`). `skipped`: the install routines
/// that could not run; `plain`: no step of the codeunit before OnRun was refused, so what OnRun left is BC's.
pub(super) fn ended(session: &mut Session, scratch: &mut Scratch, skipped: &[al_vm::SkippedInstall], plain: bool) {
    scratch.onrun_end = (plain && scratch.runner.is_none()).then(|| OnRunEnd {
        rollbacks: session.rollbacks_made(),
        isolated: session.isolated_left(),
        lasting: session.lasting_mark(),
    });
    if scratch.onrun_pass == OnRunPass::First && plain {
        let mut left = session.capture_baseline();
        // The install code already ran for this state (as `run.rs` `carry_disabled`).
        left.workspace_installs = Some(skipped.to_vec());
        ONRUN_LEFT.set(Some(OnRunLeft {
            baseline: left,
            singles: session.single_out(),
        }));
    }
}

/// What the OnRun of the [`OnRunPass::First`] run that just ended on this thread left. `None` when it did not run to its end.
pub(super) fn take_left() -> Option<OnRunLeft> {
    ONRUN_LEFT.take()
}

/// The pass of the run of `u` that starts from what earlier codeunits left (`after`). A codeunit gets a second run only
/// under runner 130450 itself: BcContainerHelper's driver ran OnRun in a discovery pass before, and a test runner codeunit
/// of the app calls it on its own. Every other codeunit keeps the refusal of its one run. The isolation the codeunit
/// declares does not matter (assumption `test-codeunit-onrun-second-run`).
pub(super) fn pass(u: &Unit, after: Option<&After>) -> OnRunPass {
    let own_runner = u.driver == TestDriver::BcLinux && u.runner.is_none();
    match own_runner && after.is_some_and(After::may_need_second) {
        true => OnRunPass::First,
        false => OnRunPass::Only,
    }
}

/// What a second run of a codeunit takes besides the data it starts from.
pub(super) struct Rerun<'a> {
    pub engine: &'a Arc<Engine>,
    pub lowered: &'a Lowered,
    pub unit: &'a Unit,
    pub limit: Option<std::time::Duration>,
    /// Note where each test ended in `details` (`--explain`).
    pub trace: bool,
    /// The second run starts with other single instances than the first (`onrun_held.rs`): every test takes its result.
    pub held: bool,
    /// The default order: what the single instances of this codeunit's BC session hold is not followed (`onrun_held.rs`).
    pub earlier: Option<super::onrun_held::Earlier<'a>>,
    pub details: &'a mut Details,
}

/// `--explain`: the detail of each test, by suite, codeunit id and lowercase test name.
pub(super) type Details = std::collections::HashMap<(usize, u32, String), explain::TestDetail>;

impl Rerun<'_> {
    /// The run again of a codeunit outside the carry chain, from `start`, what the chain left (`after`), with a second run
    /// of its OnRun where it needs one. It is the run reported, so `--explain` names its sites.
    pub(super) fn after(self, after: &After, start: Option<&al_vm::Baseline>) -> UnitResult {
        let mut unit = self.unit.clone();
        unit.onrun_pass = pass(&unit, Some(after));
        let mut observe = |name: &str, _: &Outcome, seen: &run::Observed| {
            let key = (unit.si, unit.id, name.to_lowercase());
            self.details.insert(key, observed_detail(self.lowered, seen));
        };
        let observe: Option<&mut Observer> = self.trace.then_some(&mut observe);
        let mut r = run_unit(self.engine, self.lowered, start, &unit, observe, self.limit);
        let left = take_left().map(|l| l.baseline);
        let served = serve(after, &mut r, left, &|_| false, Rerun { unit: &unit, ..self });
        if let (Some(refused), Ok(done)) = (served.refused, &mut r.result) {
            refused.apply(&mut done.0);
        }
        r
    }

    /// Runs the codeunit from `state` in a new session and gives back what [`Rerun::details`] gets for the tests that take
    /// their result from it, and what it left. Of that only the number sequences reach a later codeunit ([`count_second`]),
    /// not the writes a stopped run notes; in the sequential walk its single instances do too (`run.rs` `LANE_SINGLES`).
    fn run(&self, state: &al_vm::Baseline) -> (UnitResult, Details, Option<run::Carried>) {
        let mut unit = self.unit.clone();
        unit.onrun_pass = OnRunPass::Second;
        let mut details = Details::new();
        let mut observe = |name: &str, _: &Outcome, seen: &run::Observed| {
            let key = (unit.si, unit.id, name.to_lowercase());
            details.insert(key, observed_detail(self.lowered, seen));
        };
        let observe: Option<&mut Observer> = self.trace.then_some(&mut observe);
        let carried = run::CARRIED.take();
        let stopped = not_run_link::STOPPED.take();
        let ran = run_unit(self.engine, self.lowered, Some(state), &unit, observe, self.limit);
        let mut second = run::CARRIED.replace(carried);
        not_run_link::STOPPED.set(stopped);
        // It left the state it started from.
        if let Some(second) = second.as_mut().filter(|s| s.baseline.is_none()) {
            second.baseline = Some(state.clone());
        }
        (ran, details, second)
    }
}

/// Puts the number sequences that the second run of a codeunit left into what the codeunit leaves (`left`): a
/// number is not given back, so a later codeunit counts both runs of OnRun and the tests
/// (corpus:"LT DO Reader"/R1_ReadsWhatIsLeft, 'b_seqcur' 2; assumption `test-codeunit-onrun-second-run`). Tables and
/// isolated storage stay those of the first run. `second`: [`Served::second`].
pub(super) fn count_second(left: Option<&mut run::Carried>, second: Option<(run::Carried, al_vm::Baseline)>) {
    let (Some(left), Some((second, start))) = (left, second) else {
        return;
    };
    let (Some(ours), Some(theirs)) = (left.baseline.as_mut(), &second.baseline) else {
        return;
    };
    let differ = ours.take_sequences(theirs, &start);
    let sequences = al_vm::StorageKinds::only(al_vm::StorageKind::Sequences);
    let named = |names| al_vm::StorageSet::new(sequences, al_vm::SeqScope::Keys(names), Default::default());
    if !differ.is_empty() {
        left.as_started = false;
        left.storage.merge(&named(differ));
    }
    if second.unpinned.kinds.contains(al_vm::StorageKind::Sequences) {
        left.unpinned.merge(&al_vm::StorageSet::new(
            sequences,
            second.unpinned.seq,
            Default::default(),
        ));
        left.storage_why = left.storage_why.take().or(second.storage_why);
    }
    left.followed.extend(second.followed);
}

/// How a run after an earlier codeunit is judged ([`serve`]).
pub(super) struct Served<'a> {
    /// The tests that stay refused.
    pub refused: Option<Refused<'a>>,
    /// What BC's run of it did is known: one run of OnRun answers for every test (`After::one_run`), or a second one ran to
    /// its end and neither named isolated storage an earlier codeunit changed (`After::named_changed`).
    pub run_known: bool,
    /// What the second run left, and the state it began from ([`count_second`]).
    pub second: Option<(run::Carried, al_vm::Baseline)>,
    /// What its OnRun did to isolated storage is known for later codeunits (`After::onrun_known`). Not when a second run
    /// is needed and did not run to its end.
    pub onrun_known: bool,
}

/// Whether a second run can answer for tests of run `r` that its one OnRun does not answer for: there are some, and no other
/// reason (`whole` as in [`serve`]) refuses every test.
pub(super) fn second_can_answer(after: &After, r: &UnitResult, whole: &dyn Fn(&UnitResult) -> bool) -> bool {
    after.one_run(r).is_some() && !matches!(after.refused(r), Some(Refused::All(_))) && !whole(r)
}

/// Judges run `r` of a codeunit that comes after what `after` describes, and gives the tests that one run of OnRun does not
/// answer for BC's result: that of a second run from `left`, what the OnRun of `r` left ([`take_left`]). `whole`: whether
/// a run is refused as a whole for a reason `after` does not hold. Without `left`, after a second OnRun that did not run to
/// its end, when the second run has other tests (a data source that reads what OnRun wrote), or in the default order when a
/// run read a single instance global that an earlier codeunit can write ([`Rerun::earlier`]), those tests stay refused.
pub(super) fn serve<'a>(
    after: &'a After,
    r: &mut UnitResult,
    left: Option<al_vm::Baseline>,
    whole: &dyn Fn(&UnitResult) -> bool,
    rerun: Rerun,
) -> Served<'a> {
    let other = after.refused(r);
    let known = after.onrun_known(r);
    let Some(one) = after.one_run(r) else {
        return Served {
            refused: other,
            run_known: true,
            second: None,
            onrun_known: known,
        };
    };
    let left = left.filter(|_| second_can_answer(after, r, whole));
    let stays = match other {
        Some(other) if other.first() < one.first() => other,
        _ => one,
    };
    let stop = |refused| Served {
        refused: Some(refused),
        run_known: false,
        second: None,
        onrun_known: false,
    };
    let Some(left) = left else { return stop(stays) };
    let (second, details, second_left) = rerun.run(&left);
    let other_singles = |e: super::onrun_held::Earlier| e.can_write_what(rerun.engine, [r, &second]);
    if !same_tests_after_onrun(r, &second) || whole(&second) || rerun.earlier.is_some_and(other_singles) {
        return stop(stays);
    }
    // The tests before the first one refused have the answer of their one run, unless it found other single instances.
    let first = if rerun.held { 0 } else { stays.first() };
    let refused = after
        .refused(&second)
        .map(|still| Refused::From(still.first().max(first), still.why()));
    let replaced = replace_rows(r, second, first, rerun.held);
    let of_replaced = |key: &(usize, u32, String)| replaced.iter().any(|name| name.to_lowercase() == key.2);
    let unit = (rerun.unit.si, rerun.unit.id);
    rerun
        .details
        .retain(|key, _| (key.0, key.1) != unit || !of_replaced(key));
    rerun
        .details
        .extend(details.into_iter().filter(|(key, _)| of_replaced(key)));
    Served {
        refused,
        // `r` holds the calls of both runs now.
        run_known: !after.named_changed(r),
        second: second_left.map(|second| (second, left)),
        onrun_known: known,
    }
}

/// Whether the OnRun of the second run ran to its end and its tests are those of run `r`.
fn same_tests_after_onrun(r: &UnitResult, second: &UnitResult) -> bool {
    let (Ok(done), Ok(second)) = (&r.result, &second.result) else {
        return false;
    };
    second.5.onrun_end.is_some() && done.0.iter().map(|(t, _)| t).eq(second.0.iter().map(|(t, _)| t))
}

/// Gives the tests of run `r` from index `first` on what they did in the run `second`, and returns their names. A test that
/// passes in both runs keeps its first result: it does not rest on the second OnRun. What `r` holds for the codeunit as a
/// whole stays, for the later codeunits; what it read counts for both runs. `held`: what the second run did with the single
/// instances, and how it ended, counts for the later codeunits ([`Rerun::held`]).
fn replace_rows(r: &mut UnitResult, second: UnitResult, first: usize, held: bool) -> BTreeSet<String> {
    let mut replaced = BTreeSet::new();
    r.took += second.took;
    r.sidecar_start += second.sidecar_start;
    let (Ok(done), Ok(mut second)) = (&mut r.result, second.result) else {
        return replaced;
    };
    if held {
        done.5.singles_out = second.5.singles_out.take();
        done.5.refused_mid_run |= second.5.refused_mid_run;
        done.5.test_panicked |= second.5.test_panicked;
    }
    for (row, again) in done.0.iter_mut().zip(second.0).skip(first) {
        if !matches!((&row.1, &again.1), (Outcome::Pass, Outcome::Pass)) {
            replaced.insert(again.0.clone());
            *row = again;
        }
    }
    take_rows(&mut done.1, second.1, &replaced);
    take_rows(&mut done.2, second.2, &replaced);
    take_rows(&mut done.3, second.3, &replaced);
    take_rows(&mut done.4, second.4, &replaced);
    done.5.take_tests(second.5, &replaced);
    replaced
}

/// Takes the entries of `rows` for the tests `names` from `second`.
pub(super) fn take_rows<T>(rows: &mut Vec<(String, T)>, second: Vec<(String, T)>, names: &BTreeSet<String>) {
    rows.retain(|(name, _)| !names.contains(name));
    rows.extend(second.into_iter().filter(|(name, _)| names.contains(name)));
}
