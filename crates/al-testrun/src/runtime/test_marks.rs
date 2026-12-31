//! What a test leaves on its result beyond its outcome, taken from the session when the test ends and moved onto its
//! `TestResult`: the frames of its failure's call stack, the `--tdd` stubs it reached, the UI calls `--dev-endpoint-ui` answered for it, and whether an option of
//! the run left it out (`TestResult::skipped_by_option`).
use super::{Scratch, TestResult};
use al_vm::Session;

impl Scratch {
    /// Takes what the test `name` left in `session`; returns the `--tdd` stubs it reached and the UI calls answered.
    pub(super) fn take_marks(&mut self, name: &str, session: &mut Session) -> (Vec<String>, Vec<String>) {
        // The shadow run's notes of the test that just ended (ADR-062 stage 4).
        al_builtins::permission_shadow::drain(name);
        let reached = session.take_tdd_reached();
        if !reached.is_empty() {
            self.stubbed.push((name.to_string(), reached.clone()));
        }
        let answered = session.take_dev_endpoint_answers();
        if !answered.is_empty() {
            self.ui_answered.push((name.to_string(), answered.clone()));
        }
        if let Some(c) = session.take_cell_record() {
            self.cells.push((name.to_string(), c));
        }
        (reached, answered)
    }

    /// Keeps what the report shows of the test `name` that failed with `e`: the lines `errors` about the errors before it
    /// (`TestResult::errors_before_failure`, taken before the runner's step after the method), the call stack's text in
    /// `stacks`, and its frames placed in `program` (`TestResult::frames`, issue 9985; nothing for an error without a
    /// stack).
    pub(super) fn keep_failure(
        &mut self,
        name: &str,
        e: &al_builtins::native::AlError,
        errors: Vec<String>,
        program: &al_ir::Program,
        stacks: &mut Vec<(String, String)>,
    ) {
        if !errors.is_empty() {
            self.errors_before.push((name.to_string(), errors));
        }
        if !e.call_stack.is_empty() {
            stacks.push((name.to_string(), e.call_stack.clone()));
            let frames = crate::events::FrameAt::of_error(program, &self.order, e);
            self.frames.push((name.to_string(), frames));
        }
    }

    /// The lines kept last for the test `name` (`keep_failure`); empty when none were.
    pub(super) fn errors_before_of(&self, name: &str) -> Vec<String> {
        (self.errors_before.iter().rev())
            .find(|(n, _)| n == name)
            .map(|(_, l)| l.clone())
            .unwrap_or_default()
    }

    /// The frames kept last for the test `name` (`keep_failure`); empty when none were.
    pub(super) fn frames_of(&self, name: &str) -> Vec<crate::events::FrameAt> {
        (self.frames.iter().rev())
            .find(|(n, _)| n == name)
            .map(|(_, f)| f.clone())
            .unwrap_or_default()
    }

    /// The outcome of the test `name` that `skip_after_timeout` or a stop (`stop.rs`) leaves out for `why`; the
    /// test is marked (`TestResult::skipped_by_option`) while its outcome is still that one. A test the test runner
    /// skipped is kept here too, with `accounted::BY_RUNNER` (its row is `Outcome::Skipped`, never marked).
    pub(super) fn skip(&mut self, name: &str, why: &str) -> crate::Outcome {
        self.skipped.push((name.to_string(), why.to_string()));
        crate::Outcome::NotRun(why.to_string())
    }

    /// Moves the order hint of test `name` (ADR-066 amendment 12, decision 2; set by the lane) onto its result.
    pub(super) fn move_order_hint(&mut self, name: &str, result: Option<&mut TestResult>) {
        if let (Some(i), Some(r)) = (self.order_hints.iter().position(|(n, _)| n == name), result) {
            r.order_hint = Some(self.order_hints.swap_remove(i).1);
        }
    }

