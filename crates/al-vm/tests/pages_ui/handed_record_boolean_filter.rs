//! `TestPage.Filter.GetFilter` of a Boolean field that the record handed to Page.Run filters to one value reads `1` or `0`,
//! typed or as text; the record's own GetFilter reads `Yes` (assumption testfilter-boolean-record-filter-number).

use al_testkit::{run_in, text};

const SRC: &str = r#"
table 50140 "Bool Rec Entry"
{
    fields { field(1; "Entry No."; Integer) { } field(2; Open; Boolean) { } field(3; Positive; Boolean) { } }
    keys { key(PK; "Entry No.") { } }
}
page 50141 "Bool Rec List"
{
    PageType = List; SourceTable = "Bool Rec Entry";
    layout { area(Content) { repeater(R) { field("Entry No."; Rec."Entry No.") { } } } }
}
codeunit 50142 T
{
    procedure Typed(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec List"; Got: Text;
    begin
        E.SetRange(Open, true);
        E.SetRange(Positive, false);
        P.Trap();
        Page.Run(Page::"Bool Rec List", E);
        Got := P.Filter.GetFilter(Open) + '|' + P.Filter.GetFilter(Positive) + '|' + E.GetFilter(Open);
        P.Close();
        exit(Got);
    end;

    procedure AsText(): Text
    var E: Record "Bool Rec Entry"; P: TestPage "Bool Rec List"; Got: Text;
    begin
        E.SetFilter(Open, '%1', true);
        E.SetFilter(Positive, 'Yes');
        P.Trap();
        Page.Run(Page::"Bool Rec List", E);
        Got := P.Filter.GetFilter(Open) + '|' + P.Filter.GetFilter(Positive);
        P.Close();
        exit(Got);
    end;
}
"#;

#[test]
fn a_boolean_the_handed_record_filters_reads_as_a_number() {
    al_builtins::assumptions::take_hits();
    assert_eq!(text(run_in(SRC, "T", "Typed")), "1|0|Yes");
    assert!(
        al_builtins::assumptions::take_hits()
            .contains(&al_builtins::assumptions::Assumption::TestFilterBooleanRecordFilterNumber)
    );
    assert_eq!(text(run_in(SRC, "T", "AsText")), "1|1");
}
