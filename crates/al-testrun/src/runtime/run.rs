//! Running the test codeunits of one compiled program, each test on a session of its own.
//!
//! Entry points: `run_codeunit`, `run_codeunit_isolated`, `run_codeunit_observed`,
//! `run_codeunit_core`.
use super::after_refused;
use super::al_runner::run_unit;
use super::held_login::{
    self, LoginPlan, carried_company_open, held_reads, in_own_session, later_runner_marks, login_changed_tables,
    login_once_on_hub, own_session_id, thaw_held,
};
use super::written::{ReachIndex, test_reach_facts};
use super::*;
use al_vm::group1_sessions::Part;
// What a reader of a table a skipped install holds on assumption gets (`blocked.rs` `Assumed`).
use super::Assumed::{Marked, Refused};

/// Outcomes of every `[Test]` procedure of test codeunit `object`, in order.
pub fn run_codeunit(engine: &Arc<Engine>, lowered: &Lowered, object: usize) -> Vec<(String, Outcome)> {
    run_codeunit_from(engine, lowered, object, None)
}

/// [`run_codeunit`] on a session that starts from the install baseline (ADR-013 decision 5), under
/// `TestIsolation = Codeunit`: the isolation every corpus oracle was recorded under.
pub fn run_codeunit_from(
    engine: &Arc<Engine>,
    lowered: &Lowered,
    object: usize,
    baseline: Option<&al_vm::Baseline>,
) -> Vec<(String, Outcome)> {
    run_codeunit_isolated(engine, lowered, object, baseline, TestIsolation::Codeunit)
}

/// One isolation unit (see `isolation.rs`): a test codeunit run to its end on a session of its own.
pub fn run_codeunit_isolated(
    engine: &Arc<Engine>,
    lowered: &Lowered,
    object: usize,
    baseline: Option<&al_vm::Baseline>,
    isolation: TestIsolation,
) -> Vec<(String, Outcome)> {
    run_codeunit_observed(engine, lowered, object, baseline, isolation, None)
}

/// What an observer sees of a test that has just ended.
pub struct Observed<'a> {
    /// The session.
    pub session: &'a Session,
    /// Where the error or the refusal of the test was raised from, outermost first (tracing is on when there is an observer).
    pub site: &'a [al_vm::FaultFrame],
    /// The error that failed the test.
    pub error: Option<&'a AlError>,
    /// The routine a refusal decided before the run belongs to (object, routine).
    pub refused_in: Option<(usize, usize)>,
}

impl<'a> Observed<'a> {
    /// A test that ran: the site is the session's.
    fn of_test(session: &'a Session, error: Option<&'a AlError>, refused_in: Option<(usize, usize)>) -> Self {
        let site = session.fault_site();
        Observed {
            session,
            site,
            error,
            refused_in,
        }
    }
}

/// Called with the test's name and outcome after each test of the codeunit that ran.
pub type Observer<'a> = dyn FnMut(&str, &Outcome, &Observed) + 'a;

/// [`run_codeunit_isolated`] that tells `observe` how each test ended and turns on the session's
/// fault tracing for it (`--explain`). The call is a run of its own: it begins its clock. A caller whose baseline was
/// made at another clock passes that one to [`run_codeunit_full`].
pub fn run_codeunit_observed(
    engine: &Arc<Engine>,
    lowered: &Lowered,
    object: usize,
    baseline: Option<&al_vm::Baseline>,
    isolation: TestIsolation,
    observe: Option<&mut Observer>,
) -> Vec<(String, Outcome)> {
    run_codeunit_full(
        engine,
        lowered,
        object,
        baseline,
        isolation,
        observe,
        &mut Vec::new(),
        &mut Vec::new(),
        &mut Vec::new(),
        None,
        crate::host::RunClock::begin(),
    )
}

/// [`run_codeunit_isolated`] where a test that runs longer than `limit` is stopped and not run. A run of its own, as
/// [`run_codeunit_observed`].
pub fn run_codeunit_limited(
    engine: &Arc<Engine>,
    lowered: &Lowered,
    object: usize,
    baseline: Option<&al_vm::Baseline>,
    isolation: TestIsolation,
    limit: Option<std::time::Duration>,
) -> Vec<(String, Outcome)> {
    run_codeunit_full(
        engine,
        lowered,
        object,
        baseline,
        isolation,
        None,
        &mut Vec::new(),
        &mut Vec::new(),
        &mut Vec::new(),
        limit,
        crate::host::RunClock::begin(),
    )
}

/// [`run_codeunit_full`] with each test method of the codeunit in a run of its own (as `al-runner test --test-exact`
/// for each), in declaration order: no test runs after another test of the codeunit, so none is marked
/// `ran-after-refused-step` (ADR-083) for an earlier test's refusal. For tests whose point is the result of one test,
/// not the run order. Test support: no run calls it. It is `pub` (and hidden) because the tests of `al-test-cli` and
/// `al-testkit` are other crates and `run_codeunit_core` (which it needs) stays private, like `run_codeunit_full`.
#[doc(hidden)]
pub fn run_codeunit_each_test_alone(
    engine: &Arc<Engine>,
    lowered: &Lowered,
    object: usize,
    isolation: TestIsolation,
    hits: &mut Vec<(String, Vec<Assumption>)>,
) -> Vec<(String, Outcome)> {
    let obj = &lowered.program.objects[object];
    let id = obj.id.unwrap_or(0);
    let mut out = Vec::new();
    for r in obj.routines.iter().filter(|r| is_test(r)) {
        let mut scratch = Scratch::new(crate::host::RunClock::begin());
        scratch.run_only.only = Some(Arc::new([(id, r.name.to_lowercase())].into_iter().collect()));
        out.extend(run_codeunit_core(
            engine,
            lowered,
            object,
            None,
            isolation,
            None,
            &mut Vec::new(),
            &mut Vec::new(),
            hits,
            &mut scratch,
            None,
            false,
        ));
    }
    out
}

/// The frames BC's test runner has below a test, as `SessionInformation.Callstack` shows them
/// (corpus session-system/TestSessionInformationCallstackContracts.al:89-97 and the failure texts of the
/// corpus CI on 27.5, 28.5 and 29.0, where the lines are the same). The runner's own app is
/// `Test Runner by Microsoft`; its version is the loaded app's, else the run's BC version.
///
/// The frames follow the routing of the test codeunit: one BC runs on the TestRunnerHub (`hub_leg`, `corpus.rs` `on_hub`:
/// on BC 28 and later a codeunit without `[HandlerFunctions]` and with `TestPermissions = Disabled`, or one with
/// RequiredTestIsolation Function or Disabled) shows no runner frame from BC 28 on, so the text ends at the separator
/// (corpus:"LT RF Callstack Frames Plain", every `Plain` case, BC 28.5 and 29.0; the hub adds no AL frame).
/// Every other codeunit, and on BC 27 every codeunit, runs under Microsoft's runner 130450
/// (the file header of corpus:"LT RQ Codeunit A") and shows the six frames (corpus:"LT RF Callstack Frames Handler", every case
/// on BC 27.5, 28.5 and 29.0, and corpus:"LT RF Callstack Frames Plain", every case on 27.5). A run without the corpus routing (`hub_leg` not set) shows
/// the six frames, as before the hub leg was told apart.
pub(crate) fn runner_frames(program: &al_ir::Program, engine: &Engine, hub_leg: bool) -> String {
    if hub_leg
        && engine
            .target
            .as_ref()
            .is_some_and(|t| t.has(al_version::Gate::CallStackRunnerFramesGoneFrom28))
    {
        return String::new();
    }
    let version = program
        .apps
        .iter()
        .find(|a| a.name == "Test Runner" && a.publisher == "Microsoft")
        .map(|a| a.version.clone())
        .or_else(|| {
            engine
                .target
                .as_ref()
                .map(|t| format!("{}.{}.0.0", t.bc.major, t.bc.minor))
        })
        .unwrap_or_else(|| "0.0.0.0".into());
    const FRAMES: [&str; 6] = [
        "\"Test Runner - Mgt\"(CodeUnit 130454).RunTests line 26",
        "\"Test Runner - Isol. Codeunit\"(CodeUnit 130450).OnRun(Trigger) line 4",
        "\"Test Suite Mgt.\"(CodeUnit 130456).RunTests line 2",
        "\"Test Suite Mgt.\"(CodeUnit 130456).RunSelectedTests line 35",
        "\"Test Suite Mgt.\"(CodeUnit 130456).RunNextTest line 20",
        "\"Command Line Test Tool\"(Page 130455).\"RunNextTest - OnAction\"(Trigger) line 7",
    ];
    FRAMES
        .iter()
        .map(|f| format!("{f} - Test Runner by Microsoft version {version}\\"))
        .collect()
}

/// [`run_codeunit_observed`] that also collects, for each test that failed with an AL error, the AL
/// call stack of that error as `(test name, stack)` (`GetLastErrorCallStack` form, innermost first). The sessions read
/// `clock`, the clock of the run `baseline` belongs to (ADR-045, amendment of 2026-11-22).
#[allow(clippy::too_many_arguments)]
pub fn run_codeunit_full(
    engine: &Arc<Engine>,
    lowered: &Lowered,
    object: usize,
    baseline: Option<&al_vm::Baseline>,
    isolation: TestIsolation,
    observe: Option<&mut Observer>,
    stacks: &mut Vec<(String, String)>,
    times: &mut Vec<(String, std::time::Duration)>,
    hits: &mut Vec<(String, Vec<Assumption>)>,
    limit: Option<std::time::Duration>,
    clock: crate::host::RunClock,
) -> Vec<(String, Outcome)> {
    run_codeunit_core(
        engine,
        lowered,
        object,
        baseline,
        isolation,
        observe,
        stacks,
        times,
        hits,
        &mut Scratch::new(clock),
        limit,
        false,
    )
}

/// What the test session does when it opens the company, before the codeunit's OnRun and first test: the login code that
/// sets WorkDate, then the Company Triggers subscribers and the login (`install::test_session_company_open`, under
/// RequiredTestIsolation = Disabled), committed; then the `workDate.offset` of a stability run. With it, the marks of the
/// assumptions this step relied on: they count for every test of the session (`mark_test_start_assumptions`). A session
/// whose login inputs an earlier session of the engine had takes what that login left in place of running it
/// (`login_start.rs`, al-runner issue 8211), unless the gate keeps it from the start (`login_start::run_gate`,
/// `login_start::target_gate`, each reason counted). A scratch run (`execute`) is not a test session: it opens nothing.
/// `Err`: why the codeunit is not run.
fn open_company(
    start: &Start,
    session: &mut Session,
    skipped_installs: &[al_vm::SkippedInstall],
    perturb: &crate::stability::Perturb,
    scratch: &Scratch,
    after_refusal: bool,
) -> Result<(crate::install::CompanyOpenWrites, al_builtins::assumptions::HitBits), crate::install::NotOpened> {
    let (steps, isolation) = (&start.steps, start.steps.isolation);
    if steps.execute {
        return Ok(Default::default());
    }
    // Which login the session holds, and whether what it writes is undone (`held_login::LoginPlan`).
    let held = session.login_held();
    let own_login = steps.own_session.is_some();
    let before_login = super::login_settled::Before::of(steps.lowered, session, |session| {
        others_key(steps, session, skipped_installs, scratch, after_refusal)
    });
    let login = |session: &mut Session| run_login(start, session, skipped_installs, perturb, scratch, after_refusal);
    let mut against = held_login::AgainstFresh::NotCompared;
    let (wrote, hits) = match held_login::login_plan(session, own_login, scratch.hub, isolation) {
        LoginPlan::Shared { held: shared, runner } => {
            let thawed = thaw_held(session, &shared);
            let thaws = thawed.is_some();
            if let Some((wrote, _)) = &thawed {
                against = against_fresh_login(start, session, &shared, wrote, skipped_installs, scratch, after_refusal);
            }
            let (mut wrote, hits) = match thawed {
                Some(opened) => opened,
                None => {
                    let before = session.capture_baseline();
                    // In the runner session the login runs again on the data that session's one login ran on.
                    if let Some(first) = held_login::runner_login_data(&shared, runner) {
                        let engine = session.engine.clone();
                        session.undo_login_writes(&first.thaw(Some(&engine)));
                    }
                    let (wrote, hits) = login(session)?;
                    session.undo_login_writes(&before);
                    (
                        wrote,
                        hits.with(al_builtins::assumptions::Assumption::HubDisabledLoginOnce),
                    )
                }
            };
            let changed = match runner {
                true => Default::default(),
                false => login_changed_tables(&shared, isolation, session),
            };
            wrote.held = held_reads(&shared, runner, thaws, &changed);
            (wrote, hits)
        }
        plan @ (LoginPlan::HoldRunner | LoginPlan::HoldHub) => {
            let base = session.login_base();
            let (wrote, hits) = login(session)?;
            let runner = matches!(plan, LoginPlan::HoldRunner);
            if runner {
                against = held_login::AgainstFresh::OwnLogin;
            }
            if runner || login_once_on_hub(scratch.hub, isolation, false, &wrote) {
                let image = session.login_image(&base).map_err(|not| not.reason());
                let opened = Box::new(held_login::HeldOpened::of(session, wrote.clone(), hits));
                match runner {
                    true => session.hold_runner_login(image, opened, &base),
                    false => session.hold_login(image, opened),
                }
            }
            (wrote, hits)
        }
        LoginPlan::Run => login(session)?,
    };
    session.note_login_end(wrote.partner_login.bound());
    let mut wrote = wrote;
    let hits = later_runner_marks(held.is_some(), scratch.hub_leg, isolation, hits);
    let hits = held_login::held_marks(held.as_deref(), own_login, hits, &mut wrote, against);
    let hits = hits
        | aside(|| {
            let login =
                |data: &_, as_: &_| fresh_login(start, data, Some(as_), skipped_installs, scratch, after_refusal);
            let replay = |at_point: &mut dyn FnMut(&mut Session)| {
                (scratch.installs).replay((steps.engine, steps.lowered), scratch, at_point)
            };
            before_login.settle(steps.lowered, session, &scratch.installs.logins, &replay, login)
        })?;
    // `workDate.offset` of a stability run (ADR-058): the work date the session starts with, after the login code set it;
    // a `WorkDate(d)` of the test still wins.
    if let Some(shift) = perturb.work_date {
        let day = session.work_date();
        session.set_work_date(shift.apply_day(day));
    }
    Ok((wrote, hits))
}

/// What decides what the other logins leave on the data `session` holds before its login ([`fresh_login`]). `None`: not
/// known, as single instances moved in, install code ran in the session itself, or a table is not a baseline's.
fn others_key(
    steps: &Steps,
    session: &Session,
    skipped_installs: &[al_vm::SkippedInstall],
    scratch: &Scratch,
    after_refusal: bool,
) -> Option<super::login_settled::Key> {
    if steps.moved_in || matches!(steps.installs, super::install_once::FromBaseline::NotInstalled) {
        return None;
    }
    let watched = crate::login::watched(session, steps.isolation == TestIsolation::Disabled);
    Some(super::login_settled::Key {
        data: session.baseline_origin()?,
        at: session.time_stands_at(),
        made: super::install_once::Key::of(steps.engine, scratch),
        own: steps.own_session,
        isolation: (steps.isolation, scratch.hub),
        login: crate::login::decide(steps.engine, steps.lowered, steps.object, watched, after_refusal),
        skipped: skipped_installs.to_vec(),
        after_refusal,
        numbers_unmeasured: scratch.numbers_unmeasured.clone(),
    })
}

/// `held_login::against_fresh` of `session`, which took the held login `held` from its image and noted `wrote` of it, and
/// a login of its own on the data it holds now ([`fresh_login`]), [`aside`].
fn against_fresh_login(
    start: &Start,
    session: &mut Session,
    held: &al_vm::HeldLogin,
    wrote: &crate::install::CompanyOpenWrites,
    skipped_installs: &[al_vm::SkippedInstall],
    scratch: &Scratch,
    after_refusal: bool,
) -> held_login::AgainstFresh {
    aside(|| {
        let data = session.capture_baseline();
        let fresh = fresh_login(start, &data, None, skipped_installs, scratch, after_refusal);
        held_login::against_fresh(session, held, wrote, fresh)
    })
}

/// Runs `work`, which runs other sessions on this thread. The marks of the thread and the thread-locals the session keeps
/// in step with its state (al-vm `ThreadFollows`) are as before: none of the work is the session's.
fn aside<T>(work: impl FnOnce() -> T) -> T {
    let (marks, follows) = (al_builtins::assumptions::take_hit_bits(), al_vm::ThreadFollows::now());
    let done = work();
    al_builtins::assumptions::clear_hits();
    al_builtins::assumptions::add_hit_bits(marks);
    follows.put_back();
    done
}

