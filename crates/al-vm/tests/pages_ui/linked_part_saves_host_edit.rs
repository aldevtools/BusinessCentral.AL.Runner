//! The first call on a part linked to the host's key by SubPageLink saves the host's unsaved edit (al-runner issue 10828;
//! corpus PR 2245, through assumption `linked-part-call-saves-host-edit`, al-vm pages/linked_part_saves_host_edit.rs).
//! Here: the save at the part's first Visible() after OpenEdit, the same part in the FactBoxes (saved at Close, main's
//! path), OpenEdit + New() (no cell, main's path), and a failing save at the call, which no cell measures and is refused.

use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::Signal;
use al_testkit::text;

const SRC: &str = r#"
table 50870 "LKS Host"
{
    fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
    trigger OnInsert() var Log: Codeunit "LKS Log"; begin Log.Add('I:' + "No." + '/' + Name); end;
    trigger OnModify() var Log: Codeunit "LKS Log"; begin Log.Add('M:' + "No." + '/' + Name); end;
}

table 50871 "LKS Failing Host"
{
    fields { field(1; "No."; Code[20]) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
    trigger OnInsert() begin end;
    trigger OnModify() begin Error('LKS modify failed'); end;
}

table 50872 "LKS Line"
{
    fields { field(1; "Doc No."; Code[20]) { } field(2; "Line No."; Integer) { } }
    keys { key(PK; "Doc No.", "Line No.") { Clustered = true; } }
}

codeunit 50873 "LKS Log"
{
    SingleInstance = true;
    var Entries: Text;
    procedure Add(Entry: Text) begin Entries += Entry + ';'; end;
    procedure Take(): Text var R: Text; begin R := Entries; Entries := ''; exit('[' + R + ']'); end;
}

page 50874 "LKS Lines"
{
    PageType = ListPart; SourceTable = "LKS Line"; UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Rows) { field("Line No."; Rec."Line No.") { ApplicationArea = All; } }
        }
    }
}

page 50875 "LKS Card"
{
    PageType = Card; SourceTable = "LKS Host"; UsageCategory = None;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "LKS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 50876 "LKS FactBox Card"
{
    PageType = Card; SourceTable = "LKS Host"; UsageCategory = None;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Lines; "LKS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

page 50877 "LKS Failing Card"
{
    PageType = Card; SourceTable = "LKS Failing Host"; UsageCategory = None;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            part(Lines; "LKS Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }
}

codeunit 50878 C
{
    var Log: Codeunit "LKS Log";

    local procedure AddHost()
    var H: Record "LKS Host";
    begin
        H."No." := 'H1';
        H.Name := 'Stored';
        H.Insert();
        Log.Take();
    end;

    local procedure Rows(): Text
    var H: Record "LKS Host"; R: Text;
    begin
        R := Format(H.Count());
        if H.FindSet() then
            repeat
                R += '|' + H."No." + '/' + H.Name;
            until H.Next() = 0;
        exit(R);
    end;

    procedure CardPartVisible(): Text
    var P: TestPage "LKS Card"; R: Text;
    begin
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := Log.Take() + Rows();
        P.Lines.Visible();
        R += ' read ' + Log.Take() + Rows();
        P.Close();
        exit(R + ' close ' + Log.Take() + Rows());
    end;

    procedure FactBoxPartVisible(): Text
    var P: TestPage "LKS FactBox Card"; R: Text;
    begin
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        R := Log.Take() + Rows();
        P.Lines.Visible();
        R += ' read ' + Log.Take() + Rows();
        P.Close();
        exit(R + ' close ' + Log.Take() + Rows());
    end;

    procedure OpenEditNewPartVisible(): Text
    var P: TestPage "LKS Card"; R: Text;
    begin
        AddHost();
        P.OpenEdit();
        P.New();
        P.Name.SetValue('N1');
        R := Log.Take() + Rows();
        P.Lines.Visible();
        R += ' read ' + Log.Take() + Rows();
        P.Close();
        exit(R + ' close ' + Log.Take() + Rows());
    end;

    procedure FailingCardPartVisible(): Text
    var P: TestPage "LKS Failing Card"; H: Record "LKS Failing Host";
    begin
        H."No." := 'H1';
        H.Insert();
        P.OpenEdit();
        P.Name.SetValue('N1');
        P.Lines.Visible();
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

/// LinkedPartCallSavesHostEdit.al (corpus PR 2245) Card_Linked_OpenEdit_HostRow_PartVisible: the SetValue on the stored
/// host runs nothing, the part's first Visible() runs OnModify and stores the name, Close saves nothing more.
#[test]
fn the_first_visible_of_a_key_linked_part_saves_the_edit() {
    let (out, hits) = run("CardPartVisible");
    assert_eq!(
        out.expect("runs"),
        "[]1|H1/Stored read [M:H1/N1;]1|H1/N1 close []1|H1/N1"
    );
    assert!(hits.contains(&Assumption::LinkedPartCallSavesHostEdit), "{hits:?}");
}

/// LinkedPartCallSavesHostEdit.al Card_FactBoxLinked_OpenEdit_HostRow_PartVisible: in the FactBoxes the part's Visible()
/// saves nothing and Close saves the edit, main's path, outside the assumption.
#[test]
fn the_same_part_in_the_factboxes_saves_at_close() {
    let (out, hits) = run("FactBoxPartVisible");
    assert_eq!(
        out.expect("runs"),
        "[]1|H1/Stored read []1|H1/Stored close [M:H1/N1;]1|H1/N1"
    );
    assert!(!hits.contains(&Assumption::LinkedPartCallSavesHostEdit), "{hits:?}");
}

/// OpenEdit + New() is no cell of corpus PR 2245: the part's Visible() keeps main's path and saves nothing.
#[test]
fn open_edit_then_new_keeps_mains_path() {
    let (out, hits) = run("OpenEditNewPartVisible");
    let out = out.expect("runs");
    assert!(out.contains(" read []"), "{out}");
    assert!(!hits.contains(&Assumption::LinkedPartCallSavesHostEdit), "{hits:?}");
}

/// No cell measures a failing save at the first call on a linked part: it is refused there.
#[test]
fn a_failing_save_at_a_linked_part_call_is_refused() {
    match run("FailingCardPartVisible") {
        (Err(Signal::Unsupported(why)), _) => {
            assert!(
                why.contains("a failing save at the first call on a part linked by SubPageLink"),
                "{why}"
            )
        }
        other => panic!("expected a refusal, got {other:?}"),
    }
}
