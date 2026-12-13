//! The first call on a part without a link saves the host's unsaved edit, and a failing save there is swallowed (al-runner
//! issues 10511 and 10725; corpus PRs 2053, 2142 and 2213, through assumptions `unlinked-part-call-saves-host-edit` and
//! `unlinked-part-call-save-failure-swallowed`, al-vm pages/unlinked_part_saves_host_edit.rs). Here: the save on a
//! Document and a Card host, the swallowed failure with its last error and the Close after it, and a call after the
//! swallow that no cell measures, which is refused.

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

    procedure FailingDocumentThenNext(): Text
    var P: TestPage "THV Failing Document";
    begin
        P.OpenNew();
        P.Name.SetValue('N1');
        P.Lines.Visible();
        P.Next();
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

/// No cell measures Next() after the swallowed save: refused.
#[test]
fn a_call_after_the_swallowed_save_that_no_cell_measures_is_refused() {
    match run("FailingDocumentThenNext") {
        (Err(Signal::Unsupported(why)), _) => assert!(why.contains("whose save at the first call on a part"), "{why}"),
        other => panic!("expected a refusal, got {other:?}"),
    }
}