/// A new session on `data`, the data a session that took the held login's session state from its image starts from,
/// that runs the login of the codeunit's session itself (`held_login::against_fresh`), and what it noted; `None`: the
/// login did not end. Nothing of it reaches the run: no profile, coverage or trace, no kept login start ([`against_fresh_login`]
/// puts back the marks and the thread-locals). The instance registry of the thread (al-builtins `instance_cycles`) notes
/// the new session's instances: they are freed with it, and the thread frees its cycles at its end.
fn fresh_login(
    start: &Start,
    data: &al_vm::Baseline,
    login_as: Option<&super::login_settled::LoginAs>,
    skipped_installs: &[al_vm::SkippedInstall],
    scratch: &Scratch,
    after_refusal: bool,
) -> Option<(Session, crate::install::CompanyOpenWrites)> {
    let steps = &start.steps;
    let (host, own) = (session_host(scratch), steps.own_session);
    let (host, own) = match login_as {
        Some(login_as) => (login_as.host(host), login_as.own(own)),
        None => (host, own),
    };
    let mut fresh = session_on(steps.engine, host, own, Some(data), None);
    scratch.flags.apply(&mut fresh);
    if let Some(login_as) = login_as {
        login_as.begin(&mut fresh);
    }
    enter_test_codeunit(&mut fresh, scratch, steps.object, steps.isolation);
    started_sessions(&mut fresh, steps.lowered);
    let disabled = steps.isolation == TestIsolation::Disabled;
    let wrote = crate::install::login_work_date(steps.engine, steps.lowered, &mut fresh)
        .ok()
        .and_then(|()| {
            let open = crate::install::test_session_company_open;
            open(steps.lowered, &mut fresh, disabled, skipped_installs, after_refusal).ok()
        });
    fresh.commit_transaction();
    wrote.map(|wrote| (fresh, wrote))
}

/// The login of the test session (see [`open_company`]): replayed from a kept start, or run.
fn run_login(
    start: &Start,
    session: &mut Session,
    skipped_installs: &[al_vm::SkippedInstall],
    perturb: &crate::stability::Perturb,
    scratch: &Scratch,
    after_refusal: bool,
) -> Result<(crate::install::CompanyOpenWrites, al_builtins::assumptions::HitBits), crate::install::NotOpened> {
    let steps = &start.steps;
    let (lowered, isolation, observed, moved) = (steps.lowered, steps.isolation, steps.observed, steps.moved_in);
    let disabled = isolation == TestIsolation::Disabled;
    let engine = session.engine.clone();
    al_builtins::assumptions::clear_hits();
    let (flags, check) = (scratch.flags, scratch.flags.login_replay_check());
    // Al-runner issue 8211: what the login can read, before it runs (the key of a login start, or of the check). Only a
    // raised login can be replayed: a session whose login is not raised takes no key. A retry on a new session
    // (`Start::again`, `after_refusal`) takes its own key; the call that refused ends at `?` below unnoted, so only the
    // session that opens the company is checked or recorded.
    // The test codeunit is read by content here: `login::decide`'s answer is a field of the key (`Key::login_raise`).
    let raised = || {
        (session.test_object_by_content()).and_then(|t| {
            crate::login::raised(
                &engine,
                lowered,
                t,
                crate::login::watched(session, disabled),
                after_refusal,
            )
        })
    };
    // No key (a value with no comparable form, a row with no byte form): the session runs its login, counted below
    // when the login is raised.
    let login_raise = (check || flags.login_replay()).then(raised).flatten();
    let (key, no_key) = match (check || login_raise.is_some())
        .then(|| crate::login_replay::Key::of(session, (isolation, scratch.hub), flags, skipped_installs, login_raise))
    {
        Some(Ok(key)) => (Some(key), None),
        Some(Err(no_key)) => (None, Some(no_key)),
        None => (None, None),
    };
    let notes_code = observed || session.notes_code_run() || crate::profiling::active();
    let perturbed = *perturb != crate::stability::Perturb::default();
    let facts = crate::login_start::RunFacts {
        notes_code,
        perturbed,
        moved_in: moved,
    };
    let gate = crate::login_start::run_gate(facts);
    let replayed =
        (key.as_ref().filter(|_| !check)).and_then(|key| crate::login_start::replay(&engine, key, session, gate));
    let (wrote, hits) = match replayed {
        Some(opened) => opened,
        None => {
            // The session before the login, for a start that will be recorded or for the check: it clones the store.
            let records = |key: &&crate::login_replay::Key| {
                check || (gate.is_none() && !crate::login_start::starts(&engine).knows(key, &engine))
            };
            let base = key.as_ref().filter(records).map(|_| session.login_base());
            #[cfg(test)]
            crate::login_start::BASES.with(|b| b.set(b.get() + u32::from(base.is_some())));
            // Base Application's login code sets WorkDate when the session opens the company (`install::login_work_date`).
            // It runs before the workspace's own Company Triggers subscribers: the order of the two is not pinned
            // (docs/probes-needed.md, WorkDate row).
            crate::install::login_work_date(&engine, lowered, session)?;
            let wrote =
                crate::install::test_session_company_open(lowered, session, disabled, skipped_installs, after_refusal)?;
            session.commit_transaction();
            let hits = session.take_kept_hit_bits();
            if let (Some(no_key), true) = (&no_key, wrote.raised) {
                crate::login_start::no_key(&engine, no_key);
            }
            if let (Some(key), Some(base), true) = (key, base, wrote.raised) {
                // Without the check, a base is taken only for a start that will be recorded (`records`).
                match check {
                    true => {
                        // The check's twin: brought to its login by the steps of `Start::open`, as the replay's target
                        // is when it takes a start (`Steps::twin`). The install baseline is frozen for it only here.
                        let on = start.twin_baseline();
                        let twin = || steps.twin(scratch, on.as_ref());
                        crate::login_replay::checked(&engine, session, key, &base, &wrote, hits, gate, twin)
                    }
                    false => crate::login_start::record(&engine, key, session, &base, &wrote, hits),
                }
                #[cfg(test)]
                crate::login_replay::serve_twin(session, &base, || steps.twin(scratch, start.twin_baseline().as_ref()));
            }
            (wrote, hits)
        }
    };
    #[cfg(test)]
    crate::login_start::opened(session, &wrote, hits);
    Ok((wrote, hits))
}

/// The session enters test codeunit `object` after the install code: the settings of its isolation, and the refusal of
/// every NumberSequence call when an earlier codeunit's numbers are not known here (`Scratch::numbers_unmeasured`).
fn enter_test_codeunit(session: &mut Session, scratch: &Scratch, object: usize, isolation: TestIsolation) {
    if let Some(why) = &scratch.numbers_unmeasured {
        session.mark_numbers_unmeasured(std::rc::Rc::from(&**why));
    }
    session.mark_install_end();
    session.in_test_codeunit = true;
    session.isolation_from_hub = scratch.hub && isolation != TestIsolation::Codeunit;
    session.on_test_runner_hub = scratch.hub_leg;
    // StartSession starts a session under Disabled isolation, from the hub (corpus:"LT RQ Disabled A"/RQ_D03_StartSession, corpus:"LT RQ Disabled A"/RQ_D04_AfterStartSession) and from a runner
    // (corpus PR 735, the file header of corpus:"LT SD Isol StartSession"): refused there, as no second session is modelled.
    session.hub_disabled = isolation == TestIsolation::Disabled;
    session.set_isolation_codeunit(isolation == TestIsolation::Codeunit);
    session.enter_test_object(object);
}

/// What the sessions the codeunit starts open their company with. Only Disabled isolation starts one.
fn started_sessions(session: &mut Session, lowered: &Lowered) {
    if session.hub_disabled {
        session.set_started_open(crate::started_open::plan(lowered, &session.engine.events));
    }
}

/// Every test of the codeunit (`all`) not run, when the code that opens the company did not end (`not`). `--explain`:
/// each test shows the stack the call that did not end left from, or the subscriber refused at lowering, as a test
/// refused while it ran or before it does (al-runner issue 8142).
fn observed_not_run(
    observe: Option<&mut Observer>,
    session: &Session,
    not: &crate::install::NotOpened,
    all: impl Fn(Outcome) -> Vec<(String, Outcome)>,
) -> Vec<(String, Outcome)> {
    let refused = all(Outcome::NotRun(not.why.clone()));
    if let Some(observe) = observe {
        let seen = Observed {
            session,
            site: &not.site,
            error: None,
            refused_in: not.refused_in,
        };
        for (name, outcome) in &refused {
            observe(name, outcome, &seen);
        }
    }
    refused
}

/// The skip rests on what the runner's step ran through (its trigger, the Test Method Line rows a kept login cache
/// served): the Skipped row `accounted.rs` adds keeps those marks, noted under the method's name.
fn keep_skip_marks(hits: &mut Vec<(String, Vec<Assumption>)>, method: &str) {
    let marks = al_builtins::assumptions::take_hits();
    if !marks.is_empty() {
        hits.push((method.to_string(), marks));
    }
}

/// The end of a skipped method: what its skip decision entered and reached (trace, stubs, UI answers) belongs to the
/// Skipped row, as a test's own does.
fn skip_ended(session: &mut Session, lowered: &Lowered, scratch: &mut Scratch, name: &str) {
    session.store_mut().watch(Default::default());
    record_trace(session, lowered, scratch, name);
    scratch.take_marks(name, session);
}

/// The impact trace of the method `name` (`--affected`, ADR-050): the workspace objects it entered and the keys it touched.
fn record_trace(session: &mut Session, lowered: &Lowered, scratch: &mut Scratch, name: &str) {
    if scratch.trace {
        let touched = scratch.note_reads(session.take_impact_trace());
        scratch.entered.push((
            name.to_string(),
            crate::affected::entered_keys(&lowered.program, &touched, &lowered.dependency),
            touched.dotnet,
        ));
        scratch
            .traces
            .push((name.to_string(), crate::impact_trace::keys(&lowered.program, &touched)));
    }
}

/// The tables `watched` and those of `skipped_installs` (`skipped_install_tables`), for the store's watch.
fn with_skipped<'a>(
    watched: impl Iterator<Item = &'a u32>,
    skipped_installs: &[al_vm::SkippedInstall],
) -> BTreeSet<u32> {
    let mut out: BTreeSet<u32> = watched.copied().collect();
    out.extend(skipped_install_tables(skipped_installs));
    out
}

/// The reason of the first skipped install that wrote a table `routine` can reach. The tables the routine reaches are
/// found once, and only when an install was skipped: the walk of its calls cost as much as the test for every skipped install.
fn skipped_install_touching<'a>(
    skipped_installs: &'a [al_vm::SkippedInstall],
    lowered: &Lowered,
    object: usize,
    routine: usize,
    assumed: Assumed,
) -> Option<&'a String> {
    if skipped_installs.is_empty() {
        return None;
    }
    let touched = tables_touched(lowered, object, routine);
    let refuses = |s: &al_vm::SkippedInstall| {
        !s.tables.is_disjoint(&touched) || (assumed == Assumed::Refused && !s.assumed.is_disjoint(&touched))
    };
    skipped_installs.iter().find(|s| refuses(s)).map(|s| &s.why)
}

/// The object id and name of the test runner codeunit `object`, for isolation::failed_test_runner_measured.
/// BC's TestRunnerHub under RequiredTestIsolation = Function: the NumberSequence log of the codeunit begins before
/// OnRun (isolation::after_test, al-vm `hub_sequences.rs`).
fn begin_hub_log(session: &mut Session, isolation: TestIsolation, hub: bool, execute: bool) {
    if isolation == TestIsolation::Function && hub && !execute {
        session.begin_hub_sequence_log();
    }
}

fn runner_key(lowered: &Lowered, object: Option<usize>) -> Option<(u32, &str)> {
    object
        .map(|i| &lowered.program.objects[i])
        .map(|o| (o.id.unwrap_or(0), &*o.name))
}

/// The runner commits a test that passes: with a table still marked by Consistent(false) what BC does there is not pinned
/// (only Commit() is, corpus:"LT CU Commit Tests"/Consistent_False_ThenCommit), so the test is not run. `handled`: every handler the test
/// declares ran.
fn refuse_inconsistent_end<T>(
    session: &Session,
    result: Result<T, Signal>,
    model: al_vm::TxModel,
    handled: bool,
) -> Result<T, Signal> {
    match result {
        Ok(_) if model != al_vm::TxModel::AutoRollback && handled => match session.inconsistent_table() {
            Some(t) => Err(Signal::unsupported(format!(
                "the test ends while Consistent(false) marks table {t}: the runner's commit is not pinned"
            ))),
            None => result,
        },
        r => r,
    }
}

/// The data-driven tests of a codeunit.
fn data_driven_tests(lowered: &Lowered, object: usize) -> Vec<usize> {
    let obj = &lowered.program.objects[object];
    (0..obj.routines.len())
        .filter(|&r| data_driven::is_data_driven(&obj.routines[r]))
        .collect()
}

/// [`run_codeunit_full`], or with `execute` the `OnRun` trigger of the codeunit run as its one test, with the text of
/// the `Message` calls it made kept in `messages` (a scratch run). Refuses the BC 29 test framework features the runner
/// does not run yet; [`run_codeunit_inner`] runs the rest.
#[allow(clippy::too_many_arguments)]
pub(crate) fn run_codeunit_core(
    engine: &Arc<Engine>,
    lowered: &Lowered,
    object: usize,
    baseline: Option<&al_vm::Baseline>,
    isolation: TestIsolation,
    observe: Option<&mut Observer>,
    stacks: &mut Vec<(String, String)>,
    times: &mut Vec<(String, std::time::Duration)>,
    hits: &mut Vec<(String, Vec<Assumption>)>,
    scratch: &mut Scratch,
    limit: Option<std::time::Duration>,
    execute: bool,
) -> Vec<(String, Outcome)> {
    let outcomes = run_codeunit_checked(
        engine, lowered, object, baseline, isolation, observe, stacks, times, hits, scratch, limit, execute,
    );
    // The codeunit's session has ended: the instances only a reference cycle of its AL code keeps are freed, so a warm
    // server's memory does not grow with each request (al-runner issue 7975).
    al_builtins::instance_cycles::collect();
    outcomes
}

#[allow(clippy::too_many_arguments)]
fn run_codeunit_checked(
    engine: &Arc<Engine>,
    lowered: &Lowered,
    object: usize,
    baseline: Option<&al_vm::Baseline>,
    isolation: TestIsolation,
    observe: Option<&mut Observer>,
    stacks: &mut Vec<(String, String)>,
    times: &mut Vec<(String, std::time::Duration)>,
    hits: &mut Vec<(String, Vec<Assumption>)>,
    scratch: &mut Scratch,
    limit: Option<std::time::Duration>,
    execute: bool,
) -> Vec<(String, Outcome)> {
    if execute {
        return run_codeunit_inner(
            engine, lowered, object, baseline, isolation, observe, stacks, times, hits, scratch, limit, execute,
        );
    }
    let refusal = (engine.events)
        .absent_publisher_subscriber(&lowered.program.objects[object], object)
        .or_else(|| super::test_handlers::refusal(lowered, object));
    match refusal {
        Some(why) => {
            let obj = &lowered.program.objects[object];
            obj.routines
                .iter()
                .filter(|r| {
                    r.attributes
                        .iter()
                        .any(|a| a.name.eq_ignore_ascii_case("Test") || a.name.eq_ignore_ascii_case("TestDataSource"))
                })
                .filter(|r| scratch.run_only.keeps(obj.id.unwrap_or(0), &r.name))
                .map(|r| (r.name.clone(), Outcome::NotRun(why.clone())))
                .collect()
        }
        None => run_codeunit_inner(
            engine, lowered, object, baseline, isolation, observe, stacks, times, hits, scratch, limit, execute,
        ),
    }
}

