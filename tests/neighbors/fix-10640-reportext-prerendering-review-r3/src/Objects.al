table 50500 "N3 Buffer"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
}

codeunit 50500 "N3 Log"
{
    SingleInstance = true;

    var
        Json: Text;
        Member: Text;

    procedure Init(NewJson: Text; NewMember: Text)
    begin
        Json := NewJson;
        Member := NewMember;
    end;

    // Either the JSON text, or the number 1.0 added by AL as a Decimal.
    procedure Fill(var Payload: JsonObject)
    var
        Attachment: JsonObject;
        Attachments: JsonArray;
        Dec: Decimal;
    begin
        Dec := 1.0;
        if Json <> '' then
            Payload.ReadFrom(Json);
        if Member = 'saveformat' then
            Payload.Add(Member, Dec);
        if Member = 'relationship' then begin
            Attachment.Add(Member, Dec);
            Attachments.Add(Attachment);
            Payload.Add('attachments', Attachments);
        end;
    end;
}

report 50501 "N3 Own"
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

    trigger OnPreRendering(var RenderingPayload: JsonObject)
    var
        Log: Codeunit "N3 Log";
    begin
        Log.Fill(RenderingPayload);
    end;
}

report 50502 "N3 Base"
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

reportextension 50502 "N3 Base Ext" extends "N3 Base"
{
    trigger OnPreRendering(var RenderingPayload: JsonObject)
    var
        Log: Codeunit "N3 Log";
    begin
        Log.Fill(RenderingPayload);
    end;
}
