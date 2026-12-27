//! The first call on a part without a link saves the host's unsaved edit, and a failing save there is swallowed (al-runner
//! issues 10511 and 10725; corpus PRs 2053, 2142 and 2213, through assumptions `unlinked-part-call-saves-host-edit` and
//! `unlinked-part-call-save-failure-swallowed`, al-vm pages/part_call_stores_pending.rs). The objects read as the
//! probes', renamed. Here: the save on a Document host, the swallowed failure with its last error, and the calls after it.
//! Every routine but `TestFieldDocumentThenClose` answers what BC 28.5 answers for the same routine (local run of these
//! objects); Close after a swallowed TestField error is refused.

use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::Signal;
use al_testkit::text;

const SRC: &str = r#"
table 50850 "THV Host"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
        field(3; Code2; Code[20]) { DataClassification = SystemMetadata; }
        field(4; Qty; Integer) { DataClassification = SystemMetadata; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
    trigger OnInsert() var Log: Codeunit "THV Log"; begin Log.Add('H.OnInsert:' + Show()); end;
    trigger OnModify() var Log: Codeunit "THV Log"; begin Log.Add('H.OnModify:' + Show()); end;
    trigger OnRename() var Log: Codeunit "THV Log"; begin Log.Add('H.OnRename:' + xRec."No." + '>' + "No."); end;
    local procedure Show(): Text begin exit("No." + '/' + Name + '/' + Code2 + '/' + Format(Qty)); end;
}

table 50851 "THV Failing Host"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
        field(3; Code2; Code[20]) { DataClassification = SystemMetadata; }
        field(4; Qty; Integer) { DataClassification = SystemMetadata; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
    trigger OnInsert() var Log: Codeunit "THV Log"; begin Log.Add('H.OnInsert:' + Show()); end;
    trigger OnModify() var Log: Codeunit "THV Log"; begin Log.Add('H.OnModify:' + Show()); Error('LT NTC OnModify failed'); end;
    trigger OnRename() var Log: Codeunit "THV Log"; begin Log.Add('H.OnRename:' + xRec."No." + '>' + "No."); end;
    local procedure Show(): Text begin exit("No." + '/' + Name + '/' + Code2 + '/' + Format(Qty)); end;
}

table 50859 "THV TestField Host"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
        field(3; Code2; Code[20]) { DataClassification = SystemMetadata; }
        field(4; Qty; Integer) { DataClassification = SystemMetadata; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
    trigger OnInsert() var Log: Codeunit "THV Log"; begin Log.Add('H.OnInsert:' + Show()); end;
    trigger OnModify() var Log: Codeunit "THV Log"; begin Log.Add('H.OnModify:' + Show()); TestField(Code2); end;
    trigger OnRename() var Log: Codeunit "THV Log"; begin Log.Add('H.OnRename:' + xRec."No." + '>' + "No."); end;
    local procedure Show(): Text begin exit("No." + '/' + Name + '/' + Code2 + '/' + Format(Qty)); end;
}

table 50861 "THV DivZero Host"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
        field(3; Code2; Code[20]) { DataClassification = SystemMetadata; }
        field(4; Qty; Integer) { DataClassification = SystemMetadata; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
    trigger OnInsert() var Log: Codeunit "THV Log"; begin Log.Add('H.OnInsert:' + Show()); end;
    trigger OnModify() var Log: Codeunit "THV Log"; Zero: Integer; begin Log.Add('H.OnModify:' + Show()); Qty := 1 div Zero; end;
    trigger OnRename() var Log: Codeunit "THV Log"; begin Log.Add('H.OnRename:' + xRec."No." + '>' + "No."); end;
    local procedure Show(): Text begin exit("No." + '/' + Name + '/' + Code2 + '/' + Format(Qty)); end;
}