#[allow(clippy::too_many_arguments)]
fn run_codeunit_inner(
    engine: &Arc<Engine>,
    lowered: &Lowered,
    object: usize,
    baseline: Option<&al_vm::Baseline>,
    isolation: TestIsolation,
    mut observe: Option<&mut Observer>,
    stacks: &mut Vec<(String, String)>,
    times: &mut Vec<(String, std::time::Duration)>,
    hits: &mut Vec<(String, Vec<Assumption>)>,
    scratch: &mut Scratch,
    limit: Option<std::time::Duration>,
    execute: bool,
) -> Vec<(String, Outcome)> {
    let obj = &lowered.program.objects[object];
    let (perturb, run_seed) = (scratch.perturb.clone(), scratch.run_seed);
    let host = session_host(scratch);
    let held = baseline.and_then(|b| b.held_logins.hub.as_deref());
    let own_session = own_session_id(held, scratch.hub_leg, isolation, execute, host.identity.session_id());
    let (mut session, moved) = new_session(engine, host, own_session, baseline, execute);
    set_up_session(&mut session, scratch, observe.is_some());
    let covering = crate::coverage::enabled();
    let tests = test_routines(obj, scratch, execute);
    // `order.methods` of a stability run (ADR-058): the test methods in another order.
    let tests: Vec<usize> = perturb
        .method_order
        .arrange(tests.len())
        .into_iter()
        .map(|i| tests[i])
        .collect();
    if execute {
        session.capture_messages();
    }
    // The data-driven procedures (ADR-059): they run after the plain tests, once per case (`data_driven.rs`).
    let data_driven: Vec<usize> = if execute {
        Vec::new()
    } else {
        data_driven_tests(lowered, object)
            .into_iter()
            .filter(|&r| scratch.run_only.keeps(obj.id.unwrap_or(0), &obj.routines[r].name))
            .collect()
    };
    let all = |o: Outcome| {
        tests
            .iter()
            .chain(&data_driven)
            .map(|&r| (obj.routines[r].name.clone(), o.clone()))
            .collect::<Vec<_>>()
    };
    // ADR-083 decision 2 (owner answer 4): the refused steps every test of the codeunit runs after
    // (`after_refused.rs`). The company the tests run in is not the one asked for (`--company-data demotool` whose
    // codeunit stopped); a dependency app's platform subscriber by bare id that is registered nowhere
    // (`Registry::dependency_platform_by_id`).
    let mut codeunit_steps: Vec<after_refused::Step> = Vec::new();
    if let Some(why) = &engine.company_refusal {
        codeunit_steps.push(after_refused::Step::new("refused company data", why));
    }
    if let Some(why) = engine.events.dependency_platform_by_id() {
        codeunit_steps.push(after_refused::Step::new("refused dependency subscriber", &why));
    }
    // A test runner codeunit with TestIsolation = Disabled (al-runner --isolation disabled) runs: what it keeps between
    // tests and for the later codeunits is the probe of corpus writer SD (tests/al-language-isolation-probe/src, runner 61304,
    // real BC 27.5, 28.5 and 29.0 on Windows containers; the corpus nightly runs only 61300 and 61301). BC's TestRunnerHub under a codeunit's RequiredTestIsolation = Disabled is pinned
    // (QuCommitIsolation.al:572-718, `Scratch::hub`).
    let runner_disabled = isolation == TestIsolation::Disabled && !scratch.hub && !execute;
    // A test runner codeunit with TestIsolation = Function (al-runner --isolation test), not the hub.
    let runner_function = isolation == TestIsolation::Function && !scratch.hub && !execute;
    let models = match transaction_models(obj, tests.iter().chain(&data_driven)) {
        Ok(models) => models,
        Err(why) => return all(Outcome::NotRun(why)),
    };
    let start = Start {
        steps: Steps {
            engine,
            lowered,
            object,
            installs: super::install_once::FromBaseline::of(baseline),
            isolation,
            execute,
            observed: observe.is_some(),
            moved_in: moved.is_some(),
            own_session,
        },
        baseline,
        after_refusal: Default::default(),
    };
    let mut opened = start.open(&mut session, scratch, &perturb, false);
    // Microsoft's login code refused where only System Application's login memos made it decide (`login::decide`): the
    // codeunit starts again from a new session, with the apps under test's own login.
    if opened.as_ref().is_err_and(|not| not.retry_own_login) {
        session = start.again(scratch, moved.as_ref());
        opened = start.open(&mut session, scratch, &perturb, true);
    }
    let (skipped_installs, (company_open, company_open_marks)) = match opened {
        Ok(opened) => opened,
        Err(not) => return observed_not_run(observe.as_deref_mut(), &session, &not, all),
    };
    // SingleInstance state an earlier test codeunit left (ADR-066 amendment 2): notes from here on, and in the lane the
    // single instances of the codeunit before are moved in.
    start_singles(&mut session, execute, moved, scratch.watch);
    if scratch.discovery.is_some() {
        return discover(
            &mut session,
            (engine, lowered),
            object,
            &company_open,
            &skipped_installs,
            scratch,
            limit,
        );
    }
    // What a Disabled codeunit leaves for the later codeunits is its writes from here on ([`CARRIED`]). With
    // Company Triggers subscribers each session writes on its own when it opens the company, and how those writes
    // meet the ones carried over is not pinned, except for the run's one login on the hub (`login_once_on_hub`).
    let carries = isolation == TestIsolation::Disabled && !execute;
    let held = session.login_held().is_some();
    let (company_open, marks) = match carried_company_open(held, scratch.hub, isolation, execute, &company_open) {
        Ok(carried) => start.carried(&mut session, carried, company_open, company_open_marks),
        Err(why) => return all(Outcome::NotRun(why.into())),
    };
    let company_open_marks = marks | app_install_marks(engine, lowered, object, scratch.perturb.install_order);
    let changes_from = session.store_mut().change_counter();
    let row_versions_from = session.row_versions_handed_out();
    let carried_from = carries.then(|| (session.capture_codeunit_start(), session.rollbacks_made()));
    // ADR-083 decision 2: why the codeunit's OnRun was refused. Whether it would raise is not known, so neither is
    // whether BC runs the tests: they run after it, each marked (`Unfinished::on_run`).
    let mut on_run_refused: Option<String> = None;
    // Under runner 130450 what the OnRun trigger writes reaches the later codeunits (`Scratch::onrun_carry`).
    let onrun_from = (scratch.onrun_carry && !execute).then(|| session.capture_baseline());
    let mut onrun_left: Option<Carried> = None;
    // The tables an earlier Disabled codeunit left rows in (`Scratch::leak`): a read of one is noted in `leak_hits`.
    let leak: BTreeSet<u32> = super::carry_after::watch_left(&mut session, &scratch.leak, &company_open);
    scratch.login_tables = super::held_login::login_tables(session.login_held().as_deref());
    // The reach facts of a routine of this codeunit and the handler functions it names, for the writes of the Company
    // Triggers subscribers.
    let company_open_refuses = |r: usize| -> Option<String> {
        company_open.can_refuse().then_some(())?;
        let index = engine.derived(|| ReachIndex::new(&engine.events, lowered));
        company_open.refuses(&test_reach_facts(&engine.events, lowered, &index, object, r), lowered)
    };
    // A test codeunit with SingleInstance = true runs its tests on the session's single instance: a variable of its own type
    // and its manual subscriber share its globals, and the second test sees what the first left
    // (corpus:"LT QI SI Manual Test"/QI_SI_1_OwnTypeVariableAndManualSubscriber QI_SI_1_OwnTypeVariableAndManualSubscriber, corpus:"LT QI SI Manual Test"/QI_SI_2_SecondTestSeesTheFirst QI_SI_2_SecondTestSeesTheFirst).
    // Taken after the install code and the company open, which drop the session's single instances.
    // A codeunit with data-driven tests (ADR-059) stays on al-runner's own runner: their rows and the runner's answers for
    // them are not built yet.
    let al_runner_object = scratch.runner.filter(|_| data_driven.is_empty());
    // Corpus PR 1465 measured what a failed test leaves under this runner (isolation::failed_test_runner_measured).
    let runner_id = runner_key(lowered, al_runner_object);
    let measured_runner = crate::isolation::failed_test_runner_measured(isolation, runner_id, scratch.hub, execute);
    // BcContainerHelper's route: the codeunit's transaction, and with it that of its number sequences, begins before OnRun
    // (corpus PR 1713 PB3n, PB4n, SqPlainRow.al:48-49; al-vm `sequence_tx.rs`).
    if measured_runner && scratch.driver.one_session() {
        session.begin_sequence_tx(crate::isolation::runner_commit_measured(runner_id), false);
    }
    // The test codeunit run: called here, or from the OnRun of the test runner codeunit `al_runner_object` when it runs
    // the test codeunit (ADR-066 decision 1, `al_runner.rs`). An error is a result that skips what follows below.
    let ends = std::cell::Cell::new(super::Ends::default());
    let mut inner = |session: &mut Session,
                     runner: &super::al_runner::Steps|
     -> Result<super::al_runner::Outcomes, super::al_runner::Outcomes> {
        let instance = session.codeunit_instance(object);
        begin_hub_log(session, isolation, scratch.hub, execute);
        // A runner codeunit or BC's TestRunnerHub with TestIsolation = Function: the calls of OnRun and of each test
        // decide what the end of a test leaves of a key or sequence there before (al-vm `storage_checkpoint/
        // runner_rollback.rs`, `hub_rollback.rs`).
        let hub_function = isolation == TestIsolation::Function && scratch.hub && !execute;
        let from_the_first_test = runs_from_the_first_test(obj, &tests, &data_driven);
        if hub_function {
            session.begin_storage_log(from_the_first_test);
        } else {
            session.begin_runner_log(runner_function && from_the_first_test);
        }
        let measured_bindings = measured_runner.then_some((lowered, &instance));
        // The ITestHandler callbacks (BC 29): OnBeforeTestCodeunitRun comes before OnRun (the file header of corpus:"LT BI DD Only", corpus:"LT BI DH Default Only"/BiDh_Z_Observe).
        let th = super::test_handlers::Handlers::begin(session, lowered, object, execute)
            .map_err(|w| all(Outcome::NotRun(w)))?;
        // Under `OnRunRows::TestRunner`, the tests of a codeunit with a declared OnRun that did not raise: their rows rest on
        // the unprobed reporting of OnRun (ADR-055).
        let mut on_run_shape_assumed = false;
        // What a successful OnRun ran through (al-runner issue 8620): every test starts from what OnRun left, so its marks
        // count for each test, as the company open's do.
        let mut on_run_marks = al_builtins::assumptions::HitBits::EMPTY;
        if let Some(on_run) = (0..obj.routines.len())
            .find(|&r| obj.routines[r].is_trigger && obj.routines[r].name.eq_ignore_ascii_case("OnRun"))
            .filter(|_| !execute)
        {
            // The session language and WorkDate before OnRun, which a refused OnRun is rolled back to.
            let carried = session.carried_state();
            let refused: Option<String> = 'on_run: {
                if let Some(reason) = blocked_reason(lowered, object, on_run) {
                    break 'on_run Some(format!("OnRun: {reason}"));
                }
                if let Some(reason) = company_open_refuses(on_run) {
                    break 'on_run Some(format!("OnRun: {reason}"));
                }
                // What the partner apps' login subscribers and the held login left is watched too.
                company_open.watch_on_run(session.store_mut(), with_skipped(leak.iter(), &skipped_installs));
                // Al-runner issue 5698: the time limit (CPU time, the wall backstop and the Sleep budget) applies to OnRun too,
                // with a budget of its own: its time counts toward no test method. A limit is tooling (ADR-009), not something
                // AL code observes.
                session.clear_stop();
                let watchdog = limit.map(|l| Watchdog::start_paused(session.stop_flag(), l, Vec::new(), None));
                session.start_sleep_budget(limit);
                // What OnRun runs through does not count for the first test.
                session.part_begins(Part::OnRun);
                if let Err(why) = runner.before_on_run(session, obj) {
                    end_on_run_limit(session, watchdog);
                    break 'on_run Some(why);
                }
                // BC's test runner runs the test codeunit's OnRun before its tests: one of its steps, counted as the codeunit's own.
                let ran = super::onrun::call_test_onrun(session, scratch, object, on_run, instance.clone());
                if let Err(why) = runner.after_on_run(session, obj, ran.is_ok(), on_run_error(&ran)) {
                    end_on_run_limit(session, watchdog);
                    break 'on_run Some(why);
                }
                let timed_out = watchdog.and_then(Watchdog::finish);
                let ran = on_run_time_limit(session, ran, limit, timed_out);
                let (hits, again) = (session.store_mut().watch_hits(), session.store_mut().watch_again());
                scratch.leak_hits.extend(leak.intersection(&hits));
                session.store_mut().watch(Default::default());
                if let Some((_, why)) = skipped_install_hit(&skipped_installs, &hits, Refused) {
                    break 'on_run Some(format!("OnRun: {why}"));
                }
                if let Err(why) = company_open.after_on_run(&hits, &again, lowered) {
                    break 'on_run Some(format!("OnRun: {why}"));
                }
                match ran {
                    // NavTestCodeunit.DoRunAsync commits after a declared OnRun
                    // (codeunits/TestTestCodeunitOnRun.al).
                    Ok(_) if session.inconsistent_table().is_some() => {
                        break 'on_run Some(
                            "OnRun: ends while Consistent(false) marks a table (the runner's commit is not pinned)"
                                .into(),
                        );
                    }
                    Ok(_) => {
                        session.commit_transaction();
                        super::onrun::ended(session, scratch, &skipped_installs, codeunit_steps.is_empty());
                        // OnRun ran outside the codeunit isolation of runner 130450: the later codeunits start from what it left,
                        // committed and open, whatever the tests do (corpus:"LT RQ Codeunit B"/RQ_C11_NextCodeunitSees #else).
                        if let Some(start) = &onrun_from {
                            let left = super::numbers_taken::onrun_left(
                                session,
                                start,
                                baseline,
                                &skipped_installs,
                                changes_from,
                            );
                            onrun_left = Some(match scratch.driver.run_onrun_carries() {
                                true => super::held_login::onrun_rows_rolled_back(
                                    session.login_held().as_deref(),
                                    scratch.hub_leg,
                                    isolation,
                                    left,
                                    start,
                                ),
                                false => super::discovery::run_onrun_left(left, start, &obj.name),
                            });
                        }
                    }
                    // A time-out is a result of the tests, not a refused step (main's result: every test gets the timeout
                    // row).
                    Err(Signal::Unsupported(r)) if r.starts_with(TIME_LIMIT_REASON) => {
                        return Err(all(Outcome::NotRun(
                            scratch.on_run_cut(obj.id.unwrap_or(0), r.into_reason()),
                        )));
                    }
                    Err(Signal::Unsupported(r)) => break 'on_run Some(format!("OnRun: {r}")),
                    Err(Signal::Error(e) | Signal::Uncatchable(e)) => {
                        if scratch.on_run_rows == OnRunRows::PerTest {
                            return Err(all(Outcome::NotRun(format!(
                                "OnRun failed (runner behaviour not pinned): {}",
                                e.message
                            ))));
                        }
                        // The error may come from install data this run does not have: it is not trusted.
                        if let Some(why) = skipped_install_touching(&skipped_installs, lowered, object, on_run, Refused)
                        {
                            break 'on_run Some(format!("OnRun failed after install code that did not run: {why}"));
                        }
                        let marks = al_builtins::assumptions::take_hits();
                        // Microsoft's Test Runner app (ADR-055): the codeunit is Skipped and has no rows, and the run stays
                        // green (al-runner issue 5859, BC 29.0; corpus writer RL's probe c69419f6, BC 27.5). Its text is not
                        // reported, so an unpinned one does not matter; an error reached through an unprobed assumption may not
                        // happen on BC, and then the tests would run.
                        if !marks.is_empty() {
                            let ids: Vec<&str> = marks.iter().map(|a| a.info().id).collect();
                            return Err(all(Outcome::NotRun(format!(
                                "OnRun failed through unprobed assumptions ({}), so whether the tests run is not known: {}",
                                ids.join(", "),
                                e.message
                            ))));
                        }
                        // No row carries the assumption here: the skipped codeunit has none (`test-codeunit-onrun-rows`).
                        scratch.no_rows = true;
                        return Err(Vec::new());
                    }
                    Err(_) => {}
                }
                on_run_marks = session.take_marks_for_later();
                on_run_shape_assumed = scratch.on_run_rows == OnRunRows::TestRunner;
                None
            };
            if let Some(why) = refused {
                // What the refused OnRun wrote and the language and WorkDate it set do not reach the tests, nor its marks.
                session.store_mut().watch(Default::default());
                crate::stopped_state::roll_back_refused_test(session, carried, Part::OnRun);
                // A single instance keeps what it wrote.
                session.take_marks_for_later();
                on_run_refused = Some(why);
            }
        }
        let (checkpoint, mut sequences) = start_isolation(session, isolation, (measured_runner, execute), changes_from);
        // MinimumActiveRowVersion across the tests (al-vm `min_row_version.rs`). When OnRun wrote rows, whether they belong to
        // the isolation transaction is not pinned, and no value is taken.
        if !execute && runner.none_handed_out(session, row_versions_from) {
            start_min_row_version(session, isolation, scratch.hub);
        }
        if scratch.capture.any() {
            session.enable_capture(scratch.capture);
        }
        // `al-runner debug` (ADR-048): the tests run with the debugger; the install code above did not.
        let paused = match crate::events::debugger() {
            Some((hook, paused)) => {
                session.attach_debugger(hook);
                paused
            }
            None => None,
        };
        let mut out: Vec<(String, Outcome)> = Vec::new();
        // Every earlier test of the codeunit that did not run to its end: refused before it started, refused while it ran,
        // or failed (ADR-083: the tests after it name it).
        let mut unfinished: Vec<Unfinished> = on_run_refused.iter().map(|why| Unfinished::on_run(why)).collect();
        // Built once per engine, as it depends on the program only.
        let mut reach_index: Option<Arc<ReachIndex>> = None;
        let mut panicked = false;
        // A test ran after refused install code it touched (ADR-083 decision 2).
        let mut ran_after_install = false;
        // The refusals of the keys and sequences an earlier codeunit's tests changed (isolation::after_test) end here: this
        // codeunit runs on what the earlier one left, as main ran it; whether BC leaves the same is not measured.
        session.clear_earlier_unmeasured();
        // Why the later tests of this codeunit are not run: `--skip-after-timeout` (al-runner issue 7517) after the test the
        // time limit stopped, a stop of the pass (`stop.rs`) after the first row that triggers it.
        let mut stopped: Option<String> = None;
        let mut queue = data_driven::queue(lowered, object, &tests, &data_driven);
        // The rows of `out` that are results of data-driven procedures: BC reports none of them when it ends the session.
        // And the data-driven procedures whose source read a carried key: each of their cases rests on it.
        let (mut data_driven_rows, mut listed_from_carried_key) = (Vec::new(), Vec::new());
        let mut cases_ok = true;
        // What the OnRun trigger and the counted runner steps before the first test read: it reaches every test.
        scratch.per_test.note_before_tests(session, &scratch.leak_hits);
        while let Some(item) = queue.pop_front() {
            let r = item.routine;
            let name = item.name;
            if matches!(item.step, data_driven::Step::Source) {
                if data_driven::expand_source(session, lowered, object, r, &name, &mut queue) {
                    data_driven::end_session(&mut out, &data_driven_rows, &mut queue, r, &obj.routines);
                }
                note_carried_key_read(session, r, &mut listed_from_carried_key);
                continue;
            }
            let (decided, case) = item.step.into_decided_and_case();
            if !matches!((&case, &decided), (None, None)) {
                data_driven_rows.push(out.len());
            }
            let last_case =
                !matches!(queue.front(), Some(n) if n.routine == r && matches!(n.step, data_driven::Step::Case { .. }));
            // A cancelled run starts no further test (the one running is stopped), nor does one stopped at its memory limit.
            if crate::events::cancelled() || crate::events::halted().is_some() {
                break;
            }
            crate::events::starting(obj.id.unwrap_or(0), &obj.routines[r].name);
            // The number of this test for the SingleInstance notes (ADR-066 amendment 7; 0 without notes).
            let test_no = test_begins(scratch, session);
            // The calls since the last test ended (the cases of a data-driven source) belong to no test (`scratch.per_test`).
            scratch.per_test.note_loose(&session.take_storage_calls());
            let test_started = std::time::Instant::now();
            let draws_before = session.inherited_random_draws();
            let carried_before = session.carried_random_draws();
            let bound_before = session.bound_subscriptions();
            let routine = &obj.routines[r];
            let handlers = resolve_handlers(lowered, object, r);
            let (mut failure, mut refused_in): (Option<AlError>, Option<(usize, usize)>) = (None, None);
            // Install code that did not run to its end wrote a table this test's record variables touch (ADR-083
            // decision 2: the test runs, flagged).
            let install_touched = skipped_install_touching(&skipped_installs, lowered, object, r, Marked).cloned();
            // Why a step of the test runner around this test was refused or failed (runner_reset.rs): what it left is not
            // known, so a later failure of the codeunit is not trusted.
            // The second: the report's lines about the errors before a failure (al-vm `trapped_errors.rs`).
            let (mut runner_refused, mut errors_before) = (None::<String>, Vec::new());
            session.clear_fault_site();
            session.report_refusal_after_denial = refusal_after_denial(engine, lowered, &mut reach_index, object, r);
            session.part_begins(Part::of_test(case.is_some()));
            session.take_tdd_reached();
            let mut began = false;
            let mut skipped = false;
            let outcome = if let Some(o) = decided.map(data_driven::marked) {
                o
            } else if let Some(why) = &stopped {
                scratch.skip(&name, why)
            } else if let Some(b) = case
                .as_ref()
                .and_then(|(src, ..)| blocked_site(lowered, src.object, src.get))
            {
                refused_in = Some((b.object, b.routine));
                Outcome::NotRun(b.text)
            } else if let Err(reason) = &handlers {
                Outcome::NotRun(reason.clone())
            } else if let Some(b) = blocked_site(lowered, object, r) {
                refused_in = Some((b.object, b.routine));
                Outcome::NotRun(b.text)
            } else if let Some(reason) = company_open_refuses(r) {
                Outcome::NotRun(reason)
            } else {
                let bound = handlers.unwrap_or_default();
                // A scratch run has no UI scope: its `Message` calls are kept, not handled.
                let bound_ok = if execute {
                    Ok(())
                } else {
                    bind_handlers(session, &instance, &bound)
                };
                match bound_ok {
                    Err(reason) => Outcome::NotRun(reason),
                    Ok(()) => {
                        began = true;
                        let watched = with_skipped(company_open.watched().union(&leak), &skipped_installs);
                        session.store_mut().watch(watched);
                        session
                            .store_mut()
                            .watch_appends(company_open.partner_login.tables.clone());
                        session.reset_test_errors();
                        session.take_kept_hit_bits();
                        mark_test_start_assumptions(lowered, on_run_shape_assumed, company_open_marks | on_run_marks);
                        al_builtins::assumptions::add_hit_bits(session.later_marks());
                        assume_kept_bindings(&unfinished, &bound_before);
                        // The runner's steps before the method (runner_reset.rs); what they rely on counts for the test.
                        // Its `LibraryRandom.SetSeed(1)` reseeds the sequence, so draws after it are not inherited.
                        session.start_random_scope();
                        // The run seed (ADR-061): the method's `Random` and Guids derive from it and its own name, so
                        // `--seed N --test X` gives X the values of the full run. A stability variant's own `random.hostSeed`
                        // or `guid.seed` replaces the derived value for that variant.
                        let codeunit_id = obj.id.unwrap_or(0);
                        session.seed_test_method(
                            codeunit_id,
                            &routine.name,
                            perturb.host_seed.is_none(),
                            perturb.guid_seed.is_none(),
                        );
                        // The session language and WorkDate a refusal while the test runs puts back.
                        let carried = session.carried_state();
                        // A runner codeunit's OnBeforeTestRun that answers false skips the method: no body, no
                        // OnAfterTestRun (corpus:"LT RP Reader"/P1_FalseFromOnBeforeTestRun P1); `accounted.rs` lists it as skipped.
                        let mut reset = runner.before_or_skip(session, obj, routine, (&mut skipped, scratch));
                        // `random.librarySeed` of a stability run (ADR-058, owner decision 2) or `--seed-library`
                        // (ADR-061): after codeunit 130301, the runner calls Microsoft's own `LibraryRandom.SetSeed(n)` with
                        // the variant's seed, else the one derived from the run seed.
                        let library_seed = perturb.library_seed.or_else(|| {
                            run_seed
                                .library
                                .then(|| al_host::seed::derive_library(run_seed.seed, codeunit_id, &routine.name))
                        });
                        if let (Ok(()), Some(seed)) = (&reset, library_seed) {
                            reset = runner_reset::library_seed(session, seed);
                        }
                        if let (Err(why), false) = (&reset, skipped) {
                            runner_refused = Some(why.clone());
                        }
                        // The AL test runner enables every application area before each test method
                        // (corpus:"Test AppArea Test Runner Reset"/A_FirstTest_StartsWithEveryAreaEnabled_EvenAfterOnRunSetOne, corpus:"Test AppArea Test Runner Reset"/C_NextTest_StartsWithEveryAreaEnabled).
                        session.start_test_method();
                        let model = models.get(&r).copied().unwrap_or_default();
                        // TransactionModel::None is handled before the method body: every active
                        // transaction is ended on the way in (codeunits/TestWriteTxTestBoundary.al:
                        // Test08). Nothing is pending here, because every earlier test ended its
                        // transaction at its own boundary, so which way it ends is not observable.
                        if model == al_vm::TxModel::None {
                            session.commit_transaction();
                        }
                        session.begin_test_model(model);
                        session.clear_stop();
                        // A test is stopped by `cancel` too (al-runner issue 10247), and has a watchdog for that even
                        // without a limit.
                        let also = watched_stops(execute);
                        let watchdog = match (limit, also.is_empty()) {
                            (None, true) => None,
                            (l, _) => Some(Watchdog::start_paused(
                                session.stop_flag(),
                                l.unwrap_or(std::time::Duration::from_secs(u32::MAX.into())),
                                also,
                                paused.clone(),
                            )),
                        };
                        // Under a runner codeunit its own frames are on the call stack.
                        if !runner.is_al() {
                            session.set_runner_frames(runner_frames(&lowered.program, engine, scratch.hub_leg));
                        }
                        session.start_sleep_budget(limit);
                        // A panic in the test is a runtime bug: it is caught here, so that it ends this codeunit and not
                        // the process (a server must outlive it). The session is not trusted after it.
                        let called = match reset {
                            // A refused or failed reset: the test does not run, and what the reset changed stays.
                            Err(why) => Ok(Err(Signal::unsupported(why))),
                            Ok(()) => std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| {
                                // A debugging aid: the named test panics here, to show that a panic ends one codeunit and not the
                                // process (tests of `al-runner serve`). Not documented for users.
                                if std::env::var("ALRUNNER_DEBUG_PANIC_IN").is_ok_and(|n| n == routine.name) {
                                    panic!("requested by ALRUNNER_DEBUG_PANIC_IN");
                                }
                                let at = case
                                    .as_ref()
                                    .map(|(_, index, id)| (id.as_str(), *index == 1, last_case));
                                super::test_handlers::around(
                                    session,
                                    lowered,
                                    &th,
                                    &routine.name,
                                    at,
                                    &mut cases_ok,
                                    |session| {
                                        crate::isolation::noting_body(session, sequences.as_mut(), model, |session| {
                                            session.profile_test(Some(&name));
                                            let result = match &case {
                                                None => data_driven::run_plain(session, object, r, instance.clone()),
                                                Some((source, index, id)) => data_driven::run_case(
                                                    session,
                                                    lowered,
                                                    object,
                                                    r,
                                                    instance.clone(),
                                                    source,
                                                    *index,
                                                    id,
                                                ),
                                            };
                                            session.profile_test(None);
                                            result
                                        })
                                    },
                                )
                            })),
                        };
                        let result = match called {
                            Ok(r) => r,
                            Err(p) => {
                                panicked = true;
                                Err(Signal::unsupported(format!(
                                    "runtime panic (bug): {}",
                                    super::panic_text(&*p)
                                )))
                            }
                        };
                        let result = runner.rows_touched(session, result);
                        session.set_runner_frames(String::new());
                        let timed_out = watchdog.and_then(Watchdog::finish);
                        let slept_out = session.sleep_budget_passed();
                        session.end_sleep_budget();
                        // The reason names the limit; the VM only knows that it was stopped. Both reasons start with the
                        // same words, which the outputs turn into the timeout row (`Test exceeded <N>s timeout.`).
                        let result = match result {
                            Err(Signal::Unsupported(_)) if slept_out => Err(Signal::unsupported(format!(
                                "the test used more than the time limit of {} s and was stopped (--test-timeout-secs): its Sleep calls asked to wait {} ms in total (Sleep does not wait here; the time it asks for counts toward the limit)",
                                limit.map_or(0, |l| l.as_secs()),
                                session.slept_in_test_ms()
                            ))),
                            Err(Signal::Unsupported(_)) if timed_out.is_some() => {
                                Err(Signal::unsupported(time_limit_reason(timed_out, limit, "")))
                            }
                            r => r,
                        };
                        // ADR-062: a test that lowered its permissions to sets that do not grant everything, and made no
                        // access since that the gate refused, is not run either: no access kind is enforced yet.
                        let result = match result {
                            Err(e) if e.raised().is_none() => Err(e),
                            result => match session.permissions_lowered_at_end() {
                                Some(why) => Err(Signal::unsupported(why)),
                                None => result,
                            },
                        };
                        session.tx_model = al_vm::TxModel::AutoCommit;
                        let unexecuted = session.end_ui_scope();
                        let result = refuse_unmeasured_shadowed_end(result, &unexecuted, isolation, model);
                        let result = refuse_inconsistent_end(session, result, model, unexecuted.is_empty());
                        let result = super::deferred_end::deferred_insert_at_end(
                            session,
                            result,
                            model,
                            isolation,
                            unexecuted.is_empty(),
                        );
                        let outcome = match result {
                            // AutoRollback rolls the test's work back the moment it finishes, pass
                            // or fail (record/TestTransactionModelAutoRollback.al:Test01-Test03).
                            Ok(_) if unexecuted.is_empty() && model == al_vm::TxModel::AutoRollback => {
                                session.rollback_transaction();
                                Outcome::Pass
                            }
                            // The default TransactionModel commits at the test boundary; a failed
                            // test's transaction is rolled back (corpus codeunits/TestWriteTxTestBoundary.al:26).
                            Ok(_) if unexecuted.is_empty() => {
                                session.commit_transaction();
                                Outcome::Pass
                            }
                            // corpus ui-handlers/TestPageQueryCloseMessageHandler_Tests.al:51: a declared
                            // handler that never fires is a test failure (al-vm `Unexecuted::failure_text`).
                            Ok(_) => {
                                session.rollback_transaction();
                                Outcome::Fail(unexecuted.failure_text())
                            }
                            // An uncaught error whose text is not pinned would put a made-up text in the result: the test is not run.
                            // Opt-in (`RunOptions::report_unpinned_errors`, al-runner issue 6487): it fails, its message marked.
                            Err(Signal::Error(e))
                                if al_builtins::native::text_unpinned(&e) && scratch.report_unpinned_errors =>
                            {
                                session.rollback_transaction();
                                let message = al_builtins::native::unpinned_failure_text(&e);
                                failure = Some(*e);
                                Outcome::Fail(message)
                            }
                            Err(Signal::Error(e)) if al_builtins::native::text_unpinned(&e) => {
                                session.rollback_transaction();
                                let Err(Signal::Unsupported(r)) =
                                    al_builtins::native::refuse_unpinned_text(&e, "The test result")
                                else {
                                    unreachable!("an unpinned error is refused")
                                };
                                Outcome::NotRun(r.into_reason())
                            }
                            Err(Signal::Error(e) | Signal::Uncatchable(e)) => {
                                session.rollback_transaction();
                                let message = e.message.clone();
                                failure = Some(*e);
                                Outcome::Fail(message)
                            }
                            // A refused test did not run: its writes, language and WorkDate do not reach the next test.
                            Err(Signal::Unsupported(r)) => {
                                let part = Part::of_test(case.is_some());
                                crate::stopped_state::roll_back_refused_test(session, carried, part);
                                Outcome::NotRun(not_run_reason(r))
                            }
                            Err(other) => Outcome::Fail(format!("unexpected signal {}", other.describe())),
                        };
                        // The runner's step after the method. It only changes what later tests of the codeunit start
                        // from; if it cannot run, their failures are not trusted.
                        // A skipped method gets no OnAfterTestRun (corpus:"LT RP Reader"/P1_FalseFromOnBeforeTestRun P1).
                        // Taken before that step, which makes the failure the last error and may catch errors of its own.
                        errors_before = session.errors_before_failure(failure.as_ref());
                        if let Err(why) = runner.after(session, obj, routine, (&outcome, failure.as_ref()), skipped) {
                            session.rollback_transaction();
                            runner_refused.get_or_insert(why);
                        }
                        outcome
                    }
                }
            };
            if skipped {
                keep_skip_marks(hits, &routine.name);
                skip_ended(session, lowered, scratch, &routine.name);
                continue;
            }
            session.test_method_ended();
            // The test failed, taken before the checks below report a failure as not trusted or not run: its transaction was
            // rolled back either way, and the end of the test puts back what that rollback covers (isolation::after_test).
            let failed = matches!(outcome, Outcome::Fail(_));
            // The numbers this test drew from a sequence it did not seed itself: they depend on what earlier tests drew
            // (Tests-SCM-Planning CalcPlanReqWkshForTransferLFLItem: a random end date before a random receipt date).
            let drew = session.inherited_random_draws() > draws_before;
            // Of those, the numbers the run seed did not restart either (ADR-061): only they depend on an earlier test that
            // cannot seed the sequence with `Randomize(n)`.
            let drew_carried = session.carried_random_draws() > carried_before;
            // A test that read or wrote, while it ran, a table a Company Triggers subscriber wrote before the first test
            // (al-runner issue 5641), or one a watched login wrote (`login.rs`): what it found there is not pinned.
            // A read or write of any table an earlier Disabled codeunit left rows in is noted in `leak_hits`, whatever watched
            // table the test touched first (review of al-runner issue 7717, round five, probe p13).
            let touched = session.store_mut().watch_hits();
            let read = session.store_mut().watch_reads();
            let hit = company_open.watch_hit(&touched, &read, &session.store_mut().watch_again(), began);
            // A test that read or wrote a table install code that could not run touches, through a path its record
            // variables do not show (a RecordRef): flagged, as for the static check of a record variable (al-runner issue
            // 8115, scenario s03b; ADR-083 decision 2).
            let skipped_hit = began
                .then(|| skipped_install_hit(&skipped_installs, &touched, Marked))
                .flatten();
            // The tables of the carry this test read or wrote: `leak_hits` and the test's own reads (`scratch.per_test`) take the
            // same set, and a test the company-open rule refuses adds none to either (as on main).
            let (outcome, carry_tables) = match hit.and_then(|t| company_open.touched(t, lowered)) {
                Some(why) => (Outcome::NotRun(why), Default::default()),
                None => {
                    let tables: std::collections::BTreeSet<u32> = if began {
                        leak.intersection(&touched).copied().collect()
                    } else {
                        Default::default()
                    };
                    scratch.leak_hits.extend(tables.iter().copied());
                    (outcome, tables)
                }
            };
            session.store_mut().watch(Default::default());
            scratch.per_test.note_test_calls(session, &name, carry_tables);
            let hit_time_limit = began && matches!(&outcome, Outcome::NotRun(m) if is_time_limit(m));
            // ADR-083 decisions 1 and 2: the refused steps this test ran after. An earlier test refused before it started
            // or while it ran (or a runner step around it), and install code that did not run to its end and wrote a table
            // this test touches. A failed earlier test counts for a failure only, through a manual binding it left that
            // this test started with or through the `Random` sequence when this test drew.
            let mut steps: Vec<after_refused::Step> = codeunit_steps.clone();
            steps.extend(
                unfinished
                    .iter()
                    .filter(|u| u.ended != Ended::Failed)
                    .map(|u| u.step.clone()),
            );
            if matches!(outcome, Outcome::Fail(_)) {
                let engine = session.engine.clone();
                let mut index = || {
                    reach_index
                        .get_or_insert_with(|| engine.derived(|| ReachIndex::new(&engine.events, lowered)))
                        .clone()
                };
                let failed = unfinished.iter().filter(|u| u.ended == Ended::Failed);
                steps.extend(
                    failed
                        .filter(|u| {
                            u.bindings.untrusted.iter().any(|b| bound_before.contains(b))
                                || (drew && u.drew_for(&engine.events, lowered, &index(), object, drew_carried))
                        })
                        .map(|u| u.step.clone()),
                );
            }
            if let Some(why) = install_touched.or_else(|| skipped_hit.map(|(_, why)| why.clone())) {
                steps.push(after_refused::Step::new("refused install code", &why));
                // What this test leaves is not BC's either: the session stops as after a test refused while it ran
                // (`Ends::refused_mid_run`, main's outcome for this test).
                ran_after_install = true;
            }
            let outcome = after_refused::mark(&name, outcome, &steps, &mut scratch.after_refused);
            let ended = ended_of(&outcome, began);
            if stopped.is_none() {
                let row = (obj.id.unwrap_or(0), name.as_str(), routine.name.as_str());
                stopped = scratch.stopped_after(&outcome, hit_time_limit, row);
            }
            note_test_ended(scratch, session, ended, runner_refused.is_some(), test_no, &name);
            if let (Some(ended), Outcome::NotRun(why) | Outcome::Fail(why)) = (ended, &outcome) {
                unfinished.push(Unfinished {
                    step: step_of(&routine.name, ended, why),
                    routine: Some(r),
                    bindings: left_bindings(session, &bound_before, ended, measured_bindings, sequences.as_ref()),
                    ended,
                });
            }
            if let Some(why) = runner_refused {
                unfinished.push(Unfinished::runner_step(&routine.name, &why));
            }
            // A Commit() inside a test under Function isolation is rolled back with the rest of the test: under BC's
            // TestRunnerHub with RequiredTestIsolation = Function (corpus:"LT QU Function A"/QU_F05_WriteTxAroundCommit, corpus:"LT QU Function A"/QU_F06_CodeunitRunAfterCommit QU_F04_NextTestSees, corpus:"LT QU Function A"/QU_F09_LaterTestSeesCommittedRows
            // QU_F09_LaterTestSeesCommittedRows), and under a runner codeunit's TestIsolation = Function, the part before the
            // Commit() too, whether the test passes or fails (corpus PR 735, corpus:"LT DJ Isol Commit" C1-C3,
            // the file header of corpus:"LT SD Isol Commit Error" E2-E5 under runner 61300, measured on real BC by writer SD).
            // The checkpoint below restores it. A failed test after a Commit() is pinned by the nightly oracle (isolation
            // probe T10 and T11 under runner 61300, corpus:"Isol Probe Fixture"/T8_EndsWithDeferredDuplicateInsert, corpus:"Isol Probe Fixture"/T9_RowOfT8IsGoneAfterItsDeferredDuplicate, corpus:"Isol Probe Fixture"/T10_EndsWithDeferredDuplicateInsertAfterCommit, corpus:"Isol Probe Fixture"/T11_CommittedRowOfT10IsGone).
            if let Some(observe) = observe.as_mut() {
                observe(
                    &name,
                    &outcome,
                    &Observed::of_test(session, failure.as_ref(), refused_in),
                );
            }
            let ending = match (failed, &outcome) {
                (true, _) => crate::isolation::TestEnding::Failed {
                    trusted: ended == Some(Ended::Failed) && steps.is_empty(),
                },
                (false, Outcome::Pass) => crate::isolation::TestEnding::Passed,
                (false, _) => crate::isolation::TestEnding::NotRun,
            };
            crate::isolation::after_test(
                session,
                checkpoint.as_ref(),
                // Corpus PR 1624 ran under this runner with TestIsolation = Function.
                runner_function.then(|| crate::isolation::runner_function_measured(runner_id)),
                sequences.as_mut(),
                ending,
                &routine.name,
            );
            if let (Outcome::Fail(_), Some(e)) = (&outcome, &failure) {
                scratch.keep_failure(&name, e, errors_before, &lowered.program, stacks);
            }
            if matches!(outcome, Outcome::NotRun(_)) {
                scratch
                    .refusal_sites
                    .note(lowered, &name, session.refusal_site().unwrap_or_default(), refused_in);
            }
            let marks = marks_of_row(session, listed_from_carried_key.contains(&r));
            if !marks.is_empty() {
                hits.push((name.clone(), marks.clone()));
            }
            // `--tdd` (ADR-051 decision 5): the stubs that ran while the test ran, its handlers and subscribers included.
            let (reached, ui_answered) = scratch.take_marks(&name, session);
            let took = test_started.elapsed();
            // The count starts with the test (`start_sleep_budget`): a test that did not start slept nothing.
            let slept_ms = if began {
                u64::try_from(session.slept_in_test_ms()).unwrap_or(0)
            } else {
                0
            };
            if slept_ms > 0 {
                scratch.slept.push((name.clone(), slept_ms));
            }
            if execute {
                scratch.messages.push((name.clone(), session.take_messages()));
            }
            let captured_at = scratch.capture.any().then(|| {
                let (captured, events) = (session.take_capture(), session.take_record_events());
                crate::capture::resolve(&lowered.program, &scratch.order, captured, events)
            });
            if let Some(c) = &captured_at {
                scratch.captured.push((name.clone(), c.clone()));
            }
            times.push((name.clone(), took));
            let cov = if covering { session.take_coverage() } else { Vec::new() };
            record_trace(session, lowered, scratch, &routine.name);
            if crate::events::wants_events() {
                crate::events::report(crate::events::TestEvent {
                    codeunit: obj.id.unwrap_or(0),
                    codeunit_name: obj.name.clone(),
                    test: name.clone(),
                    outcome: outcome.clone(),
                    call_stack: last_stack(stacks, &name),
                    frames: scratch.frames_of(&name),
                    time: took,
                    slept_ms,
                    coverage: cov.clone(),
                    captured: captured_at.clone(),
                    stubs: reached,
                    ui_answered,
                    entry: None,
                    assumptions: marks,
                    ran_after_refused: after_refused::line_of(&scratch.after_refused, &name),
                    refusal: scratch.refusal_sites.of(&name),
                    errors_before_failure: scratch.errors_before_of(&name),
                });
            }
            if covering {
                crate::coverage::push(&name, cov);
            }
            out.push((name.clone(), outcome));
            // A panic in a test ends the codeunit: the session may be inconsistent.
            if panicked {
                break;
            }
            if crate::events::cancelled() {
                break;
            }
        }
        if panicked {
            not_run_after_panic(obj, &mut queue, &mut out);
        }
        session.clear_unmeasured();
        session.stop_noting_tx_ends();
        session.end_sequence_tx();
        ends.set(ends_of(&unfinished, panicked, ran_after_install));
        th.end_codeunit(session, lowered, &mut out);
        Ok(out)
    };
    // What BC's AL test runner does around the codeunit and each test method: al-runner's own steps (runner_reset.rs), or
    // the triggers of the test runner codeunit whose OnRun runs this codeunit (al_runner.rs). A scratch run has no runner.
    let ran = run_unit(
        &mut session,
        engine,
        execute,
        object,
        al_runner_object,
        &tests,
        &|why| all(Outcome::NotRun(why)),
        &mut inner,
    );
    scratch.note_ended(ends.get());
    scratch.singles_out = ended(&mut session, lowered, object, times, execute, scratch);
    let out = match ran {
        Ok(out) => out,
        Err(early) => return early,
    };
    // RequiredTestIsolation = Disabled under the TestRunnerHub: everything persists into the next codeunit, the write
    // still open when a test ended included, as the boundary commits it (QuCommitIsolation.al:695-718 QU_D11_NextCodeunitSees).
    // What a test that did not pass leaves is not pinned there (the file header of corpus:"LT QU Codeunit A"). Under a runner's TestIsolation =
    // Disabled a failed test leaves what it committed and nothing else (corpus PR 735, the file header of corpus:"LT SD Isol Commit Reader",
    // IsolProbeReader.Codeunit.al:113-120 R3): only a test that was not run leaves something not known.
    if let Some(start) = carried_from {
        carry_disabled(
            &mut session,
            start,
            runner_disabled,
            &out,
            (engine, lowered),
            object,
            (&tests, &data_driven),
            !codeunit_steps.is_empty() || on_run_refused.is_some() || super::onrun::runs_twice(lowered, object),
            changes_from,
            &skipped_installs,
            scratch,
        );
    }
    super::numbers_taken::carry_left(&session, obj, onrun_left, onrun_from, &skipped_installs);
    start.note_stopped(&mut session, scratch, &perturb, (changes_from, al_runner_object));
    out
}

