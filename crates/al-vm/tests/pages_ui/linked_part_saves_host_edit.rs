//! The first call on a part linked to the host's key by SubPageLink saves the host's unsaved edit (al-runner issue 10828;
//! corpus PR 2245, through assumption `linked-part-call-saves-host-edit`, al-vm pages/part_call_stores_pending.rs).
//! Here: the save at the part's first Visible() after OpenEdit, also with a failing OnModify, an OnModify that writes a field
//! and a part table with a trigger; the same part in the FactBoxes (saved at Close); and OpenEdit + New().

use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::Signal;
use al_testkit::text;

const SRC: &str = r#"
table 50870 "LKS Host"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
    trigger OnInsert() var Log: Codeunit "LKS Log"; begin Log.Add('H.OnInsert:' + Show()); end;
    trigger OnModify() var Log: Codeunit "LKS Log"; begin Log.Add('H.OnModify:' + Show()); end;
    procedure Show(): Text begin exit("No." + '/' + Name); end;
}

table 50871 "LKS Failing Host"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
    trigger OnInsert() var Log: Codeunit "LKS Log"; begin Log.Add('H.OnInsert:' + Show()); end;
    trigger OnModify() var Log: Codeunit "LKS Log"; begin Log.Add('H.OnModify:' + Show()); Error('LKS modify failed'); end;
    procedure Show(): Text begin exit("No." + '/' + Name); end;
}

table 50879 "LKS Writing Host"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
    trigger OnInsert() var Log: Codeunit "LKS Log"; begin Log.Add('H.OnInsert:' + Show()); end;
    trigger OnModify() var Log: Codeunit "LKS Log"; begin Log.Add('H.OnModify:' + Show()); Name := 'W'; end;
    procedure Show(): Text begin exit("No." + '/' + Name); end;
}

table 50872 "LKS Line"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Doc No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; "Line No."; Integer) { DataClassification = SystemMetadata; }
    }
    keys { key(PK; "Doc No.", "Line No.") { Clustered = true; } }
}

table 50880 "LKS Trig Line"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Doc No."; Code[20]) { DataClassification = SystemMetadata; }
        field(2; "Line No."; Integer) { DataClassification = SystemMetadata; }
    }
    keys { key(PK; "Doc No.", "Line No.") { Clustered = true; } }
    trigger OnInsert() begin end;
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

page 50881 "LKS Writing Card"
{
    PageType = Card; SourceTable = "LKS Writing Host"; UsageCategory = None;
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

page 50882 "LKS Trig Lines"
{
    PageType = ListPart; SourceTable = "LKS Trig Line"; UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Rows) { field("Line No."; Rec."Line No.") { ApplicationArea = All; } }
        }
    }
}

page 50883 "LKS Trig Part Card"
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
            part(Lines; "LKS Trig Lines") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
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

    procedure SameNamePartVisible(): Text
    var P: TestPage "LKS Card"; R: Text;
    begin
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('Stored');
        P.Lines.Visible();
        R := 'read ' + Log.Take() + Rows();
        P.Close();
        exit(R + ' close ' + Log.Take() + Rows());
    end;

    procedure NameSetBackPartVisible(): Text
    var P: TestPage "LKS Card"; R: Text;
    begin
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        P.Name.SetValue('Stored');
        P.Lines.Visible();
        R := 'read ' + Log.Take() + Rows();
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
    var P: TestPage "LKS Failing Card"; H: Record "LKS Failing Host"; R: Text;
    begin
        H."No." := 'H1';
        H.Insert();
        Log.Take();
        P.OpenEdit();
        P.Name.SetValue('N1');
        P.Lines.Visible();
        R := 'read ' + Log.Take();
        asserterror P.Close();
        exit(R + ' close ' + GetLastErrorText());
    end;

    procedure WritingCardPartVisible(): Text
    var P: TestPage "LKS Writing Card"; H: Record "LKS Writing Host"; R: Text;
    begin
        H."No." := 'H1';
        H.Insert();
        Log.Take();
        P.OpenEdit();
        P.Name.SetValue('N1');
        P.Lines.Visible();
        R := 'read ' + Log.Take();
        P.Close();
        exit(R + ' close ' + Log.Take());
    end;

    procedure TrigPartVisible(): Text
    var P: TestPage "LKS Trig Part Card"; R: Text;
    begin
        AddHost();
        P.OpenEdit();
        P.Name.SetValue('N1');
        P.Lines.Visible();
        R := 'read ' + Log.Take();
        P.Close();
        exit(R + ' close ' + Log.Take() + Rows());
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
        "[]1|H1/Stored read [H.OnModify:H1/N1;]1|H1/N1 close []1|H1/N1"
    );
    assert!(hits.contains(&Assumption::LinkedPartCallSavesHostEdit), "{hits:?}");
}

/// A SetValue of the stored value, once, leaves nothing for the part call or for Close to store, and no assumption is taken (corpus
/// PR 2805, PendingRowsPartShapes.al Same_Document_Once_LinesVisible, Same_Card_Once_LinesValue).
#[test]
fn the_stored_value_typed_once_stores_nothing() {
    let (out, hits) = run("SameNamePartVisible");
    assert_eq!(out.expect("runs"), "read []1|H1/Stored close []1|H1/Stored");
    assert_eq!(hits, []);
}

/// A value that was changed and set back is stored at the part call (the same file, Same_Document_SetBack_LinesValue).
#[test]
fn a_value_changed_and_set_back_is_stored_at_the_part_call() {
    let (out, hits) = run("NameSetBackPartVisible");
    assert_eq!(
        out.expect("runs"),
        "read [H.OnModify:H1/Stored;]1|H1/Stored close []1|H1/Stored"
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
        "[]1|H1/Stored read []1|H1/Stored close [H.OnModify:H1/N1;]1|H1/N1"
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

/// The part's Visible() runs the failing OnModify and swallows its error, so Close raises nothing and the asserterror around it
/// fails (this routine on a local BC of the 28 series, minor 5).
#[test]
fn a_failing_save_at_the_part_call_leaves_nothing_for_close_to_raise() {
    let (out, hits) = run("FailingCardPartVisible");
    assert!(
        matches!(&out, Err(Signal::Error(e)) if e.message == "An error was expected inside an ASSERTERROR statement."),
        "{out:?}"
    );
    assert!(
        hits.contains(&Assumption::UnlinkedPartCallSaveFailureSwallowed),
        "{hits:?}"
    );
}

/// An OnModify that also writes a field of the row runs at the part call too (this routine on the same BC).
#[test]
fn a_host_trigger_that_writes_runs_at_the_part_call() {
    let (out, hits) = run("WritingCardPartVisible");
    assert_eq!(out.expect("runs"), "read [H.OnModify:H1/N1;] close []");
    assert!(hits.contains(&Assumption::LinkedPartCallSavesHostEdit), "{hits:?}");
}

/// A trigger of the part's table changes nothing (this routine on the same BC).
#[test]
fn a_part_over_a_table_with_a_trigger_saves_the_edit_too() {
    let (out, hits) = run("TrigPartVisible");
    assert_eq!(out.expect("runs"), "read [H.OnModify:H1/N1;] close []1|H1/N1");
    assert!(hits.contains(&Assumption::LinkedPartCallSavesHostEdit), "{hits:?}");
}
