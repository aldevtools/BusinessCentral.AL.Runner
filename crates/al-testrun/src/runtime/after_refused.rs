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

/// The outcome of test `name` that ran after `steps`: a pass is marked `ran-after-refused-step` and its line goes to
/// `lines`; a failure is marked and gets the line as its last line; a test that was not run keeps its outcome. Call it
/// while the test's assumption hits are still open (before `take_hits`).
pub(crate) fn mark(name: &str, outcome: Outcome, steps: &[Step], lines: &mut Vec<(String, String)>) -> Outcome {
    if steps.is_empty() {
        return outcome;
    }
    match outcome {
        Outcome::Pass => {
            assume(Assumption::RanAfterRefusedStep);
            lines.push((name.to_string(), line(steps)));
            Outcome::Pass
        }
        Outcome::Fail(m) => {
            assume(Assumption::RanAfterRefusedStep);
            Outcome::Fail(format!("{m}\n{}", line(steps)))
        }
        not_run => not_run,
    }
}