/// The `[TransactionModel]` of each of `routines`; one other than AutoCommit, AutoRollback or None is refused.
fn transaction_models<'a>(
    obj: &al_ir::Object,
    routines: impl Iterator<Item = &'a usize>,
) -> Result<std::collections::HashMap<usize, al_vm::TxModel>, String> {
    let mut models = std::collections::HashMap::new();
    for &r in routines {
        for a in obj.routines[r]
            .attributes
            .iter()
            .filter(|a| a.name.eq_ignore_ascii_case("TransactionModel"))
        {
            let m = al_vm::TxModel::from_attribute(&a.text)
                .ok_or_else(|| format!("{}: unknown transaction model", a.text))?;
            models.insert(r, m);
        }
    }
    Ok(models)
}

/// BcContainerHelper's discovery pass in this session instead of the codeunit's tests (`Unit::discovery`,
/// `discovery::run_pass`); the single instances it leaves go on as a codeunit's do.
fn discover(
    session: &mut Session,
    (engine, lowered): (&Arc<Engine>, &Lowered),
    object: usize,
    company_open: &crate::install::CompanyOpenWrites,
    skipped_installs: &[al_vm::SkippedInstall],
    scratch: &mut Scratch,
    limit: Option<std::time::Duration>,
) -> Vec<(String, Outcome)> {
    let objects = scratch.discovery.clone().unwrap_or_default();
    let wrote = company_open.who.is_some() || company_open.login.is_some();
    super::discovery::run_pass(session, (engine, lowered), &objects, skipped_installs, wrote, limit);
    scratch.singles_out = ended(session, lowered, object, &[], false, scratch);
    Vec::new()
}

