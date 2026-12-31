//! The second run of a test codeunit whose tests were refused on a SingleInstance codeunit of a partner dependency app
//! (ADR-046 amendment 12; assumption `partner-login-through-microsoft`): the login runs through Microsoft's own code
//! (`login::LoginRun::MicrosoftAfterHolderRefused`), is never a recorded start, and is watched for whose code changes a
//! holder (`partner_login::watched_login`). Only the refused tests take their result from it. Nothing
//! a later codeunit starts from comes from the second run, and its reads are never added to the first run's: a check made
//! after the codeunit asks [`keep_first`], which puts the first run's result back for a test whose second run fails it.
//! It asks the setup of the tables BC asks before and in the login, so it runs only when what BC asks with the program's
//! apps was measured ([`measured_asks`]).
//! Entry points: [`run_codeunit`], [`asks_of_run`], [`keep_first`].

use super::run::{LANE_SINGLES, Observer, not_run_reason, run_codeunit_inner};
use super::{Outcome, Scratch, UnitOutcomes, test_reads::Reads};
use crate::isolation::TestIsolation;
use crate::login::{LoginRun, login_raisers};
use al_builtins::assumptions::Assumption;
use al_builtins::refusal::{Refusal, keys::CODEUNIT_SINGLE_INSTANCE_PARTNER_LOGIN};
use al_ir::ObjKind;
use al_sema::lower::Lowered;
use al_vm::Engine;
use std::collections::BTreeSet;
use std::panic::{AssertUnwindSafe, catch_unwind};
use std::sync::Arc;
use std::time::Duration;

/// The tables BC asks the trigger setup of, in this order, before a dependency app's login subscriber runs on the first
/// login of a database with the System Application and the Base Application (assumption `partner-login-through-microsoft`,
/// corpus PR 3102, "LFH T First Session"/T01_TablesAskedBeforeTheLogin).
const ASKED_WITH_BASE_APPLICATION: [i32; 16] = [
    2000000073, 9008, 9150, 9152, 9151, 9153, 472, 2000000175, 2000000184, 2000000185, 1990, 3712, 1997, 1991, 1992,
    1996,
];

/// How many of them, from the first, it asks with the System Application alone (corpus PR 3102,
/// "LFS T First Session"/T01_TablesAskedBeforeTheLogin).
const ASKED_WITHOUT_BASE_APPLICATION: usize = 2;

/// The Microsoft apps in every database an ask was measured in: the platform's symbols and Test Runner. The container of
/// both measurements lists Test Runner among the apps it keeps (the CI job of "LFS T First Session", the local run of "LFH T
/// First Session"), so the measured asks hold what its subscribers do.
const IN_EVERY_DATABASE: [&str; 2] = [
    al_sema::workspace::PLATFORM_APP_ID,
    al_builtins::moduleinfo::TEST_RUNNER_APP_ID,
];

/// The Microsoft apps with code of their own ([`apps_with_own_code`]) beside the System Application in the database where the
/// 16 asks were measured: of those the corpus app tests/al-language depends on, directly or through another one. The two
/// others, Any and Permissions Mock, have none.
pub(super) const APPS_WITH_BASE_APPLICATION: [&str; 3] = [
    al_ir::BASE_APPLICATION_APP_ID,
    "f3552374-a1f2-4356-848e-196002525837", // Business Foundation
    "9856ae4f-d1a7-46ef-89bb-6ef056398228", // System Application Test Library
];

/// What BC's login asks the trigger setup of before a dependency app's login subscriber runs.
#[derive(Clone, Copy)]
pub(crate) struct LoginAsks {
    /// The company-open subscriber (object, routine) that raises the login.
    pub raiser: (usize, usize),
    /// The table asked before the OnCompanyOpen subscribers.
    pub before_open: i32,
    /// The tables asked after them, right before `raiser`.
    pub before_login: &'static [i32],
}

/// The asks of a second run; `None` in every other run.
pub(crate) fn asks_of_run(lowered: &Lowered, engine: &Engine, run: LoginRun) -> Option<LoginAsks> {
    (run == LoginRun::MicrosoftAfterHolderRefused).then(|| measured_asks(lowered, engine))?
}