    /// Moves what `take_marks` kept for the test `name` onto its result.
    pub(super) fn move_marks(&mut self, name: &str, result: Option<&mut TestResult>) {
        let Some(r) = result else {
            return;
        };
        if let Some(i) = self.stubbed.iter().position(|(n, _)| n == name) {
            r.stubs = std::mem::take(&mut self.stubbed[i].1);
        }
        if let Some(i) = self.frames.iter().rposition(|(n, _)| n == name) {
            r.frames = std::mem::take(&mut self.frames[i].1);
        }
        if let Some(i) = self.errors_before.iter().rposition(|(n, _)| n == name) {
            r.errors_before_failure = std::mem::take(&mut self.errors_before[i].1);
        }
        if let Some(i) = self.cells.iter().position(|(n, _)| n == name) {
            r.cells = Some(self.cells.swap_remove(i).1);
        }
        if let Some(i) = self.ui_answered.iter().position(|(n, _)| n == name) {
            r.ui_answered = std::mem::take(&mut self.ui_answered[i].1);
        }
        // ADR-083 decision 5: the reporter line of a test after a refused step.
        r.ran_after_refused = super::after_refused::take_line(&mut self.after_refused, name);
        // Where a not-run test was refused (al-runner issue 9971).
        self.refusal_sites.move_onto(name, r);
        // A later step may have put another outcome in place of the one the option gave (`corpus::refuse_all`).
        if let Some(i) = self.skipped.iter().position(|(n, _)| n == name) {
            let (_, why) = self.skipped.swap_remove(i);
            r.skipped_by_option = matches!(&r.outcome, crate::Outcome::NotRun(w) if *w == why);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::Outcome;

    fn bare(outcome: Outcome) -> TestResult {
        TestResult::bare(0, 0, 50100, "C".into(), "T".into(), outcome)
    }

    /// ADR-083 decision 5: a test after refused steps gets one reporter line naming each step once.
    #[test]
    fn a_pass_after_refused_steps_gets_one_line_naming_each_step() {
        use super::super::after_refused::{Step, note};
        let mut scratch = Scratch::new(crate::host::RunClock::begin());
        let (a, b) = (
            Step::new("refused test T1", "r1"),
            Step::new("refused codeunit C", "r2"),
        );
        note(&mut scratch.after_refused, "T", std::slice::from_ref(&a));
        note(&mut scratch.after_refused, "T", &[a, b]);
        note(&mut scratch.after_refused, "U", &[Step::new("refused OnRun", "r3")]);
        let mut r = bare(Outcome::Pass);
        scratch.move_marks("T", Some(&mut r));
        assert_eq!(
            r.ran_after_refused.as_deref(),
            Some("ran after refused test T1 (r1), refused codeunit C (r2); the missing state may cause this")
        );
        let mut f = bare(Outcome::Fail("x".into()));
        f.test = "U".into();
        scratch.move_marks("U", Some(&mut f));
        assert_eq!(
            f.ran_after_refused.as_deref(),
            Some("ran after refused OnRun (r3); the missing state may cause this")
        );
        assert!(scratch.after_refused.is_empty());
    }

    #[test]
    fn a_left_out_test_a_later_step_refused_is_not_marked() {
        let mut scratch = Scratch::new(crate::host::RunClock::begin());
        let mut done = vec![("T".to_string(), scratch.skip("T", "stopped"))];
        super::super::corpus::refuse_all(&mut done, "refused after the pass");
        let mut r = bare(done[0].1.clone());
        scratch.move_marks("T", Some(&mut r));
        assert!(!r.skipped_by_option, "{:?}", r.outcome);
    }

    #[test]
    fn a_left_out_test_keeps_its_mark() {
        let mut scratch = Scratch::new(crate::host::RunClock::begin());
        let mut r = bare(scratch.skip("T", "stopped"));
        scratch.move_marks("T", Some(&mut r));
        assert!(r.skipped_by_option);
    }
}
