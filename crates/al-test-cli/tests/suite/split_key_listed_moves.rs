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
