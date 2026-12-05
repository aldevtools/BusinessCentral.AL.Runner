//! A part's view kept from its own `CurrPage.Update` in a host field's OnValidate or action, set back when the host, which
//! declares OnAfterGetCurrRecord, moves (al-runner issue 10255, `pages::part_kept_view`, assumption
//! `part-view-kept-at-host-move`; corpus probe pages/parts/PartRefillCurrRec.al). The probe's cards and part serve the
//! measured cells, and the part's own moves and reads after the move run as on main. A part the test typed into before the
//! move and a part table that something subscribes to keep main's path; a GoToRecord onto the row the host stands on, which
//! BC measured but the runner cannot yet serve, is refused. A part without a source table that calls `CurrPage.Update` from
//! a host action or a host field's OnValidate keeps nothing and shows its text, as main did (al-runner issue 10340: the
//! runner panicked reading the part's Rec).

use al_testkit::{run_in, text};

const SRC: &str = r#"
table 69970 "KV Host"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Code[20]) { } field(2; Description; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
table 69971 "KV Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Item No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(3; "Show Line"; Boolean) { }
        field(4; "Show Component Line"; Boolean) { }
        field(5; "Hide Line by Filter"; Boolean) { }
    }
    keys { key(PK; "Item No.", "Line No.") { Clustered = true; } }
}
page 69972 "KV Lines"
{
    PageType = ListPart;
    SourceTable = "KV Row";
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Item No."; Rec."Item No.") { ApplicationArea = All; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }
    procedure Refill(KVHost: Record "KV Host")
    begin
        Rec.Reset();
        Rec.SetRange("Item No.", KVHost."No.");
        Rec.DeleteAll();
        Rec.Init();
        Rec."Item No." := KVHost."No.";
        Rec."Line No." := 10000;
        Rec."Show Line" := true;
        Rec."Show Component Line" := true;
        Rec."Hide Line by Filter" := false;
        Rec.Insert();
        Rec.SetRange("Show Line", true);
        Rec.SetRange("Show Component Line", true);
        Rec.SetRange("Hide Line by Filter", false);
        CurrPage.Update(false);
    end;
}
page 69973 "KV Card"
{
    PageType = Card;
    SourceTable = "KV Host";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = Documents;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(RequiredQty; RequiredQty)
                {
                    ApplicationArea = All;
                    Caption = 'Required Quantity';
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill(Rec);
                    end;
                }
            }
            part(Lines; "KV Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No."),
                              "Show Line" = const(true),
                              "Show Component Line" = const(true);
            }
        }
    }
    trigger OnAfterGetRecord()
    begin
        if Rec."No." <> RefilledItemNo then begin
            RefilledItemNo := Rec."No.";
            CurrPage.Lines.Page.Refill(Rec);
        end;
    end;
    trigger OnAfterGetCurrRecord()
    begin
    end;
    var
        RequiredQty: Decimal;
        RefilledItemNo: Code[20];
}
page 69974 "KV Wide Card"
{
    PageType = Card;
    SourceTable = "KV Host";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = Documents;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Description; Rec.Description) { ApplicationArea = All; }
                field(RequiredQty; RequiredQty)
                {
                    ApplicationArea = All;
                    Caption = 'Required Quantity';
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill(Rec);
                    end;
                }
            }
            part(Lines; "KV Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No."),
                              "Show Line" = const(true),
                              "Show Component Line" = const(true);
            }
        }
    }
    trigger OnAfterGetRecord()
    begin
        if Rec."No." <> RefilledItemNo then begin
            RefilledItemNo := Rec."No.";
            CurrPage.Lines.Page.Refill(Rec);
        end;
    end;
    trigger OnAfterGetCurrRecord()
    begin
    end;
    var
        RequiredQty: Decimal;
        RefilledItemNo: Code[20];
}
page 69977 "KV Save Lines"
{
    PageType = ListPart;
    SourceTable = "KV Row";
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Item No."; Rec."Item No.") { ApplicationArea = All; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }
    procedure Refill(KVHost: Record "KV Host")
    begin
        Rec.Reset();
        Rec.SetRange("Item No.", KVHost."No.");
        Rec.DeleteAll();
        Rec.Init();
        Rec."Item No." := KVHost."No.";
        Rec."Line No." := 10000;
        Rec."Show Line" := true;
        Rec."Show Component Line" := true;
        Rec."Hide Line by Filter" := false;
        Rec.Insert();
        Rec.SetRange("Show Line", true);
        Rec.SetRange("Show Component Line", true);
        Rec.SetRange("Hide Line by Filter", false);
        CurrPage.Update(true);
    end;
}
page 69978 "KV Save Card"
{
    PageType = Card;
    SourceTable = "KV Host";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = Documents;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(RequiredQty; RequiredQty)
                {
                    ApplicationArea = All;
                    Caption = 'Required Quantity';
                    trigger OnValidate()
                    begin
                        CurrPage.Lines.Page.Refill(Rec);
                    end;
                }
            }
            part(Lines; "KV Save Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No."),
                              "Show Line" = const(true),
                              "Show Component Line" = const(true);
            }
        }
    }
    trigger OnAfterGetRecord()
    begin
        if Rec."No." <> RefilledItemNo then begin
            RefilledItemNo := Rec."No.";
            CurrPage.Lines.Page.Refill(Rec);
        end;
    end;
    trigger OnAfterGetCurrRecord()
    begin
    end;
    var
        RequiredQty: Decimal;
        RefilledItemNo: Code[20];
}
codeunit 69975 C
{
    procedure Measured(): Text
    var P: TestPage "KV Card";
    begin
        Hosts();
        P.OpenEdit();
        P.RequiredQty.SetValue(5);
        P.GoToRecord(Host('I2'));
        exit(FirstOf(P));
    end;
    procedure WideCard(): Text
    var P: TestPage "KV Wide Card";
    begin
        Hosts();
        P.OpenEdit();
        P.RequiredQty.SetValue(5);
        P.GoToRecord(Host('I2'));
        if not P.Lines.First() then
            exit('no row');
        exit(P.Lines."Item No.".Value());
    end;
    procedure GoToRecordAgain(): Text
    var P: TestPage "KV Card";
    begin
        Hosts();
        P.OpenEdit();
        P.RequiredQty.SetValue(5);
        P.GoToRecord(Host('I2'));
        P.GoToRecord(Host('I2'));
        exit(FirstOf(P));
    end;
    procedure SaveCard(): Text
    var P: TestPage "KV Save Card";
    begin
        Hosts();
        P.OpenEdit();
        P.RequiredQty.SetValue(5);
        P.GoToRecord(Host('I2'));
        if not P.Lines.First() then
            exit('no row');
        exit(P.Lines."Item No.".Value());
    end;
    procedure PreviousAfterRefillOnI2(): Text
    var P: TestPage "KV Card";
    begin
        Hosts();
        P.OpenEdit();
        P.GoToRecord(Host('I2'));
        P.RequiredQty.SetValue(5);
        P.Previous();
        exit(FirstOf(P));
    end;
    procedure PartNextAfterMove(): Text
    var P: TestPage "KV Card";
    begin
        Hosts();
        P.OpenEdit();
        P.RequiredQty.SetValue(5);
        P.GoToRecord(Host('I2'));
        exit(Format(P.Lines.Next()));
    end;
    procedure PartWriteBeforeMove(): Text
    var P: TestPage "KV Card";
    begin
        Hosts();
        P.OpenEdit();
        P.RequiredQty.SetValue(5);
        P.Lines."Line No.".SetValue(20000);
        P.GoToRecord(Host('I2'));
        exit(FirstOf(P));
    end;
    local procedure FirstOf(var P: TestPage "KV Card"): Text
    begin
        if not P.Lines.First() then
            exit('no row');
        exit(P.Lines."Item No.".Value());
    end;
    local procedure Hosts()
    var H: Record "KV Host";
    begin
        H."No." := 'I1';
        H.Insert();
        H."No." := 'I2';
        H.Insert();
    end;
    local procedure Host(No: Code[20]) H: Record "KV Host"
    begin
        H.Get(No);
    end;
}
"#;

