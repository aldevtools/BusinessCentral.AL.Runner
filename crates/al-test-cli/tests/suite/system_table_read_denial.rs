//! `IsEmpty` and `FindFirst` of a system table under a permission set that names none of them (al-runner issue 7854;
//! assumption `system-table-read-narrow-set`, al-vm `permission_system_table_reads.rs`). The cells and the neighbors are read
//! from the neighbor app: one test codeunit per cell, each lowering the session with PermissionTestHelper and failing with
//! the error text and code it observed. Delete this file when the probe is in the pinned corpus.

use super::y48_platform_probes::outcomes_with_hits_on;
use al_builtins::assumptions::Assumption::{self, SystemTableReadNarrowSet};
use al_test_cli::report::Outcome;

const CELLS: &str = include_str!("../../../../tests/neighbors/7854-system-table-reads/src/Cells.al");

const SERVED_MAJORS: [&str; 2] = ["28.5.0.0", "29.0.0.0"];

/// The main binary's refusal of a denied read of a system table.
const SYSTEM_TABLE_REFUSAL: &str = "on a system table; probe P13 pins Tenant Media";

fn run(bc: &str) -> Vec<(String, Outcome, Vec<Assumption>)> {
    outcomes_with_hits_on(bc, CELLS, |n| n.starts_with("STR Cell "))
}

fn of<'a>(o: &'a [(String, Outcome, Vec<Assumption>)], test: &str) -> (&'a Outcome, &'a [Assumption]) {
    let (_, outcome, marks) = o
        .iter()
        .find(|(n, ..)| n == test)
        .unwrap_or_else(|| panic!("no outcome for {test}: {o:?}"));
    (outcome, marks)
}

fn denied(id: u32, name: &str) -> Outcome {
    Outcome::Fail(format!(
        "Sorry, the current permissions prevented the action. (TableData {id} {name} Read: main)|DB:ClientReadDenied"
    ))
}

fn assert_refused(o: &[(String, Outcome, Vec<Assumption>)], test: &str, bc: &str) {
    match of(o, test) {
        (Outcome::NotRun(why), _) => assert!(why.contains(SYSTEM_TABLE_REFUSAL), "{bc} {test}: {why}"),
        other => panic!("{bc} {test}: {other:?}"),
    }
}

/// The 55 tables that let the read through answer as under a granted set, flagged; the 20 that deny raise BC's Read
/// denial with code DB:ClientReadDenied when the runner's store holds a row of the table, flagged.
#[test]
fn issue_7854_measured_cells_are_served_on_28_and_29() {
    for bc in SERVED_MAJORS {
        let o = run(bc);
        for (test, answer) in [
            ("Through_AccessControl_IsEmpty", "STR ok "),
            ("Through_AccessControl_FindFirst", "STR ok "),
            ("Through_Integer_FindFirst", "STR ok Yes "),
            ("Through_PermissionSet_IsEmpty", "STR ok "),
            ("Through_CodeCoverage_FindFirst", "STR ok "),
        ] {
            let (outcome, marks) = of(&o, test);
            match outcome {
                Outcome::Fail(m) => assert!(m.starts_with(answer) && m.ends_with("|Dialog"), "{bc} {test}: {m}"),
                other => panic!("{bc} {test}: {other:?}"),
            }
            assert!(marks.contains(&SystemTableReadNarrowSet), "{bc} {test}: {marks:?}");
        }
        for (test, id, name) in [
            ("Denied_User_IsEmpty", 2_000_000_120, "User"),
            ("Denied_User_FindFirst", 2_000_000_120, "User"),
            ("Denied_ServerInstance_FindFirst", 2_000_000_112, "Server Instance"),
            ("Denied_TenantWebService_IsEmpty", 2_000_000_168, "Tenant Web Service"),
            (
                "Denied_UserPersonalization_FindFirst",
                2_000_000_073,
                "User Personalization",
            ),
        ] {
            let (outcome, marks) = of(&o, test);
            assert_eq!(*outcome, denied(id, name), "{bc} {test}");
            assert!(marks.contains(&SystemTableReadNarrowSet), "{bc} {test}: {marks:?}");
        }
    }
}

/// A table that denies with no row in the runner's store is not measured (every denying table held a row on the measured
/// databases): it keeps main's refusal, on every major.
#[test]
fn issue_7854_empty_denying_tables_keep_the_refusal() {
    for bc in SERVED_MAJORS.into_iter().chain(["27.5.0.0"]) {
        let o = run(bc);
        for test in [
            "DeniedEmpty_ScheduledTask_IsEmpty",
            "DeniedEmpty_TenantMedia_FindFirst",
            "DeniedEmpty_TenantMedia_IsEmpty",
        ] {
            assert_refused(&o, test, bc);
        }
    }
}

/// Every shape next to the measured cells keeps main's result: other methods, a filter in any group, MarkedOnly, a
/// RecordRef, a read whose value is not used, a table outside the measured list, a read by app code, a Permissions property
/// on the reading codeunit, indirect or other levels on the table, a write; a granted set and a temporary record read as
/// on main.
#[test]
fn issue_7854_neighbors_keep_mains_result() {
    for bc in SERVED_MAJORS {
        let o = run(bc);
        for test in [
            "Neighbor_User_FindSet",
            "Neighbor_User_FindLast",
            "Neighbor_User_Get",
            "Neighbor_User_SetRange_FindFirst",
            "Neighbor_User_FilterGroup2_IsEmpty",
            "Neighbor_AccessControl_SetRange_IsEmpty",
            "Neighbor_User_RecordRef_FindFirst",
            "Neighbor_AccessControl_RecordRef_IsEmpty",
            "Neighbor_AccessControl_FindSet",
            "Neighbor_AccessControl_Count",
            "Neighbor_User_FindFirst_Statement",
            "Neighbor_Company_FindFirst",
            "Neighbor_User_ReadByAppCode",
            "Neighbor_AccessControl_ReadByAppCode",
            "Neighbor_User_MarkedOnly_IsEmpty",
            "Neighbor_User_DeleteAll",
            "Neighbor_User_IndirectSet_IsEmpty",
            "Neighbor_User_InsertOnlySet_IsEmpty",
            "Neighbor_User_ObjectPermissions_IsEmpty",
        ] {
            match of(&o, test) {
                (Outcome::NotRun(_), _) => {}
                other => panic!("{bc} {test}: {other:?}"),
            }
        }
        for (test, answer) in [
            ("Neighbor_User_Temporary_FindFirst", "STR ok No|Dialog"),
            ("Neighbor_User_Granted_IsEmpty", "STR ok No|Dialog"),
            ("Neighbor_AccessControl_Granted_FindFirst", "STR ok Yes|Dialog"),
        ] {
            let (outcome, marks) = of(&o, test);
            assert_eq!(*outcome, Outcome::Fail(answer.into()), "{bc} {test}");
            assert!(!marks.contains(&SystemTableReadNarrowSet), "{bc} {test}: {marks:?}");
        }
    }
}

/// Business Central 27 is not measured: every cell keeps main's refusal there.
#[test]
fn issue_7854_cells_keep_the_refusal_on_27() {
    let o = run("27.5.0.0");
    for test in [
        "Through_AccessControl_IsEmpty",
        "Through_Integer_FindFirst",
        "Denied_User_IsEmpty",
        "Denied_User_FindFirst",
        "Denied_TenantWebService_IsEmpty",
    ] {
        assert_refused(&o, test, "27.5");
    }
}
