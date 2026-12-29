//! AutoSplitKey on a page read in another order than the primary key (crates/al-vm/src/pages/split_key_view.rs,
//! `split_order_known`): the shapes no BC run measured stay refused, and a second blank line below a listed row is a flagged
//! pass.

use al_builtins::assumptions::Assumption;
use al_testrun::Outcome;

const SRC: &str = r#"
table 69990 "SV Head" { fields { field(1; Code; Code[10]) { } } keys { key(PK; Code) { } } }
table 69991 "SV Line"
{
    fields { field(1; "Head Code"; Code[10]) { } field(2; "Line No."; Integer) { } field(3; "Seq No."; Integer) { } field(4; Descr; Text[30]) { } }
    keys { key(PK; "Head Code", "Line No.") { } key(Seq; "Head Code", "Seq No.") { } }
}
page 69992 "SV Lines"
{
    PageType = ListPart; SourceTable = "SV Line"; AutoSplitKey = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field("Line No."; Rec."Line No.") { } field("Seq No."; Rec."Seq No.") { } field(Descr; Rec.Descr) { } } } }
}
page 69993 "SV Card"
{
    PageType = Card; SourceTable = "SV Head"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field(Code; Rec.Code) { } part(Lines; "SV Lines") { SubPageLink = "Head Code" = field(Code); SubPageView = sorting("Head Code", "Seq No."); } } }
}
page 69994 "SV List"
{
    PageType = List; SourceTable = "SV Head"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(Code; Rec.Code) { } } part(Lines; "SV Lines") { SubPageLink = "Head Code" = field(Code); SubPageView = sorting("Head Code", "Seq No."); } } }
}
codeunit 69995 C
{
    Subtype = Test;

    local procedure Seed(A: Integer; B: Integer; C: Integer)
    var Head: Record "SV Head"; Line: Record "SV Line";
    begin
        Line.DeleteAll(); Head.DeleteAll();
        Head.Code := 'H1'; Head.Insert();
        AddLine(A, 1); AddLine(B, 2); AddLine(C, 3);
    end;

    local procedure AddLine(LineNo: Integer; SeqNo: Integer)
    var Line: Record "SV Line";
    begin
        Line."Head Code" := 'H1'; Line."Line No." := LineNo; Line."Seq No." := SeqNo; Line.Insert();
    end;

    // Not pinned: `Next` past the last row lands on the blank line, so the new line is the second one below that row.
    [Test]
    procedure T_NextPastEndNew()
    var P: TestPage "SV Card"; Head: Record "SV Head"; Line: Record "SV Line";
    begin
        Line.DeleteAll(); Head.DeleteAll();
        Head.Code := 'H1'; Head.Insert();
        AddLine(10000, 1);
        P.OpenEdit(); P.GoToKey('H1'); P.Lines.First(); P.Lines.Next(); P.Lines.New(); P.Lines.Descr.SetValue('x'); P.Close();
    end;

    // Not pinned: a host that is not a Card.
    [Test]
    procedure T_ListHost()
    var P: TestPage "SV List";
    begin
        Seed(10000, 20000, 30000);
        P.OpenEdit(); P.GoToKey('H1'); P.Lines.Last(); P.Lines.New(); P.Lines.Descr.SetValue('x'); P.Close();
    end;

    // Not pinned: a negative number next to the line.
    [Test]
    procedure T_Negative()
    var P: TestPage "SV Card";
    begin
        Seed(-30000, -20000, -10000);
        P.OpenEdit(); P.GoToKey('H1'); P.Lines.Last(); P.Lines.New(); P.Lines.Descr.SetValue('x'); P.Close();
    end;

    // Not pinned: the number is taken and no whole number is free between it and the next stored row (Seq order 10000, 40000,
    // 20000: below 10000 the number 20000 is taken, 20001 follows).
    [Test]
    procedure T_TakenNoRoom()
    var P: TestPage "SV Card";
    begin
        Seed(10000, 40000, 20000);
        AddLine(20001, 4);
        P.OpenEdit(); P.GoToKey('H1'); P.Lines.First(); P.Lines.New(); P.Lines.Descr.SetValue('x'); P.Close();
    end;

    // Not pinned: a TestPart filter hides every row of the part, then New().
    [Test]
    procedure T_FilterHidesAllRows()
    var P: TestPage "SV Card";
    begin
        Seed(10000, 20000, 30000);
        P.OpenEdit(); P.GoToKey('H1'); P.Lines.Filter.SetFilter(Descr, 'zzz'); P.Lines.New(); P.Lines.Descr.SetValue('x'); P.Close();
    end;

    // Not pinned: a TestPart filter hides the row after the one the line is started below.
    [Test]
    procedure T_FilterHidesNextRow()
    var P: TestPage "SV Card";
    begin
        Seed(10000, 20000, 30000);
        P.OpenEdit(); P.GoToKey('H1'); P.Lines.Filter.SetFilter("Seq No.", '<>2'); P.Lines.First(); P.Lines.New(); P.Lines.Descr.SetValue('x'); P.Close();
    end;
}
"#;

