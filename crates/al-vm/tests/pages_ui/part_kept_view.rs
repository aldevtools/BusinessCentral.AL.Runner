//! A part's view kept from its own `CurrPage.Update(false)` in a host field's OnValidate, set back when the host, which
//! declares OnAfterGetCurrRecord, moves (al-runner issue 10255, `pages::part_kept_view`, assumption
//! `part-view-kept-at-host-move`; corpus probe pages/parts/PartRefillCurrRec.al). The probe's card and part serve the measured
//! cell; a card with one more control, a move the cells do not make and a later part call the cells do not make are refused.

use al_testkit::{run_in, text};

const SRC: &str = r#"
table 69970 "KV Host"
{
    fields { field(1; "No."; Code[20]) { } field(2; Description; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
table 69971 "KV Row"
{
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
        P.Lines.Next();
        exit('moved');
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

/// The move's refusal (`part_kept_view.rs` REFUSAL).
const AT_MOVE: &str = "a host with OnAfterGetCurrRecord moved while its part's view differs";
/// The refusal of a later call (`part_kept_view.rs` AFTER_REFUSAL).
const AFTER: &str = "a test call after a host move set a part's kept view back";

fn refused(routine: &str, reason: &str) {
    let r = run_in(SRC, "C", routine);
    assert!(
        matches!(&r, Err(al_builtins::native::Signal::Unsupported(m)) if m.contains(reason)),
        "{routine}: {r:?}"
    );
}

/// PartRefillCurrRec.al GoToRecord_CurrRecCard_OpenEdit_RefillOnI1_PartFindsNoRow: the field refilled the part on I1, and after
/// GoToRecord(I2) the part finds no row.
#[test]
fn the_probe_card_shows_no_row_after_the_move() {
    assert_eq!(text(run_in(SRC, "C", "Measured")), "no row");
}

#[test]
fn a_card_with_one_more_control_is_refused_at_the_move() {
    refused("WideCard", AT_MOVE);
}

#[test]
fn a_host_previous_the_cells_do_not_make_is_refused() {
    refused("PreviousAfterRefillOnI2", AT_MOVE);
}

#[test]
fn a_part_next_after_the_view_came_back_is_refused() {
    refused("PartNextAfterMove", AFTER);
}
