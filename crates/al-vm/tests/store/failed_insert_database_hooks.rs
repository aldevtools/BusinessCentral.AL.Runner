//! A single global database hook is outside the measured failed-Insert Modify cases.

use al_builtins::native::Signal;

const PROBES: &str = concat!(
    include_str!("../../../../tests/neighbors/failed-insert-database-hooks/src/Probe.al"),
    "\n",
    include_str!("../../../../tests/neighbors/failed-insert-database-hooks/src/Controls.al"),
);

fn assert_refused(probe: &str) {
    let result = al_testkit::run_in(PROBES, "FI Probe Controls", probe);
    assert!(
        matches!(&result, Err(Signal::Unsupported(reason)) if reason.reason().contains("Modify after a failed Insert")),
        "{result:?}"
    );
}

#[test]
fn failed_insert_modify_with_only_an_insert_hook_is_refused() {
    assert_refused("Record_Modify_InsertHookOnlyAfterInsertAndNext_Writes");
}

#[test]
fn failed_insert_modify_with_only_a_modify_hook_is_refused() {
    assert_refused("Record_Modify_ModifyHookOnlyAfterInsertAndNext_Writes");
}
