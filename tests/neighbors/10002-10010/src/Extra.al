// Neighbor rows the pins do not measure: each keeps main's answer.

table 50120 "OVN Init"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Qty; Integer)
        {
            InitValue = 7;
        }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 50121 "EET Tog Dialog"
{
    PageType = StandardDialog;
    SourceTable = "EET Tog";

    layout
    {
        area(Content)
        {
            field(DirectPlain; Rec.DirectPlain) { ApplicationArea = All; }
        }
    }
}

page 50122 "EET List LP"
{
    PageType = List;
    SourceTable = "EET Head";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Code"; Rec."Code") { ApplicationArea = All; }
            }
            part(Lines; "EET Tog ListPart") { ApplicationArea = All; }
        }
    }
}

page 50123 "EET Doc CP"
{
    PageType = Document;
    SourceTable = "EET Head";

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            part(Lines; "EET Tog CardPart") { ApplicationArea = All; }
        }
    }
}

page 50124 "OVN Ext Card"
{
    PageType = Card;
    SourceTable = "EET Tog";

    layout
    {
        area(Content)
        {
            field(Note; Rec.Note)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                end;
            }
        }
    }
}

pageextension 50124 "OVN Ext Card Ext" extends "OVN Ext Card"
{
    layout
    {
        modify(Note)
        {
            trigger OnAfterValidate()
            begin
                Error('');
            end;
        }
    }
}

codeunit 50125 "OVN Extra Tests"
{
    Subtype = Test;

    local procedure Seed()
    var
        Init: Record "OVN Init";
        Item: Record "OVN Item";
    begin
        Init.DeleteAll();
        Init."No." := 'A';
        Init.Insert();
        Item.DeleteAll();
        Item."No." := 'A';
        Item.Tag := 'T1';
        Item.Insert();
    end;

    local procedure SeedTog()
    var
        Tog: Record "EET Tog";
        Head: Record "EET Head";
    begin
        Tog.DeleteAll();
        Head.DeleteAll();
        Tog."Code" := 'F1';
        Tog.DirectPlain := true;
        Tog.Insert();
        Head."Code" := 'H1';
        Head.Insert();
    end;

    local procedure Loaded(var Item: Record "OVN Item"): Text
    begin
        exit(Format(Item.AreFieldsLoaded(Item."No.")) + Format(Item.AreFieldsLoaded(Item.Tag)));
    end;

    local procedure ClearedItem(var Item: Record "OVN Item")
    begin
        Seed();
        Item.Get('A');
        Clear(Item);
    end;

    [Test]
    procedure ClearAlone()
    var
        Item: Record "OVN Item";
    begin
        ClearedItem(Item);
        Check(Loaded(Item), 'NoNo');
    end;

    [Test]
    procedure ClearThenModifyAll()
    var
        Item: Record "OVN Item";
    begin
        ClearedItem(Item);
        Item.ModifyAll(Amount, 1);
        Check(Loaded(Item), 'NoNo');
    end;

    [Test]
    procedure ClearThenDeleteAll()
    var
        Item: Record "OVN Item";
    begin
        ClearedItem(Item);
        Item.DeleteAll();
        Check(Loaded(Item), 'NoNo');
    end;

    [Test]
    procedure ClearThenDelete()
    var
        Item: Record "OVN Item";
    begin
        ClearedItem(Item);
        if Item.Delete() then;
        Check(Loaded(Item), 'NoNo');
    end;

    [Test]
    procedure ClearThenFailedRename()
    var
        Item: Record "OVN Item";
    begin
        ClearedItem(Item);
        if Item.Rename('Z') then;
        Check(Loaded(Item), 'NoNo');
    end;

    [Test]
    procedure ClearThenInitWithInitValue()
    var
        Init: Record "OVN Init";
    begin
        Seed();
        Init.Get('A');
        Clear(Init);
        Init.Init();
        Check(Format(Init.AreFieldsLoaded(Init.Qty)), 'No');
    end;

    [Test]
    procedure Dialog_TableError()
    var
        Dialog: TestPage "EET Tog Dialog";
    begin
        SeedTog();
        Dialog.OpenEdit();
        Dialog.DirectPlain.SetValue(false);
    end;

    [Test]
    procedure ListPartInList_TableError()
    var
        List: TestPage "EET List LP";
    begin
        SeedTog();
        List.OpenEdit();
        List.Lines.DirectPlain.SetValue(false);
    end;

    [Test]
    procedure CardPartInDocument_TableError()
    var
        Doc: TestPage "EET Doc CP";
    begin
        SeedTog();
        Doc.OpenEdit();
        Doc.Lines.DirectPlain.SetValue(false);
    end;

    [Test]
    procedure ExtensionModifyTriggerError()
    var
        Card: TestPage "OVN Ext Card";
    begin
        SeedTog();
        Card.OpenEdit();
        Card.Note.SetValue('x');
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1', Got);
    end;
}
