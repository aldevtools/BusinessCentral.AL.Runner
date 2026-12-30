//! `TaskScheduler.CanCreateTask` in the test session's company-open step. BC answers true only in an install session (install
//! code and its Company Triggers subscribers: corpus tests/al-language-install-session/IsInstallSessionTests.al:89, :94, :138;
//! :16 "true in install code, false in the test"). The step the runner runs to build the install baseline opens the company
//! of the test session, so a subscriber there sees false: Microsoft's Telemetry login subscriber saw true and left Job Queue
//! Entry rows in the baseline (the Copy Company cases of BC 28). The corpus pins the answer, not the baseline it left.
use super::*;

const SRC: &str = "table 50100 Seen { fields { field(1; K; Code[20]) { } field(2; V; Boolean) { } } keys { key(PK; K) { } } }
    codeunit 50101 Sub {
        [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Company Triggers\", 'OnCompanyOpen', '', false, false)]
        local procedure Open() var S: Record Seen; begin S.K := 'open'; S.V := TaskScheduler.CanCreateTask(); S.Insert(); end; }
    codeunit 50102 Reader { procedure Saw(): Boolean var S: Record Seen; begin S.Get('open'); exit(S.V); end; }";

fn saw_in_the_company_open_step(install_session: bool) -> bool {
    let (l, engine) = super::tests::engine_for(SRC);
    let mut session = Session::new(engine);
    session.set_install_without_client(install_session);
    crate::install::test_session_company_open(&l, &mut session, false, &[], Default::default()).expect("the step runs");
    session.set_install_without_client(false);
    let reader = (l.program.objects.iter()).position(|o| o.name == "Reader").unwrap();
    let inst = session.instance(reader);
    match session.call(reader, 0, inst, Vec::new()) {
        Ok((al_builtins::value::Value::Boolean(b), _)) => b,
        other => panic!("{other:?}"),
    }
}

#[test]
fn a_subscriber_in_the_test_sessions_company_open_step_sees_no_task_scheduler() {
    assert!(!saw_in_the_company_open_step(false));
}

/// The same subscriber in the install session (the flag the install code runs with) sees one.
#[test]
fn a_subscriber_in_the_install_session_sees_the_task_scheduler() {
    assert!(saw_in_the_company_open_step(true));
}
