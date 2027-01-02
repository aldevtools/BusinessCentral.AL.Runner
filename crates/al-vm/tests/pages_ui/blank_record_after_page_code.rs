//! A list-like page opened over an empty view shows its blank record. The test then set a field or invoked an action, and the
//! view held rows when that call ended: First finds them with the page's normal find (runner issue 11168, assumption
//! `blank-record-first-after-page-code`). A call that left the view empty, and no such call at all, keep
//! the blank record: First answers No, also for a row the test inserts afterwards. Not in the pinned corpus yet: the probe is
//! the open pull request the assumption entry cites.

use al_builtins::assumptions::{Assumption, clear_hits, take_hits};

const SRC: &str = r#"
table 51530 "BL Row" { fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } } keys { key(PK; Id) { } } }
codeunit 51531 "BL Log"
{
    SingleInstance = true;
    var Rows: Integer;
    procedure Start(N: Integer) begin Rows := N; end;
    procedure Fill(var R: Record "BL Row") var I: Integer; begin for I := 1 to Rows do begin R.Init(); R.Id := I; R.Insert(); end; end;
}
page 51532 "BL Ws"
{
    PageType = Worksheet; SourceTable = "BL Row"; InsertAllowed = false;
    layout
    {
        area(Content)
        {
            field(Hdr; Hdr) { trigger OnValidate() begin L.Fill(Rec); if Rec.FindFirst() then; end; }
            field(Nop; Nop) { trigger OnValidate() begin end; }
            field(Pln; Pln) { }
            field(Bad; Bad) { trigger OnValidate() begin L.Fill(Rec); Error('bad'); end; }
            repeater(Lines) { field(Id; Rec.Id) { } }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Fill) { trigger OnAction() begin L.Fill(Rec); end; }
            action(Clear) { trigger OnAction() begin Rec.DeleteAll(); end; }
        }
    }
    var L: Codeunit "BL Log"; Hdr: Text[10]; Nop: Text[10]; Pln: Text[10]; Bad: Text[10];
}
page 51534 "BL List"
{
    PageType = List; SourceTable = "BL Row"; InsertAllowed = false;
    layout
    {
        area(Content)
        {
            field(Hdr; Hdr) { trigger OnValidate() begin L.Fill(Rec); if Rec.FindFirst() then; end; }
            repeater(Lines) { field(Id; Rec.Id) { } }
        }
    }
    var L: Codeunit "BL Log"; Hdr: Text[10];
}
page 51535 "BL Find"
{
    PageType = Worksheet; SourceTable = "BL Row"; InsertAllowed = false;
    layout
    {
        area(Content)
        {
            field(Hdr; Hdr) { trigger OnValidate() begin L.Fill(Rec); if Rec.FindFirst() then; end; }
            repeater(Lines) { field(Id; Rec.Id) { } }
        }
    }
    trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end;
    trigger OnNextRecord(Steps: Integer): Integer begin exit(Rec.Next(Steps)); end;
    var L: Codeunit "BL Log"; Hdr: Text[10];
}
codeunit 51533 C
{
    local procedure Shown(var Ws: TestPage "BL Ws"): Text begin exit(Format(Ws.First()) + '|' + Ws.Id.Value()); end;
    local procedure Validate(Rows: Integer): Text
    var L: Codeunit "BL Log"; Ws: TestPage "BL Ws";
    begin
        L.Start(Rows);
        Ws.OpenEdit();
        Ws.Hdr.SetValue('x');
        exit(Shown(Ws));
    end;
    procedure Validate1(): Text begin exit(Validate(1)); end;
    procedure Validate3(): Text begin exit(Validate(3)); end;
    procedure Validate5(): Text begin exit(Validate(5)); end;
    procedure Validate60(): Text begin exit(Validate(60)); end;
    procedure Action3(): Text
    var L: Codeunit "BL Log"; Ws: TestPage "BL Ws";
    begin
        L.Start(3);
        Ws.OpenEdit();
        Ws.Fill.Invoke();
        exit(Shown(Ws));
    end;
    procedure NopThenAction3(): Text
    var L: Codeunit "BL Log"; Ws: TestPage "BL Ws";
    begin
        L.Start(3);
        Ws.OpenEdit();
        Ws.Nop.SetValue('x');
        Ws.Fill.Invoke();
        exit(Shown(Ws));
    end;
    procedure List3(): Text
    var L: Codeunit "BL Log"; P: TestPage "BL List";
    begin
        L.Start(3);
        P.OpenEdit();
        P.Hdr.SetValue('x');
        exit(Format(P.First()) + '|' + P.Id.Value());
    end;
    procedure Find3(): Text
    var L: Codeunit "BL Log"; P: TestPage "BL Find";
    begin
        L.Start(3);
        P.OpenEdit();
        P.Hdr.SetValue('x');
        exit(Format(P.First()) + '|' + P.Id.Value());
    end;
    procedure FailedValidate(): Text
    var L: Codeunit "BL Log"; Ws: TestPage "BL Ws";
    begin
        L.Start(3);
        Ws.OpenEdit();
        asserterror Ws.Bad.SetValue('x');
        exit(Shown(Ws));
    end;
    procedure TestInserts(): Text
    var R: Record "BL Row"; L: Codeunit "BL Log"; Ws: TestPage "BL Ws";
    begin
        L.Start(3);
        Ws.OpenEdit();
        L.Fill(R);
        exit(Shown(Ws));
    end;
    procedure TestInsertsThenPlainField(): Text
    var R: Record "BL Row"; L: Codeunit "BL Log"; Ws: TestPage "BL Ws";
    begin
        L.Start(3);
        Ws.OpenEdit();
        L.Fill(R);
        Ws.Pln.SetValue('x');
        exit(Shown(Ws));
    end;
    procedure EmptyThenTestInserts(): Text
    var R: Record "BL Row"; L: Codeunit "BL Log"; Ws: TestPage "BL Ws";
    begin
        L.Start(3);
        Ws.OpenEdit();
        Ws.Nop.SetValue('x');
        L.Fill(R);
        exit(Shown(Ws));
    end;
    procedure FillClearThenTestInserts(): Text
    var R: Record "BL Row"; L: Codeunit "BL Log"; Ws: TestPage "BL Ws";
    begin
        L.Start(3);
        Ws.OpenEdit();
        Ws.Fill.Invoke();
        Ws.Clear.Invoke();
        L.Fill(R);
        exit(Shown(Ws));
    end;
}
"#;

