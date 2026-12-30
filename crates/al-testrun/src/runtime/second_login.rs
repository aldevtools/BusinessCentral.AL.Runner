//! The second run of a test codeunit whose tests were refused on a SingleInstance codeunit a partner login subscriber
//! changed (ADR-046 amendment 11; assumption `partner-login-through-microsoft`): the login runs through Microsoft's own
//! code (`login::LoginRun::MicrosoftAfterHolderRefused`), and only the refused tests take their result from it. Nothing
//! a later codeunit starts from comes from the second run, and its reads are never added to the first run's: a check made
//! after the codeunit asks [`keep_first`], which puts the first run's result back for a test whose second run fails it.
//! Entry points: [`run_codeunit`], [`keep_first`].

use super::run::{Observer, not_run_reason, run_codeunit_inner};
use super::{Outcome, Scratch, UnitOutcomes, test_reads::Reads};
use crate::isolation::TestIsolation;
use crate::login::LoginRun;
use al_builtins::assumptions::Assumption;
use al_builtins::refusal::{Refusal, keys::CODEUNIT_SINGLE_INSTANCE_PARTNER_LOGIN};
use al_sema::lower::Lowered;
use al_vm::Engine;
use std::panic::{AssertUnwindSafe, catch_unwind};
use std::sync::Arc;
use std::time::Duration;

/// A second run whose tests `taken` were exchanged with the first run's: it holds the first run's rows of those tests.
pub(crate) struct Second {
    out: Vec<(String, Outcome)>,
    stacks: Vec<(String, String)>,
    times: Vec<(String, Duration)>,
    hits: Vec<(String, Vec<Assumption>)>,
    scratch: Scratch,
    taken: Vec<String>,
}

/// Runs the codeunit, and a second time when tests of it were refused on a partner login holder ([`asks`]).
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
    // The first run takes the single instances an earlier codeunit left out of the slot; a second run would start without.
    let moved_in = super::strict_walk::singles_held();
    let mut out = run_codeunit_inner(
        engine, lowered, object, baseline, isolation, observe, stacks, times, hits, scratch, limit, false,
    );
    if moved_in || !asks(scratch) {
        return out;
    }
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
        ..Scratch::new(first.clock)
    }
}

impl Scratch {
    /// Whether this is the second run of its codeunit: it reports no event, coverage or profile, and leaves nothing for a
    /// later codeunit.
    pub(super) fn is_second(&self) -> bool {
        self.login_run == LoginRun::MicrosoftAfterHolderRefused
    }

    /// The reason of test `name`, refused for `why` while it ran; noted when the test read a SingleInstance codeunit a
    /// partner login subscriber changed.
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