/// al-runner issue 10340: a FactBox part without a source table whose procedure, called from a host action or a host field's
/// OnValidate, runs `CurrPage.Update(false)`. The part has no Rec, so it keeps no view.
const SOURCELESS: &str = r#"
table 69980 "KV Message Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Code[20]) { } field(2; Message; Text[100]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
page 69981 "KV Message Part"
{
    PageType = CardPart;
    Editable = false;
    layout
    {
        area(Content)
        {
            field(MessageText; MessageText) { ApplicationArea = All; }
        }
    }
    procedure SetMessage(NewMessage: Text)
    begin
        MessageText := NewMessage;
        CurrPage.Update(false);
    end;
    var
        MessageText: Text;
}
page 69982 "KV Message List"
{
    PageType = List;
    SourceTable = "KV Message Row";
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Note; NoteText)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.MessagePart.Page.SetMessage(NoteText);
                    end;
                }
            }
        }
        area(FactBoxes)
        {
            part(MessagePart; "KV Message Part") { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(ShowMessage)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.MessagePart.Page.SetMessage(Rec.Message);
                end;
            }
        }
    }
    var
        NoteText: Text;
}
codeunit 69983 C
{
    procedure HostAction(): Text
    var P: TestPage "KV Message List";
    begin
        Row();
        P.OpenView();
        P.First();
        P.ShowMessage.Invoke();
        exit(P.MessagePart.MessageText.Value());
    end;
    procedure HostFieldValidate(): Text
    var P: TestPage "KV Message List";
    begin
        Row();
        P.OpenEdit();
        P.First();
        P.Note.SetValue('Typed');
        exit(P.MessagePart.MessageText.Value());
    end;
    local procedure Row()
    var R: Record "KV Message Row";
    begin
        R."No." := 'R1';
        R.Message := 'Hello from R1';
        R.Insert();
    end;
}
"#;