table 50863 "THV Assigning Host"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
        field(3; Code2; Code[20]) { DataClassification = SystemMetadata; }
        field(4; Qty; Integer) { DataClassification = SystemMetadata; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
    trigger OnInsert() var Log: Codeunit "THV Log"; begin Log.Add('H.OnInsert:' + Show()); end;
    trigger OnModify() var Log: Codeunit "THV Log"; begin Log.Add('H.OnModify:' + Show()); Code2 := 'M'; end;
    trigger OnRename() var Log: Codeunit "THV Log"; begin Log.Add('H.OnRename:' + xRec."No." + '>' + "No."); end;
    local procedure Show(): Text begin exit("No." + '/' + Name + '/' + Code2 + '/' + Format(Qty)); end;
}

table 50852 "THV Line"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Line No."; Integer) { DataClassification = SystemMetadata; }
        field(2; Note; Text[30]) { DataClassification = SystemMetadata; }
    }
    keys { key(PK; "Line No.") { Clustered = true; } }
}

codeunit 50853 "THV Log"
{
    SingleInstance = true;
    var Entries: Text;
    procedure Add(Entry: Text) begin Entries += Entry + ';'; end;
    procedure Take(): Text var Result: Text; begin Result := Entries; Entries := ''; exit('[' + Result + ']'); end;
}

page 50854 "THV Lines"
{
    PageType = ListPart;
    SourceTable = "THV Line";
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Note; Rec.Note) { ApplicationArea = All; }
            }
        }
    }
}

page 50855 "THV Document"
{
    PageType = Document;
    SourceTable = "THV Host";
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "THV Lines") { ApplicationArea = All; }
        }
    }
}

page 50857 "THV Failing Document"
{
    PageType = Document;
    SourceTable = "THV Failing Host";
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "THV Lines") { ApplicationArea = All; }
        }
    }
}

page 50860 "THV TestField Document"
{
    PageType = Document;
    SourceTable = "THV TestField Host";
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "THV Lines") { ApplicationArea = All; }
        }
    }
}

page 50862 "THV DivZero Document"
{
    PageType = Document;
    SourceTable = "THV DivZero Host";
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "THV Lines") { ApplicationArea = All; }
        }
    }
}

page 50864 "THV Assigning Document"
{
    PageType = Document;
    SourceTable = "THV Assigning Host";
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Code2; Rec.Code2) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
            part(Lines; "THV Lines") { ApplicationArea = All; }
        }
    }
}

