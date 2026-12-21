// One test per neighbor of the per-global Held mark (`SingleMark::Held`, `HeldGlobals`): the xRec of an insert is read by a
// trigger that writes only globals of the SingleInstance log "NHM Log" (`Lines`, `Hits`). A read of a written global of the
// log marks the entry, a read of a global no trigger wrote does not, and a read of the other instance's global is the same.

tableextension 51101 "NHM Own Ext" extends "NHM Own"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NHM Log";
    begin
        Log.Add('B.BI x=' + xRec.Name);
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "NHM Log";
    begin
        Log.Add('B.AI x=' + xRec.Name);
    end;
}

codeunit 51100 "NHM Tests"
{
    Subtype = Test;

    local procedure InsertRow()
    var
        Row: Record "NHM Own";
    begin
        Row.DeleteAll(false);
        Row."Entry No." := 1;
        Row.Name := 'NEW';
        Row.Insert(true);
    end;

    [Test]
    procedure Read_WrittenGlobal_Lines()
    var
        Log: Codeunit "NHM Log";
    begin
        InsertRow();
        if StrLen(Log.GetLines()) = 0 then
            Error('lines');
    end;

    [Test]
    procedure Read_WrittenGlobal_Hits()
    var
        Log: Codeunit "NHM Log";
    begin
        InsertRow();
        if Log.GetHits() = 0 then
            Error('hits');
    end;

    [Test]
    procedure Read_UnwrittenGlobal_Aux()
    var
        Log: Codeunit "NHM Log";
    begin
        InsertRow();
        if Log.GetAux() <> '' then
            Error('aux');
    end;

    [Test]
    procedure Read_UnwrittenGlobal_Seen()
    var
        Log: Codeunit "NHM Log";
    begin
        InsertRow();
        if Log.GetSeen() <> 0 then
            Error('seen');
    end;
}