/// al-runner issue 10340: the host's action pushes text into a part without a source table, whose Update kept nothing.
#[test]
fn a_part_without_a_source_table_updated_from_a_host_action_shows_the_text() {
    assert_eq!(text(run_in(SOURCELESS, "C", "HostAction")), "Hello from R1");
}

/// The same part updated from the OnValidate of a host field over a page variable (no Rec edit), the other route that asks a
/// part to keep its view.
#[test]
fn a_part_without_a_source_table_updated_from_a_host_field_shows_the_text() {
    assert_eq!(text(run_in(SOURCELESS, "C", "HostFieldValidate")), "Typed");
}

/// A subscriber to the part table's insert: the part table no longer reads as the probe's (`table_is`).
const ROW_SUBSCRIBER: &str = r#"
codeunit 69976 "KV Row Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"KV Row", 'OnAfterInsertEvent', '', false, false)]
    local procedure OnAfterInsertRow(var Rec: Record "KV Row")
    begin
    end;
}
"#;

/// The refusal of a GoToRecord onto the row the host stands on (`part_kept_view.rs` REFUSAL).
const AT_MOVE: &str = "a GoToRecord onto the row a host with OnAfterGetCurrRecord stands on";

fn refused_in(src: &str, routine: &str) {
    let r = run_in(src, "C", routine);
    assert!(
        matches!(&r, Err(al_builtins::native::Signal::Unsupported(m)) if m.contains(AT_MOVE)),
        "{routine}: {r:?}"
    );
}

/// PartRefillCurrRec.al GoToRecord_CurrRecCard_OpenEdit_RefillOnI1_PartFindsNoRow: the field refilled the part on I1, and after
/// GoToRecord(I2) the part finds no row.
#[test]
fn the_probe_card_shows_no_row_after_the_move() {
    assert_eq!(text(run_in(SRC, "C", "Measured")), "no row");
}

/// The reporter's repro of al-runner issue 10255: the probe's card and part over tables classified as CustomerContent.
#[test]
fn the_reporters_tables_show_no_row_after_the_move() {
    let src = SRC.replace(
        "DataClassification = SystemMetadata;",
        "DataClassification = CustomerContent;",
    );
    assert_eq!(text(run_in(&src, "C", "Measured")), "no row");
}

/// A card with one more field whose part refills with CurrPage.Update(true): two facts flipped at once, a shape the probe
/// does not measure, keeps main's path (the move's own refill under the new link).
#[test]
fn a_wide_card_over_a_part_that_saves_keeps_mains_path() {
    let (head, tail) = SRC.split_at(SRC.find("page 69974").unwrap());
    let src = format!(
        "{head}{}",
        tail.replacen("part(Lines; \"KV Lines\")", "part(Lines; \"KV Save Lines\")", 1)
    );
    assert_eq!(text(run_in(&src, "C", "WideCard")), "I2");
}

/// PartRefillCurrRec.al GoToRecord_WideCard_RefillOnI1_PartFindsNoRow: the card with one more field bound to Rec.
#[test]
fn a_card_with_one_more_field_shows_no_row_after_the_move() {
    assert_eq!(text(run_in(SRC, "C", "WideCard")), "no row");
}

/// PartRefillCurrRec.al GoToRecord_CurrRecCard_RefillOnI1_PartNextFalse: after the move the part's Next runs as on main.
#[test]
fn the_part_next_after_the_move_finds_no_row() {
    assert_eq!(text(run_in(SRC, "C", "PartNextAfterMove")), "No");
}

/// A part the test typed into before the move: not measured, main's path.
#[test]
fn a_part_typed_into_before_the_move_keeps_mains_path() {
    assert_eq!(text(run_in(SRC, "C", "PartWriteBeforeMove")), "I2");
}

/// A part table with a subscriber: not the probe's table, main's path.
#[test]
fn a_part_table_with_a_subscriber_keeps_mains_path() {
    assert_eq!(text(run_in(&format!("{SRC}{ROW_SUBSCRIBER}"), "C", "Measured")), "I2");
}

/// PartRefillCurrRec.al GoToRecord_CurrRecCard_RefillOnI1_ThenGoToRecordAgain_PartFindsNoRow: BC shows no row after
/// GoToRecord(I2) twice, but the second, which stays on the row, is a move the probe's logs do not measure.
#[test]
fn a_second_goto_record_onto_the_same_row_is_refused() {
    refused_in(SRC, "GoToRecordAgain");
}

/// PartRefillCurrRec.al GoToRecord_SaveCard_RefillOnI1_PartFindsNoRow: the part's refill ends with CurrPage.Update(true).
#[test]
fn a_refill_with_update_true_shows_no_row_after_the_move() {
    assert_eq!(text(run_in(SRC, "C", "SaveCard")), "no row");
}

/// PartRefillCurrRec.al Previous_CurrRecCard_RefillOnI2_PartFindsNoRow: the field refilled the part on I2, then Previous to I1.
#[test]
fn a_host_previous_after_a_refill_on_i2_shows_no_row() {
    assert_eq!(text(run_in(SRC, "C", "PreviousAfterRefillOnI2")), "no row");
}