codeunit 50858 C
{
    var Log: Codeunit "THV Log";

    local procedure Rows(): Text
    var H: Record "THV Host"; R: Text;
    begin
        R := Format(H.Count());
        if H.FindSet() then
            repeat
                R += '|' + H."No." + '/' + H.Name;
            until H.Next() = 0;
        exit(R);
    end;

    procedure DocumentPartVisible(): Text
    var P: TestPage "THV Document"; R: Text;
    begin
        P.OpenNew();
        P.Name.SetValue('N1');
        R := Log.Take() + Rows();
        P.Lines.Visible();
        R += ' read ' + Log.Take() + Rows();
        P.Close();
        exit(R + ' close ' + Log.Take() + Rows());
    end;

    procedure AssigningDocumentPartVisible(): Text
    var P: TestPage "THV Assigning Document";
    begin
        P.OpenNew();
        P.Name.SetValue('N1');
        Log.Take();
        P.Lines.Visible();
        exit(Log.Take());
    end;

    procedure FailingDocumentPartVisible(): Text
    var P: TestPage "THV Failing Document"; R: Text;
    begin
        P.OpenNew();
        P.Name.SetValue('N1');
        ClearLastError();
        R := Format(P.Lines.Visible()) + ' ' + GetLastErrorText() + '/' + GetLastErrorCode() + ' ' + P.Name.Value();
        P.Close();
        exit(R + ' close');
    end;

    procedure FailingDocumentThenNext(): Text
    var P: TestPage "THV Failing Document";
    begin
        P.OpenNew();
        P.Name.SetValue('N1');
        P.Lines.Visible();
        exit(Format(P.Next()) + ' ' + P.Name.Value());
    end;

    procedure FailingDocumentThenTwoMoves(): Text
    var P: TestPage "THV Failing Document";
    begin
        P.OpenNew();
        P.Name.SetValue('N1');
        P.Lines.Visible();
        exit(Format(P.Next()) + ' ' + Format(P.First()) + ' ' + P.Name.Value());
    end;

    procedure FailingDocumentThenOtherField(): Text
    var P: TestPage "THV Failing Document";
    begin
        P.OpenNew();
        P.Name.SetValue('N1');
        P.Lines.Visible();
        P.Code2.SetValue('C1');
        exit('no error');
    end;

    procedure FailingDocumentHostReadFirst(): Text
    var P: TestPage "THV Failing Document";
    begin
        P.OpenNew();
        P.Name.SetValue('N1');
        if P."No.".Value() = 'X' then;
        Log.Take();
        P.Lines.Visible();
        exit(Log.Take());
    end;

    procedure FailingDocumentKeyThenName(): Text
    var P: TestPage "THV Failing Document";
    begin
        P.OpenNew();
        P."No.".SetValue('K1');
        P.Name.SetValue('N1');
        Log.Take();
        P.Lines.Visible();
        exit(Log.Take());
    end;

    procedure FailingDocumentOpenEditStored(): Text
    var P: TestPage "THV Failing Document"; H: Record "THV Failing Host";
    begin
        H."No." := 'H1';
        H.Insert();
        P.OpenEdit();
        P.Name.SetValue('N1');
        Log.Take();
        P.Lines.Visible();
        exit(Log.Take());
    end;

    procedure FailingDocumentSecondHostRow(): Text
    var P: TestPage "THV Failing Document"; H: Record "THV Failing Host";
    begin
        H."No." := 'H1';
        H.Insert();
        P.OpenNew();
        P.Name.SetValue('N1');
        Log.Take();
        P.Lines.Visible();
        exit(Log.Take());
    end;

    procedure FailingDocumentThenTypedAgainThenNext(): Text
    var P: TestPage "THV Failing Document";
    begin
        P.OpenNew();
        P.Name.SetValue('N1');
        P.Lines.Visible();
        P.Name.SetValue('N2');
        P.Next();
        exit('no error');
    end;

    procedure FailingDocumentThenInsertThenNext(): Text
    var P: TestPage "THV Failing Document"; H: Record "THV Failing Host";
    begin
        P.OpenNew();
        P.Name.SetValue('N1');
        P.Lines.Visible();
        H."No." := 'Z1';
        H.Insert();
        P.Next();
        exit('no error');
    end;

    procedure DivZeroDocumentThenNext(): Text
    var P: TestPage "THV DivZero Document";
    begin
        P.OpenNew();
        P.Name.SetValue('N1');
        P.Lines.Visible();
        P.Next();
        exit('no error');
    end;

    procedure TestFieldDocumentThenClose(): Text
    var P: TestPage "THV TestField Document";
    begin
        P.OpenNew();
        P.Name.SetValue('N1');
        P.Lines.Visible();
        P.Close();
        exit('no error');
    end;
}

"#;

/// Runs `routine` of codeunit C: its result, and the assumptions the pass ran through.
fn run(routine: &str) -> (Result<String, Signal>, Vec<Assumption>) {
    assumptions::clear_hits();
    let out = al_testkit::run_in(SRC, "C", routine).map(|v| text(Ok(v)));
    (out, assumptions::take_hits())
}

/// `routine` is refused with a reason that contains `why`.
fn refused(routine: &str, why: &str) {
    match run(routine) {
        (Err(Signal::Unsupported(reason)), _) => assert!(reason.contains(why), "{reason}"),
        other => panic!("expected a refusal, got {other:?}"),
    }
}

/// NewHostTypedPartCallShapes.al Save_Document_PartVisible (corpus PR 2213): the SetValue inserts the host with the name
/// blank, the part's first Visible() runs OnModify and stores the name, Close saves nothing more.
#[test]
fn the_first_visible_of_an_unlinked_part_saves_the_typed_edit() {
    let (out, hits) = run("DocumentPartVisible");
    assert_eq!(
        out.expect("runs"),
        "[H.OnInsert:///0;]1|/ read [H.OnModify:/N1//0;]1|/N1 close []1|/N1"
    );
    // corpus:"LT HPS Tests"/TypedHost_Document_PartVisible_SavesTheEdit holds this shape.
    assert!(hits.is_empty(), "{hits:?}");
}