fn not_run(name: &str) -> String {
    let outcomes = al_testkit::outcomes_in(SRC, "C");
    match outcomes
        .into_iter()
        .find(|(n, _)| n == name)
        .unwrap_or_else(|| panic!("no test {name}"))
        .1
    {
        Outcome::NotRun(why) => why,
        other => panic!("{name}: {other:?}"),
    }
}

#[test]
fn a_part_read_in_another_order_on_a_list_host_is_refused() {
    let why = not_run("T_ListHost");
    assert!(why.contains("not read in primary key order"), "{why}");
}

#[test]
fn a_negative_number_next_to_the_line_is_refused() {
    let why = not_run("T_Negative");
    assert!(why.contains("next to a negative number"), "{why}");
}

#[test]
fn a_taken_number_without_room_after_it_is_refused() {
    let why = not_run("T_TakenNoRoom");
    assert!(why.contains("no number is free after it"), "{why}");
}

#[test]
fn a_part_read_in_another_order_with_a_test_part_filter_is_refused() {
    for name in ["T_FilterHidesAllRows", "T_FilterHidesNextRow"] {
        let why = not_run(name);
        assert!(why.contains("not read in primary key order"), "{name}: {why}");
    }
}

#[test]
fn a_part_read_in_another_order_with_two_blank_lines_below_a_row_is_flagged() {
    let all = al_testkit::outcomes_and_marks_in(SRC, "C");
    let (_, outcome, marks) = all.iter().find(|t| t.0 == "T_NextPastEndNew").expect("the test");
    assert_eq!(*outcome, Outcome::Pass);
    assert_eq!(marks, &[Assumption::AutoSplitKeyListedLines]);
}

/// Pages in descending order whose lines are the second blank one below a row, which only the measured pages number. `DECL` and
/// `CODE` stand in the list and the part, `HOST` in the card, `COLUMN` at the field Descr of both, `MORE` behind the pages.
const FACT_SRC: &str = r#"
table 69980 "SF Head" { fields { field(1; Code; Code[10]) { } } keys { key(PK; Code) { } } }
table 69981 "SF Line"
{
    fields { field(1; "Head Code"; Code[10]) { } field(2; "Line No."; Integer) { } field(4; Descr; Text[30]) { } }
    keys { key(PK; "Head Code", "Line No.") { } }
}
page 69982 "SF List"
{
    PageType = List; SourceTable = "SF Line"; SourceTableView = sorting("Head Code", "Line No.") order(descending); AutoSplitKey = true; ApplicationArea = All; UsageCategory = None;
    DECL
    layout { area(Content) { repeater(R) { field("Line No."; Rec."Line No.") { } field(Descr; Rec.Descr) { COLUMN } } } }
    CODE
}
page 69983 "SF Lines"
{
    PageType = ListPart; SourceTable = "SF Line"; AutoSplitKey = true; ApplicationArea = All;
    DECL
    layout { area(Content) { repeater(R) { field("Line No."; Rec."Line No.") { } field(Descr; Rec.Descr) { COLUMN } } } }
    CODE
}
page 69984 "SF Card"
{
    PageType = Card; SourceTable = "SF Head"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field(Code; Rec.Code) { } part(Lines; "SF Lines") { SubPageLink = "Head Code" = field(Code); SubPageView = sorting("Head Code", "Line No.") order(descending); } } }
    HOST
}
MORE
codeunit 69985 C
{
    Subtype = Test;

    local procedure Seed(HeadCode: Code[10])
    var Head: Record "SF Head"; Line: Record "SF Line";
    begin
        Line.DeleteAll(); Head.DeleteAll();
        Head.Code := 'H1'; Head.Insert();
        Line."Head Code" := HeadCode; Line."Line No." := 10000; Line.Insert();
    end;

    [Test]
    procedure T_List()
    var P: TestPage "SF List"; Line: Record "SF Line";
    begin
        Seed('');
        P.OpenEdit(); P.First(); P.New(); P.New(); P.Descr.SetValue('x'); P.Close();
        Line.FindLast(); if Line."Line No." <> 30000 then Error('%1', Line."Line No.");
    end;

    [Test]
    procedure T_Part()
    var P: TestPage "SF Card"; Line: Record "SF Line";
    begin
        Seed('H1');
        P.OpenEdit(); P.GoToKey('H1'); P.Lines.First(); P.Lines.New(); P.Lines.New(); P.Lines.Descr.SetValue('x'); P.Close();
        Line.FindLast(); if Line."Line No." <> 30000 then Error('%1', Line."Line No.");
    end;
}
"#;

