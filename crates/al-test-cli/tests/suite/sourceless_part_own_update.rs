//! A part without a source table whose procedure, called from its host, runs `CurrPage.Update` (al-runner issue 10340,
//! `pages::part_kept_view` → `pages::no_source_events::no_source_part_own_update`). The runner panicked reading the part's
//! Rec, and the panic stopped every later test in its codeunit. The reporter's shape (a List's action, OpenView, a FactBox
//! CardPart, `Update(false)`) runs under assumption `sourceless-part-own-update`; every other shape is refused, and the
//! tests after it still run. The objects are the neighbor app's (tests/neighbors/10340-sourceless-part-kept-view).

use al_builtins::assumptions::Assumption::SourcelessPartOwnUpdate as A;
use al_testrun::Outcome;

const PAGES: &str = include_str!("../../../../tests/neighbors/10340-sourceless-part-kept-view/src/Pages.al");
const TESTS: &str = include_str!("../../../../tests/neighbors/10340-sourceless-part-kept-view/src/Tests.al");

/// The one test of `codeunit`, with its outcome and marks.
fn only_test(codeunit: &str) -> (Outcome, Vec<al_builtins::assumptions::Assumption>) {
    let mut outcomes = al_testkit::outcomes_and_marks_in(&format!("{PAGES}{TESTS}"), codeunit);
    assert_eq!(outcomes.len(), 1, "{codeunit}: {outcomes:?}");
    let (_, outcome, marks) = outcomes.remove(0);
    (outcome, marks)
}

#[test]
fn the_reporters_shape_shows_the_text_under_the_assumption() {
    let (outcome, marks) = only_test("NSP Action Update");
    assert!(matches!(outcome, Outcome::Pass), "{outcome:?}");
    assert_eq!(marks, vec![A]);
}

#[test]
fn every_unmeasured_shape_is_refused() {
    for codeunit in [
        "NSP Action Update Saved",
        "NSP Validate Update",
        "NSP Move After Update",
    ] {
        let (outcome, marks) = only_test(codeunit);
        assert!(
            matches!(&outcome, Outcome::NotRun(why) if why.contains("al-runner issue 10340")),
            "{codeunit}: {outcome:?}"
        );
        assert!(!marks.contains(&A), "{codeunit}: {marks:?}");
    }
}

/// A refused Update stops only its own test: the next test of the codeunit runs.
#[test]
fn a_refused_update_leaves_the_later_tests_of_its_codeunit_to_run() {
    const LATER: &str = r#"
codeunit 79916 "NSP Refused Then Later"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure A_Refused()
    var
        Check: Codeunit "NSP Check";
        RowList: TestPage "NSP Row List";
    begin
        Check.SeedRows();
        RowList.OpenView();
        RowList.First();
        RowList.ShowMessageSaved.Invoke();
    end;

    [Test]
    procedure B_Later()
    var
        Check: Codeunit "NSP Check";
        RowList: TestPage "NSP Row List";
    begin
        Check.SeedRows();
        RowList.OpenView();
        RowList.First();
        RowList.ShowMessage.Invoke();
        Check.Expect(RowList.MessagePart.MessageText.Value(), 'Hello from R1');
    end;
}
"#;
    let outcomes = al_testkit::outcomes_and_marks_in(&format!("{PAGES}{TESTS}{LATER}"), "NSP Refused Then Later");
    let names: Vec<&str> = outcomes.iter().map(|(n, _, _)| n.as_str()).collect();
    assert_eq!(names, ["A_Refused", "B_Later"]);
    assert!(matches!(outcomes[0].1, Outcome::NotRun(_)), "{:?}", outcomes[0].1);
    assert!(matches!(outcomes[1].1, Outcome::Pass), "{:?}", outcomes[1].1);
    assert!(outcomes[1].2.contains(&A), "{:?}", outcomes[1].2);
}

/// The controls never reach the gate: no Update in the part, and a part with a source table that keeps its view.
#[test]
fn the_controls_pass_unmarked() {
    let outcomes = al_testkit::outcomes_and_marks_in(&format!("{PAGES}{TESTS}"), "NSP Controls");
    assert_eq!(outcomes.len(), 2, "{outcomes:?}");
    for (name, outcome, marks) in outcomes {
        assert!(matches!(outcome, Outcome::Pass), "{name}: {outcome:?}");
        assert!(!marks.contains(&A), "{name}: {marks:?}");
    }
}
