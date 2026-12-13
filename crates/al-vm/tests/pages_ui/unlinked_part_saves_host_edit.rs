//! The first call on a part without a link saves the host's unsaved edit, and a failing save there is swallowed (al-runner
//! issues 10511 and 10725; corpus PRs 2053, 2142 and 2213, through assumptions `unlinked-part-call-saves-host-edit` and
//! `unlinked-part-call-save-failure-swallowed`, al-vm pages/unlinked_part_saves_host_edit.rs). Here: the save on a
//! Document and a Card host, the swallowed failure with its last error and the Close after it, the host's moves after the
//! swallow, and what no cell measures, which is refused: a failing save on another route, a move after an error other than
//! a plain Error(), and Close after a swallowed TestField error.

use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::Signal;
use al_testkit::text;

const SRC: &str = r#"
table 50850 "THV Host"
{
    fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
    trigger OnInsert() var Log: Codeunit "THV Log"; begin Log.Add('I:' + "No." + '/' + Name); end;
    trigger OnModify() var Log: Codeunit "THV Log"; begin Log.Add('M:' + "No." + '/' + Name); end;
}

table 50851 "THV Failing Host"
{
    fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
    trigger OnModify() begin Error('THV modify failed'); end;
}

table 50859 "THV TestField Host"
{
    fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } field(3; Code2; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
    trigger OnModify() begin TestField(Code2); end;
}

table 50861 "THV DivZero Host"
{
    fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
    trigger OnModify() var Zero: Integer; R: Integer; begin R := 1 div Zero; end;
}

table 50852 "THV Line"
{
    fields { field(1; "Line No."; Integer) { } field(2; Note; Text[30]) { } }
    keys { key(PK; "Line No.") { Clustered = true; } }
}

codeunit 50853 "THV Log"
{
    SingleInstance = true;
    var Entries: Text;
    procedure Add(Entry: Text) begin Entries += Entry + ';'; end;
    procedure Take(): Text var R: Text; begin R := Entries; Entries := ''; exit('[' + R + ']'); end;
}

page 50854 "THV Lines"
{
    PageType = ListPart; SourceTable = "THV Line"; UsageCategory = None;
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
    PageType = Document; SourceTable = "THV Host"; UsageCategory = None;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "THV Lines") { ApplicationArea = All; }
        }
    }
}

page 50856 "THV Card"
{
    PageType = Card; SourceTable = "THV Host"; UsageCategory = None;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "THV Lines") { ApplicationArea = All; }
        }
    }
}

page 50857 "THV Failing Document"
{
    PageType = Document; SourceTable = "THV Failing Host"; UsageCategory = None;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "THV Lines") { ApplicationArea = All; }
        }
    }
}

page 50860 "THV TestField Document"
{
    PageType = Document; SourceTable = "THV TestField Host"; UsageCategory = None;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "THV Lines") { ApplicationArea = All; }
        }
    }
}

