//! A new session starts with no permission lowered, whatever a session run before it on the same thread left in the thread-local that
//! new instances read (`Born`, al-builtins `value.rs`). A stale `true` made the next run's `Permissions Mock` instance born restricted,
//! so its first Execute was denied (the flaky `SaveAs_Ent_TwoSets` of al-testrun `permission_report_inherent_x`).

use al_vm::{Engine, Session};

#[test]
fn a_new_session_does_not_inherit_the_born_restricted_flag_of_an_earlier_run_on_the_thread() {
    let l = al_testkit::compile("codeunit 50000 \"BR Empty\" { }");
    let engine = Engine::new(l.program.clone(), al_testkit::blocked(&l));
    al_builtins::value::set_born_restricted(true);
    let _session = Session::new(engine);
    assert!(
        !al_builtins::value::Born::default().0,
        "the new session starts unrestricted"
    );
}
