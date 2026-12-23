namespace NbTwin.Reader;

using NbTwin.Own;

enum 79125 "NB Kind"
{
    value(5; Service) { }
    value(7; OnlyTwin) { }
}

pageextension 79126 "NB Card Ext" extends "NB Item Card"
{
    var
        GlobalItem: Record "NB Item";

    procedure BareField(): Integer
    begin
        Kind := Kind::Service;
        exit(Rec.Kind.AsInteger());
    end;
    procedure RecField(): Integer
    begin
        Rec.Kind := Rec.Kind::Service;
        exit(Rec.Kind.AsInteger());
    end;
    procedure XRecField(): Integer
    begin
        xRec.Kind := xRec.Kind::Service;
        exit(xRec.Kind.AsInteger());
    end;
    procedure LocalRecord(): Integer
    var
        Item: Record "NB Item";
    begin
        Item.Kind := Item.Kind::Service;
        exit(Item.Kind.AsInteger());
    end;
    procedure GlobalRecord(): Integer
    begin
        GlobalItem.Kind := GlobalItem.Kind::Service;
        exit(GlobalItem.Kind.AsInteger());
    end;
    procedure MemberOnlyTwinHas(): Integer
    begin
        Rec.Kind := Rec.Kind::OnlyTwin;
        exit(Rec.Kind.AsInteger());
    end;
}

pageextension 79127 "NB Card Ext Global Twin" extends "NB Item Card"
{
    var
        Kind: Enum "NB Kind";

    procedure BareWithGlobalOfTwin(): Integer
    begin
        Kind := Kind::Service;
        exit(Rec.Kind.AsInteger());
    end;
}

page 79128 "NB Own Page"
{
    PageType = Card;
    SourceTable = "NB Item";

    var
        GlobalItem: Record "NB Item";

    procedure GlobalRecord(): Integer
    begin
        GlobalItem.Kind := GlobalItem.Kind::Service;
        exit(GlobalItem.Kind.AsInteger());
    end;
    procedure XRecField(): Integer
    begin
        xRec.Kind := xRec.Kind::Service;
        exit(xRec.Kind.AsInteger());
    end;
}

reportextension 79129 "NB Item List Ext" extends "NB Item List"
{
    procedure DataItemRecord(): Integer
    begin
        Item.Kind := Item.Kind::Service;
        exit(Item.Kind.AsInteger());
    end;
}

report 79130 "NB Twin Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Item; "NB Item")
        {
            trigger OnAfterGetRecord()
            begin
                Kind := Kind::Service;
                BareOrdinal := Item.Kind.AsInteger();
                Item.Kind := Item.Kind::Service;
                DataItemOrdinal := Item.Kind.AsInteger();
            end;
        }
    }

    var
        BareOrdinal: Integer;
        DataItemOrdinal: Integer;

    procedure Ordinals(): Text
    begin
        exit(Format(BareOrdinal) + '|' + Format(DataItemOrdinal));
    end;
}

xmlport 79131 "NB Twin XmlPort"
{
    schema
    {
        textelement(Root)
        {
            tableelement(Item; "NB Item")
            {
                fieldelement(Id; Item.Id) { }
            }
        }
    }

    procedure TableElementRecord(): Integer
    begin
        Item.Kind := Item.Kind::Service;
        exit(Item.Kind.AsInteger());
    end;
}

table 79132 "NB Twin Table"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Enum NbTwin.Own."NB Kind") { }
    }
    keys
    {
        key(PK; Id) { }
    }

    procedure BareInTable(): Integer
    begin
        Kind := Kind::Service;
        exit(Rec.Kind.AsInteger());
    end;
    procedure RecInTable(): Integer
    begin
        Rec.Kind := Rec.Kind::Service;
        exit(Rec.Kind.AsInteger());
    end;
    procedure XRecInTable(): Integer
    begin
        xRec.Kind := xRec.Kind::Service;
        exit(xRec.Kind.AsInteger());
    end;
}

codeunit 79133 "NB Twin TableNo"
{
    TableNo = "NB Item";

    trigger OnRun()
    begin
        Rec.Kind := Rec.Kind::Service;
        Rec.Id := Rec.Kind.AsInteger();
    end;
}

codeunit 79134 "NB Twin TableNo Bare"
{
    TableNo = "NB Item";

    trigger OnRun()
    begin
        Kind := Kind::Service;
        Rec.Id := Rec.Kind.AsInteger();
    end;
}

codeunit 79135 "NB Twin Receivers"
{
    var
        GlobalItem: Record "NB Item";

    local procedure MakeItem(var Item: Record "NB Item"): Record "NB Item"
    begin
        exit(Item);
    end;

    procedure WithRecord(): Integer
    var
        Item: Record "NB Item";
    begin
        with Item do
            Kind := Kind::Service;
        exit(Item.Kind.AsInteger());
    end;
    procedure WithRecordMember(): Integer
    var
        Item: Record "NB Item";
    begin
        with Item do
            exit(Kind::Service.AsInteger());
        exit(-1);
    end;
    procedure ArrayElement(): Integer
    var
        Items: array[2] of Record "NB Item";
    begin
        Items[2].Kind := Items[2].Kind::Service;
        exit(Items[2].Kind.AsInteger());
    end;
    procedure ThisGlobal(): Integer
    begin
        this.GlobalItem.Kind := this.GlobalItem.Kind::Service;
        exit(this.GlobalItem.Kind.AsInteger());
    end;
    procedure CallResult(): Integer
    var
        Item: Record "NB Item";
    begin
        exit(MakeItem(Item).Kind::Service.AsInteger());
    end;
    procedure LocalRecordRead(): Integer
    var
        Item: Record "NB Item";
    begin
        Item.Kind := Item.Kind::Service;
        exit(Item.Kind.AsInteger());
    end;
    procedure CaseLabel(): Integer
    var
        Items: Record "NB Item";
    begin
        Items.Kind := Items.Kind::Service;
        case Items.Kind of
            Items.Kind::Service:
                exit(Items.Kind.AsInteger());
        end;
        exit(-1);
    end;
}

query 79137 "NB Twin Query"
{
    elements
    {
        dataitem(Item; "NB Item")
        {
            column(Id; Id) { }
        }
    }

    trigger OnBeforeOpen()
    var
        Item: Record "NB Item";
    begin
        Item.Id := 1;
        Item.Kind := Item.Kind::Service;
        if Item.Kind.AsInteger() <> 1 then
            Error('query: %1', Item.Kind.AsInteger());
    end;
}
