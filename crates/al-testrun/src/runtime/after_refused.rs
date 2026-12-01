//! A test that ran after a refused step whose state it shares (ADR-083): its pass is flagged `ran-after-refused-step`,
//! its failure stays a failure, and both carry one line an outside reporter can paste. A test refused itself keeps its
//! own "not run" reason.
//!
//! The steps (`run.rs` `run_codeunit_inner`, `strict_walk.rs` `after_run`): install code of an app under test that did not
//! run to its end and wrote a table the test touches, the test codeunit's OnRun, an earlier test of the codeunit refused
//! before it started or while it ran (or a runner step around it), and in a `--strict-order` session an earlier codeunit
//! that stopped. Entry: [`mark`].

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
