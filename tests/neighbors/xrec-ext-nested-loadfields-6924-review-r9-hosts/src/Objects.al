// Rows with no entry (Modify_*, Rename_* hosts) give the same outcome on main and head: the xRec stays as it was handed out.
// PR 10933 after review round 9: a Rename in a codeunit's procedure that a trigger of an Insert or a Delete runs hands its xRec
// to the insert or delete call, in the table's own trigger and the extension's before, on and after triggers (corpus PR 2401
// cells TI_, EBI_, EI_, EAI_, TD_, EBD_, ED_, EAD_R1V_RenOther). The triggers of a Modify and a Rename keep main's xRec.
// Each trigger runs its own step once: a codeunit's procedure renames another row through Rec, then the trigger logs the xRec it sees.
table 53250 "NH Row"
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

    trigger OnInsert()
    var
        Log: Codeunit "NH Log";
        Nest: Codeunit "NH Nest";
    begin
        if Log.Take('TI') then begin
            Nest.RenameOther(Rec);
            Log.SetText('TI ' + Rec.K + ' x=' + xRec.K + '/' + xRec.V);
        end;
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NH Log";
        Nest: Codeunit "NH Nest";
    begin
        if Log.Take('TD') then begin
            Nest.RenameOther(Rec);
            Log.SetText('TD ' + Rec.K + ' x=' + xRec.K + '/' + xRec.V);
        end;
    end;

    trigger OnModify()
    var
        Log: Codeunit "NH Log";
        Nest: Codeunit "NH Nest";
    begin
        if Log.Take('TM') then begin
            Nest.RenameOther(Rec);
            Log.SetText('TM ' + Rec.K + ' x=' + xRec.K + '/' + xRec.V);
        end;
    end;

    trigger OnRename()
    var
        Log: Codeunit "NH Log";
        Nest: Codeunit "NH Nest";
    begin
        if Log.Take('TR') then begin
            Nest.RenameOther(Rec);
            Log.SetText('TR ' + Rec.K + ' x=' + xRec.K + '/' + xRec.V);
        end;
    end;
}

tableextension 53251 "NH Row Ext" extends "NH Row"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NH Log";
        Nest: Codeunit "NH Nest";
    begin
        if Log.Take('EBI') then begin
            Nest.RenameOther(Rec);
            Log.SetText('EBI ' + Rec.K + ' x=' + xRec.K + '/' + xRec.V);
        end;
    end;

    trigger OnInsert()
    var
        Log: Codeunit "NH Log";
        Nest: Codeunit "NH Nest";
    begin
        if Log.Take('EI') then begin
            Nest.RenameOther(Rec);
            Log.SetText('EI ' + Rec.K + ' x=' + xRec.K + '/' + xRec.V);
        end;
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "NH Log";
        Nest: Codeunit "NH Nest";
    begin
        if Log.Take('EAI') then begin
            Nest.RenameOther(Rec);
            Log.SetText('EAI ' + Rec.K + ' x=' + xRec.K + '/' + xRec.V);
        end;
    end;

    trigger OnBeforeDelete()
    var
        Log: Codeunit "NH Log";
        Nest: Codeunit "NH Nest";
    begin
        if Log.Take('EBD') then begin
            Nest.RenameOther(Rec);
            Log.SetText('EBD ' + Rec.K + ' x=' + xRec.K + '/' + xRec.V);
        end;
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NH Log";
        Nest: Codeunit "NH Nest";
    begin
        if Log.Take('ED') then begin
            Nest.RenameOther(Rec);
            Log.SetText('ED ' + Rec.K + ' x=' + xRec.K + '/' + xRec.V);
        end;
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NH Log";
        Nest: Codeunit "NH Nest";
    begin
        if Log.Take('EAD') then begin
            Nest.RenameOther(Rec);
            Log.SetText('EAD ' + Rec.K + ' x=' + xRec.K + '/' + xRec.V);
        end;
    end;

    trigger OnBeforeModify()
    var
        Log: Codeunit "NH Log";
        Nest: Codeunit "NH Nest";
    begin
        if Log.Take('EBM') then begin
            Nest.RenameOther(Rec);
            Log.SetText('EBM ' + Rec.K + ' x=' + xRec.K + '/' + xRec.V);
        end;
    end;

    trigger OnModify()
    var
        Log: Codeunit "NH Log";
        Nest: Codeunit "NH Nest";
    begin
        if Log.Take('EM') then begin
            Nest.RenameOther(Rec);
            Log.SetText('EM ' + Rec.K + ' x=' + xRec.K + '/' + xRec.V);
        end;
    end;

    trigger OnAfterModify()
    var
        Log: Codeunit "NH Log";
        Nest: Codeunit "NH Nest";
    begin
        if Log.Take('EAM') then begin
            Nest.RenameOther(Rec);
            Log.SetText('EAM ' + Rec.K + ' x=' + xRec.K + '/' + xRec.V);
        end;
    end;

    trigger OnBeforeRename()
    var
        Log: Codeunit "NH Log";
        Nest: Codeunit "NH Nest";
    begin
        if Log.Take('EBR') then begin
            Nest.RenameOther(Rec);
            Log.SetText('EBR ' + Rec.K + ' x=' + xRec.K + '/' + xRec.V);
        end;
    end;

    trigger OnRename()
    var
        Log: Codeunit "NH Log";
        Nest: Codeunit "NH Nest";
    begin
        if Log.Take('ER') then begin
            Nest.RenameOther(Rec);
            Log.SetText('ER ' + Rec.K + ' x=' + xRec.K + '/' + xRec.V);
        end;
    end;

    trigger OnAfterRename()
    var
        Log: Codeunit "NH Log";
        Nest: Codeunit "NH Nest";
    begin
        if Log.Take('EAR') then begin
            Nest.RenameOther(Rec);
            Log.SetText('EAR ' + Rec.K + ' x=' + xRec.K + '/' + xRec.V);
        end;
    end;
}

codeunit 53253 "NH Nest"
{
    procedure RenameOther(var R: Record "NH Row")
    begin
        R.Get('B');
        R.V := 'put';
        R.Rename('IN');
    end;
}

codeunit 53254 "NH Log"
{
    SingleInstance = true;

    var
        Step: Text;
        Seen: Text;

    procedure Reset(S: Text)
    begin
        Step := S;
        Seen := '';
    end;

    procedure Take(S: Text): Boolean
    begin
        if Step <> S then
            exit(false);
        Step := '';
        exit(true);
    end;

    procedure SetText(T: Text)
    begin
        Seen += T + '; ';
    end;

    procedure GetText(): Text
    begin
        exit(Seen);
    end;
}
