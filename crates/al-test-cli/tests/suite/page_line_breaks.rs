//! Line breaks in a page field read by `TestField.Value()` (al-vm `pages/line_breaks.rs`). The cells are those the probe of
//! assumption `page-control-line-breaks` measured; the fields it did not measure keep the text as it is. BC 28.5 cells of the
//! standalone probe: `Breaks_Known` `known <mid|start|end> <CrLf|Lf|Cr|CrLfCrLf|LfCr> P`, named per test below.

use al_testrun::Outcome;

const SRC: &str = r#"
table 50960 "PLB Row"
{
    fields { field(1; Id; Integer) { } field(2; Note; Text[100]) { } }
    keys { key(PK; Id) { } }
}
page 50961 "PLB Card"
{
    PageType = Card;
    SourceTable = "PLB Row";
    layout { area(Content) { group(G) {
        field(Plain; BodyTxt) { ApplicationArea = All; Caption = 'c'; ToolTip = 't'; }
        field(Multi; BodyTxt) { ApplicationArea = All; MultiLine = true; }
        field(Rich; BodyTxt) { ApplicationArea = All; MultiLine = true; ExtendedDatatype = RichContent; }
        field(Sized; ShortTxt) { ApplicationArea = All; }
        field(FromTable; Rec.Note) { ApplicationArea = All; }
    } } }
    procedure Put(T: Text) begin Start := T; end;
    trigger OnOpenPage() begin BodyTxt := Start; ShortTxt := CopyStr(Start, 1, MaxStrLen(ShortTxt)); end;
    var Start: Text; BodyTxt: Text; ShortTxt: Text[100];
}
codeunit 50962 "PLB Tests"
{
    Subtype = Test;

    local procedure Ch(Code: Integer): Text var C: Text[1]; begin C := '.'; C[1] := Code; exit(C); end;

    local procedure Same(Name: Text; Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('%1: <%2>', Name, Actual.Replace(Ch(13), 'R').Replace(Ch(10), 'N'));
    end;

    local procedure One(Value: Text; Shown: Text)
    var R: Record "PLB Row"; C: Page "PLB Card"; P: TestPage "PLB Card";
    begin
        R.DeleteAll(); R.Id := 1; R.Note := CopyStr(Value, 1, 100); R.Insert();
        C.SetRecord(R);
        C.Put(Value);
        P.Trap();
        C.Run();
        Same('Plain', P.Plain.Value(), Shown);
        Same('Multi', P.Multi.Value(), Value);
        Same('Rich', P.Rich.Value(), Value);
        Same('Sized', P.Sized.Value(), Value);
        Same('FromTable', P.FromTable.Value(), Value);
        P.Close();
    end;

    // BC 28.5 cell `known mid CrLf P`
    [Test] procedure CrLf() begin One('abc' + Ch(13) + Ch(10) + 'zz', 'abc zz'); end;
    // BC 28.5 cell `known mid Lf P`
    [Test] procedure Lf() begin One('abc' + Ch(10) + 'zz', 'abc zz'); end;
    // BC 28.5 cell `known mid Cr P`
    [Test] procedure Cr() begin One('abc' + Ch(13) + 'zz', 'abc zz'); end;
    // BC 28.5 cell `known mid CrLfCrLf P`
    [Test] procedure CrLfTwice() begin One('abc' + Ch(13) + Ch(10) + Ch(13) + Ch(10) + 'zz', 'abc zz'); end;
    // BC 28.5 cell `known mid LfCr P`
    [Test] procedure LfCr() begin One('abc' + Ch(10) + Ch(13) + 'zz', 'abc zz'); end;
    // BC 28.5 cell `known start CrLf P`
    [Test] procedure AtStart() begin One(Ch(13) + Ch(10) + 'abc', ' abc'); end;
    // BC 28.5 cell `known end CrLf P`
    [Test] procedure AtEnd() begin One('abc' + Ch(13) + Ch(10), 'abc '); end;
    [Test] procedure Tab() begin One('abc' + Ch(9) + 'zz', 'abc' + Ch(9) + 'zz'); end;
}
"#;

#[test]
fn a_plain_page_field_over_a_text_variable_shows_a_line_break_run_as_one_space() {
    let all = al_testkit::outcomes_in(SRC, "PLB Tests");
    assert_eq!(all.len(), 8, "{all:?}");
    let wrong: Vec<_> = all
        .iter()
        .filter(|(_, outcome)| !matches!(outcome, Outcome::Pass))
        .collect();
    assert!(wrong.is_empty(), "{wrong:#?}");
}
