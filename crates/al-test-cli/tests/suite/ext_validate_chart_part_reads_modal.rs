//! `Editable()` of a chart card under `Page.RunModal(Id, Rec)` before a TestPage sets a variable control is not measured
//! (corpus PR 2661 reads only `Visible()` there, `..._AfterChartPartReads_ReportedSequence`), so it is refused; the same
//! test with `Visible()` passes (al-runner issue 10470).

use al_builtins::assumptions::Assumption;
use al_testrun::Outcome;

const PAGES: &str = include_str!("../../../al-vm/tests/pages_ui/chart_part_pages.al");
const EXTENSIONS: &str = include_str!("../../../al-vm/tests/pages_ui/chart_part_extensions.al");

fn run(read: &str) -> (Outcome, bool) {
    let tests = format!(
        r#"
codeunit 50950 "CPR Modal Tests"
{{
    Subtype = Test;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Read()
    var R: Record "CPR Row";
    begin
        R.DeleteAll(); R."No." := 'A'; R.Insert();
        Page.RunModal(Page::"CPR ListPlus", R);
    end;

    [ModalPageHandler]
    procedure Handler(var P: TestPage "CPR ListPlus")
    begin
        if P.Card.{read}() then;
        P.ViewBy.SetValue(Enum::"CPR Period"::Month);
        P.OK().Invoke();
    end;
}}
"#
    );
    let app = |name: &str, deps: &[&str], src: &str| al_testkit::AppSource {
        id: name.into(),
        name: name.into(),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files: vec![(format!("{name}.al"), src.into())],
    };
    let l = al_testkit::compile_apps(vec![
        app("pages", &[], PAGES),
        app("extensions", &["pages"], EXTENSIONS),
        app("tests", &["pages", "extensions"], &tests),
    ]);
    let oi = l
        .program
        .objects
        .iter()
        .position(|o| o.name == "CPR Modal Tests")
        .expect("the test codeunit");
    let mut hits = Vec::new();
    let outcomes = al_testrun::runtime::run_codeunit_full(
        &al_testkit::engine(&l),
        &l,
        oi,
        None,
        al_testrun::isolation::TestIsolation::Codeunit,
        None,
        &mut Vec::new(),
        &mut Vec::new(),
        &mut hits,
        None,
        al_testrun::host::RunClock::begin(),
    );
    let flagged = hits
        .iter()
        .any(|(_, m)| m.contains(&Assumption::ExtValidateVariableControlAfterChartPartReads));
    let (_, outcome) = outcomes.into_iter().next().expect("one test");
    (outcome, flagged)
}

#[test]
fn editable_of_a_chart_card_under_run_modal_is_refused() {
    let (outcome, flagged) = run("Visible");
    assert!(outcome == Outcome::Pass && flagged, "{outcome:?} {flagged}");
    let (outcome, flagged) = run("Editable");
    assert!(
        format!("{outcome:?}").contains("on a control bound to a variable (not pinned)") && !flagged,
        "{outcome:?} {flagged}"
    );
}
