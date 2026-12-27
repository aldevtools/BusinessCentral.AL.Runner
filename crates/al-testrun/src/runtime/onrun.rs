//! The call of a test codeunit's OnRun, and whether BC runs it a second time whose changes of isolated storage the
//! codeunit's own tests see and we do not (`Scratch::second_onrun_changes_isolated`, read by `carry_after.rs`
//! `After::second_onrun`; runner issue 12196). Entry point: `call_test_onrun`.

use super::*;

/// The call of a test codeunit's OnRun, one of the runner's steps and counted as the codeunit's own. The websocket
/// runner's discovery run of this OnRun is what the local reading of a dialog in it measured (assumption
/// `unhandled-ui-in-test-onrun`); a codeunit on the hub gets no discovery run.
pub(super) fn call_test_onrun(
    session: &mut Session,
    scratch: &mut Scratch,
    lowered: &Lowered,
    object: usize,
    on_run: usize,
    instance: std::rc::Rc<std::cell::RefCell<al_builtins::value::Instance>>,
) -> Result<(al_builtins::value::Value, Vec<al_builtins::value::Value>), Signal> {
    let changes = session.isolated_changes_made();
    let ran = session.in_counted_runner_step(|s| {
        if scratch.driver == TestDriver::BcLinux && !scratch.hub {
            s.in_test_onrun(|s| s.call(object, on_run, instance, Vec::new()))
        } else {
            // Where a NumberSequence.Insert and its Commit ran decides what the next codeunit finds (`numbers_taken.rs`).
            s.at_sequence_site(al_vm::SequenceSite::OnRun, |s| {
                s.call(object, on_run, instance, Vec::new())
            })
        }
    });
    // Runner 130450 runs OnRun twice and the codeunit's tests find what the second run did; the TestRunnerHub runs it
    // once (corpus PR 2941, content commit b2e47712b7d6, OnRunIsoRerunCarry.al:17-20). Which of the two BC runs a
    // codeunit on follows from its handlers and TestPermissions alone (`corpus::on_hub`), not from the isolation it
    // declares, so `scratch.hub` does not say it.
    scratch.second_onrun_changes_isolated =
        !super::corpus::on_hub(lowered, object, false, true) && session.isolated_changes_made() > changes;
    ran
}