/// The asks of BC's login with the apps of the program, `None` when they were not measured: an app without code of its own
/// ([`apps_with_own_code`]) cannot change what is asked, so the apps with such code decide.
fn measured_asks(lowered: &Lowered, engine: &Engine) -> Option<LoginAsks> {
    if partner_answers_the_mask(lowered, engine) {
        return None;
    }
    let raiser = login_raisers(lowered, &engine.events).next()?;
    let raiser_app = lowered.program.objects[raiser.0].app;
    let own_code = engine.derived(|| AppsWithOwnCode(apps_with_own_code(lowered, engine)));
    let beside: BTreeSet<String> = (own_code.0.iter())
        .filter(|&&app| app != raiser_app)
        .map(|&app| lowered.program.apps[app as usize].id.to_ascii_lowercase())
        .collect();
    let asked = if beside.is_empty() {
        &ASKED_WITH_BASE_APPLICATION[..ASKED_WITHOUT_BASE_APPLICATION]
    } else if beside == APPS_WITH_BASE_APPLICATION.map(String::from).into() {
        &ASKED_WITH_BASE_APPLICATION
    } else {
        return None;
    };
    let (&before_open, before_login) = asked.split_first()?;
    Some(LoginAsks {
        raiser,
        before_open,
        before_login,
    })
}

/// [`apps_with_own_code`], worked out once per engine.
struct AppsWithOwnCode(BTreeSet<u32>);

/// The dependency apps, but the partner apps and [`IN_EVERY_DATABASE`], with code that runs although no code of a partner
/// app calls it: a subscriber, an implementation of an interface, a trigger of a table extension, or install code (its rows
/// can change what the login does), compiled or not. A manual subscriber does not count: nothing is bound when a session
/// starts. Whether the login reaches the code is not asked: a write through a `RecordRef` or a run by id hides it. The
/// extensions of a table that nothing compiled are not seen; a use of that table refuses.
fn apps_with_own_code(lowered: &Lowered, engine: &Engine) -> BTreeSet<u32> {
    let objects = &lowered.program.objects;
    let heads = objects.heads();
    let subscribers: BTreeSet<usize> = (engine.events.subscribers.values().flatten())
        .filter(|s| !s.manual)
        .map(|s| s.object)
        .collect();
    let microsoft = |app: u32| {
        let id = &lowered.program.apps[app as usize].id;
        !crate::install_orders::is_partner(lowered, app)
            && !IN_EVERY_DATABASE.iter().any(|known| known.eq_ignore_ascii_case(id))
    };
    (0..heads.len())
        .filter(|&o| {
            lowered.dependency[o]
                && (subscribers.contains(&o)
                    || crate::install::is_install(&heads[o])
                    || (heads[o].properties.iter())
                        .any(|(k, _)| k == al_ir::IMPLEMENTS_INTERFACE || k == al_ir::SHELL_RUNS_UNCALLED)
                    || heads[o].kind == ObjKind::TableExtension && objects[o].routines.iter().any(|r| r.is_trigger))
        })
        .map(|o| heads[o].app)
        .filter(|&app| microsoft(app))
        .collect()
}

/// Whether an app that is not Microsoft's answers the other question of an ask, `GetGlobalTableTriggerMask`: what BC's login
/// does with it is not measured.
fn partner_answers_the_mask(lowered: &Lowered, engine: &Engine) -> bool {
    let subscribers = (engine.events.subscribers).get(&(engine.events.global_key, "getglobaltabletriggermask".into()));
    (subscribers.into_iter().flatten()).any(|s| {
        let app = lowered.program.objects.heads()[s.object].app;
        !lowered.dependency[s.object] || crate::install_orders::is_partner(lowered, app)
    })
}

/// A second run whose tests `taken` were exchanged with the first run's: it holds the first run's rows of those tests.
pub(crate) struct Second {
    out: Vec<(String, Outcome)>,
    stacks: Vec<(String, String)>,
    times: Vec<(String, Duration)>,
    hits: Vec<(String, Vec<Assumption>)>,
    scratch: Scratch,
    taken: Vec<String>,
}

