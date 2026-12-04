// Neighbors of al-runner issue 10255 (pages/part_kept_view.rs): a ListPart over a temporary table that its Card host's
// field refilled with CurrPage.Update(false) on I1, then the host moves to I2. The first test is the probe's shape
// (corpus pages/parts/PartRefillCurrRec.al); every other test varies one fact the new rule reads or does not read.
table 79800 "NKV Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Description; Text[30]) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 79801 "NKV Row"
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

    keys
    {
        key(PK; "Item No.", "Line No.") { Clustered = true; }
    }
}

page 79802 "NKV Lines"
{
    PageType = ListPart;
    SourceTable = "NKV Row";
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

    procedure Refill(NKVHost: Record "NKV Host")
    begin
        Rec.Reset();
        Rec.SetRange("Item No.", NKVHost."No.");
        Rec.DeleteAll();

        Rec.Init();
        Rec."Item No." := NKVHost."No.";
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

page 79803 "NKV Save Lines"
{
    PageType = ListPart;
    SourceTable = "NKV Row";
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

    procedure Refill(NKVHost: Record "NKV Host")
    begin
        Rec.Reset();
        Rec.SetRange("Item No.", NKVHost."No.");
        Rec.DeleteAll();

        Rec.Init();
        Rec."Item No." := NKVHost."No.";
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

// The probe's card.
page 79804 "NKV Card"
{
    PageType = Card;
    SourceTable = "NKV Host";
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
            part(Lines; "NKV Lines")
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

// One more field on the card.
page 79805 "NKV Wide Card"
{
    PageType = Card;
    SourceTable = "NKV Host";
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
            part(Lines; "NKV Lines")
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

// No OnAfterGetCurrRecord.
page 79806 "NKV Plain Card"
{
    PageType = Card;
    SourceTable = "NKV Host";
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
            part(Lines; "NKV Lines")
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

    var
        RequiredQty: Decimal;
        RefilledItemNo: Code[20];
}

// The refill from an action, not from a field.
page 79807 "NKV Action Card"
{
    PageType = Card;
    SourceTable = "NKV Host";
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
                }
            }
            part(Lines; "NKV Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No."),
                              "Show Line" = const(true),
                              "Show Component Line" = const(true);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(RefillLines)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Lines.Page.Refill(Rec);
                end;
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

// The part refills with CurrPage.Update(true).
page 79808 "NKV Save Card"
{
    PageType = Card;
    SourceTable = "NKV Host";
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
            part(Lines; "NKV Save Lines")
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

codeunit 79809 "NKV Tests"
{
    Subtype = Test;

    var
        NoRowTok: Label 'no row', Locked = true;

    [Test]
    procedure Card_RefillOnI1_GoToRecordI2_NoRow()
    var
        NKVCard: TestPage "NKV Card";
    begin
        Initialize();
        NKVCard.OpenEdit();
        NKVCard.RequiredQty.SetValue(5);
        NKVCard.GoToRecord(Host('I2'));
        Expect(NoRowTok, FirstOf(NKVCard));
    end;

    [Test]
    procedure Card_NoRefillOnI1_GoToRecordI2_ShowsI2()
    var
        NKVCard: TestPage "NKV Card";
    begin
        Initialize();
        NKVCard.OpenEdit();
        NKVCard.GoToRecord(Host('I2'));
        Expect('I2', FirstOf(NKVCard));
    end;

    [Test]
    procedure Card_RefillOnI1_GoToRecordI1_ShowsI1()
    var
        NKVCard: TestPage "NKV Card";
    begin
        Initialize();
        NKVCard.OpenEdit();
        NKVCard.RequiredQty.SetValue(5);
        NKVCard.GoToRecord(Host('I1'));
        Expect('I1', FirstOf(NKVCard));
    end;

    [Test]
    procedure PlainCard_RefillOnI1_GoToRecordI2_ShowsI2()
    var
        NKVPlainCard: TestPage "NKV Plain Card";
    begin
        Initialize();
        NKVPlainCard.OpenEdit();
        NKVPlainCard.RequiredQty.SetValue(5);
        NKVPlainCard.GoToRecord(Host('I2'));
        if not NKVPlainCard.Lines.First() then
            Expect('I2', NoRowTok)
        else
            Expect('I2', NKVPlainCard.Lines."Item No.".Value());
    end;

    [Test]
    procedure Card_RefillOnI2_Previous()
    var
        NKVCard: TestPage "NKV Card";
    begin
        Initialize();
        NKVCard.OpenEdit();
        NKVCard.GoToRecord(Host('I2'));
        NKVCard.RequiredQty.SetValue(5);
        NKVCard.Previous();
        Expect('I1', FirstOf(NKVCard));
    end;

    [Test]
    procedure Card_RefillOnI1_GoToRecordI2_PartNext()
    var
        NKVCard: TestPage "NKV Card";
    begin
        Initialize();
        NKVCard.OpenEdit();
        NKVCard.RequiredQty.SetValue(5);
        NKVCard.GoToRecord(Host('I2'));
        NKVCard.Lines.Next();
    end;

    [Test]
    procedure WideCard_RefillOnI1_GoToRecordI2()
    var
        NKVWideCard: TestPage "NKV Wide Card";
    begin
        Initialize();
        NKVWideCard.OpenEdit();
        NKVWideCard.RequiredQty.SetValue(5);
        NKVWideCard.GoToRecord(Host('I2'));
        if not NKVWideCard.Lines.First() then
            Expect('I2', NoRowTok)
        else
            Expect('I2', NKVWideCard.Lines."Item No.".Value());
    end;

    [Test]
    procedure ActionCard_RefillOnI1_GoToRecordI2()
    var
        NKVActionCard: TestPage "NKV Action Card";
    begin
        Initialize();
        NKVActionCard.OpenEdit();
        NKVActionCard.RefillLines.Invoke();
        NKVActionCard.GoToRecord(Host('I2'));
        if not NKVActionCard.Lines.First() then
            Expect('I2', NoRowTok)
        else
            Expect('I2', NKVActionCard.Lines."Item No.".Value());
    end;

    [Test]
    procedure SaveCard_RefillOnI1_GoToRecordI2()
    var
        NKVSaveCard: TestPage "NKV Save Card";
    begin
        Initialize();
        NKVSaveCard.OpenEdit();
        NKVSaveCard.RequiredQty.SetValue(5);
        NKVSaveCard.GoToRecord(Host('I2'));
        if not NKVSaveCard.Lines.First() then
            Expect('I2', NoRowTok)
        else
            Expect('I2', NKVSaveCard.Lines."Item No.".Value());
    end;

    local procedure FirstOf(var NKVCard: TestPage "NKV Card"): Text
    begin
        if not NKVCard.Lines.First() then
            exit(NoRowTok);
        exit(NKVCard.Lines."Item No.".Value());
    end;

    local procedure Expect(Want: Text; Got: Text)
    begin
        if Want <> Got then
            Error('Expected %1, got %2', Want, Got);
    end;

    local procedure Initialize()
    var
        NKVHost: Record "NKV Host";
    begin
        NKVHost.DeleteAll();
        NKVHost."No." := 'I1';
        NKVHost.Insert();
        NKVHost."No." := 'I2';
        NKVHost.Insert();
    end;

    local procedure Host(No: Code[20]) NKVHost: Record "NKV Host"
    begin
        NKVHost.Get(No);
    end;
}
