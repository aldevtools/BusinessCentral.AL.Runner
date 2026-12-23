namespace NbTwin.Reader;

using NbTwin.Own;

enum 79125 "NB Kind"
{
    value(5; Service) { }
}

report 79130 "NB Request"
{
    ProcessingOnly = true;

    requestpage
    {
        SourceTable = "NB Item";

        layout
        {
            area(Content)
            {
                group(Cells)
                {
                    field(RecCell; RecOrdinals) { ApplicationArea = All; }
                    field(LocalCell; LocalOrdinals) { ApplicationArea = All; }
                }
            }
        }

        trigger OnOpenPage()
        var
            Item: Record "NB Item";
        begin
            Rec.Kind := Rec.Kind::Service;
            RecOrdinals := Format(Rec.Kind.AsInteger());
            Item.Kind := Item.Kind::Service;
            LocalOrdinals := Format(Item.Kind.AsInteger());
            GlobalItem.Kind := GlobalItem.Kind::Service;
            LocalOrdinals += '|' + Format(GlobalItem.Kind.AsInteger());
        end;
    }

    trigger OnPreReport()
    begin
        GlobalItem.Kind := GlobalItem.Kind::Service;
        PreReportOrdinal := GlobalItem.Kind.AsInteger();
    end;

    var
        GlobalItem: Record "NB Item";
        RecOrdinals: Text;
        LocalOrdinals: Text;
        PreReportOrdinal: Integer;

    procedure GlobalInTrigger(): Integer
    begin
        exit(PreReportOrdinal);
    end;
}

reportextension 79131 "NB Request Ext" extends "NB Request"
{
    requestpage
    {
        layout
        {
            addlast(Content)
            {
                field(ExtCell; ExtOrdinals) { ApplicationArea = All; }
            }
        }

        trigger OnOpenPage()
        var
            Item: Record "NB Item";
        begin
            Item.Kind := Item.Kind::Service;
            ExtOrdinals := Format(Item.Kind.AsInteger());
        end;
    }

    var
        ExtOrdinals: Text;
}

table 79132 "NB Trigger Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Enum NbTwin.Own."NB Kind") { }
        field(3; XRecOrdinal; Integer) { }
        field(4; GlobalOrdinal; Integer) { }
    }

    var
        GlobalItem: Record "NB Item";

    trigger OnInsert()
    begin
        xRec.Kind := xRec.Kind::Service;
        XRecOrdinal := xRec.Kind.AsInteger();
        GlobalItem.Kind := GlobalItem.Kind::Service;
        GlobalOrdinal := GlobalItem.Kind.AsInteger();
    end;
}

codeunit 79133 "NB Parameters"
{
    procedure ByValue(Item: Record "NB Item"): Integer
    begin
        Item.Kind := Item.Kind::Service;
        exit(Item.Kind.AsInteger());
    end;

    procedure ByReference(var Item: Record "NB Item"): Integer
    begin
        Item.Kind := Item.Kind::Service;
        exit(Item.Kind.AsInteger());
    end;
}