/// The call stack recorded last for test `name` (empty when none was).
pub(super) fn last_stack(stacks: &[(String, String)], name: &str) -> String {
    stacks
        .iter()
        .rev()
        .find(|(n, _)| n == name)
        .map(|(_, s)| s.clone())
        .unwrap_or_default()
}

/// The rest of a codeunit after a test panicked: every test left is not run.
fn not_run_after_panic(
    obj: &al_ir::Object,
    queue: &mut std::collections::VecDeque<data_driven::Item>,
    out: &mut Vec<(String, Outcome)>,
) {
    for name in queue.drain(..).map(|i| i.name) {
        let outcome = Outcome::NotRun(
            "an earlier test of this codeunit panicked (a runtime bug), so the rest of it was not run".into(),
        );
        if crate::events::wants_events() {
            crate::events::report(crate::events::TestEvent {
                codeunit: obj.id.unwrap_or(0),
                codeunit_name: obj.name.clone(),
                test: name.clone(),
                outcome: outcome.clone(),
                call_stack: String::new(),
                frames: Vec::new(),
                time: std::time::Duration::ZERO,
                slept_ms: 0,
                coverage: Vec::new(),
                captured: None,
                stubs: Vec::new(),
                ui_answered: Vec::new(),
                entry: None,
                assumptions: Vec::new(),
                ran_after_refused: None,
                errors_before_failure: Vec::new(),
                refusal: None,
            });
        }
        out.push((name, outcome));
    }
}

/// What a codeunit under Disabled isolation left for the later codeunits ([`CARRIED`]), from `start` on. `runner_disabled`:
/// the isolation is a test runner's TestIsolation = Disabled.
#[allow(clippy::too_many_arguments)]
fn carry_disabled(
    session: &mut Session,
    (start, rollbacks_at_start): (al_vm::Baseline, u64),
    runner_disabled: bool,
    out: &[(String, Outcome)],
    (engine, lowered): (&Arc<Engine>, &Lowered),
    object: usize,
    (tests, data_driven): (&[usize], &[usize]),
    // The OnRun trigger did not run to its end, or BC runs it a second time, or the whole codeunit ran after a refused step.
    from_start: bool,
    changes_from: u64,
    skipped_installs: &[al_vm::SkippedInstall],
    scratch: &Scratch,
) {
    let obj = &lowered.program.objects[object];
    // The first refused step a test of it ran after (its OnRun, a runner step, an earlier refused test, install code).
    let ran = &scratch.after_refused;
    let after_refused = (out.iter())
        .find_map(|(name, _)| ran.iter().find(|(n, _)| n == name))
        .and_then(|(_, steps)| steps.first())
        .map(|step| step.in_codeunit(&obj.name));
    let mode = if runner_disabled {
        "a test runner's TestIsolation = Disabled"
    } else {
        "RequiredTestIsolation = Disabled"
    };
    let unfinished = out.iter().find(|(_, o)| match o {
        Outcome::Pass => false,
        Outcome::Fail(_) => !runner_disabled,
        _ => true,
    }).map(|(name, o)| {
        let how = match o {
            Outcome::Fail(_) => "failed",
            _ => "was not run",
        };
        format!(
            "an earlier codeunit under {mode}, {}, wrote a table this test reads, and its test {name} {how}: what it \
             left for the later codeunits is not pinned",
            obj.name
        )
    });
    let mut tables = session.store_mut().tables_changed_since(changes_from);
    // A test that did not run to its end may have left out writes it would have made, and one that ran after a refused
    // step may have made other writes than BC's (it copied what the refused install code did not leave): the tables the
    // tests name count too, so a later reader of them is refused or flagged (`carry_after.rs` `After::mark`); not the ones
    // that the static reach of the rest cannot change (corpus-pr2364:"CCK Hub Dis B"/B1_Read writes no table). A table that
    // the reach changes and no test names does not count: with the event fan-out that is most of Base Application, and it
    // held back almost every later codeunit. A test runner's triggers run code that this reach does not name, so then every
    // table the tests name counts.
    let partial = unfinished.is_some() || after_refused.is_some();
    // BC's run may have kept what a company open changed and this one did not: behind a test that was not run or ran after a
    // refused step, or behind an open that was undone here (measured on the 28 series,
    // tests/neighbors/bump-partial-bound-undone). What those opens can change counts with another link of the chain
    // (`Carried::guard`).
    let missed_open = session.undid_started_open()
        || after_refused.is_some()
        || (out.iter()).any(|(_, o)| !matches!(o, Outcome::Pass | Outcome::Fail(_)));
    let reach = (partial || missed_open).then(|| super::not_run_link::full_reach(engine, lowered, object));
    let (mut guard, opened) = (reach.as_ref().filter(|_| missed_open))
        .map(|reach| super::not_run_link::opens_of(engine, lowered, reach))
        .unwrap_or_default();
    // The rest is what BC's run can have done otherwise: from the first routine in run order that did not run to its end,
    // or ran after a refused step, every routine that runs after it. A routine that ran to its end before that one did on
    // BC what it did here. A run after a refused step with every test at its end keeps main's rule, every routine: the
    // refused step (install code, OnRun) can be before all of them.
    let roots = partial.then(|| {
        let order: Vec<usize> = data_driven::queue(lowered, object, tests, data_driven)
            .iter()
            .map(|i| i.routine)
            .collect();
        // A data-driven case is named `Procedure[identifier]` (`data_driven.rs` `list`).
        let position = |row: &str| {
            let name = |r: &usize| obj.routines[*r].name.as_str();
            (order.iter().position(|r| name(r) == row)).or_else(|| {
                order
                    .iter()
                    .position(|r| row.strip_prefix(name(r)).is_some_and(|s| s.starts_with('[')))
            })
        };
        let first = out.iter().find(|(row, o)| {
            let stopped = match o {
                Outcome::Pass => false,
                Outcome::Fail(_) => !runner_disabled,
                _ => true,
            };
            stopped || ran.iter().any(|(n, _)| n == row)
        });
        match first
            .and_then(|(row, _)| position(row))
            .filter(|_| unfinished.is_some() && !from_start)
        {
            Some(at) => super::handlers::unit_roots_of(lowered, object, false, |r| order[at..].contains(&r)),
            None => super::handlers::unit_roots(lowered, object, true),
        }
    });
    let rest = roots
        .as_deref()
        .map(|roots| super::not_run_link::can_leave(engine, lowered, object, roots));
    // The same routines with the subscribers of the rows a Rename rewrites: they only add to what can have changed.
    let rows = roots
        .as_deref()
        .map(|roots| super::not_run_link::related_rows_reach(engine, lowered, roots));
    if let Some(rest) = &rest {
        let named: BTreeSet<u32> = (tests.iter().chain(data_driven))
            .flat_map(|&r| tables_touched(lowered, object, r))
            .collect();
        // An unbounded rest can write any of them, so `rest.tables` does not list all that it writes.
        let all = runner_disabled || rest.unbounded;
        let related = (rows.as_ref()).map(|rows| super::not_run_link::tables_changeable(engine, lowered, rows));
        let related = |t: &u32| match &related {
            Some(Some(tables)) => tables.contains(t),
            Some(None) => true,
            None => false,
        };
        tables.extend(named.iter().filter(|t| all || rest.tables.contains(t) || related(t)));
        // Those that a company open the codeunit can start can change count too.
        if let Some(reach) = &reach {
            let (open, _) = super::not_run_link::opens_of(engine, lowered, reach);
            tables.extend(open.met(&named));
        }
        // No test names what the triggers of a test runner codeunit write.
        let triggers = (scratch.runner).map(|r| super::not_run_link::runner_changes(engine, lowered, r));
        tables.extend(triggers.into_iter().flatten());
        guard.named.extend(&named);
    }
    let unbounded = unfinished.is_some() && rest.as_ref().is_some_and(|rest| rest.unbounded);
    // Isolated storage and number sequences carry over as well; who reads them later is followed only for the
    // sequences of `disabled_unpinned`.
    let changed = session.storage_set_differ(&start);
    let followed = !partial && !runner_disabled && session.rollbacks_made() == rollbacks_at_start;
    // An open that can change isolated storage and was undone, or that only BC's run of a test that was not run here, or ran
    // after a refused step, can have made (`missed_open`): it may have set or deleted any key. No key is followed, of this link or of one before it (`carry_after.rs` `follow`). Sequences stay as they are.
    let open_may_have_set_keys = opened.contains(al_vm::StorageKind::IsolatedStorage);
    // Where BC runs OnRun twice, later codeunits find the isolated storage as OnRun left it, or it is not followed.
    let twice = super::onrun::runs_twice(lowered, object);
    let served_end = super::onrun::served_end(session, scratch)
        .filter(|end| twice && !runner_disabled && end.rollbacks == rollbacks_at_start);
    // BC takes back what the tests set in isolated storage, also where an undone open leaves the keys not followed.
    let tests_taken_back = served_end.is_some();
    let onrun_end = served_end.filter(|_| !open_may_have_set_keys);
    let keys_followed = onrun_end.is_some() || followed && !twice && !open_may_have_set_keys;
    // A test runner codeunit (`runner_disabled`) can change either store in its own triggers.
    let by_rest = match &rest {
        None => al_vm::StorageKinds::NONE,
        Some(_) if runner_disabled => al_vm::StorageKinds::ALL,
        Some(rest) => rest.changeable,
    };
    let related = rows
        .as_ref()
        .filter(|_| !runner_disabled)
        .map_or(al_vm::StorageKinds::NONE, |rows| {
            super::not_run_link::storage_changeable(engine, lowered, rows)
        });
    let mut changeable = by_rest | related | opened;
    let by_calls = match roots.as_ref().filter(|_| unfinished.is_some()) {
        Some(roots) => super::not_run_link::stores_by_calls(engine, lowered, object, roots),
        None => al_vm::StorageKinds::NONE,
    };
    let held = super::carry_after::PartStores {
        by_calls,
        by_rest,
        can_change: if partial { changeable } else { al_vm::StorageKinds::NONE },
        tests_taken_back,
    };
    let storage_only_by_rest = changed.is_empty();
    let verb = if storage_only_by_rest { "can change" } else { "changed" };
    let mut storage = held.left(changed);
    let changes = !storage.is_empty();
    let undone = onrun_end.map(|end| end.undo_tests(session, &start, &mut storage, &mut changeable));
    let storage_why = (changes || !storage.is_empty()).then(|| {
        format!(
            "an earlier codeunit under {mode}, {}, {verb} isolated storage or a number sequence, which every \
                 later codeunit sees: that is not followed",
            obj.name
        )
    });
    let left = super::numbers_taken::disabled_unpinned(session, &start, followed, keys_followed, &storage);
    let mut baseline = session.capture_baseline();
    // The install code already ran for what it left; the later codeunits must not run it again on top.
    baseline.workspace_installs = Some(skipped_installs.to_vec());
    baseline.sequences_from_tests.extend(left.from_tests);
    let followed_keys = al_vm::IsoScope::Keys(left.followed_keys.clone());
    baseline.isolated_from_disabled.merge(&undone.unwrap_or_default());
    baseline.isolated_from_disabled.merge(&followed_keys);
    let mut unknown = BTreeSet::new();
    if unfinished.is_some() {
        unknown.clone_from(&tables);
        guard.unknown.clone_from(&guard.named);
    }
    let carried = Carried {
        baseline: Some(baseline),
        unknown,
        tables,
        unbounded,
        unfinished,
        storage_why,
        unpinned: left.unpinned,
        storage,
        storage_only_by_rest,
        after_refused,
        followed: left.followed,
        followed_keys: left.followed_keys,
        open_may_have_set_keys,
        changeable,
        guard,
        ..Carried::nothing()
    };
    CARRIED.with(|c| *c.borrow_mut() = Some(carried));
}

