//! The call of a test codeunit's OnRun (`call_test_onrun`), and which codeunits BC runs it twice for: `runs_twice`, whose
//! own run takes nothing of an earlier codeunit's isolated storage as followed (`carry_after.rs` `After`), and
//! `one_run_carries`, whether a later codeunit finds what our one run did there (runner issue 12196).

use super::*;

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

/// Whether a later codeunit finds what our one run of codeunit `oi` did to isolated storage: also after an OnRun that BC
/// runs twice (corpus-pr2941:"LT IRR Run Reader"), when no test or handler of it can change isolated storage. One that can
/// starts from the second run on BC and may set another key or value there.
pub(super) fn one_run_carries(engine: &Arc<al_vm::Engine>, lowered: &Lowered, oi: usize) -> bool {
    if !runs_twice(lowered, oi) {
        return true;
    }
    let tests = super::handlers::unit_roots(lowered, oi, false);
    let can_change = super::not_run_link::can_leave(engine, lowered, oi, &tests).changeable;
    !can_change.contains(al_vm::StorageKind::IsolatedStorage)
}
