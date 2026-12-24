table 50300 "N2 Buffer"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
}

codeunit 50300 "N2 Log"
{
    SingleInstance = true;

    var
        Json: Text;
        Seen: Text;

    procedure Init(NewJson: Text)
    begin
        Json := NewJson;
        Seen := '';
    end;

    procedure Fill(var Payload: JsonObject)
    begin
        if Json <> '' then
            Payload.ReadFrom(Json);
    end;

    procedure Note(Entry: Text)
    begin
        Seen += Entry;
    end;

    procedure Take(): Text
    begin
        exit(Seen);
    end;
}

report 50301 "N2 Val"
{
    UsageCategory = None;
    UseRequestPage = false;
    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(RowNo; Number) { }
        }
    }
}

reportextension 50301 "N2 Val Ext" extends "N2 Val"
{
    trigger OnPreRendering(var RenderingPayload: JsonObject)
    var
        Log: Codeunit "N2 Log";
    begin
        Log.Fill(RenderingPayload);
    end;
}

report 50302 "N2 Xlsx"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(RowNo; Number) { }
        }
    }

    rendering
    {
        layout(L)
        {
            Type = Excel;
            LayoutFile = './layout.xlsx';
        }
    }
}

reportextension 50302 "N2 Xlsx Ext" extends "N2 Xlsx"
{
    trigger OnPreRendering(var RenderingPayload: JsonObject)
    var
        Log: Codeunit "N2 Log";
    begin
        Log.Fill(RenderingPayload);
    end;
}

report 50303 "N2 Poid"
{
    UsageCategory = None;
    UseRequestPage = false;
    ProcessingOnly = true;

    trigger OnPreReport()
    begin
        CurrReport.PrintOnlyIfDetail(true);
    end;

    trigger OnPreRendering(var RenderingPayload: JsonObject)
    var
        Log: Codeunit "N2 Log";
    begin
        Log.Note(Format(CurrReport.PrintOnlyIfDetail(), 0, 9));
    end;
}
