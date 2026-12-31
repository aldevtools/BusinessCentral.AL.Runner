//! `First()` on a part with OnFindRecord that stands on its first row after its Provider showed no row (al-runner issue
//! 12333): it answers Yes and runs nothing. The shapes are those of the measured cells EditLines_4, BothFB_4 and
//! BothContent_4 (assumption provider-no-row-part-runs-no-find). On a later row it moves to the first row, as every part does.

use super::reporter_repros_7820_7821::outcome_and_marks;

const SRC: &str = r#"
table 69831 "PF Header"
{
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
table 69832 "PF Line"
{
    fields { field(1; "Header No."; Code[20]) { } field(2; "Line No."; Integer) { } }
    keys { key(PK; "Header No.", "Line No.") { Clustered = true; } }
}
codeunit 69830 "PF Calls"
{
    SingleInstance = true;
    var
        Calls: Integer;

    procedure Add() begin Calls += 1; end;
    procedure Reset() begin Calls := 0; end;
    procedure Count(): Integer begin exit(Calls); end;
}
page 69831 "PF Card FactBoxes"
{
    PageType = Card;
    SourceTable = "PF Header";
    layout
    {
        area(Content) { field("No."; Rec."No.") { } }
        area(FactBoxes)
        {
            part(Lines; "PF Lines") { SubPageLink = "Header No." = field("No."); }
            part(Details; "PF Details")
            {
                Provider = Lines;
                SubPageLink = "Header No." = field("Header No."), "Line No." = field("Line No.");
            }
        }
    }
}
page 69832 "PF Card Content"
{
    PageType = Document;
    SourceTable = "PF Header";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            part(Lines; "PF Lines") { SubPageLink = "Header No." = field("No."); }
            part(Details; "PF Details")
            {
                Provider = Lines;
                SubPageLink = "Header No." = field("Header No."), "Line No." = field("Line No.");
            }
        }
    }
}
page 69833 "PF Card Edit Lines"
{
    PageType = Document;
    SourceTable = "PF Header";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            part(Lines; "PF Edit Lines") { SubPageLink = "Header No." = field("No."); }
        }
        area(FactBoxes)
        {
            part(Details; "PF Details")
            {
                Provider = Lines;
                SubPageLink = "Header No." = field("Header No."), "Line No." = field("Line No.");
            }
        }
    }
}
page 69834 "PF Card Many"
{
    PageType = Card;
    SourceTable = "PF Header";
    layout
    {
        area(Content) { field("No."; Rec."No.") { } }
        area(FactBoxes)
        {
            part(Lines; "PF Lines") { SubPageLink = "Header No." = field("No."); }
            part(Details; "PF Details") { Provider = Lines; SubPageLink = "Header No." = field("Header No."); }
        }
    }
}
page 69835 "PF Lines"
{
    PageType = ListPart;
    SourceTable = "PF Line";
    Editable = false;
    layout { area(Content) { repeater(Rows) { field("Line No."; Rec."Line No.") { } } } }
}
page 69836 "PF Edit Lines"
{
    PageType = ListPart;
    SourceTable = "PF Line";
    layout { area(Content) { repeater(Rows) { field("Line No."; Rec."Line No.") { } } } }
}
page 69837 "PF Details"
{
    PageType = ListPart;
    SourceTable = "PF Line";
    Editable = false;
    layout { area(Content) { repeater(Rows) { field("Line No."; Rec."Line No.") { } } } }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Calls: Codeunit "PF Calls";
    begin
        Calls.Add();
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    var
        Calls: Codeunit "PF Calls";
    begin
        Calls.Add();
    end;
}
page 69839 "PF Find Details"
{
    PageType = ListPart;
    SourceTable = "PF Line";
    Editable = false;
    layout { area(Content) { repeater(Rows) { field("Line No."; Rec."Line No.") { } } } }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Calls: Codeunit "PF Calls";
    begin
        Calls.Add();
        exit(Rec.Find(Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Calls: Codeunit "PF Calls";
    begin
        Calls.Add();
        exit(Rec.Next(Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Calls: Codeunit "PF Calls";
    begin
        Calls.Add();
    end;

    trigger OnAfterGetCurrRecord()
    var
        Calls: Codeunit "PF Calls";
    begin
        Calls.Add();
    end;
}
page 69840 "PF Card Find"
{
    PageType = Card;
    SourceTable = "PF Header";
    layout
    {
        area(Content) { field("No."; Rec."No.") { } }
        area(FactBoxes)
        {
            part(Lines; "PF Lines") { SubPageLink = "Header No." = field("No."); }
            part(Details; "PF Find Details") { Provider = Lines; SubPageLink = "Header No." = field("Header No."); }
        }
    }
}
codeunit 69838 "PF Tests"
{
    Subtype = Test;

    local procedure Seed()
    var
        Header: Record "PF Header";
        Line: Record "PF Line";
    begin
        Header.DeleteAll();
        Line.DeleteAll();
        Header."No." := 'H1';
        Header.Insert();
        Header."No." := 'H2';
        Header.Insert();
        Line."Header No." := 'H1';
        Line."Line No." := 10000;
        Line.Insert();
        Line."Line No." := 20000;
        Line.Insert();
    end;

    local procedure Expect(Moved: Boolean)
    var
        Calls: Codeunit "PF Calls";
    begin
        if not Moved then
            Error('First() answered No');
        if Calls.Count() <> 0 then
            Error('First() ran %1 triggers', Calls.Count());
    end;

    [Test]
    procedure FactBoxes()
    var
        Header: Record "PF Header";
        Calls: Codeunit "PF Calls";
        Card: TestPage "PF Card FactBoxes";
    begin
        Seed();
        Card.OpenView();
        Header.Get('H2');
        Card.GoToRecord(Header);
        Header.Get('H1');
        Card.GoToRecord(Header);
        Calls.Reset();
        Expect(Card.Details.First());
    end;

    [Test]
    procedure Content()
    var
        Header: Record "PF Header";
        Calls: Codeunit "PF Calls";
        Card: TestPage "PF Card Content";
    begin
        Seed();
        Card.OpenView();
        Header.Get('H2');
        Card.GoToRecord(Header);
        Header.Get('H1');
        Card.GoToRecord(Header);
        Calls.Reset();
        Expect(Card.Details.First());
    end;

    [Test]
    procedure EditableProvider()
    var
        Header: Record "PF Header";
        Calls: Codeunit "PF Calls";
        Card: TestPage "PF Card Edit Lines";
    begin
        Seed();
        Card.OpenView();
        Header.Get('H2');
        Card.GoToRecord(Header);
        Header.Get('H1');
        Card.GoToRecord(Header);
        Calls.Reset();
        Expect(Card.Details.First());
    end;

    [Test]
    procedure LaterRowMoves()
    var
        Header: Record "PF Header";
        Card: TestPage "PF Card Many";
    begin
        Seed();
        Card.OpenView();
        Header.Get('H2');
        Card.GoToRecord(Header);
        Header.Get('H1');
        Card.GoToRecord(Header);
        if not Card.Details.Next() then
            Error('Next() answered No');
        if not Card.Details.First() then
            Error('First() answered No');
        if Card.Details."Line No.".Value() <> Format(10000, 0, 9) then
            if Card.Details."Line No.".Value() <> Format(10000) then
                Error('First() stayed on %1', Card.Details."Line No.".Value());
    end;

    [Test]
    procedure AfterAnotherHeaderTriggersRun()
    var
        Header: Record "PF Header";
        Line: Record "PF Line";
        Calls: Codeunit "PF Calls";
        Card: TestPage "PF Card Find";
    begin
        Seed();
        Header."No." := 'H3';
        Header.Insert();
        Line."Header No." := 'H3';
        Line."Line No." := 20000;
        Line.Insert();
        Card.OpenView();
        Header.Get('H2');
        Card.GoToRecord(Header);
        Header.Get('H1');
        Card.GoToRecord(Header);
        Header.Get('H3');
        Card.GoToRecord(Header);
        Header.Get('H1');
        Card.GoToRecord(Header);
        Calls.Reset();
        if not Card.Details.First() then
            Error('First() answered No');
        if Calls.Count() = 0 then
            Error('First() ran no trigger');
    end;
}
"#;

fn passes(test: &str) {
    let (outcome, _) = outcome_and_marks(SRC, "PF Tests", test);
    let said = format!("{outcome:?}");
    assert!(said.starts_with("Pass"), "{test}: {said}");
}

#[test]
fn first_after_no_provider_row_runs_nothing() {
    passes("FactBoxes");
    passes("Content");
    passes("EditableProvider");
}

#[test]
fn first_on_a_later_row_after_no_provider_row_moves() {
    passes("LaterRowMoves");
}

/// The window of the part starts on the second row after the host went to another header and back: First() reads, as
/// before (measured: BC reads and goes to the first row there; the row the runtime then stands on is not asserted).
#[test]
fn first_on_a_row_with_one_before_reads() {
    passes("AfterAnotherHeaderTriggersRun");
}
