//! A TestPage filter on a part of a page without a source table (al-runner issue 11239, `pages::sourceless_host_filter`):
//! each of its two gates refuses, where the runner panicked before. The pages are those of the neighbor app
//! (tests/neighbors/11239-part-filter-panic). The corpus cells are testpage/parts/NoSrcHostPartFilter.al.

use al_testrun::Outcome;

const ASSERT: &str = include_str!("../../../../tests/neighbors/11239-part-filter-panic/src/Assert.al");
const OBJECTS: &str = include_str!("../../../../tests/neighbors/11239-part-filter-panic/src/Objects.al");
const TESTS: &str = include_str!("../../../../tests/neighbors/11239-part-filter-panic/src/Tests.al");

/// A filter on the part before any action, on an OpenView host: the `served` gate.
const FILTER_AT_OPEN: &str = r#"
codeunit 79790 "NB SL Filter At Open"
{
    Subtype = Test;

    [Test]
    procedure Run()
    var
        Host: TestPage "NB SL Host";
    begin
        Host.OpenView();
        Host.Lines.Filter.SetFilter("Component No.", 'SADDLE');
        Host.Close();
    end;
}
"#;

fn assert_refused(codeunit: &str) {
    let app = format!("{ASSERT}{OBJECTS}{TESTS}{FILTER_AT_OPEN}");
    let outcomes = al_testkit::outcomes_and_marks_in(&app, codeunit);
    assert_eq!(outcomes.len(), 1, "{codeunit}: {outcomes:?}");
    let (_, outcome, marks) = &outcomes[0];
    assert!(
        matches!(outcome, Outcome::NotRun(why) if why.contains("on a part of a page without a source table")),
        "{codeunit}: {outcome:?}"
    );
    assert!(marks.is_empty(), "{codeunit}: {marks:?}");
}

#[test]
fn a_filter_at_open_is_refused() {
    assert_refused("NB SL Filter At Open");
}

#[test]
fn a_filter_after_an_action_on_two_matching_rows_is_refused() {
    assert_refused("NB SL Two Match");
}