/// Runs the codeunit, and a second time when tests of it were refused on a partner login holder ([`asks`]) and what BC's
/// login asks was measured ([`measured_asks`]).
#[allow(clippy::too_many_arguments)]
pub(super) fn run_codeunit(
    engine: &Arc<Engine>,
    lowered: &Lowered,
    object: usize,
    baseline: Option<&al_vm::Baseline>,
    isolation: TestIsolation,
    observe: Option<&mut Observer>,
    stacks: &mut Vec<(String, String)>,
    times: &mut Vec<(String, Duration)>,
    hits: &mut Vec<(String, Vec<Assumption>)>,
    scratch: &mut Scratch,
    limit: Option<Duration>,
) -> Vec<(String, Outcome)> {
    // The first run takes the single instances an earlier codeunit left; a second run would start without them.
    let moved_in = super::strict_walk::singles_held();
    let mut out = run_codeunit_inner(
        engine, lowered, object, baseline, isolation, observe, stacks, times, hits, scratch, limit, false,
    );
    if moved_in || !asks(scratch) || measured_asks(lowered, engine).is_none() {
        return out;
    }
    // The second run neither takes the single instances the first run hands on nor hands on its own.
    let handed_on = LANE_SINGLES.with(|slot| slot.replace(None));
    // A panic outside a test must not lose the first run's report.
    let second = catch_unwind(AssertUnwindSafe(|| {
        let (mut stacks, mut times, mut hits) = (Vec::new(), Vec::new(), Vec::new());
        let mut own = again(scratch);
        let out = run_codeunit_inner(
            engine,
            lowered,
            object,
            baseline,
            isolation,
            None,
            &mut stacks,
            &mut times,
            &mut hits,
            &mut own,
            limit,
            false,
        );
        Second {
            out,
            stacks,
            times,
            hits,
            scratch: own,
            taken: Vec::new(),
        }
    }));
    LANE_SINGLES.with(|slot| slot.replace(handed_on));
    if let Ok(mut second) = second {
        for name in std::mem::take(&mut scratch.holder_refused) {
            second.take(&name, &mut out, stacks, times, hits, scratch);
        }
        if !second.taken.is_empty() {
            scratch.second = Some(Box::new(second));
        }
    }
    out
}

/// Whether the run that filled `scratch` asks for a second one: a test was refused on a partner login holder, and the run
/// was neither BcContainerHelper's discovery pass nor stopped.
fn asks(scratch: &Scratch) -> bool {
    !scratch.holder_refused.is_empty()
        && scratch.discovery.is_none()
        && scratch.stop_trigger.is_none()
        && !crate::events::cancelled()
        && crate::events::halted().is_none()
}

/// The scratch of the second run: the inputs of the first run's, no stop, and nothing the first run noted.
fn again(first: &Scratch) -> Scratch {
    Scratch {
        capture: first.capture,
        order: first.order.clone(),
        trace: first.trace,
        run_only: first.run_only.clone(),
        hub: first.hub,
        hub_leg: first.hub_leg,
        leak: first.leak.clone(),
        driver: first.driver,
        on_run_rows: first.on_run_rows,
        flags: first.flags,
        report_unpinned_errors: first.report_unpinned_errors,
        skip_after_timeout: first.skip_after_timeout,
        perturb: first.perturb.clone(),
        run_seed: first.run_seed,
        runner: first.runner,
        watch: first.watch,
        singles_past_stop: first.singles_past_stop,
        numbers_unmeasured: first.numbers_unmeasured.clone(),
        installs: first.installs.clone(),
        login_run: LoginRun::MicrosoftAfterHolderRefused,
        first_login: first.first_login.clone(),
        ..Scratch::new(first.clock)
    }
}

impl Scratch {
    /// Whether this is the second run of its codeunit: it reports no event, coverage or profile, and leaves nothing for a
    /// later codeunit.
    pub(super) fn is_second(&self) -> bool {
        self.login_run == LoginRun::MicrosoftAfterHolderRefused
    }

    /// The reason of test `name`, refused for `why` while it ran; noted when the test read a SingleInstance codeunit of a
    /// partner dependency app that the first run refused.
    pub(super) fn refused_test(&mut self, name: &str, why: Refusal) -> String {
        if why.key() == CODEUNIT_SINGLE_INSTANCE_PARTNER_LOGIN.key() {
            self.holder_refused.push(name.to_string());
        }
        not_run_reason(why)
    }
}

