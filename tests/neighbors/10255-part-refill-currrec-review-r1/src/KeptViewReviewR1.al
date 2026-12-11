// Review round 1 neighbors of al-runner issue 10255 (runner PR 10275): the probe's card and part (corpus
// pages/parts/PartRefillCurrRec.al), with one fact of the test's steps or of the part table varied per test. A test whose
// shape BC measured asserts BC's value; a test whose shape BC did not measure asserts nothing and guards that the head keeps
// main's path there.
table 79850 "NKV R1 Host"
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

table 79851 "NKV R1 Row"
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

// The probe's part table, with a subscriber to its insert (codeunit 79857).
table 79852 "NKV R1 Watched Row"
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

page 79853 "NKV R1 Lines"
{
    PageType = ListPart;
    SourceTable = "NKV R1 Row";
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

    procedure Refill(NKVHost: Record "NKV R1 Host")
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

page 79854 "NKV R1 Watched Lines"
{
    PageType = ListPart;
    SourceTable = "NKV R1 Watched Row";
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

    procedure Refill(NKVHost: Record "NKV R1 Host")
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

// The probe's card.
page 79855 "NKV R1 Card"
{
    PageType = Card;
    SourceTable = "NKV R1 Host";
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
            part(Lines; "NKV R1 Lines")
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

// The probe's card over the part whose table has a subscriber.
page 79856 "NKV R1 Watched Card"
{
    PageType = Card;
    SourceTable = "NKV R1 Host";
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
            part(Lines; "NKV R1 Watched Lines")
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

codeunit 79857 "NKV R1 Row Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"NKV R1 Watched Row", 'OnAfterInsertEvent', '', false, false)]
    local procedure OnAfterInsertWatchedRow(var Rec: Record "NKV R1 Watched Row")
    begin
    end;
}

codeunit 79858 "NKV R1 Tests"
{
    Subtype = Test;

    var
        NoRowTok: Label 'no row', Locked = true;

    // A part read between the refill and the move (PartRefillCurrRec.al GoToRecord_CurrRecCard_RefillOnI1_PartValueReadBeforeMove_PartFindsNoRow).
    [Test]
    procedure Card_RefillOnI1_PartValueReadBeforeMove_GoToRecordI2_NoRow()
    var
        NKVCard: TestPage "NKV R1 Card";
    begin
        Initialize();
        NKVCard.OpenEdit();
        NKVCard.RequiredQty.SetValue(5);
        if NKVCard.Lines."Item No.".Value() = '' then;
        NKVCard.GoToRecord(Host('I2'));
        Expect(NoRowTok, FirstOf(NKVCard));
    end;

    // A part move between the refill and the move (PartRefillCurrRec.al GoToRecord_CurrRecCard_RefillOnI1_PartLastBeforeMove_PartFindsNoRow).
    [Test]
    procedure Card_RefillOnI1_PartLastBeforeMove_GoToRecordI2_NoRow()
    var
        NKVCard: TestPage "NKV R1 Card";
    begin
        Initialize();
        NKVCard.OpenEdit();
        NKVCard.RequiredQty.SetValue(5);
        NKVCard.Lines.Last();
        NKVCard.GoToRecord(Host('I2'));
        Expect(NoRowTok, FirstOf(NKVCard));
    end;

    // A second host write before the move (PartRefillCurrRec.al GoToRecord_CurrRecCard_RefillTwiceOnI1_PartFindsNoRow).
    [Test]
    procedure Card_RefillTwiceOnI1_GoToRecordI2_NoRow()
    var
        NKVCard: TestPage "NKV R1 Card";
    begin
        Initialize();
        NKVCard.OpenEdit();
        NKVCard.RequiredQty.SetValue(5);
        NKVCard.RequiredQty.SetValue(6);
        NKVCard.GoToRecord(Host('I2'));
        Expect(NoRowTok, FirstOf(NKVCard));
    end;

    // Not measured: the test types into the part between the refill and the move.
    [Test]
    procedure Card_RefillOnI1_PartWriteBeforeMove_GoToRecordI2()
    var
        NKVCard: TestPage "NKV R1 Card";
    begin
        Initialize();
        NKVCard.OpenEdit();
        NKVCard.RequiredQty.SetValue(5);
        NKVCard.Lines."Line No.".SetValue(20000);
        NKVCard.GoToRecord(Host('I2'));
        if NKVCard.Lines.First() then;
    end;

    // Not measured: the test filters the part between the refill and the move.
    [Test]
    procedure Card_RefillOnI1_PartFilterBeforeMove_GoToRecordI2()
    var
        NKVCard: TestPage "NKV R1 Card";
    begin
        Initialize();
        NKVCard.OpenEdit();
        NKVCard.RequiredQty.SetValue(5);
        NKVCard.Lines.Filter.SetFilter("Line No.", '10000');
        NKVCard.GoToRecord(Host('I2'));
        if NKVCard.Lines.First() then;
    end;

    // Not measured: a subscriber to the part table's insert.
    [Test]
    procedure WatchedCard_RefillOnI1_GoToRecordI2()
    var
        NKVCard: TestPage "NKV R1 Watched Card";
    begin
        Initialize();
        NKVCard.OpenEdit();
        NKVCard.RequiredQty.SetValue(5);
        NKVCard.GoToRecord(Host('I2'));
        if NKVCard.Lines.First() then;
    end;

    // GoToRecord(I2) twice: BC shows no row (PartRefillCurrRec.al GoToRecord_CurrRecCard_RefillOnI1_ThenGoToRecordAgain_PartFindsNoRow);
    // the second GoToRecord stays on the row, a move whose triggers the probe does not measure: the head refuses it.
    [Test]
    procedure Card_RefillOnI1_GoToRecordI2Twice_NoRow()
    var
        NKVCard: TestPage "NKV R1 Card";
    begin
        Initialize();
        NKVCard.OpenEdit();
        NKVCard.RequiredQty.SetValue(5);
        NKVCard.GoToRecord(Host('I2'));
        NKVCard.GoToRecord(Host('I2'));
        Expect(NoRowTok, FirstOf(NKVCard));
    end;

    local procedure FirstOf(var NKVCard: TestPage "NKV R1 Card"): Text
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
        NKVHost: Record "NKV R1 Host";
    begin
        NKVHost.DeleteAll();
        NKVHost."No." := 'I1';
        NKVHost.Insert();
        NKVHost."No." := 'I2';
        NKVHost.Insert();
    end;

    local procedure Host(No: Code[20]) NKVHost: Record "NKV R1 Host"
    begin
        NKVHost.Get(No);
    end;
}
