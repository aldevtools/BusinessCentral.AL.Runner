codeunit 50280 "NR Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        Json: Text;
        Act: Text;

    procedure Init(NewJson: Text; NewAct: Text)
    begin
        Json := NewJson;
        Act := NewAct;
        Entries := '';
    end;

    procedure Take(): Text
    begin
        exit(Entries);
    end;

    procedure Add(S: Text)
    begin
        Entries += S + ';';
    end;

    procedure Payload(var P: JsonObject)
    begin
        if Json <> '' then
            P.ReadFrom(Json);
    end;

    procedure Action(): Text
    begin
        exit(Act);
    end;
}

report 50281 "NR Dep"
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

reportextension 50290 "NR Dep Ext" extends "NR Dep"
{
    trigger OnPreRendering(var RenderingPayload: JsonObject)
    var
        Log: Codeunit "NR Log";
    begin
        Log.Add('dep');
    end;
}
