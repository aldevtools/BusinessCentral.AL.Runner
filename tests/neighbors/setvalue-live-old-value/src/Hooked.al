// Insert code of another object than the page and the table, one page per kind: no probe cell holds one, so each keeps
// what main does.

table 78754 "SVO Hooked"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "No.") { } }

    trigger OnInsert()
    begin
    end;
}

table 78755 "SVO Db Hooked"
{
    fields
    {
        field(1; "No."; Integer) { }
    }
    keys { key(PK; "No.") { } }

    trigger OnInsert()
    begin
    end;
}

page 78760 "SVO Ext Refused Card"
{
    PageType = Card;
    SourceTable = "SVO Hooked";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Plain; Buf.Amount) { ApplicationArea = All; }
        }
    }

    var
        Buf: Record "SVO Buffer";
}

pageextension 78750 "SVO Ext Refuses" extends "SVO Ext Refused Card"
{
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Error('extension refused');
    end;
}

page 78761 "SVO Event Refused Card"
{
    PageType = Card;
    SourceTable = "SVO Hooked";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Plain; Buf.Amount) { ApplicationArea = All; }
        }
    }

    var
        Buf: Record "SVO Buffer";
}

codeunit 78756 "SVO Page Event Guard"
{
    [EventSubscriber(ObjectType::Page, Page::"SVO Event Refused Card", 'OnInsertRecordEvent', '', false, false)]
    local procedure Refuse(var Rec: Record "SVO Hooked")
    begin
        Error('page event refused');
    end;
}

page 78762 "SVO Db Refused Card"
{
    PageType = Card;
    SourceTable = "SVO Db Hooked";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Plain; Buf.Amount) { ApplicationArea = All; }
        }
    }

    var
        Buf: Record "SVO Buffer";
}

codeunit 78757 "SVO Database Guard"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    begin
        if TableId = Database::"SVO Db Hooked" then
            OnDatabaseInsert := true;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
    local procedure Refuse(RecRef: RecordRef)
    begin
        if RecRef.Number = Database::"SVO Db Hooked" then
            Error('database trigger refused');
    end;
}

page 78763 "SVO Veto Lines"
{
    PageType = List;
    SourceTable = "SVO Hooked";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
            field(Plain; Buf.Amount) { ApplicationArea = All; }
        }
    }

    var
        Buf: Record "SVO Buffer";
}

pageextension 78751 "SVO Ext Vetoes" extends "SVO Veto Lines"
{
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        exit(false);
    end;
}

codeunit 78758 "SVO Hooked Tests"
{
    Subtype = Test;

    local procedure Init()
    var
        Hooked: Record "SVO Hooked";
        DbHooked: Record "SVO Db Hooked";
    begin
        Hooked.DeleteAll();
        DbHooked.DeleteAll();
    end;

    [Test]
    procedure ExtensionRefusesInsert()
    var
        Card: TestPage "SVO Ext Refused Card";
    begin
        Init();
        Card.OpenEdit();
        Card.New();
        Card.Plain.SetValue(5);
    end;

    [Test]
    procedure PageEventRefusesInsert()
    var
        Card: TestPage "SVO Event Refused Card";
    begin
        Init();
        Card.OpenEdit();
        Card.New();
        Card.Plain.SetValue(5);
    end;

    [Test]
    procedure DatabaseTriggerRefusesInsert()
    var
        Card: TestPage "SVO Db Refused Card";
    begin
        Init();
        Card.OpenEdit();
        Card.New();
        Card.Plain.SetValue(5);
    end;

    [Test]
    procedure ExtensionVetoesInsert()
    var
        Lines: TestPage "SVO Veto Lines";
    begin
        Init();
        Lines.OpenEdit();
        Lines.New();
        Lines.Name.SetValue('x');
        Lines.Plain.SetValue(5);
    end;
}