/// The codeunit's tests are done: its profile (if any) is kept (`profiling::end`), and the single instances it leaves
/// are returned (`singles_out`).
fn ended(
    session: &mut Session,
    lowered: &Lowered,
    object: usize,
    times: &[(String, std::time::Duration)],
    execute: bool,
    scratch: &mut Scratch,
) -> Option<al_vm::single_track::SingleOut> {
    crate::profiling::end(session, &lowered.program, object, times);
    if scratch.driver.watches_reads() {
        scratch.note_reads(session.take_impact_trace());
    }
    // What no test owns (the handlers after the last test) reaches every test.
    scratch.per_test.note_loose(&session.take_storage_calls());
    scratch.calls = scratch.per_test.all_calls();
    session.add_storage_calls(&scratch.calls);
    let out = singles_out(session, execute, scratch.refused_mid_run, scratch.hands_on_none());
    // Notes taken only for the partner login subscribers' SingleInstance globals (`run_codeunit_inner`) are not the lane's.
    out.filter(|_| scratch.watch)
}

/// How the tests of a codeunit ended, from the tests that did not run to their end, whether one panicked and whether one
/// ran after refused install code it touched (`ran_after_install`, which counts as refused while it ran).
fn ends_of(unfinished: &[Unfinished], test_panicked: bool, ran_after_install: bool) -> super::Ends {
    super::Ends {
        unfinished_after_start: ran_after_install || unfinished.iter().any(|u| u.ended != Ended::RefusedBeforeStart),
        refused_mid_run: ran_after_install || unfinished.iter().any(|u| u.ended == Ended::RefusedMidRun),
        test_panicked,
    }
}

/// The routines of `obj` a run calls: its OnRun trigger for a scratch run (`execute`), else its test methods, those
/// `--run-selected-only` (issue 5611) and `--parity` (issue 9744) keep (`RunOnly::keeps`).
fn test_routines(obj: &al_ir::Object, scratch: &Scratch, execute: bool) -> Vec<usize> {
    let is_on_run = |r: usize| obj.routines[r].is_trigger && obj.routines[r].name.eq_ignore_ascii_case("OnRun");
    (0..obj.routines.len())
        .filter(|&r| {
            if execute {
                return is_on_run(r);
            }
            is_test(&obj.routines[r]) && scratch.run_only.keeps(obj.id.unwrap_or(0), &obj.routines[r].name)
        })
        .collect()
}

/// The tests that run (`tests`, after `--run-selected-only` and a stability run's method order) are the codeunit's
/// `[Test]` methods in declaration order from its first one, none left out or moved before or between them, and no
/// data-driven case runs (`data_driven`). Every cell of corpus PR 1624 runs test a as the codeunit's first `[Test]`
/// method and test b, the next one, right after it (assumption `runner-function-storage`); a test BC's runner skips
/// before them, or a data-driven case, is a shape no cell measures.
fn runs_from_the_first_test(obj: &al_ir::Object, tests: &[usize], data_driven: &[usize]) -> bool {
    let declared: Vec<usize> = (0..obj.routines.len()).filter(|&r| is_test(&obj.routines[r])).collect();
    (tests.first(), data_driven.first()) == (declared.first(), None) && declared.starts_with(tests)
}

/// The routine is a `[Test]` method.
fn is_test(r: &al_ir::Routine) -> bool {
    r.attributes.iter().any(|a| a.name.eq_ignore_ascii_case("Test"))
}

/// A codeunit's session from the install baseline; in the lane with the single instances of the codeunit before.
fn new_session(
    engine: &Arc<Engine>,
    host: al_host::Host,
    own: Option<al_vm::OwnLogin>,
    baseline: Option<&al_vm::Baseline>,
    execute: bool,
) -> (Session, Option<al_vm::single_track::MovedSingles>) {
    // The lane: the single instances of the codeunit before, moved in later (`start_singles`).
    let moved = if execute {
        None
    } else {
        LANE_SINGLES.with(|c| c.borrow_mut().as_mut().and_then(Option::take))
    };
    (session_from(engine, host, own, baseline, moved.as_ref()), moved)
}

/// A session on `baseline`, in the session of its own `own` names (`in_own_session`); the temporary tables of the single
/// instances `moved` keep their ids.
fn session_from(
    engine: &Arc<Engine>,
    host: al_host::Host,
    own: Option<al_vm::OwnLogin>,
    baseline: Option<&al_vm::Baseline>,
    moved: Option<&al_vm::single_track::MovedSingles>,
) -> Session {
    let mut session = session_on(engine, host, own, baseline, moved);
    crate::profiling::begin(&mut session);
    session
}

/// [`session_from`] without a profile.
fn session_on(
    engine: &Arc<Engine>,
    host: al_host::Host,
    own: Option<al_vm::OwnLogin>,
    baseline: Option<&al_vm::Baseline>,
    moved: Option<&al_vm::single_track::MovedSingles>,
) -> Session {
    let mut session = Session::with_host(engine.clone(), in_own_session(host, own));
    session.set_own_login(own);
    if let Some(b) = baseline {
        session.restore_baseline(b);
    }
    if let Some(m) = moved {
        session.continue_temp_ids(m);
    }
    session
}

/// The host of a test codeunit's session: the run's clock and seed, perturbed by a stability run.
fn session_host(scratch: &Scratch) -> al_host::Host {
    let mut host = crate::host::host_perturbed(scratch.clock, &scratch.perturb);
    host.run_seed = scratch.run_seed.seed;
    host
}

/// The settings of the run on a new session: fault tracing when observed, the run's flags, coverage, impact trace.
fn set_up_session(session: &mut Session, scratch: &Scratch, observed: bool) {
    session.trace_faults(observed);
    scratch.flags.apply(session);
    if crate::coverage::enabled() {
        session.enable_coverage();
    }
    if scratch.trace || scratch.driver.watches_reads() {
        session.enable_impact_trace();
    }
}

/// What a test codeunit's session needs to open the company ([`Start::open`]), and to start once more ([`Start::again`]).
struct Start<'a> {
    steps: Steps<'a>,
    /// The install baseline the session starts from. Not shared between threads: the check's twin takes its data with
    /// the store the login started from ([`Steps::twin`]).
    baseline: Option<&'a al_vm::Baseline>,
    /// The `after_refusal` of the last [`Start::open`]: [`Start::scratch`] opens the same way.
    after_refusal: std::cell::Cell<bool>,
}

/// The steps that make a test codeunit's session and bring it to its login, besides the restore of the install
/// baseline: [`Steps::session`], [`Steps::before_login`]. Any thread may take them: the check's twin is made by them
/// ([`Steps::twin`]).
#[derive(Clone, Copy)]
struct Steps<'a> {
    engine: &'a Arc<Engine>,
    lowered: &'a Lowered,
    object: usize,
    /// What the install step reads of the baseline (`install_once::installs_for`).
    installs: super::install_once::FromBaseline<'a>,
    isolation: TestIsolation,
    execute: bool,
    observed: bool,
    /// Single instances of an earlier codeunit moved in (`new_session`).
    moved_in: bool,
    /// The session runs a login of its own on the run's one login, with this `SessionId()` (`own_session_id`); a new
    /// session of the codeunit and the check's twin take the same.
    own_session: Option<al_vm::OwnLogin>,
}

type Opened = (
    Vec<al_vm::SkippedInstall>,
    (crate::install::CompanyOpenWrites, al_builtins::assumptions::HitBits),
);

impl Start<'_> {
    /// What publishing the app does first (its install codeunits, then commit), then the session enters the codeunit and
    /// opens the company ([`open_company`]): the installs that could not run, and what the open left.
    fn open(
        &self,
        session: &mut Session,
        scratch: &Scratch,
        perturb: &crate::stability::Perturb,
        after_refusal: bool,
    ) -> Result<Opened, crate::install::NotOpened> {
        self.after_refusal.set(after_refusal);
        let skipped = self.steps.before_login(session, scratch);
        // Company Triggers when the test session opens the company, before the codeunit's OnRun and first test (ADR-046
        // amendment 1, A4 item 10). What the step relied on counts for every test of the session
        // (`mark_test_start_assumptions`).
        let opened = open_company(self, session, &skipped, perturb, scratch, after_refusal)?;
        // From here on the codeunit's own run: its OnRun, its tests and their handlers (`Scratch::storage_calls`).
        session.start_counting_storage_calls();
        Ok((skipped, opened))
    }

    /// The baseline the check's twin runs the install code on ([`Steps::twin`]): only where the session ran it on its
    /// baseline (`FromBaseline::NotInstalled`), frozen so that the twin's thread may take it. `None` too for a baseline
    /// that cannot be frozen: the twin then runs the install code on no baseline.
    fn twin_baseline(&self) -> Option<al_vm::SharedBaseline> {
        let not_installed = matches!(self.steps.installs, super::install_once::FromBaseline::NotInstalled);
        not_installed.then(|| self.baseline?.freeze().ok()).flatten()
    }

    /// A session at the codeunit's start state, made by the same steps as its session ([`Start::open`], `after_refusal`
    /// as its last open), without its profile, coverage and trace: the code it runs reaches no test
    /// (`not_run_link.rs` `note_stopped`). With it the tables a test of that session is watched for when it begins
    /// (`run_codeunit_inner`: those the login and the Company Triggers subscribers wrote, and those of install code that
    /// could not run). `None` when single instances of an earlier codeunit moved into the codeunit's session, or the open
    /// did not end. What the open relied on marks every later codeunit's tests through its own open.
    fn scratch(&self, scratch: &Scratch, perturb: &crate::stability::Perturb) -> Option<(Session, BTreeSet<u32>)> {
        if self.steps.moved_in {
            return None;
        }
        let s = &self.steps;
        let mut session = session_on(s.engine, session_host(scratch), s.own_session, self.baseline, None);
        scratch.flags.apply(&mut session);
        let (skipped, (company_open, _)) =
            (self.open(&mut session, scratch, perturb, self.after_refusal.get())).ok()?;
        let watched = with_skipped(company_open.watched().iter(), &skipped);
        Some((session, watched))
    }

    /// `held_login::carried_marks` of the codeunit's session, without the carry mark where `held_login::mark_carried`
    /// says it gets none.
    fn carried(
        &self,
        session: &mut Session,
        carried: bool,
        wrote: crate::install::CompanyOpenWrites,
        hits: al_builtins::assumptions::HitBits,
    ) -> (crate::install::CompanyOpenWrites, al_builtins::assumptions::HitBits) {
        let s = &self.steps;
        let carried = held_login::mark_carried(carried, &wrote, (s.lowered, s.object), s.moved_in);
        held_login::carried_marks(session, carried, wrote, hits)
    }

    /// At the end of the codeunit's run in `session`: what it left without its database events, for a chain walk that
    /// asks (`not_run_link.rs` `note_stopped`; `changes_from` and the runner codeunit `runner` as there), asked in a
    /// session from its start state ([`Start::scratch`]).
    fn note_stopped(
        &self,
        session: &mut Session,
        scratch: &Scratch,
        perturb: &crate::stability::Perturb,
        (changes_from, runner): (u64, Option<usize>),
    ) {
        let s = &self.steps;
        let link = (s.object, s.isolation != TestIsolation::Disabled);
        let at_start = || self.scratch(scratch, perturb);
        super::not_run_link::note_stopped(session, s.engine, s.lowered, link, (changes_from, runner), at_start);
    }

    /// A new session in place of one whose open did not end, set up as the first ([`set_up_session`]).
    fn again(&self, scratch: &Scratch, moved: Option<&al_vm::single_track::MovedSingles>) -> Session {
        self.steps.session(scratch, self.baseline, moved)
    }
}

impl Steps<'_> {
    /// A new session on `baseline` with the single instances `moved`, set up for the run ([`set_up_session`]).
    fn session(
        &self,
        scratch: &Scratch,
        baseline: Option<&al_vm::Baseline>,
        moved: Option<&al_vm::single_track::MovedSingles>,
    ) -> Session {
        let mut session = session_from(self.engine, session_host(scratch), self.own_session, baseline, moved);
        set_up_session(&mut session, scratch, self.observed);
        session
    }

    /// The steps before the login: the install code's leftovers (or its run), the facts of the engine, the codeunit
    /// entered. Returns the installs that could not run.
    fn before_login(&self, session: &mut Session, scratch: &Scratch) -> Vec<al_vm::SkippedInstall> {
        // No single instance of an earlier codeunit moved in: the session is as `install_once` makes one.
        let skipped = super::install_once::installs_for(
            self.lowered,
            session,
            self.installs,
            scratch,
            self.execute,
            self.observed,
            !self.moved_in,
        );
        // What install code wrote is known only in part (ADR-046): the tests read it through the facts of this engine.
        crate::install::ensure_facts(self.engine, self.lowered, scratch.perturb.install_order);
        enter_test_codeunit(session, scratch, self.object, self.isolation);
        started_sessions(session, self.lowered);
        skipped
    }

    /// The twin of the login replay check (`login_replay.rs`): a new session brought to its login by the same steps as
    /// the codeunit's session, so that, once it starts from the store the session's login started from
    /// (`Session::start_from`: the install baseline's data, which is not shared between threads, comes with it), it
    /// holds before its thaw what the session held before its login, as the replay's target does, the fields the thaw
    /// keeps from its target included. Single instances an earlier codeunit left are not moved into it (they were moved
    /// into the session, and a run with them takes no start, `NotTaken::MovedIn`). Where the session ran the install
    /// code itself, the twin runs it too, on the baseline `on` the session ran it on ([`Start::twin_baseline`]).
    fn twin(&self, scratch: &Scratch, on: Option<&al_vm::SharedBaseline>) -> Session {
        let on = on.map(|b| b.thaw(Some(self.engine)));
        let mut twin = self.session(scratch, on.as_ref(), None);
        self.before_login(&mut twin, scratch);
        twin
    }
}

/// Takes over the moved single instances and starts the notes (not for a codeunit the runner runs with
/// Codeunit.Run: `execute`). Without a watch and without moved instances nothing is noted.
fn start_singles(session: &mut Session, execute: bool, moved: Option<al_vm::single_track::MovedSingles>, watch: bool) {
    if execute {
        return;
    }
    if let Some(m) = moved {
        session.adopt_single_instances(m);
    }
    if watch {
        session.track_single_instances();
    }
}

