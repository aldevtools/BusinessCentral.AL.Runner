//! The moves of a page that walks the rows it lists (al-vm `pages/split_lines/moves.rs`): a move that lands elsewhere than the
//! view's order is marked when the landing is read, and not when the page reads its rows again first. Rows 10 and 20, a line
//! typed with the key 25 below 10: the list is 10, 25, 20, so `Last` lands on 20 where the view has 25 last.

use al_builtins::assumptions::Assumption;
use al_testrun::Outcome;

const SRC: &str = r#"
table 69996 "LM Head" { fields { field(1; Code; Code[10]) { } } keys { key(PK; Code) { } } }
table 69997 "LM Line"
{
    fields { field(1; "Head Code"; Code[10]) { } field(2; "Line No."; Integer) { } field(3; Descr; Text[30]) { } }
    keys { key(PK; "Head Code", "Line No.") { } }
}
page 69998 "LM List"
{
    PageType = List; SourceTable = "LM Line"; AutoSplitKey = true; DelayedInsert = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field("Line No."; Rec."Line No.") { } field(Descr; Rec.Descr) { } } } }
}
page 69999 "LM Lines"
{
    PageType = ListPart; SourceTable = "LM Line"; AutoSplitKey = true; DelayedInsert = true; ApplicationArea = All;
    layout { area(Content) { repeater(R) { field("Line No."; Rec."Line No.") { } field(Descr; Rec.Descr) { } } } }
}
page 70000 "LM Card"
{
    PageType = Card; SourceTable = "LM Head"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field(Code; Rec.Code) { } part(Lines; "LM Lines") { SubPageLink = "Head Code" = field(Code); } } }
}
page 70001 "LM Reading Card"
{
    PageType = Card; SourceTable = "LM Head"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field(Code; Rec.Code) { } part(Lines; "LM Lines") { SubPageLink = "Head Code" = field(Code); } } }
    trigger OnOpenPage() begin end;
}
page 70003 "LM Action Card"
{
    PageType = Card; SourceTable = "LM Head"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field(Code; Rec.Code) { } part(Lines; "LM Lines") { SubPageLink = "Head Code" = field(Code); } } }
    actions
    {
        area(Processing)
        {
            action(ReadLine)
            {
                trigger OnAction()
                var Line: Record "LM Line";
                begin
                    CurrPage.Lines.Page.GetRecord(Line);
                    if Line."Line No." <> 20 then Error('%1', Line."Line No.");
                end;
            }
        }
    }
}
codeunit 70002 C
{
    Subtype = Test;

    local procedure Seed(HeadCode: Code[10])
    var Head: Record "LM Head"; Line: Record "LM Line";
    begin
        Line.DeleteAll(); Head.DeleteAll();
        Head.Code := 'H1'; Head.Insert();
        Line."Head Code" := HeadCode; Line."Line No." := 10; Line.Insert();
        Line."Line No." := 20; Line.Insert();
    end;

    local procedure ListOnLast(var P: TestPage "LM List")
    begin
        Seed('');
        P.OpenEdit(); P.First(); P.New(); P."Line No.".SetValue(25); P.Descr.SetValue('x'); P.Last();
    end;

    [Test]
    procedure T_ListFiltered()
    var P: TestPage "LM List";
    begin
        ListOnLast(P);
        P.Filter.SetFilter(Descr, 'x');
        if P."Line No.".AsInteger() <> 25 then Error('%1', P."Line No.".Value);
    end;

    [Test]
    procedure T_ListRead()
    var P: TestPage "LM List";
    begin
        ListOnLast(P);
        if P."Line No.".AsInteger() <> 20 then Error('%1', P."Line No.".Value);
    end;

    [Test]
    procedure T_ListClosed()
    var P: TestPage "LM List";
    begin
        ListOnLast(P);
        P.Close();
    end;

    // The search itself reads the line it walks to.
    [Test]
    procedure T_ListSearch()
    var P: TestPage "LM List";
    begin
        Seed('');
        P.OpenEdit(); P.First(); P.New(); P."Line No.".SetValue(25); P.Descr.SetValue('x'); P.GoToKey('', 20);
        if not P.FindFirstField(P."Line No.", 25) then Error('not found');
    end;

    [Test]
    procedure T_PartFiltered()
    var P: TestPage "LM Card";
    begin
        Seed('H1');
        P.OpenEdit(); P.GoToKey('H1'); P.Lines.First(); P.Lines.New(); P.Lines."Line No.".SetValue(25); P.Lines.Descr.SetValue('x');
        P.Lines.Last();
        P.Lines.Filter.SetFilter(Descr, 'x');
    end;

    [Test]
    procedure T_PartRead()
    var P: TestPage "LM Card";
    begin
        Seed('H1');
        P.OpenEdit(); P.GoToKey('H1'); P.Lines.First(); P.Lines.New(); P.Lines."Line No.".SetValue(25); P.Lines.Descr.SetValue('x');
        P.Lines.Last();
        if P.Lines."Line No.".AsInteger() <> 20 then Error('%1', P.Lines."Line No.".Value);
    end;

    // Code of the host can read the part, so the move is marked at once.
    [Test]
    procedure T_PartOfReadingHost()
    var P: TestPage "LM Reading Card";
    begin
        Seed('H1');
        P.OpenEdit(); P.GoToKey('H1'); P.Lines.First(); P.Lines.New(); P.Lines."Line No.".SetValue(25); P.Lines.Descr.SetValue('x');
        P.Lines.Last();
        P.Lines.Filter.SetFilter(Descr, 'x');
    end;

    local procedure ActionCardOnLast(var P: TestPage "LM Action Card")
    begin
        Seed('H1');
        P.OpenEdit(); P.GoToKey('H1'); P.Lines.First(); P.Lines.New(); P.Lines."Line No.".SetValue(25); P.Lines.Descr.SetValue('x');
        P.Lines.Last();
    end;

    [Test]
    procedure T_HostActionNotCalled()
    var P: TestPage "LM Action Card";
    begin
        ActionCardOnLast(P);
        P.Lines.Filter.SetFilter(Descr, 'x');
    end;

    [Test]
    procedure T_HostActionReads()
    var P: TestPage "LM Action Card";
    begin
        ActionCardOnLast(P);
        P.ReadLine.Invoke();
    end;

    // A call that only reads a host control.
    [Test]
    procedure T_HostControlCalled()
    var P: TestPage "LM Action Card";
    begin
        ActionCardOnLast(P);
        if P.Code.Value = '' then Error('no head');
        P.Lines.Filter.SetFilter(Descr, 'x');
    end;

    // The row the line was started below is deleted, and the value runs no code that brings the change to the client.
    [Test]
    procedure T_RowAboveDeletedPlainValue()
    var P: TestPage "LM List"; Line: Record "LM Line";
    begin
        Seed('');
        P.OpenEdit(); P.First(); P.New();
        Line.Get('', 10); Line.Delete();
        P.Descr.SetValue('x'); P.Close();
        Line.FindFirst(); if Line."Line No." <> 15 then Error('%1', Line."Line No.");
    end;

    // The same line, and code deletes the row below it: the client still counts with that row.
    [Test]
    procedure T_RowBelowDeletedPlainValue()
    var P: TestPage "LM List"; Line: Record "LM Line";
    begin
        Seed('');
        P.OpenEdit(); P.First(); P.New();
        Line.Get('', 20); Line.Delete();
        P.Descr.SetValue('x'); P.Close();
        Line.FindLast(); if Line."Line No." <> 15 then Error('%1', Line."Line No.");
    end;

    // The rows belong to another document than the new line, whose "Head Code" is blank.
    [Test]
    procedure T_RowAboveOfAnotherDocument()
    var P: TestPage "LM List"; Line: Record "LM Line";
    begin
        Seed('H1');
        P.OpenEdit(); P.Last(); P.New(); P.Descr.SetValue('x'); P.Close();
        if not Line.Get('', 10020) then Error('no line');
    end;

    // First() leaves the untouched blank line in the list, New() starts a second one above it.
    [Test]
    procedure T_NewAboveAnUntouchedLine()
    var P: TestPage "LM List"; Line: Record "LM Line"; I: Integer;
    begin
        Line.DeleteAll();
        for I := 1 to 3 do begin Line."Line No." := I * 10000; Line.Insert(); end;
        P.OpenEdit(); P.First(); P.New();
        Line.Get('', 20000); Line.Rename('', 50000);
        P.First(); P.New(); P.Descr.SetValue('x'); P.Close();
        Line.Get('', 20000); if Line.Descr <> 'x' then Error('no line');
    end;

    // The same line while the row above stays.
    [Test]
    procedure T_RowAboveStaysPlainValue()
    var P: TestPage "LM List"; Line: Record "LM Line";
    begin
        Seed('');
        P.OpenEdit(); P.First(); P.New(); P.Descr.SetValue('x'); P.Close();
        if not Line.Get('', 15) then Error('no line');
    end;

    // The number of the walked blank line is fixed at its first value: a row stored with it later collides.
    [Test]
    procedure T_WalkedBlankAfterATypedLine()
    var
        Line: Record "LM Line";
        P: TestPage "LM List";
        No: Integer;
    begin
        Line.DeleteAll();
        for No := 1 to 3 do begin Line."Line No." := No * 10; Line.Insert(); end;
        Commit();
        P.OpenEdit();
        P.First();
        P.New();
        P."Line No.".SetValue(35);
        P.Descr.SetValue('x');
        P.Last();
        P.Next();
        P.Descr.SetValue('y');
        Line.Init();
        Line."Line No." := 10030;
        Line.Insert();
        asserterror P.Close();
        if StrPos(GetLastErrorText(), 'already exists') = 0 then Error('got <%1>', GetLastErrorText());
    end;

    local procedure OnBlankLineBetween(var P: TestPage "LM Act List")
    var Line: Record "LM Line"; No: Integer;
    begin
        Line.DeleteAll();
        for No := 1 to 3 do begin Line."Line No." := No * 10000; Line.Insert(); end;
        Commit();
        P.OpenEdit(); P.First(); P.New();
    end;

    // The rows as "number" or "number=text".
    local procedure ExpectLines(Expected: Text)
    var Line: Record "LM Line"; Got: Text;
    begin
        if Line.FindSet() then repeat
            Got += ' ' + Format(Line."Line No.", 0, 9);
            if Line.Descr <> '' then Got += '=' + Line.Descr;
        until Line.Next() = 0;
        if Got <> Expected then Error('got <%1>', Got);
    end;

    // OA_L_Blank_Get2_Val
    [Test]
    procedure T_ActionToRowThenValue()
    var P: TestPage "LM Act List";
    begin
        OnBlankLineBetween(P);
        P.ToRow20000.Invoke(); P.Descr.SetValue('x'); P.Close();
        ExpectLines(' 10000 20000=x 30000');
    end;

    // OA_L_Blank_Get2_New
    [Test]
    procedure T_ActionToRowThenNew()
    var P: TestPage "LM Act List";
    begin
        OnBlankLineBetween(P);
        P.ToRow20000.Invoke(); P.New(); P.Descr.SetValue('x'); P.Close();
        ExpectLines(' 10000 20000 25000=x 30000');
    end;

    // OA_L_Blank_Non_Val
    [Test]
    procedure T_ActionThenValue()
    var P: TestPage "LM Act List";
    begin
        OnBlankLineBetween(P);
        P.Nothing.Invoke(); P.Descr.SetValue('x'); P.Close();
        ExpectLines(' 10000 20000 30000 40000=x');
    end;

    // OA_L_Blank_Non_New
    [Test]
    procedure T_ActionThenNew()
    var P: TestPage "LM Act List";
    begin
        OnBlankLineBetween(P);
        P.Nothing.Invoke(); P.New(); P.Descr.SetValue('x'); P.Close();
        ExpectLines(' 10000 20000 30000 50000=x');
    end;

    [Test]
    procedure T_ActionToRowOnlyRead()
    var P: TestPage "LM Act List";
    begin
        OnBlankLineBetween(P);
        P.ToRow20000.Invoke();
        if P."Line No.".AsInteger() <> 20000 then Error('%1', P."Line No.".Value);
        P.Close();
        ExpectLines(' 10000 20000 30000');
    end;
}
page 70004 "LM Act List"
{
    PageType = List; SourceTable = "LM Line"; AutoSplitKey = true; DelayedInsert = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field("Line No."; Rec."Line No.") { } field(Descr; Rec.Descr) { } } } }
    actions
    {
        area(Processing)
        {
            action(ToRow20000) { trigger OnAction() begin Rec.Get('', 20000); end; }
            action(Nothing) { trigger OnAction() begin end; }
        }
    }
}
"#;