impl Second {
    /// Gives the first run's test `name` this run's result, when it has one, with the assumption every such test carries.
    fn take(
        &mut self,
        name: &str,
        out: &mut [(String, Outcome)],
        stacks: &mut Vec<(String, String)>,
        times: &mut Vec<(String, Duration)>,
        hits: &mut Vec<(String, Vec<Assumption>)>,
        scratch: &mut Scratch,
    ) {
        let ran = |(n, o): &(String, Outcome)| n == name && matches!(o, Outcome::Pass | Outcome::Fail(_));
        if !self.out.iter().any(ran) {
            return;
        }
        let at = self.hits.iter().position(|(n, _)| n == name).unwrap_or_else(|| {
            self.hits.push((name.to_string(), Vec::new()));
            self.hits.len() - 1
        });
        let marks = &mut self.hits[at].1;
        marks.push(Assumption::PartnerLoginThroughMicrosoft);
        marks.sort();
        self.exchange(name, out, stacks, times, hits, scratch);
        self.taken.push(name.to_string());
    }

    /// Exchanges every row of test `name` with the first run's; a second call undoes the first.
    fn exchange(
        &mut self,
        name: &str,
        out: &mut [(String, Outcome)],
        stacks: &mut Vec<(String, String)>,
        times: &mut Vec<(String, Duration)>,
        hits: &mut Vec<(String, Vec<Assumption>)>,
        first: &mut Scratch,
    ) {
        let of = |rows: &[(String, Outcome)]| rows.iter().position(|(n, _)| n == name);
        if let (Some(a), Some(b)) = (of(out), of(&self.out)) {
            std::mem::swap(&mut out[a], &mut self.out[b]);
        }
        let own = &mut self.scratch;
        swap_rows(stacks, &mut self.stacks, |r| r.0 == name);
        swap_rows(times, &mut self.times, |r| r.0 == name);
        swap_rows(hits, &mut self.hits, |r| r.0 == name);
        swap_rows(&mut first.frames, &mut own.frames, |r| r.0 == name);
        swap_rows(&mut first.traces, &mut own.traces, |r| r.0 == name);
        swap_rows(&mut first.entered, &mut own.entered, |r| r.0 == name);
        swap_rows(&mut first.stubbed, &mut own.stubbed, |r| r.0 == name);
        swap_rows(&mut first.ui_answered, &mut own.ui_answered, |r| r.0 == name);
        swap_rows(&mut first.cells, &mut own.cells, |r| r.0 == name);
        swap_rows(&mut first.captured, &mut own.captured, |r| r.0 == name);
        swap_rows(&mut first.slept, &mut own.slept, |r| r.0 == name);
        swap_rows(&mut first.after_refused, &mut own.after_refused, |r| r.0 == name);
        swap_rows(&mut first.errors_before, &mut own.errors_before, |r| r.0 == name);
        first.refusal_sites.exchange(&mut own.refusal_sites, name);
    }
}

/// Exchanges the rows of `a` and `b` that `of_test` names.
fn swap_rows<T>(a: &mut Vec<T>, b: &mut Vec<T>, of_test: impl Fn(&T) -> bool) {
    let (from_a, rest_a): (Vec<T>, Vec<T>) = std::mem::take(a).into_iter().partition(&of_test);
    let (from_b, rest_b): (Vec<T>, Vec<T>) = std::mem::take(b).into_iter().partition(&of_test);
    *a = rest_a;
    a.extend(from_b);
    *b = rest_b;
    b.extend(from_a);
}

/// Puts the first run's result back for each test of `done` taken from the second run whose own reads there `fail` a
/// check made after the codeunit. `fail` gets what the test read itself and what its run read before the first test, and
/// the second run's scratch.
pub(super) fn keep_first(done: &mut UnitOutcomes, fail: impl Fn(&Reads, &Scratch) -> bool) {
    let (out, stacks, times, hits, _, scratch) = done;
    let Some(mut second) = scratch.second.take() else {
        return;
    };
    for name in std::mem::take(&mut second.taken) {
        if fail(&second.scratch.per_test.reaching(&name), &second.scratch) {
            second.exchange(&name, out, stacks, times, hits, scratch);
        } else {
            second.taken.push(name);
        }
    }
    scratch.second = Some(second);
}
