// PR 10933 fix round 8: an xRec an Insert or Delete call handed to an extension's trigger refuses on its read once a nested
// Rename of the trigger ran on Rec (corpus PR 2401 EAI_R1V_RenOther, EAD_R1V_RenOther: BC's xRec changes with the Rename).
// The shapes beside it: the same trigger that reads no xRec after the Rename, and the Modify host, which main answers.
table 53150 "NR8 Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[30]) { }
    }

    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

tableextension 53151 "NR8 Row Ext" extends "NR8 Row"
{
    trigger OnAfterInsert()
    var
        Nest: Codeunit "NR8 Nest";
        Log: Codeunit "NR8 Log";
    begin
        Nest.RenameOther(Rec);
        if Log.ReadXRec() then
            Log.SetText(xRec.K + '/' + xRec.V);
    end;

    trigger OnAfterModify()
    var
        Nest: Codeunit "NR8 Nest";
        Log: Codeunit "NR8 Log";
    begin
        Nest.RenameOther(Rec);
        if Log.ReadXRec() then
            Log.SetText(xRec.K + '/' + xRec.V);
    end;

    trigger OnAfterDelete()
    var
        Nest: Codeunit "NR8 Nest";
        Log: Codeunit "NR8 Log";
    begin
        Nest.RenameOther(Rec);
        if Log.ReadXRec() then
            Log.SetText(xRec.K + '/' + xRec.V);
    end;
}

codeunit 53152 "NR8 Nest"
{
    procedure RenameOther(var R: Record "NR8 Row")
    begin
        R.Get('OLD2');
        R.Rename('IN');
    end;
}

codeunit 53153 "NR8 Log"
{
    SingleInstance = true;

    var
        ReadXRecFlag: Boolean;

    procedure Reset(Read: Boolean)
    begin
        ReadXRecFlag := Read;
        Seen := '';
    end;

    procedure ReadXRec(): Boolean
    begin
        exit(ReadXRecFlag);
    end;

    procedure SetText(T: Text)
    begin
        Seen := T;
    end;

    procedure GetText(): Text
    begin
        exit(Seen);
    end;

    var
        Seen: Text;
}