fn marks(name: &str) -> Vec<Assumption> {
    let all = al_testkit::outcomes_and_marks_in(SRC, "C");
    let (_, outcome, marks) = all
        .into_iter()
        .find(|t| t.0 == name)
        .unwrap_or_else(|| panic!("no test {name}"));
    assert_eq!(outcome, Outcome::Pass, "{name}");
    marks
}

#[test]
fn a_landing_the_filter_reads_over_is_not_marked() {
    assert_eq!(marks("T_ListFiltered"), &[]);
    assert_eq!(marks("T_PartFiltered"), &[]);
}

#[test]
fn a_landing_the_test_reads_is_marked() {
    for name in ["T_ListRead", "T_ListClosed", "T_ListSearch", "T_PartRead"] {
        assert_eq!(marks(name), &[Assumption::AutoSplitKeyListedLines], "{name}");
    }
}

#[test]
fn a_landing_beside_host_code_is_marked_at_once() {
    assert_eq!(marks("T_PartOfReadingHost"), &[Assumption::AutoSplitKeyListedLines]);
}

#[test]
fn a_host_action_marks_the_parts_landing_when_the_test_calls_it() {
    assert_eq!(marks("T_HostActionReads"), &[Assumption::AutoSplitKeyListedLines]);
}

#[test]
fn a_host_action_the_test_does_not_call_marks_nothing() {
    assert_eq!(marks("T_HostActionNotCalled"), &[]);
    // A host control that is only read runs no code.
    assert_eq!(marks("T_HostControlCalled"), &[]);
}