/// A test method begins: its number for the SingleInstance notes (ADR-066 amendment 7). Without `Scratch::watch` the
/// lane uses no notes: 0. Notes the numbers OnRun and the runner steps before this test took (ADR-070 decision 3).
fn test_begins(scratch: &mut Scratch, session: &mut Session) -> u32 {
    let n = session.single_test_begins();
    super::order_hint::note_taken(scratch, session, "");
    if scratch.watch { n } else { 0 }
}

/// What the session did with the watched single instances; in the lane, hands the instances to the next codeunit.
/// `refused`: a test of the codeunit was refused while it ran, so what it left is not what BC's run to the end would
/// have left (ADR-066 amendment 3, R3): it is no change for the decision. `hands_on_none`: it hands nothing on (the next
/// codeunit starts without single instances; `Scratch::hands_on_none`).
fn singles_out(
    session: &mut Session,
    execute: bool,
    refused: bool,
    hands_on_none: bool,
) -> Option<al_vm::single_track::SingleOut> {
    let out = session
        .single_out()
        .map(|o| al_vm::single_track::SingleOut { refused, ..o });
    if execute {
        return out;
    }
    LANE_SINGLES.with(|c| {
        if let Some(slot) = c.borrow_mut().as_mut() {
            *slot = (!hands_on_none).then(|| session.take_single_instances());
        }
    });
    out
}

std::thread_local! {
    /// While the lane runs a BC session's codeunits on this thread (`single_lane.rs`): the single instances the last
    /// codeunit left, moved into the next codeunit's session (`al_vm::single_track::MovedSingles`). `None`: no lane.
    pub(crate) static LANE_SINGLES: std::cell::RefCell<Option<Option<al_vm::single_track::MovedSingles>>> =
        const { std::cell::RefCell::new(None) };
}

thread_local! {
    /// What the last codeunit with RequiredTestIsolation = Disabled that ran on this thread left. A baseline holds `Rc`s
    /// and stays on its thread: the codeunits that start from it run on the same one (`corpus.rs`).
    pub(crate) static CARRIED: std::cell::RefCell<Option<Carried>> = const { std::cell::RefCell::new(None) };
}

/// What a codeunit with RequiredTestIsolation = Disabled left for the codeunits after it ([`CARRIED`]).
pub(crate) struct Carried {
    /// Its committed data at its end: where a later codeunit that reads one of `tables` starts. `None`: it did not run,
    /// and the codeunit before it left nothing.
    pub baseline: Option<al_vm::Baseline>,
    /// The tables it changed.
    pub tables: BTreeSet<u32>,
    /// Why what it left is not known (a test of it did not pass): a later codeunit that reads a table of `unknown` is
    /// not run.
    pub unfinished: Option<String>,
    /// The tables of `tables` whose rows are not known (`unfinished`): those of a link that did not run to its end, and
    /// those a link after it changed unless that link ran to a result without reading or writing one of them
    /// (`chain_walk.rs` `known_run`). The tables earlier links left stay known: a later link writes only its own
    /// `tables`.
    pub unknown: BTreeSet<u32>,
    /// `tables` do not bound what a link that did not run to its end left (`not_run_link::can_leave`: a part of
    /// its reach is not known or writes a table not known statically, such as through a RecordRef), or a discovery pass
    /// that did not run to its end left it. Every table of `tables` counts as not known (`carry_after.rs` `After::new`),
    /// those later links add included (`carry_after.rs` `follow`): main's answer.
    pub unbounded: bool,
    /// The stores it changed, number sequences and isolated storage apart (`al_vm::StorageKinds`): a later codeunit whose
    /// run makes a call of one of these kinds counts as reading what it left (`carry_after.rs` `After::read_storage`).
    pub storage: al_vm::StorageSet,
    /// The part of `storage` that `storage_why` covers: what a later run refuses to read. What `storage` holds besides is
    /// pinned (an OnRun's, `numbers_taken.rs`) and is not refused for the reason of another link (`carry_after.rs`
    /// `After::refusal`).
    pub unpinned: al_vm::StorageSet,
    /// No codeunit of the carry changed a store: `storage` holds only what the rest of one that stopped can change
    /// ([`Carried::changed_a_store`]).
    pub storage_only_by_rest: bool,
    /// A BcContainerHelper discovery pass that did not run to its end left it (`discovery::not_known`): a later codeunit
    /// whose static reach can touch number sequences or isolated storage also counts as reading them
    /// (`discovery::reach_reads_storage`).
    pub storage_by_reach: bool,
    /// Why what it left there is not followed (set with `storage`): such a later codeunit is not run.
    pub storage_why: Option<String>,
    /// A test of it ran after a refused step (ADR-083): what it left is not BC's. A later codeunit that reads `tables`
    /// runs, its tests flagged `ran-after-refused-step` with this step (`carry_after.rs` `After::mark`).
    pub after_refused: Option<after_refused::Step>,
    /// What its `OnRun` left is exactly the state the codeunit started from (`Session::holds_what_it_started_from`, and
    /// the same workspace installs): a session started from `baseline` starts as one started from that state.
    pub as_started: bool,
    /// Every writer on the TestRunnerHub that the carry holds ran under RequiredTestIsolation = Disabled
    /// (`carry_after.rs` `writer_disabled`; set by `chain_walk.rs`).
    pub hub_disabled: bool,
    /// The sequences (company, name) a codeunit of the carry inserted and that are followed by name: `storage` holds them
    /// and `unpinned` does not (`numbers_taken.rs` `disabled_unpinned`). A later link that is not a known run and can take
    /// a number of one makes it unpinned again (`carry_after.rs` `follow`). Empty: no rule reads it.
    pub followed: BTreeSet<(String, String)>,
    /// The isolated storage slots `unpinned` leaves out, followed by key (`numbers_taken.rs` `disabled_unpinned`).
    pub followed_keys: BTreeSet<(String, String)>,
    /// A company open that this link undid or can have missed may have set or deleted a key: none of the links before it is
    /// followed on.
    pub open_may_have_set_keys: bool,
    /// The stores a link of the carry without a complete result ([`Carried::partial`]), or one whose run read what such a
    /// link left, can have changed otherwise than BC's run of it did: what it changed here and what its static reach can
    /// change (`not_run_link::changeable_storage`). Nothing is known of these stores once a link changed one
    /// (`carry_after.rs` `follow`); a store no such link can change stays followed.
    pub changeable: al_vm::StorageKinds,
    /// A codeunit of the carry whose OnRun BC runs twice named isolated storage an earlier codeunit changed
    /// (`carry_after.rs` `After::named_changed`), and does not declare RequiredTestIsolation = Disabled: what isolated storage
    /// holds rests on an assumption (`carry_after.rs` `After::mark_read`). Under Disabled the keys are marked one by one
    /// (`Baseline::isolated_from_disabled`).
    pub onrun_named_changed: bool,
    /// The tables that count only once a company open can have changed them (`carry_after.rs` `follow`).
    pub guard: super::not_run_link::OpenGuard,
}

impl Carried {
    /// What a codeunit that left nothing new carries: the state it was given (`baseline: None`, which the chain fills
    /// with that state, `chain_walk.rs`).
    pub fn nothing() -> Carried {
        Carried {
            baseline: None,
            tables: BTreeSet::new(),
            unfinished: None,
            unknown: BTreeSet::new(),
            unbounded: false,
            storage: Default::default(),
            unpinned: Default::default(),
            storage_only_by_rest: false,
            storage_by_reach: false,
            storage_why: None,
            after_refused: None,
            as_started: false,
            hub_disabled: false,
            followed: BTreeSet::new(),
            followed_keys: BTreeSet::new(),
            open_may_have_set_keys: false,
            changeable: al_vm::StorageKinds::NONE,
            onrun_named_changed: false,
            guard: Default::default(),
        }
    }

    /// A link of the carry has no complete result: a test of it failed, was refused or not run, or ran after a refused step.
    pub fn partial(&self) -> bool {
        self.unfinished.is_some() || self.after_refused.is_some()
    }

    /// A link of the carry changed a store here, or was not run as a whole and its known reach changes one. Only then does
    /// `changeable` widen what is held back (`carry_after.rs` `follow`).
    pub fn changed_a_store(&self) -> bool {
        !self.storage.is_empty() && !self.storage_only_by_rest
    }
}

/// Sets a session's stop flag when a test has used more than its limit of CPU time. The time the
/// test thread computes is counted, not the wall time, so the load of the machine cannot stop a
/// test (an outcome must not depend on it). A wall-clock backstop, `WALL_BACKSTOP` times the limit (saturating: a
/// limit too large for that has no backstop),
/// still ends a test that hangs without computing. One thread per test that is run; it polls
/// until the limit or until `finish`. Where the thread's CPU clock cannot be read, the wall clock
/// counts.
pub(crate) struct Watchdog {
    pub(crate) done: std::sync::mpsc::Sender<()>,
    pub(crate) thread: std::thread::JoinHandle<Option<Stopped>>,
}

/// The clock whose reading stopped a test at its time limit (al-runner issue 8168): the outputs name it as the `clock` of the
/// timeout row (`alrunner-cli` `output.rs` `stopped_by_clock`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum Stopped {
    /// The test thread's CPU time passed the limit.
    Cpu,
    /// The wall clock did: the backstop of `WALL_BACKSTOP` times the limit, or the limit where no CPU clock can be read.
    Wall,
}

/// The reason of a test (or, with `place`, its codeunit's OnRun) that the clock `stopped` stopped at its time `limit`. It starts
/// as `TIME_LIMIT_REASON`, which the outputs turn into the timeout row; the clock's words decide its `clock`.
fn time_limit_reason(stopped: Option<Stopped>, limit: Option<std::time::Duration>, place: &str) -> String {
    let clock = match stopped {
        Some(Stopped::Wall) => "of wall time",
        Some(Stopped::Cpu) | None => "of CPU time",
    };
    format!(
        "{TIME_LIMIT_REASON}{} s {clock} and was stopped (--test-timeout-secs){place}; BC may have ended it differently or not at all",
        limit.map_or(0, |l| l.as_secs())
    )
}

/// Which clock stops a test now: `cpu` is the CPU time the test thread used (`None`: no CPU clock), `wall` the wall time of
/// the test. With a CPU clock the CPU time counts and the wall clock is the backstop; without one the wall clock counts.
fn stop_by(cpu: Option<std::time::Duration>, wall: std::time::Duration, limit: std::time::Duration) -> Option<Stopped> {
    match cpu {
        Some(cpu) if cpu >= limit => Some(Stopped::Cpu),
        Some(_) if wall >= limit.saturating_mul(WALL_BACKSTOP) => Some(Stopped::Wall),
        Some(_) => None,
        None if wall >= limit => Some(Stopped::Wall),
        None => None,
    }
}

/// The flags the watchdog of a test also stops it for: `cancel` (al-runner issue 10247; for a test run too), and for a
/// test run the run's stop at its hard memory limit (ADR-066 amendment 10, decision 6; `Hooks::halt`).
fn watched_stops(execute: bool) -> Vec<Arc<std::sync::atomic::AtomicBool>> {
    let halt = if execute { None } else { crate::events::halt_flag() };
    crate::events::cancel_flag().into_iter().chain(halt).collect()
}

/// The reason of a test refused with `r`. When the runner stopped this test (`al_vm::STOPPED`): the run's memory limit
/// when the run stopped there, else "cancelled" when the run was cancelled (al-runner issue 10247). Any other refusal,
/// a runtime panic among them, keeps its own reason.
fn not_run_reason(r: Refusal) -> String {
    match crate::events::halted() {
        Some(why) if r == al_vm::STOPPED => why,
        _ if r == al_vm::STOPPED && crate::events::cancelled() => "cancelled".into(),
        _ => r.into_reason(),
    }
}

/// How the reason of a test the time limit stopped starts (the outputs turn it into `Test exceeded <N>s timeout.`).
const TIME_LIMIT_REASON: &str = "the test used more than the time limit of ";

/// Where the reason of an OnRun the time limit stopped says it was stopped.
const ON_RUN_PLACE: &str = " in the test codeunit's OnRun trigger, before its tests";

/// Whether `reason` is that of a row the time limit stopped (`TIME_LIMIT_REASON`).
pub(super) fn is_time_limit(reason: &str) -> bool {
    reason.starts_with(TIME_LIMIT_REASON)
}

/// How many times the limit the wall clock may run before a test that does not compute is stopped.
pub(crate) const WALL_BACKSTOP: u32 = 10;
/// How often the watchdog reads the CPU clock.
pub(crate) const WATCHDOG_POLL: std::time::Duration = std::time::Duration::from_millis(50);

impl Watchdog {
    /// Watches the calling thread.
    #[cfg(test)]
    pub(crate) fn start(flag: Arc<std::sync::atomic::AtomicBool>, limit: std::time::Duration) -> Watchdog {
        Watchdog::start_paused(flag, limit, Vec::new(), None)
    }

    /// [`Watchdog::start`] that also stops the routine when one of `also` is set (`cancel`, the memory halt), and whose
    /// wall clock leaves out the time `paused` counts (the time a debugger kept the
    /// test stopped, ADR-048 decision 9). A stopped thread uses no CPU time, so only the wall clock needs it.
    pub(crate) fn start_paused(
        flag: Arc<std::sync::atomic::AtomicBool>,
        limit: std::time::Duration,
        also: Vec<Arc<std::sync::atomic::AtomicBool>>,
        paused: Option<Arc<crate::events::PauseClock>>,
    ) -> Watchdog {
        let paused_at_start = paused.as_ref().map(|p| p.total()).unwrap_or_default();
        let clock = crate::cpuclock::ThreadClock::current();
        // The thread's CPU clock counts from the thread's birth, and a worker thread runs many tests:
        // the limit is measured from the reading at the start of this test.
        let base = clock.as_ref().and_then(|c| c.read()).unwrap_or_default();
        let (done, rx) = std::sync::mpsc::channel::<()>();
        let thread = std::thread::spawn(move || {
            let started = std::time::Instant::now();
            // The wall time of the test, without the time a debugger kept it stopped.
            let elapsed = || {
                let stopped = paused
                    .as_ref()
                    .map(|p| p.total().saturating_sub(paused_at_start))
                    .unwrap_or_default();
                started.elapsed().saturating_sub(stopped)
            };
            loop {
                match rx.recv_timeout(WATCHDOG_POLL) {
                    Err(std::sync::mpsc::RecvTimeoutError::Timeout) => {}
                    _ => return None,
                }
                if also.iter().any(|c| c.load(std::sync::atomic::Ordering::Relaxed)) {
                    flag.store(true, std::sync::atomic::Ordering::Relaxed);
                    return None;
                }
                let used = clock
                    .as_ref()
                    .and_then(|c| c.read())
                    .map(|cpu| cpu.saturating_sub(base));
                if let Some(stopped) = stop_by(used, elapsed(), limit) {
                    flag.store(true, std::sync::atomic::Ordering::Relaxed);
                    return Some(stopped);
                }
            }
        });
        Watchdog { done, thread }
    }

    /// Ends the watch; the clock that stopped the test when the limit passed first.
    pub(crate) fn finish(self) -> Option<Stopped> {
        let _ = self.done.send(());
        self.thread.join().unwrap_or(None)
    }
}

/// Test `test_no` ended. Notes it in `Scratch::unfinished_at` when it started and did not run to its end, or a runner
/// step around it did not (ADR-066 amendment 7, option 1); notes the numbers it took (ADR-070 decision 3) and, in a
/// watched codeunit, its number (ADR-070 decision 4).
fn note_test_ended(
    scratch: &mut Scratch,
    session: &mut Session,
    ended: Option<Ended>,
    runner_refused: bool,
    test_no: u32,
    name: &str,
) {
    if ended.is_some_and(|e| e != Ended::RefusedBeforeStart) || runner_refused {
        scratch.unfinished_at.push((test_no, name.to_string()));
    }
    super::order_hint::note_taken(scratch, session, name);
    if scratch.watch {
        scratch.test_numbers.push((test_no, name.to_string()));
    }
}

/// How a test of the codeunit that did not run to its end ended.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Ended {
    RefusedBeforeStart,
    RefusedMidRun,
    Failed,
}

/// A test of the codeunit that did not run to its end, for the tests after it (ADR-083).
struct Unfinished {
    /// The step a later test names in its reporter line.
    step: after_refused::Step,
    ended: Ended,
    /// The test method (an index into the codeunit's routines); `None` for OnRun and a runner step.
    routine: Option<usize>,
    /// For a failed test: the manual bindings (`BindSubscription`) it made and left alive, for example on a global of the
    /// test codeunit, because it failed before its `UnbindSubscription` (al-runner issue 6924).
    bindings: LeftBindings,
}

/// The manual bindings a failed test left alive ([`left_bindings`]).
#[derive(Default)]
struct LeftBindings {
    /// A later failure while one of them is bound is not trusted.
    untrusted: Vec<usize>,
    /// A later test starts with them as on BC: a later failure is trusted.
    kept: Vec<usize>,
}

impl Unfinished {
    /// The codeunit's OnRun, refused for reason `why`: a refused step for every test (ADR-083 decision 2).
    fn on_run(why: &str) -> Unfinished {
        Unfinished {
            step: after_refused::Step::new("refused OnRun", why),
            ended: Ended::RefusedMidRun,
            routine: None,
            bindings: LeftBindings::default(),
        }
    }