page 50862 "THV DivZero Document"
{
    PageType = Document; SourceTable = "THV DivZero Host"; UsageCategory = None;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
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

    procedure CardPartVisible(): Text
    var P: TestPage "THV Card"; R: Text;
    begin
        P.OpenNew();
        P.Name.SetValue('N1');
        R := Log.Take() + Rows();
        P.Lines.Visible();
        R += ' read ' + Log.Take() + Rows();
        P.Close();
        exit(R + ' close ' + Log.Take() + Rows());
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

    procedure FailingDocumentThenMoves(): Text
    var P: TestPage "THV Failing Document";
    begin
        P.OpenNew();
        P.Name.SetValue('N1');
        P.Lines.Visible();
        exit(Format(P.Next()) + Format(P.Previous()) + Format(P.Last()) + Format(P.First()) + ' ' + P.Name.Value());
    end;

    procedure FailingDocumentOpenEditStored(): Text
    var P: TestPage "THV Failing Document"; H: Record "THV Failing Host";
    begin
        H."No." := 'H1';
        H.Insert();
        P.OpenEdit();
        P.Name.SetValue('N1');
        P.Lines.Visible();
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

/// TypedHostPartReadSaves.al:215 TypedHost_Document_PartVisible_SavesTheEdit (corpus PR 2053): the SetValue inserts the
/// host with the name blank, the part's first Visible() runs OnModify and stores the name, Close saves nothing more.
#[test]
fn the_first_visible_of_an_unlinked_part_saves_the_typed_edit() {
    let (out, hits) = run("DocumentPartVisible");
    assert_eq!(out.expect("runs"), "[I:/;]1|/ read [M:/N1;]1|/N1 close []1|/N1");
    assert!(hits.contains(&Assumption::UnlinkedPartCallSavesHostEdit), "{hits:?}");
}

/// NewHostTypedAfterPartRead.al TypedSave_Card_PartVisible (corpus PR 2142) and NewHostTypedPartCallShapes.al
/// Save_Card_PartVisible (corpus PR 2213): the same save on a Card host.
#[test]
fn a_card_host_saves_at_the_part_call_too() {
    let (out, hits) = run("CardPartVisible");
    assert_eq!(out.expect("runs"), "[I:/;]1|/ read [M:/N1;]1|/N1 close []1|/N1");
    assert!(hits.contains(&Assumption::UnlinkedPartCallSavesHostEdit), "{hits:?}");
}

/// NewHostTypedPartCallShapes.al Fail_Document_PartVisible_LastError and Fail_Document_PartVisibleTwice (corpus PR 2213):
/// the failing save is swallowed, the call answers true, the last error holds the error, the page shows the typed value and
/// Close runs nothing.
#[test]
fn a_failing_save_at_the_part_call_is_swallowed() {
    let (out, hits) = run("FailingDocumentPartVisible");
    assert_eq!(out.expect("runs"), "Yes THV modify failed/Dialog N1 close");
    assert!(
        hits.contains(&Assumption::UnlinkedPartCallSaveFailureSwallowed),
        "{hits:?}"
    );
}

/// NewHostTypedPartCallShapes.al Fail_Document_ThenNext, _ThenPrevious, _ThenLast and _ThenFirst (corpus PR 2213): after
/// the swallowed save the host's Next(), Previous() and Last() answer false, First() true, and the page keeps the record.
#[test]
fn the_host_moves_after_the_swallowed_save_answer_without_moving() {
    let (out, hits) = run("FailingDocumentThenMoves");
    assert_eq!(out.expect("runs"), "NoNoNoYes N1");
    assert!(
        hits.contains(&Assumption::UnlinkedPartCallSaveFailureSwallowed),
        "{hits:?}"
    );
}

/// The Fail_* cells of corpus PR 2213 measure a failing save only on the row OpenNew started and its SetValue inserted:
/// one on a stored row the test opened with OpenEdit is refused.
#[test]
fn a_failing_save_on_a_route_no_cell_measures_is_refused() {
    match run("FailingDocumentOpenEditStored") {
        (Err(Signal::Unsupported(why)), _) => assert!(why.contains("on a route or an edit no cell measures"), "{why}"),
        other => panic!("expected a refusal, got {other:?}"),
    }
}

/// After a swallowed division by zero only field reads and Close are measured (NewHostTypedPartCallShapes.al
/// Fail_*_DivZero, corpus PR 2213); the moves only after a plain Error(): Next() is refused.
#[test]
fn a_move_after_a_swallowed_error_other_than_a_plain_error_is_refused() {
    match run("DivZeroDocumentThenNext") {
        (Err(Signal::Unsupported(why)), _) => assert!(why.contains("TestPage.Next on a host"), "{why}"),
        other => panic!("expected a refusal, got {other:?}"),
    }
}

/// No cell measures Close() after a swallowed TestField error (corpus PR 2213 holds Held_Fail_*_TestField): refused.
#[test]
fn close_after_a_swallowed_test_field_error_is_refused() {
    match run("TestFieldDocumentThenClose") {
        (Err(Signal::Unsupported(why)), _) => assert!(why.contains("after a TestField error"), "{why}"),
        other => panic!("expected a refusal, got {other:?}"),
    }
}
