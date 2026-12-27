// al-runner PR 11106 review round 8 (HIGH 1): `Clear(xRec)` in a row of a `DeleteAll(true)` on a temporary record.
table 50100 "TD Row"
{
    DataClassification = CustomerContent;
    fields
    {
        field(1; K; Code[10]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }

    trigger OnDelete()
    var
        Mode: Codeunit "TD Mode";
    begin
        if Mode.At('TD') then
            Clear(xRec);
        if Mode.At('PTD') then
            xRec.ClearSelf();
        Mode.Put('[TD ' + Rec.K + ' x=' + xRec.GetFilters() + '/' + xRec.K + ' r=' + Rec.GetFilters() + ']');
    end;

    procedure ClearSelf()
    begin
        Clear(Rec);
    end;
}

tableextension 50101 "TD Row Ext" extends "TD Row"
{
    trigger OnBeforeDelete()
    var
        Mode: Codeunit "TD Mode";
    begin
        if Mode.At('BD') then
            Clear(xRec);
        if Mode.At('PBD') then
            xRec.ClearSelf();
        Mode.Put('[BD ' + Rec.K + ' x=' + xRec.GetFilters() + '/' + xRec.K + ' r=' + Rec.GetFilters() + ']');
    end;

    trigger OnDelete()
    var
        Mode: Codeunit "TD Mode";
    begin
        if Mode.At('D') then
            Clear(xRec);
        if Mode.At('PD') then
            xRec.ClearSelf();
        Mode.Put('[D ' + Rec.K + ' x=' + xRec.GetFilters() + '/' + xRec.K + ' r=' + Rec.GetFilters() + ']');
    end;

    trigger OnAfterDelete()
    var
        Mode: Codeunit "TD Mode";
    begin
        if Mode.At('AD') then
            Clear(xRec);
        if Mode.At('PAD') then
            xRec.ClearSelf();
        Mode.Put('[AD ' + Rec.K + ' x=' + xRec.GetFilters() + '/' + xRec.K + ' r=' + Rec.GetFilters() + ']');
    end;
}

codeunit 50102 "TD Mode"
{
    SingleInstance = true;

    var
        Site: Text;
        Log: Text;

    procedure Arm(NewSite: Text)
    begin
        Site := NewSite;
        Log := '';
    end;

    procedure At(Here: Text): Boolean
    begin
        exit(Here = Site);
    end;

    procedure Put(Line: Text)
    begin
        Log += Line;
    end;

    procedure All(): Text
    begin
        exit(Log);
    end;
}
