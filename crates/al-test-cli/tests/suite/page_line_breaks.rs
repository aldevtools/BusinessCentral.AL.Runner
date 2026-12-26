//! Line breaks in a page field read by `TestField.Value()` (al-vm `pages/line_breaks.rs`). The cells are those the probe of
//! assumption `page-control-line-breaks` measured; the fields it did not measure keep the text as it is. BC 28.5 cells of the
//! standalone probes: `Breaks_Known` `known <mid|start|end> <CrLf|Lf|Cr|CrLfCrLf|LfCr> P`, named per test below, and `Src_View`
//! by the source of the field: SVar, SSized, SField, SFunc, SArr, SCode, SCodeM, SExpr, SCopy.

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
        field(FromCall; Whole()) { ApplicationArea = All; }
        field(Element; Parts[1]) { ApplicationArea = All; }
        field(Coded; Cod) { ApplicationArea = All; }
        field(CodedMulti; Cod) { ApplicationArea = All; MultiLine = true; }
        field(Expression; BodyTxt + '') { ApplicationArea = All; }
        field(Copied; CopyStr(BodyTxt, 1, 50)) { ApplicationArea = All; }
    } } }
    procedure Put(T: Text) begin Start := T; end;
    trigger OnOpenPage() begin BodyTxt := Start; ShortTxt := CopyStr(Start, 1, 100); Cod := CopyStr(Start, 1, 100); Parts[1] := Start; end;
    local procedure Whole(): Text begin exit(BodyTxt); end;
    var Start: Text; BodyTxt: Text; ShortTxt: Text[100]; Cod: Code[100]; Parts: array[2] of Text;
}
page 50963 "PLB Document"
{
    PageType = Document;
    SourceTable = "PLB Row";
    layout { area(Content) { field(Plain; Rec.Note) { ApplicationArea = All; } } }
}
page 50964 "PLB No Type"
{
    SourceTable = "PLB Row";
    layout { area(Content) {
        field(Plain; BodyTxt) { ApplicationArea = All; }
        field(FromTable; Rec.Note) { ApplicationArea = All; }
    } }
    trigger OnOpenPage() var C: Text[1]; begin C := '.'; C[1] := 10; BodyTxt := 'abc' + C + 'zz'; end;
    var BodyTxt: Text;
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
        Same('Sized', P.Sized.Value(), Shown);
        Same('FromTable', P.FromTable.Value(), Shown);
        Same('FromCall', P.FromCall.Value(), Shown);
        Same('Element', P.Element.Value(), Shown);
        Same('Coded', P.Coded.Value(), DelChr(UpperCase(Shown), '<>', ' '));
        Same('CodedMulti', P.CodedMulti.Value(), UpperCase(Value).Trim());
        Same('Expression', P.Expression.Value(), Value);
        Same('Copied', P.Copied.Value(), Value);
        // BC 28.5 cell `Equals_Src`
        P.Plain.AssertEquals(Shown);
        P.Sized.AssertEquals(Shown);
        P.FromTable.AssertEquals(Shown);
        P.FromCall.AssertEquals(Shown);
        P.Element.AssertEquals(Shown);
        P.Coded.AssertEquals(DelChr(UpperCase(Shown), '<>', ' '));
        P.Copied.AssertEquals(Value);
        P.Multi.AssertEquals(Value);
        if Shown <> Value then begin
            asserterror P.Plain.AssertEquals(Value);
            Same('AssertEquals', GetLastErrorText(), 'AssertEquals for Field: Plain Expected = ''' + Value + ''', Actual = ''' + Shown + '''');
        end;
        P.Close();
    end;

    // BC 28.5 cell `Grp_Document`
    [Test] procedure OnADocument()
    var R: Record "PLB Row"; P: TestPage "PLB Document";
    begin
        R.DeleteAll(); R.Id := 1; R.Note := 'abc' + Ch(10) + 'zz'; R.Insert();
        P.OpenView();
        Same('Document', P.Plain.Value(), 'abc zz');
    end;
    // BC 28.5 cells `None_Plain_Lf`, `None_FromTable_Lf`: a page without a PageType is a Card
    [Test] procedure OnAPageWithoutPageType()
    var R: Record "PLB Row"; P: TestPage "PLB No Type";
    begin
        R.DeleteAll(); R.Id := 1; R.Note := 'abc' + Ch(10) + 'zz'; R.Insert();
        P.OpenView();
        Same('Plain', P.Plain.Value(), 'abc zz');
        Same('FromTable', P.FromTable.Value(), 'abc zz');
        P.Plain.AssertEquals('abc zz');
        P.FromTable.AssertEquals('abc zz');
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
    assert_eq!(all.len(), 10, "{all:?}");
    let wrong: Vec<_> = all
        .iter()
        .filter(|(_, outcome)| !matches!(outcome, Outcome::Pass))
        .collect();
    assert!(wrong.is_empty(), "{wrong:#?}");
}
