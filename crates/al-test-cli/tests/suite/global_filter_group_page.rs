//! A list page opened without code of its own on a table whose filter group 1 (the global group) another record set
//! shows the page with that filter (corpus:"LT P145 Page Run View"/SF_B_NoRecordArgument reads `g1=[Qty: >=3]` and
//! the filtered rows on the page; assumption `group-one-filter-forms-other-variable` for the read the runtime makes).

use al_builtins::assumptions::Assumption;
use al_test_cli::report::Outcome;

const SRC: &str = r#"
table 70960 "GF Row"
{
    fields { field(1; No; Integer) { } field(2; Qty; Integer) { } }
    keys { key(PK; No) { } }
}
page 70961 "GF List"
{
    PageType = List; SourceTable = "GF Row";
    layout { area(Content) { repeater(G) { field(NoCtl; Rec.No) { } } } }
}
codeunit 70962 T
{
    Subtype = Test;
    // The row after the last one is the list's new line.
    [PageHandler] procedure H(var P: TestPage "GF List")
    var Seen: Text;
    begin
        if P.First() then
            repeat Seen += P.NoCtl.Value + ' '; until not P.Next();
        if Seen <> '3 4 5 6 0 ' then Error('rows %1', Seen);
    end;

    [Test]
    procedure SetGlobal()
    var R: Record "GF Row"; I: Integer;
    begin
        for I := 1 to 6 do begin R.No := I; R.Qty := I; R.Insert(); end;
        R.FilterGroup(1);
        R.SetFilter(Qty, '>=3');
        R.FilterGroup(0);
    end;

    [Test] [HandlerFunctions('H')]
    procedure PageWithoutRecord()
    begin
        Page.Run(Page::"GF List");
    end;
}
"#;

#[test]
fn a_page_on_a_table_with_a_global_filter_from_another_record_shows_the_set() {
    let o = al_testkit::outcomes_and_marks_in(SRC, "T");
    assert_eq!(o.len(), 2, "{o:?}");
    assert_eq!(o[0].1, Outcome::Pass, "{o:?}");
    assert_eq!(o[1].1, Outcome::Pass, "{o:?}");
    assert!(o[1].2.contains(&Assumption::GroupOneFilterFormsOtherVariable), "{o:?}");
}