fn fact_outcomes(facts: &[(&str, &str)]) -> Vec<(String, Outcome)> {
    let src = ["DECL", "CODE", "HOST", "COLUMN", "MORE"]
        .iter()
        .fold(FACT_SRC.to_string(), |src, slot| {
            let text = facts.iter().find(|(s, _)| s == slot).map_or("", |f| f.1);
            src.replace(&format!("{slot}\n"), &format!("{text}\n"))
                .replace(&format!(" {slot} "), &format!(" {text} "))
        });
    al_testkit::outcomes_in(&src, "C")
}

#[test]
fn a_page_in_another_order_that_declares_what_the_cells_do_runs() {
    for (name, outcome) in fact_outcomes(&[]) {
        assert_eq!(outcome, Outcome::Pass, "{name}");
    }
}

/// The cells ("ASN Numbering Other Order", corpus pull request 2824) have pages without a trigger, a property beyond the
/// order, an extension or a subscriber.
#[test]
fn a_page_in_another_order_that_declares_more_than_the_cells_is_refused() {
    let both: &[&str] = &["T_List", "T_Part"];
    let extension = r#"pageextension 69986 "SF Ext" extends "SF List" { trigger OnOpenPage() begin end; } pageextension 69987 "SF Part Ext" extends "SF Lines" { trigger OnOpenPage() begin end; }"#;
    let table_extension =
        r#"tableextension 69986 "SF Table Ext" extends "SF Line" { fields { field(69986; More; Integer) { } } }"#;
    let subscriber = r#"codeunit 69986 "SF Sub" { [EventSubscriber(ObjectType::Table, Database::"SF Line", OnBeforeInsertEvent, '', false, false)] local procedure S(var Rec: Record "SF Line") begin end; }"#;
    let facts: &[(&str, &str, &[&str])] = &[
        ("DECL", "DelayedInsert = true;", both),
        ("CODE", "trigger OnNewRecord(BelowxRec: Boolean) begin end;", both),
        (
            "CODE",
            "trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin exit(true); end;",
            both,
        ),
        ("CODE", "trigger OnAfterGetRecord() begin end;", both),
        ("CODE", "trigger OnOpenPage() begin end;", both),
        (
            "CODE",
            "trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end; trigger OnNextRecord(Steps: Integer): Integer begin exit(Rec.Next(Steps)); end;",
            both,
        ),
        ("COLUMN", "trigger OnValidate() begin end;", both),
        ("HOST", "trigger OnOpenPage() begin end;", &["T_Part"]),
        ("HOST", "trigger OnAfterGetRecord() begin end;", &["T_Part"]),
        ("MORE", extension, both),
        ("MORE", table_extension, both),
        ("MORE", subscriber, both),
    ];
    let mut run = Vec::new();
    for (slot, text, names) in facts {
        for (name, outcome) in fact_outcomes(&[(slot, text)]) {
            let refused = matches!(&outcome, Outcome::NotRun(why) if why.contains("not read in primary key order"));
            if names.contains(&name.as_str()) && !refused {
                run.push(format!("{name} with {text}: {outcome:?}"));
            }
        }
    }
    assert!(run.is_empty(), "{}", run.join("\n"));
}