fn run(routine: &str) -> (String, bool) {
    clear_hits();
    let s = al_testkit::text(al_testkit::run_in(SRC, "C", routine));
    (s, take_hits().contains(&Assumption::BlankRecordFirstAfterPageCode))
}

fn found() -> (String, bool) {
    ("Yes|1".to_string(), true)
}

fn blank() -> (String, bool) {
    ("No|".to_string(), false)
}

#[test]
fn a_validated_field_gave_rows_and_first_finds_them() {
    for routine in ["Validate1", "Validate3", "Validate5", "Validate60"] {
        assert_eq!(run(routine), found(), "{routine}");
    }
}

/// The client reads the rows right after these actions (main's answer, no assumption): the blank record is gone before the First.
#[test]
fn an_action_gave_rows_and_first_finds_them_as_on_main() {
    assert_eq!(run("Action3"), ("Yes|1".to_string(), false));
    assert_eq!(run("NopThenAction3"), ("Yes|1".to_string(), false));
}

#[test]
fn a_list_page_finds_the_rows_too() {
    assert_eq!(run("List3"), found());
}

#[test]
fn a_page_with_on_find_record_finds_the_rows_through_its_trigger() {
    assert_eq!(run("Find3"), found());
}

/// The failed call is rolled back and the view is empty when it ends (matrix cell E of the small-rule app: First No).
#[test]
fn a_field_whose_on_validate_fills_and_fails_keeps_the_blank_record() {
    assert_eq!(run("FailedValidate"), blank());
}

#[test]
fn rows_the_test_inserted_are_found_after_it_set_a_field_without_a_trigger() {
    assert_eq!(run("TestInsertsThenPlainField"), found());
}

#[test]
fn rows_the_test_inserted_are_not_found() {
    assert_eq!(run("TestInserts"), blank());
}

#[test]
fn page_code_left_the_view_empty_and_rows_the_test_inserted_are_not_found() {
    assert_eq!(run("EmptyThenTestInserts"), blank());
}

#[test]
fn a_second_action_deleted_the_rows_and_rows_the_test_inserted_are_not_found() {
    assert_eq!(run("FillClearThenTestInserts"), blank());
}
