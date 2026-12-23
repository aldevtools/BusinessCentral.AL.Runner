//! The order of the install routines of one codeunit (ADR-046 amendment 3): by the character codes of their names, the
//! install trigger under its own name. The names are those of the cells the order was measured with.

use super::install_subscriber_by_id::{app, result_of};
use al_testrun::Outcome;

/// The measured names in their measured order: upper case before `_` before lower case, digits one by one, the umlaut last.
const MEASURED: [&str; 11] = ["B2", "Z", "_x", "a b", "a-b", "a10", "a9", "aB2", "ab", "b1", "Ä"];

fn row(name: &str) -> String {
    format!("var L: Record Log; begin L.Name := '{name}'; L.Insert(); end;")
}

fn subscriber(name: &str, part: &str) -> String {
    format!(
        "[EventSubscriber(ObjectType::Codeunit, Codeunit::\"Extension Triggers\", 'OnInstallAppPer{part}', '', false, false)]
         local procedure \"{name}\"() {}",
        row(name)
    )
}

/// Runs an app whose codeunit Routines declares `routines` (with `properties`); each routine logs its name. The names must
/// be logged in the order `expected`. The ids of the assumptions the test carries.
fn marks_of_order(properties: &str, routines: &str, expected: &[&str]) -> Vec<&'static str> {
    let src = format!(
        "table 50300 Log {{ DataPerCompany = false; fields {{ field(1; Id; Integer) {{ AutoIncrement = true; }} field(2; Name; Text[30]) {{ }} }} }}
         codeunit 50301 Routines {{ {properties} {routines} }}
         codeunit 50310 T {{ Subtype = Test;
            [Test] procedure Order() var L: Record Log; Names: Text; begin
                if L.FindSet() then repeat Names += L.Name + ';'; until L.Next() = 0;
                if Names <> '{};' then Error(Names); end; }}",
        expected.join(";")
    );
    let r = result_of(vec![app("test", &[], src)], vec![al_sema::AppKind::Workspace], "Order");
    assert_eq!(r.outcome, Outcome::Pass);
    r.assumptions.iter().map(|a| a.info().id).collect()
}

/// `names` as subscribers of one codeunit, declared from the last to the first.
fn marks_of_subscribers(names: &[&str], part: &str) -> Vec<&'static str> {
    let routines: String = names.iter().rev().map(|n| subscriber(n, part)).collect();
    marks_of_order("", &routines, names)
}

#[test]
fn install_subscribers_of_one_codeunit_run_by_the_character_codes_of_their_names() {
    for part in ["Company", "Database"] {
        assert_eq!(
            marks_of_subscribers(&MEASURED, part),
            ["install-order-in-one-codeunit"],
            "{part}"
        );
    }
}

/// Every order of names gives the same answer (corpus:"LT SBI Subscriber By Id Tests"/ById_ExtensionTriggers_OnInstallApp).
#[test]
fn install_subscribers_whose_names_sort_the_same_without_case_are_a_clean_pass() {
    for part in ["Company", "Database"] {
        assert_eq!(marks_of_subscribers(&["Alpha", "Mid", "Zeta"], part), [""; 0], "{part}");
    }
}

#[test]
fn an_install_trigger_runs_among_the_subscribers_of_its_codeunit_by_its_own_name() {
    for part in ["Company", "Database"] {
        let routines = format!(
            "{} trigger OnInstallAppPer{part}() {} {}",
            subscriber("Zebra", part),
            row("trigger"),
            subscriber("Aaron", part)
        );
        assert_eq!(
            marks_of_order("Subtype = Install;", &routines, &["Aaron", "trigger", "Zebra"]),
            ["install-order-in-one-codeunit"],
            "{part}"
        );
    }
}