#[test]
fn a_walked_blank_line_fixes_its_number_at_the_first_value() {
    assert_eq!(
        marks("T_WalkedBlankAfterATypedLine"),
        &[Assumption::AutoSplitKeyListedLines]
    );
}

/// An action left Rec on a stored row: the page stands on it. The test that only reads it gets what the pinned pages show.
#[test]
fn an_action_that_leaves_rec_on_a_row_puts_the_page_there() {
    for name in ["T_ActionToRowThenValue", "T_ActionToRowThenNew"] {
        assert_eq!(marks(name), &[Assumption::AutoSplitKeyListedLines], "{name}");
    }
    assert_eq!(marks("T_ActionToRowOnlyRead"), &[]);
}

/// An action left Rec blank: the untouched line that `New()` started between two rows is the one below the last row.
#[test]
fn an_action_moves_an_untouched_line_below_the_last_row() {
    for name in ["T_ActionThenValue", "T_ActionThenNew"] {
        assert_eq!(marks(name), &[Assumption::AutoSplitKeyListedLines], "{name}");
    }
}

/// The number of the rule the corpus pins is no assumption, whatever code did to the rows; any other number is one.
#[test]
fn only_a_number_the_pinned_rule_does_not_give_is_marked() {
    for name in [
        "T_RowAboveStaysPlainValue",
        "T_RowAboveDeletedPlainValue",
        "T_RowAboveOfAnotherDocument",
        "T_NewAboveAnUntouchedLine",
    ] {
        assert_eq!(marks(name), &[], "{name}");
    }
    assert_eq!(
        marks("T_RowBelowDeletedPlainValue"),
        &[Assumption::AutoSplitKeyListedLines]
    );
}