/// The part call of `routine` runs the host's save, which fails and is swallowed; the routine answers `want`.
fn swallows(routine: &str, want: &str) {
    let (out, hits) = run(routine);
    assert_eq!(out.expect("runs"), want, "{routine}");
    assert!(
        hits.contains(&Assumption::UnlinkedPartCallSaveFailureSwallowed),
        "{routine}: {hits:?}"
    );
}

/// A host table whose OnModify assigns a field, which no cell's does, is no pinned cell of PR 2213: main's path, the rule of
/// corpus PR 2053 (review of runner PR 10823, round 2, H1).
#[test]
fn a_host_table_whose_on_modify_does_more_than_a_cells_keeps_the_pr_2053_rule() {
    let (out, hits) = run("AssigningDocumentPartVisible");
    assert_eq!(out.expect("runs"), "[H.OnModify:/N1//0;]");
    assert!(!hits.contains(&Assumption::UnlinkedPartCallSavesHostEdit), "{hits:?}");
}

/// NewHostTypedPartCallShapes.al Fail_Document_PartVisible_LastError (corpus PR 2213): the failing save is swallowed, the
/// call answers true, the last error holds the error, the page shows the typed value and Close runs nothing.
#[test]
fn a_failing_save_at_the_part_call_is_swallowed() {
    let (out, hits) = run("FailingDocumentPartVisible");
    assert_eq!(out.expect("runs"), "Yes LT NTC OnModify failed/Dialog N1 close");
    assert!(
        hits.contains(&Assumption::UnlinkedPartCallSaveFailureSwallowed),
        "{hits:?}"
    );
}

/// NewHostTypedPartCallShapes.al Fail_Document_ThenNext (corpus PR 2213): after the swallowed save the host's Next()
/// answers false, and the page keeps the record.
#[test]
fn a_host_move_after_the_swallowed_save_answers_without_moving() {
    let (out, hits) = run("FailingDocumentThenNext");
    assert_eq!(out.expect("runs"), "No N1");
    assert!(
        hits.contains(&Assumption::UnlinkedPartCallSaveFailureSwallowed),
        "{hits:?}"
    );
}

/// Each Fail_* cell's later call runs nothing and moves nothing, so a chain of them is served (round 2, H3).
#[test]
fn a_chain_of_calls_after_the_swallowed_save_is_served() {
    assert_eq!(run("FailingDocumentThenTwoMoves").0.expect("runs"), "No Yes N1");
}

/// A SetValue after the swallowed save, of the same control or another (PendingRowsErrorKinds.al K_Card_FAIL_Qty), a row the
/// test writes, and a move after them raise nothing; nor does a move after another kind of error (K_Card_DIV).
#[test]
fn a_call_on_the_host_after_the_swallowed_save_raises_nothing() {
    swallows("FailingDocumentThenOtherField", "no error");
    swallows("FailingDocumentThenTypedAgainThenNext", "no error");
    swallows("FailingDocumentThenInsertThenNext", "no error");
    swallows("DivZeroDocumentThenNext", "no error");
}

/// The part call runs the failing save whatever came before it: a host read, a typed key, a stored row opened with OpenEdit
/// (PendingRowsErrorKinds.al K_Card_FAIL_Next), a second host row.
#[test]
fn the_part_call_swallows_the_failing_save_on_every_route() {
    swallows("FailingDocumentHostReadFirst", "[H.OnModify:/N1//0;]");
    swallows("FailingDocumentKeyThenName", "[H.OnModify:K1/N1//0;]");
    swallows("FailingDocumentOpenEditStored", "[H.OnModify:H1/N1//0;]");
    swallows("FailingDocumentSecondHostRow", "[H.OnModify:/N1//0;]");
}

/// No cell measures Close() after a swallowed TestField error (corpus PR 2213 holds Held_Fail_*_TestField): refused.
#[test]
fn close_after_a_swallowed_test_field_error_is_refused() {
    refused("TestFieldDocumentThenClose", "after a TestField error");
}
