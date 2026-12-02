// Review round 3 of PR 9954. Rename across two apps on the tables of XApp A: the order of two extensions' triggers is
// observable only where both bodies of one trigger hold code (`Rename_True` of xrec-insert-delete-samedep). Here at most
// one body per trigger holds code, so every run keeps main's result, unflagged.

tableextension 78441 "LT R3 One Ext" extends "XA R3 One"
{
    trigger OnBeforeRename()
    begin
    end;

    trigger OnRename()
    var
        Log: Codeunit "XA R3 Log";
    begin
        Log.Add('W rename');
    end;

    trigger OnAfterRename()
    begin
    end;
}

tableextension 78442 "LT R3 Split Ext" extends "XA R3 Split"
{
    trigger OnBeforeRename()
    begin
    end;

    trigger OnRename()
    begin
    end;

    trigger OnAfterRename()
    var
        Log: Codeunit "XA R3 Log";
    begin
        Log.Add('W after');
    end;
}

tableextension 78443 "LT R3 Locals Ext" extends "XA R3 Locals"
{
    trigger OnBeforeRename()
    begin
    end;

    trigger OnRename()
    begin
    end;

    trigger OnAfterRename()
    begin
    end;
}

codeunit 78440 "LT R3 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "XA R3 Log";

    [Test]
    procedure Rename_True_OneBodyWithCode()
    var
        Row: Record "XA R3 One";
    begin
        Log.Reset();
        Row.DeleteAll();
        Row."Entry No." := 1;
        Row.Insert(false);
        Row.Rename(2);
        if Log.Get() <> 'W rename;' then
            Error('log %1', Log.Get());
    end;

    [Test]
    procedure Rename_True_CodeInDifferentTriggers()
    var
        Row: Record "XA R3 Split";
    begin
        Log.Reset();
        Row.DeleteAll();
        Row."Entry No." := 1;
        Row.Insert(false);
        Row.Rename(2);
        if Log.Get() <> 'A before;W after;' then
            Error('log %1', Log.Get());
    end;

    [Test]
    procedure Rename_True_EmptyBodiesWithLocals()
    var
        Row: Record "XA R3 Locals";
    begin
        Row.DeleteAll();
        Row."Entry No." := 1;
        Row.Insert(false);
        Row.Rename(2);
    end;
}
