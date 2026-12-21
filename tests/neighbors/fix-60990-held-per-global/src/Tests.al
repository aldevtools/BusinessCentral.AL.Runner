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

// OnBeforeInsert assigns BeforeInsert the blank xRec (the value it already held), OnAfterInsert writes only AfterInsert,
// OnBeforeDelete only BeforeDelete, OnAfterDelete clears the empty Cleared and adds 0 to Count (the value it held).
tableextension 51102 "NHM Own2 Ext" extends "NHM Own2"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NHM Log2";
    begin
        Log.SetBeforeInsert(xRec.Name);
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "NHM Log2";
    begin
        Log.SetAfterInsert(xRec.Name + 'a');
    end;

    trigger OnBeforeDelete()
    var
        Log: Codeunit "NHM Log2";
    begin
        Log.SetBeforeDelete(xRec.Name + 'd');
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NHM Log2";
    begin
        Log.ResetCleared(xRec.Name);
        Log.AddZero(xRec.Name);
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

    local procedure InsertRow2(Delete: Boolean)
    var
        Row: Record "NHM Own2";
    begin
        Row.DeleteAll(false);
        Row."Entry No." := 1;
        Row.Insert(true);
        if Delete then
            Row.Delete(true);
    end;

    [Test]
    procedure Read_SameValueAssigned_BeforeInsert()
    var
        Log: Codeunit "NHM Log2";
    begin
        InsertRow2(false);
        if Log.GetBeforeInsert() <> '' then
            Error('before insert');
    end;

    [Test]
    procedure Read_AfterTriggerGlobal_AfterInsert()
    var
        Log: Codeunit "NHM Log2";
    begin
        InsertRow2(false);
        if Log.GetAfterInsert() <> 'a' then
            Error('after insert');
    end;

    [Test]
    procedure Read_EarlierTriggerGlobal_AfterDelete()
    var
        Log: Codeunit "NHM Log2";
    begin
        InsertRow2(true);
        if Log.GetBeforeInsert() <> '' then
            Error('before insert');
    end;

    [Test]
    procedure Read_DeleteTriggerGlobal_AfterDelete()
    var
        Log: Codeunit "NHM Log2";
    begin
        InsertRow2(true);
        if Log.GetBeforeDelete() <> 'd' then
            Error('before delete');
    end;

    [Test]
    procedure Read_ClearedEmptyGlobal()
    var
        Log: Codeunit "NHM Log2";
    begin
        InsertRow2(true);
        if Log.GetCleared() <> '' then
            Error('cleared');
    end;

    [Test]
    procedure Read_CompoundAddedZero()
    var
        Log: Codeunit "NHM Log2";
    begin
        InsertRow2(true);
        if Log.GetCount() <> 0 then
            Error('count');
    end;

    [Test]
    procedure Read_NeverWrittenText()
    var
        Log: Codeunit "NHM Log2";
    begin
        InsertRow2(true);
        if Log.GetNever() <> '' then
            Error('never');
    end;

    [Test]
    procedure Read_NeverWrittenInteger()
    var
        Log: Codeunit "NHM Log2";
    begin
        InsertRow2(true);
        if Log.GetQuiet() <> 0 then
            Error('quiet');
    end;
}
