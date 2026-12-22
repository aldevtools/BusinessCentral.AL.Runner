// PR 10933 after review round 8: what a served nested statement leaves on the statement above it is taken at its own store
// write (the row version, the failed Insert), not at its return. The shapes here are the four findings of round 8 and their
// controls: a callback or the trigger body supplies the version, the pending error or the row; a Rename outside the route.
table 53200 "NR9 Row"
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

tableextension 53201 "NR9 Row Ext" extends "NR9 Row"
{
    trigger OnInsert()
    var
        Nest: Codeunit "NR9 Nest";
        Log: Codeunit "NR9 Log";
        Other: Record "NR9 Row";
    begin
        if not Log.Take('INS-MODB') then
            exit;
        Nest.ModifyRow('B');
        if Log.Take('REPLACE') then begin
            Other.Get('B');
            Other.Delete(false);
            Clear(Other);
            Other.K := 'B';
            Other.V := 'replacement';
            Other.Insert(false);
        end;
        if Log.Take('RENAMED-IN') then begin
            Other.Get('B');
            Other.Rename('B0');
            Other.Get('C');
            Other.Rename('B');
        end;
        Rec.Get('B');
    end;

    trigger OnModify()
    var
        Nest: Codeunit "NR9 Nest";
        Log: Codeunit "NR9 Log";
    begin
        if Log.Take('MOD-MODSAME') then
            Nest.ModifyRow('A');
        if Log.Take('MOD-INSFRESH') then
            Nest.InsertRow('F');
        if Log.Take('MOD-INSDUP') then
            Nest.InsertRow('B');
    end;

    trigger OnAfterInsert()
    var
        Nest: Codeunit "NR9 Nest";
        Log: Codeunit "NR9 Log";
    begin
        if Log.Take('AI-DUP') then
            Nest.InsertRowNoTrigger('B');
        if Log.Take('AI-REN-NEST') then begin
            Nest.RenameOther(Rec);
            Log.SetText(xRec.K + '/' + xRec.V);
        end;
        if Log.Take('AI-REN-DIRECT') then begin
            Rec.Get('B');
            Rec.Rename('IN');
            Log.SetText(xRec.K + '/' + xRec.V);
        end;
        if Log.Take('AI-REN-SUB') then begin
            Nest.RenameBySubscriber(Rec);
            Log.SetText(xRec.K + '/' + xRec.V);
        end;
        if Log.Take('AI-REN-FAIL') then begin
            if not Nest.TryRenameToExisting(Rec) then;
            Log.SetText(xRec.K + '/' + xRec.V);
        end;
    end;
}

codeunit 53202 "NR9 Nest"
{
    procedure ModifyRow(K: Code[20])
    var
        R: Record "NR9 Row";
    begin
        R.Get(K);
        R.V := 'nested';
        R.Modify(true);
    end;

    procedure InsertRow(K: Code[20])
    var
        R: Record "NR9 Row";
    begin
        R.K := K;
        R.V := 'nested';
        R.Insert(true);
    end;

    procedure InsertRowNoTrigger(K: Code[20])
    var
        R: Record "NR9 Row";
    begin
        R.K := K;
        R.V := 'dup';
        R.Insert(false);
    end;

    procedure RenameOther(var R: Record "NR9 Row")
    begin
        R.Get('B');
        R.Rename('IN');
    end;

    procedure RenameBySubscriber(var R: Record "NR9 Row")
    begin
        OnRename(R);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRename(var R: Record "NR9 Row")
    begin
    end;

    [TryFunction]
    procedure TryRenameToExisting(var R: Record "NR9 Row")
    begin
        R.Get('B');
        R.Rename('C');
    end;
}

codeunit 53203 "NR9 Log"
{
    SingleInstance = true;

    var
        Steps: List of [Text];
        Seen: Text;

    procedure Reset(S1: Text; S2: Text)
    begin
        Clear(Steps);
        Steps.Add(S1);
        Steps.Add(S2);
        Seen := '';
    end;

    // Each step runs once, so a nested statement does not start it again.
    procedure Take(Step: Text): Boolean
    begin
        exit(Steps.Remove(Step));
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

codeunit 53204 "NR9 Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, Database::"NR9 Row", OnAfterModifyEvent, '', false, false)]
    local procedure AfterModify(var Rec: Record "NR9 Row"; RunTrigger: Boolean)
    var
        Log: Codeunit "NR9 Log";
        Third: Record "NR9 Row";
    begin
        if not RunTrigger then
            exit;
        if Log.Take('SUB-REWRITE-A') then begin
            Third.Get('A');
            Third.V := 'third';
            Third.Modify(false);
            Rec.Get('A');
        end;
        if Log.Take('SUB-REWRITE-A-NORELOAD') then begin
            Third.Get('A');
            Third.V := 'third';
            Third.Modify(false);
        end;
        if Log.Take('SUB-REWRITE-C') then begin
            Third.Get('C');
            Third.V := 'third';
            Third.Modify(false);
        end;
    end;

    [EventSubscriber(ObjectType::Table, Database::"NR9 Row", OnAfterInsertEvent, '', false, false)]
    local procedure AfterInsert(var Rec: Record "NR9 Row"; RunTrigger: Boolean)
    var
        Log: Codeunit "NR9 Log";
        Third: Record "NR9 Row";
    begin
        if not RunTrigger then
            exit;
        if Log.Take('SUB-DUP') then begin
            Third.K := 'B';
            Third.V := 'dup';
            Third.Insert(false);
        end;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NR9 Nest", OnRename, '', false, false)]
    local procedure OnRename(var R: Record "NR9 Row")
    begin
        R.Get('B');
        R.Rename('IN');
    end;
}