    /// Whether this failed test can have changed the `Random` numbers a later test drew (main's check, kept by ADR-083
    /// decision 1 as a flagged failure): its reach draws from or reseeds the sequence, and the later test drew numbers the
    /// run seed did not restart (`drew_carried`, ADR-061), or any inherited numbers when this test's reach can call
    /// `Randomize(n)`. The walk of its reach (about 150 ms with Microsoft's apps) runs only for a later failure that drew.
    fn drew_for(
        &self,
        events: &al_vm::events::Registry,
        lowered: &Lowered,
        index: &ReachIndex,
        object: usize,
        drew_carried: bool,
    ) -> bool {
        let Some(routine) = self.routine else {
            return false;
        };
        let facts = test_reach_facts(events, lowered, index, object, routine);
        facts.random() && (drew_carried || facts.seeds_random())
    }

    /// A runner step around test `name` that did not run to its end: a refused step for every later test.
    fn runner_step(name: &str, why: &str) -> Unfinished {
        Unfinished {
            step: after_refused::Step::new(&format!("refused runner step around test {name}"), why),
            ended: Ended::RefusedMidRun,
            routine: None,
            bindings: LeftBindings::default(),
        }
    }
}

/// The manual bindings alive after a failed test that were not alive when it started, split in two: those a later failure
/// does not trust, and those a later test starts with as on BC. Kept, under a runner corpus PR 1465 measured (`measured`:
/// the test codeunit's instance, isolation::failed_test_runner_measured), after a trusted failure raised by the body of a
/// TransactionModel AutoCommit test (`CodeunitSequences::body_failed_as_measured`, as every P5 cell fails): the binding of a
/// manual subscriber held in a global of the test codeunit, neither of them SingleInstance (assumption
/// `binding-after-failed-test`, tests/al-language-isolation-probe/src/SqBindFailed.al P5a :36, SqReader.al:257; a local
/// binding ends with its test, P5b :85, and is not alive here).
fn left_bindings(
    session: &Session,
    before: &[usize],
    ended: Ended,
    measured: Option<(&Lowered, &std::rc::Rc<std::cell::RefCell<al_builtins::value::Instance>>)>,
    sequences: Option<&crate::isolation::CodeunitSequences>,
) -> LeftBindings {
    use al_builtins::value::Value;
    if ended != Ended::Failed {
        return LeftBindings::default();
    }
    let left = session
        .bound_subscriptions()
        .into_iter()
        .filter(|b| !before.contains(b));
    let body_measured = sequences.is_some_and(|s| s.body_failed_as_measured());
    let Some((lowered, instance)) = measured.filter(|_| ended == Ended::Failed && body_measured) else {
        return LeftBindings {
            untrusted: left.collect(),
            kept: Vec::new(),
        };
    };
    let single = |object: u32| crate::login::single_instance(lowered, object as usize);
    let globals: Vec<usize> = match instance {
        instance if !single(instance.borrow().object) => instance
            .borrow()
            .globals
            .iter()
            .filter_map(|g| match g {
                Value::Codeunit(rc) if !single(rc.borrow().object) => Some(std::rc::Rc::as_ptr(rc) as usize),
                _ => None,
            })
            .collect(),
        _ => Vec::new(),
    };
    let (untrusted, kept) = left.partition(|b| !globals.contains(b));
    LeftBindings { untrusted, kept }
}

/// A test starts with a binding an earlier failed test of the codeunit left (`LeftBindings::kept`): it runs on
/// assumption `binding-after-failed-test`.
fn assume_kept_bindings(unfinished: &[Unfinished], bound: &[usize]) {
    if unfinished
        .iter()
        .any(|u| u.bindings.kept.iter().any(|b| bound.contains(b)))
    {
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::BindingAfterFailedTest);
    }
}

/// The step test `name` is for a later test: how it ended and `why` (its outcome's text).
fn step_of(name: &str, ended: Ended, why: &str) -> after_refused::Step {
    let what = match ended {
        Ended::Failed => format!("failed test {name}"),
        Ended::RefusedBeforeStart | Ended::RefusedMidRun => format!("refused test {name}"),
    };
    after_refused::Step::new(&what, why)
}

/// How a test that did not pass ended (`None`: it passed or was skipped).
fn ended_of(outcome: &Outcome, began: bool) -> Option<Ended> {
    match outcome {
        Outcome::NotRun(_) if !began => Some(Ended::RefusedBeforeStart),
        Outcome::NotRun(_) => Some(Ended::RefusedMidRun),
        Outcome::Fail(_) => Some(Ended::Failed),
        _ => None,
    }
}

/// The AL error a call ended with, if any.
fn on_run_error<T>(ran: &Result<T, Signal>) -> Option<&AlError> {
    ran.as_ref().err().and_then(Signal::raised)
}

/// Ends OnRun's time limit when a runner step around OnRun was refused: the watchdog stops and the Sleep budget ends, so
/// that neither reaches the tests that run after it.
fn end_on_run_limit(session: &mut Session, watchdog: Option<Watchdog>) {
    let _ = watchdog.and_then(Watchdog::finish);
    session.end_sleep_budget();
}

/// The OnRun trigger's result `ran`, with a stop by the time `limit` (`timed_out`: the clock that stopped it) named. The
/// reasons start as a test method's do, so the outputs give the same timeout row (`Test exceeded <N>s timeout.`); the rest
/// names the trigger. Ends the trigger's Sleep budget.
fn on_run_time_limit<T>(
    session: &mut Session,
    ran: Result<T, Signal>,
    limit: Option<std::time::Duration>,
    timed_out: Option<Stopped>,
) -> Result<T, Signal> {
    let slept_out = session.sleep_budget_passed();
    let slept_ms = session.slept_in_test_ms();
    session.end_sleep_budget();
    match ran {
        Err(Signal::Unsupported(_)) if slept_out => Err(Signal::unsupported(format!(
            "{TIME_LIMIT_REASON}{} s and was stopped (--test-timeout-secs){ON_RUN_PLACE}: its Sleep calls asked to wait {slept_ms} ms in total (Sleep does not wait here; the time it asks for counts toward the limit)",
            limit.map_or(0, |l| l.as_secs())
        ))),
        Err(Signal::Unsupported(_)) if timed_out.is_some() => {
            Err(Signal::unsupported(time_limit_reason(timed_out, limit, ON_RUN_PLACE)))
        }
        r => r,
    }
}

/// What the codeunit's isolation starts after OnRun, before its first test: Function isolation's checkpoint, which returns
/// the database to its state after OnRun when each test ends (corpus isolation probe T5 and T6;
/// oracle/28/xunit-isolation-function.xml); under Codeunit isolation the number sequences, for what a failed test leaves of
/// them (isolation::after_test); and the rows the tests write, for a page background task's locking read (al-vm
/// bg_readisolation_lock.rs; `onrun_from`: the store's change counter before OnRun). `(measured_runner, execute)`:
/// [`crate::isolation::failed_test_runner_measured`], a scratch run.
fn start_isolation(
    session: &mut Session,
    isolation: TestIsolation,
    (measured_runner, execute): (bool, bool),
    onrun_from: u64,
) -> (Option<Checkpoint>, Option<crate::isolation::CodeunitSequences>) {
    let checkpoint = (isolation == TestIsolation::Function).then(|| Checkpoint::take(session));
    // What the SaveValues pages hold, for the end of each test (al-vm `pages/open/values_test_end.rs`); not in a scratch run.
    let page_values = session.begin_page_values(checkpoint.is_some() && !execute);
    let checkpoint = checkpoint.map(|c| c.with_page_values(page_values));
    // The transaction ends an earlier codeunit noted for its sequences (CodeunitSequences::begin) end here.
    session.stop_noting_tx_ends();
    let sequences = (isolation == TestIsolation::Codeunit)
        .then(|| crate::isolation::CodeunitSequences::begin(session, measured_runner));
    // What an asserterror leaves of a Delete there reads them (al-vm `sequence_start/tx_changes.rs` `disabled_step_fate`).
    if isolation == TestIsolation::Disabled {
        session.note_tx_ends(false);
    }
    session.begin_codeunit_row_locks(isolation == TestIsolation::Codeunit && !execute, onrun_from);
    (checkpoint, sequences)
}

/// MinimumActiveRowVersion takes its value when the codeunit's tests begin, under TestIsolation = Codeunit and under
/// RequiredTestIsolation = Function on the hub (corpus the file header of corpus:"MRV Default Tests", codeunits
/// 97988 and 97989 at lines 152-206). Other isolations are not probed.
fn start_min_row_version(session: &mut Session, isolation: TestIsolation, hub: bool) {
    match isolation {
        TestIsolation::Codeunit => session.freeze_min_active_row_version(),
        TestIsolation::Function if hub => session.freeze_min_active_row_version(),
        _ => {}
    }
}

/// The data rows of `r` carry what their source read: notes in `listed` a source that read a carried key.
fn note_carried_key_read(session: &mut Session, r: usize, listed: &mut Vec<usize>) {
    if (session.take_marks_for_later()).has(Assumption::DisabledTestIsolatedKeyNextCodeunit) {
        listed.push(r);
    }
}

/// The assumptions of the row that ended, and, for a case of a data-driven procedure whose source read a carried key
/// (`case_of_a_carried_key_read`), the one of that read.
fn marks_of_row(session: &mut Session, case_of_a_carried_key_read: bool) -> Vec<Assumption> {
    let mut marks = session.take_marks_for_later();
    if case_of_a_carried_key_read {
        marks = marks.with(Assumption::DisabledTestIsolatedKeyNextCodeunit);
    }
    al_builtins::assumptions::listed(marks)
}

/// The marks every test of the codeunit starts with: the program's own (`ir::Program::assumes`, which no lowering fills
/// today: what a table rests on is `ir::Program::assumed_objects`, marked per use), when the codeunit's OnRun shape is
/// assumed `TestCodeunitOnRunRows`, and `company_open`, the marks of the login and Company Triggers step that opened the
/// company for this session before its first test (orchestrator decision 2026-11-15, al-runner issue 8060: every test of
/// the session runs on what that step left).
fn mark_test_start_assumptions(
    lowered: &Lowered,
    on_run_shape_assumed: bool,
    company_open: al_builtins::assumptions::HitBits,
) {
    al_builtins::assumptions::add_hit_bits(company_open);
    if on_run_shape_assumed {
        al_builtins::assumptions::assume(Assumption::TestCodeunitOnRunRows);
    }
    for &a in &lowered.program.assumes {
        al_builtins::assumptions::assume(a);
    }
}

/// The assumptions the install of the app of test codeunit `object` rests on, in the install order `order`
/// (`InstallFacts::assumed_apps`); every test of the codeunit starts with them.
fn app_install_marks(
    engine: &Engine,
    lowered: &Lowered,
    object: usize,
    order: crate::stability::MethodOrder,
) -> al_builtins::assumptions::HitBits {
    let facts = crate::install::ensure_facts(engine, lowered, order);
    let app = lowered.program.objects.get(object).map(|o| o.app);
    let marks = app.and_then(|a| facts.assumed_apps.get(&a)).into_iter().flatten();
    marks.fold(al_builtins::assumptions::HitBits::EMPTY, |bits, &a| bits.with(a))
}

#[cfg(test)]
mod tests {
    use super::{Stopped, WATCHDOG_POLL, Watchdog, not_run_reason, stop_by};
    use std::sync::Arc;

    /// A cancel names only the test it stopped (al-runner issue 10247): once `cancel` is set, a test the runner stopped
    /// reads "cancelled", and a test refused for its own reason, a runtime panic among them, keeps that reason.
    #[test]
    fn a_cancel_names_the_test_it_stopped_and_keeps_every_other_reason() {
        let cancel = Arc::new(std::sync::atomic::AtomicBool::new(true));
        crate::events::install(crate::events::Hooks {
            cancel: Some(cancel),
            ..Default::default()
        });
        let stopped = not_run_reason(al_vm::STOPPED.into());
        let panicked = not_run_reason("runtime panic (bug): boom".into());
        crate::events::uninstall();
        assert_eq!(stopped, "cancelled");
        assert_eq!(panicked, "runtime panic (bug): boom");
    }

    /// The limit counts the CPU time of the test thread: a thread that waits is not stopped at the
    /// limit (the machine's load must not decide an outcome), one that computes is.
    #[cfg(unix)]
    #[test]
    fn the_time_limit_counts_cpu_time_not_wall_time() {
        let limit = std::time::Duration::from_millis(200);
        let flag = Arc::new(std::sync::atomic::AtomicBool::new(false));
        let w = Watchdog::start(flag.clone(), limit);
        std::thread::sleep(limit * 3);
        assert_eq!(w.finish(), None, "a thread that waited was stopped");
        assert!(!flag.load(std::sync::atomic::Ordering::Relaxed));

        // A loaded machine can give the thread less CPU time than the limit before the wall backstop comes: then the
        // wall clock is right, and the thread computes again.
        let clock = crate::cpuclock::ThreadClock::current().expect("the thread has a CPU clock");
        for _ in 0..5 {
            let flag = Arc::new(std::sync::atomic::AtomicBool::new(false));
            // Read before the start, so this is not less than what the watchdog counts.
            let before = clock.read().expect("the CPU clock reads");
            let w = Watchdog::start(flag.clone(), limit);
            let started = std::time::Instant::now();
            let mut x = 0u64;
            while !flag.load(std::sync::atomic::Ordering::Relaxed)
                && started.elapsed() < std::time::Duration::from_secs(10)
            {
                x = x.wrapping_add(std::hint::black_box(1));
            }
            assert!(x > 0);
            let used = clock.read().expect("the CPU clock reads").saturating_sub(before);
            match w.finish() {
                Some(Stopped::Cpu) if used >= limit => return,
                Some(Stopped::Wall) if used < limit => {}
                stopped => panic!("a thread that computed for {used:?} of CPU time was stopped by {stopped:?}"),
            }
        }
        panic!("a thread that computed never got {limit:?} of CPU time before the wall backstop");
    }

    /// The wall backstop stops a test that waits for `WALL_BACKSTOP` times the limit, on the wall clock (al-runner issue 8168:
    /// its timeout row names the clock `wall`, not `cpu`).
    #[cfg(unix)]
    #[test]
    fn the_wall_backstop_stops_a_waiting_test_on_the_wall_clock() {
        let limit = std::time::Duration::from_millis(20);
        let flag = Arc::new(std::sync::atomic::AtomicBool::new(false));
        let w = Watchdog::start(flag.clone(), limit);
        let started = std::time::Instant::now();
        while !flag.load(std::sync::atomic::Ordering::Relaxed) && started.elapsed() < std::time::Duration::from_secs(10)
        {
            std::thread::sleep(WATCHDOG_POLL);
        }
        assert!(
            started.elapsed() >= limit * super::WALL_BACKSTOP,
            "stopped before the backstop"
        );
        assert_eq!(w.finish(), Some(Stopped::Wall));
    }

    /// Which clock stops a test (al-runner issue 8168): the CPU time at the limit; the wall time at the backstop while a CPU
    /// clock is read; the wall time at the limit where no CPU clock can be read.
    #[test]
    fn the_stop_names_the_clock_that_passed_the_limit() {
        let ms = std::time::Duration::from_millis;
        let limit = ms(100);
        assert_eq!(stop_by(Some(ms(100)), ms(100), limit), Some(Stopped::Cpu));
        assert_eq!(stop_by(Some(ms(100)), ms(1000), limit), Some(Stopped::Cpu));
        assert_eq!(stop_by(Some(ms(99)), ms(999), limit), None);
        assert_eq!(stop_by(Some(ms(10)), ms(1000), limit), Some(Stopped::Wall));
        assert_eq!(stop_by(None, ms(99), limit), None);
        assert_eq!(stop_by(None, ms(100), limit), Some(Stopped::Wall));
    }

    /// A limit so large that ten times it does not fit a `Duration` (a client may send any whole number of seconds,
    /// al-runner issue 8125) is no limit in practice: the watchdog keeps watching and does not stop the test.
    #[test]
    fn a_huge_time_limit_does_not_stop_the_watchdog_or_the_test() {
        let flag = Arc::new(std::sync::atomic::AtomicBool::new(false));
        let w = Watchdog::start(flag.clone(), std::time::Duration::from_secs(u64::MAX));
        std::thread::sleep(WATCHDOG_POLL * 4);
        assert!(!w.thread.is_finished(), "the watchdog thread ended (it panicked)");
        assert_eq!(w.finish(), None, "a huge limit stopped the test");
        assert!(!flag.load(std::sync::atomic::Ordering::Relaxed));
    }

    /// The limit is per test: the CPU time a thread used before the test started does not count.
    /// Three tests on one thread, each using 60 % of the limit, all stay under it.
    #[cfg(any(unix, windows))]
    #[test]
    fn the_cpu_limit_is_measured_from_the_start_of_each_test() {
        let limit = std::time::Duration::from_millis(500);
        for n in 0..3 {
            let flag = Arc::new(std::sync::atomic::AtomicBool::new(false));
            let w = Watchdog::start(flag.clone(), limit);
            let clock = crate::cpuclock::ThreadClock::current().expect("a CPU clock");
            let from = clock.read().expect("a reading");
            let mut x = 0u64;
            while clock.read().expect("a reading") - from < limit * 6 / 10 {
                x = x.wrapping_add(std::hint::black_box(1));
            }
            // Let the watchdog poll once more after the work.
            std::thread::sleep(WATCHDOG_POLL * 3);
            assert!(x > 0);
            assert_eq!(w.finish(), None, "test {n} was stopped under 60 % of the limit");
        }
    }
}
