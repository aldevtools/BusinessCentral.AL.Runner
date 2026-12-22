//! The first `Visible()` of a part without a link saves the typed edit of a host the test opened with OpenNew (al-runner
//! issue 10511; corpus PR 2053, pages/parts/TypedHostPartReadSaves.al, through assumption
//! `typed-new-host-unlinked-part-visible-saves`, al-vm pages/typed_new_host_part_visible.rs). Here: the served shape, a Card
//! host, which keeps main's behavior (the edit is saved at Close), and a save at the part call that fails, which is refused.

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
    var P: TestPage "THV Failing Document";
    begin
        P.OpenNew();
        P.Name.SetValue('N1');
        P.Lines.Visible();
        exit('no error');
    end;
}

"#;

/// Runs `routine` of codeunit C: its result, and whether the pass ran through the assumption.
fn run(routine: &str) -> (Result<String, Signal>, bool) {
    assumptions::clear_hits();
    let out = al_testkit::run_in(SRC, "C", routine).map(|v| text(Ok(v)));
    let hits = assumptions::take_hits();
    (out, hits.contains(&Assumption::TypedNewHostUnlinkedPartVisibleSaves))
}

/// TypedHostPartReadSaves.al:215 TypedHost_Document_PartVisible_SavesTheEdit (corpus PR 2053): the SetValue inserts the
/// host with the name blank, the part's first Visible() runs OnModify and stores the name, Close saves nothing more.
#[test]
fn the_first_visible_of_an_unlinked_part_saves_the_typed_edit() {
    let (out, flagged) = run("DocumentPartVisible");
    assert_eq!(out.expect("runs"), "[I:/;]1|/ read [M:/N1;]1|/N1 close []1|/N1");
    assert!(
        flagged,
        "the pass runs through typed-new-host-unlinked-part-visible-saves"
    );
}

/// A Card host is not measured (issue 10511, "Not measured"): main's behavior, the edit saved at Close, and no flag.
#[test]
fn a_card_host_keeps_the_save_at_close() {
    let (out, flagged) = run("CardPartVisible");
    assert_eq!(out.expect("runs"), "[I:/;]1|/ read []1|/ close [M:/N1;]1|/N1");
    assert!(!flagged);
}

/// A save at the part call that fails is not measured: refused.
#[test]
fn a_failing_save_at_the_part_call_is_refused() {
    match run("FailingDocumentPartVisible") {
        (Err(Signal::Unsupported(why)), _) => assert!(
            why.contains("a failed save of a typed new host at the first Visible() of a part without a link"),
            "{why}"
        ),
        other => panic!("expected a refusal, got {other:?}"),
    }
}
