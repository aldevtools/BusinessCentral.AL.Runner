//! A test that ran after a refused step whose state it shares (ADR-083): its pass is flagged `ran-after-refused-step`,
//! its failure stays a failure, and both carry one line an outside reporter can paste. A test refused itself keeps its
//! own "not run" reason.
//!
//! The steps (`run.rs` `run_codeunit_inner`, `strict_walk.rs` `after_run`): install code of an app under test that did not
//! run to its end and wrote a table the test touches, the test codeunit's OnRun, an earlier test of the codeunit refused
//! before it started or while it ran (or a runner step around it), and in a `--strict-order` session an earlier codeunit
//! that stopped, or that ran after a refused step and left what a later codeunit read (`carry_after.rs`). Entry: [`mark`],
//! and [`mark_unit`] for the tests of a later codeunit.

use crate::Outcome;
use al_builtins::assumptions::{Assumption, assume};

/// One refused step: what it was (`refused test T1`, `refused OnRun`) and why, cut at 120 characters.
#[derive(Debug, Clone, PartialEq, Eq)]
pub(crate) struct Step(String);

impl Step {
    /// The step `what` (for example `refused test T1`), refused for reason `why`.
    pub(crate) fn new(what: &str, why: &str) -> Step {
        Step(format!("{what} ({})", why.chars().take(120).collect::<String>()))
    }

    /// This step as a later codeunit names it: a test of codeunit `codeunit` ran after it.
    pub(crate) fn in_codeunit(&self, codeunit: &str) -> Step {
        Step(format!("{} in codeunit {codeunit}", self.0))
    }

    /// The step's text, as the reporter line names it.
    pub(crate) fn text(&self) -> &str {
        &self.0
    }
}

/// The reporter line of a test that ran after `steps` (ADR-083 decision 5).
pub(crate) fn line(steps: &[Step]) -> String {
    let named: Vec<&str> = steps.iter().map(|s| s.0.as_str()).collect();
    format!("ran after {}; the missing state may cause this", named.join(", "))
}

/// The outcome of test `name` that ran after `steps`: a pass is marked `ran-after-refused-step`; a failure is marked and
/// gets the line as its last line; both note their steps in `ran` (their reporter line, `TestResult::ran_after_refused`).
/// A test that was not run keeps its outcome. Call it while the test's assumption hits are still open (before `take_hits`).
pub(crate) fn mark(name: &str, outcome: Outcome, steps: &[Step], ran: &mut Vec<(String, Vec<Step>)>) -> Outcome {
    if steps.is_empty() || matches!(outcome, Outcome::NotRun(_)) {
        return outcome;
    }
    assume(Assumption::RanAfterRefusedStep);
    note(ran, name, steps);
    with_line(outcome, steps)
}

/// `outcome` with the reporter line of `steps` as the last line of a failure; a pass or a test not run as it is.
pub(crate) fn with_line(outcome: Outcome, steps: &[Step]) -> Outcome {
    match outcome {
        Outcome::Fail(m) => Outcome::Fail(format!("{m}\n{}", line(steps))),
        other => other,
    }
}

/// The run's warning for install code that could not run (`why`, which names the routine): `None` when this run's
/// install already recorded that reason (`skipped`), or when the run is redone on the full compile (`redone`,
/// `narrowing::note_install`). The reporter line of each test cuts the reason at 120 characters ([`Step::new`]); this
/// line keeps it whole, once per run (owner 2026-12-03: a partner suite showed only the cut reason on each failure).
pub(crate) fn refused_install_warning(why: &str, redone: bool, skipped: &[al_vm::SkippedInstall]) -> Option<String> {
    (!redone && !skipped.iter().any(|s| s.why == why)).then(|| {
        format!("warning: {why}; tests that touch what it writes fail or pass flagged (ran after refused install code)")
    })
}

/// Notes that test `name` ran after `steps` too: one entry per test, each step once, in the order they were found.
pub(crate) fn note(ran: &mut Vec<(String, Vec<Step>)>, name: &str, steps: &[Step]) {
    match ran.iter_mut().find(|(n, _)| n == name) {
        Some((_, have)) => {
            let new: Vec<Step> = steps.iter().filter(|s| !have.contains(s)).cloned().collect();
            have.extend(new);
        }
        None => ran.push((name.to_string(), steps.to_vec())),
    }
}

/// The reporter line of test `name`, taken out of `ran` (`None`: it ran after no refused step).
pub(crate) fn take_line(ran: &mut Vec<(String, Vec<Step>)>, name: &str) -> Option<String> {
    let i = ran.iter().position(|(n, _)| n == name)?;
    Some(line(&ran.swap_remove(i).1))
}

/// The reporter line of test `name`, left in `ran` (for the event reported when the test ends).
pub(crate) fn line_of(ran: &[(String, Vec<Step>)], name: &str) -> Option<String> {
    ran.iter().find(|(n, _)| n == name).map(|(_, s)| line(s))
}

/// Marks every test of the unit's run that ran after `step` (ADR-083): it started from state that is not BC's. A pass is
/// flagged with its reporter line, a failure gets the line; a test not run keeps its own reason.
pub(super) fn mark_unit(r: &mut super::UnitResult, step: &Step) {
    if let Ok(done) = &mut r.result {
        let steps = std::slice::from_ref(step);
        for (test, outcome) in &mut done.0 {
            if matches!(outcome, Outcome::NotRun(_)) {
                continue;
            }
            *outcome = with_line(std::mem::replace(outcome, Outcome::Pass), steps);
            note(&mut done.5.after_refused, test, steps);
            add_hit(&mut done.3, test, Assumption::RanAfterRefusedStep);
        }
    }
}

/// Adds assumption `id` to the ones test `test` rests on (`rows`: one entry per test, each id once, sorted).
pub(super) fn add_hit(rows: &mut Vec<(String, Vec<Assumption>)>, test: &str, id: Assumption) {
    match rows.iter_mut().find(|(t, _)| t == test) {
        Some((_, hits)) if hits.contains(&id) => {}
        Some((_, hits)) => {
            hits.push(id);
            hits.sort();
        }
        None => rows.push((test.to_string(), vec![id])),
    }
}

#[cfg(test)]
mod tests {
    /// Review round 1 of PR 10195: the line is once per reason of a run, not of the process (a warm `serve` process runs
    /// again), and never for install code a narrowed compile left out, whose run is redone on the full compile.
    #[test]
    fn the_refused_install_warning_keeps_the_whole_reason_once_per_run() {
        let why = format!(
            "install routine codeunit \"I\".OnInstallAppPerCompany could not run: {}",
            "x".repeat(200)
        );
        let line = super::refused_install_warning(&why, false, &[]).expect("first time");
        assert!(line.starts_with(&format!("warning: {why};")), "{line}");
        // A second run of the process says it again.
        assert!(super::refused_install_warning(&why, false, &[]).is_some());
        let seen = al_vm::SkippedInstall::new(std::collections::BTreeSet::new(), why.clone());
        assert_eq!(super::refused_install_warning(&why, false, &[seen]), None);
        assert_eq!(super::refused_install_warning(&why, true, &[]), None);
    }
}
