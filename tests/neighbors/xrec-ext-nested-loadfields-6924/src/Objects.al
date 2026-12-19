// Neighbors of the nested statement and SetLoadFields rows of assumption xrec-insert-delete-call (corpus PR 2358).
// The ext's triggers log Rec and xRec, run an armed nested act on another row of the same table, and log again.
table 52400 "NNL Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[30]) { }
        // A field trigger of the table that runs the armed nested act ('FV'), reading no xRec.
        field(3; W; Code[10])
        {
            trigger OnValidate()
            var
                Nest: Codeunit "NNL Nest";
            begin
                Nest.Run('FV', Rec);
            end;
        }
    }

    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

tableextension 52401 "NNL Row Ext" extends "NNL Row"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NNL Log";
        Setup: Codeunit "NNL Setup";
        N: Record "NNL Row";
    begin
        if Setup.Quiet(Rec.K) then
            exit;
        Log.Add('E.OnBeforeInsert', Rec, xRec);
        if Setup.Take('EBI') then begin
            N.Init();
            N.K := 'IN';
            N.V := 'inner';
            N.Insert(true);
        end;
    end;

    trigger OnInsert()
    var
        Log: Codeunit "NNL Log";
        Nest: Codeunit "NNL Nest";
        Setup: Codeunit "NNL Setup";
    begin
        if Setup.Quiet(Rec.K) then begin
            Nest.Run('EI', Rec);
            exit;
        end;
        Log.Add('E.OnInsert', Rec, xRec);
        Nest.Run('EI', Rec);
        Nest.RunVarGet('EIG', Rec);
        Log.Add('E.OnInsert after', Rec, xRec);
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "NNL Log";
        Nest: Codeunit "NNL Nest";
        Setup: Codeunit "NNL Setup";
    begin
        if Setup.Quiet(Rec.K) then
            exit;
        Log.Add('E.OnAfterInsert', Rec, xRec);
        Nest.RunVar('EAI', Rec);
        Nest.RunVarInsert('EAI3', Rec);
        Nest.Run('EAI2', Rec);
        Log.Add('E.OnAfterInsert after', Rec, xRec);
    end;

    trigger OnModify()
    var
        Log: Codeunit "NNL Log";
        Nest: Codeunit "NNL Nest";
        Setup: Codeunit "NNL Setup";
    begin
        if Setup.Quiet(Rec.K) then begin
            Nest.Run('EM', Rec);
            Nest.RunVarInsert('EMV', Rec);
            exit;
        end;
        Log.Add('E.OnModify', Rec, xRec);
    end;

    trigger OnRename()
    var
        Nest: Codeunit "NNL Nest";
    begin
        Nest.Run('ER', Rec);
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NNL Log";
        Nest: Codeunit "NNL Nest";
        Setup: Codeunit "NNL Setup";
        Moved: Codeunit "NNL Moved";
        Saved: Code[20];
    begin
        Log.Add('E.OnDelete', Rec, xRec);
        if Setup.Take('EDMOVE') then begin
            Saved := Rec.K;
            Rec.K := 'ZZ';
            Moved.DeleteByKey(Saved);
        end;
        Nest.Run('ED', Rec);
        Log.Add('E.OnDelete after', Rec, xRec);
    end;
}

codeunit 52402 "NNL Log"
{
    SingleInstance = true;

    var
        Lines: List of [Text];

    procedure Reset()
    begin
        Clear(Lines);
    end;

    procedure Add(Where: Text; R: Record "NNL Row"; X: Record "NNL Row")
    begin
        Lines.Add(StrSubstNo('%1 R=%2/%3 X=%4/%5', Where, R.K, R.V, X.K, X.V));
    end;

    procedure Dump(): Text
    var
        L: Text;
        All: Text;
    begin
        foreach L in Lines do
            All += ' | ' + L;
        exit(All);
    end;

    procedure Has(Line: Text)
    var
        L: Text;
    begin
        foreach L in Lines do
            if L = Line then
                exit;
        Error('no log line "%1"; the log holds %2 lines', Line, Lines.Count());
    end;
}

codeunit 52403 "NNL Setup"
{
    SingleInstance = true;

    var
        ArmedWhere: Text;
        ArmedAct: Integer;
        QuietKey: Code[20];

    procedure Arm(Where: Text; Act: Integer)
    begin
        ArmedWhere := Where;
        ArmedAct := Act;
    end;

    // The outer statement on the row with key K reads no xRec in its triggers: only the nested statement's triggers log.
    procedure ArmQuiet(K: Code[20])
    begin
        QuietKey := K;
    end;

    procedure Quiet(K: Code[20]): Boolean
    begin
        exit((QuietKey <> '') and (QuietKey = K));
    end;

    procedure Take(Where: Text): Boolean
    begin
        if ArmedWhere <> Where then
            exit(false);
        ArmedWhere := '';
        exit(true);
    end;

    procedure Act(): Integer
    begin
        exit(ArmedAct);
    end;
}

codeunit 52404 "NNL Nest"
{
    procedure Run(Where: Text; R: Record "NNL Row")
    var
        Setup: Codeunit "NNL Setup";
    begin
        if not Setup.Take(Where) then
            exit;
        Act(Setup.Act(), R);
    end;

    // The record is the trigger's own, handed on by var.
    procedure RunVar(Where: Text; var R: Record "NNL Row")
    var
        Setup: Codeunit "NNL Setup";
    begin
        if not Setup.Take(Where) then
            exit;
        R.Delete(true);
    end;

    // The trigger's own record handed on by var, then Insert(true) on it (cells *_R1V_Ins*: main's answer).
    procedure RunVarInsert(Where: Text; var R: Record "NNL Row")
    var
        Setup: Codeunit "NNL Setup";
    begin
        if not Setup.Take(Where) then
            exit;
        R.K := 'INR';
        R.V := 'inner';
        R.Insert(true);
    end;

    // Rec by var, a row of the table fetched into it: the outer Insert goes on with a key and a SystemId that both exist.
    procedure RunVarGet(Where: Text; var R: Record "NNL Row")
    var
        Setup: Codeunit "NNL Setup";
    begin
        if not Setup.Take(Where) then
            exit;
        R.Get('OLD2');
    end;

    local procedure Act(Which: Integer; R: Record "NNL Row")
    var
        N: Record "NNL Row";
        Runner: Codeunit "NNL Runner";
    begin
        case Which of
            1:
                begin
                    N.Init();
                    N.K := 'IN';
                    N.V := 'inner';
                    N.Insert(true);
                end;
            2:
                begin
                    N.Init();
                    N.K := 'IN';
                    N.V := 'inner';
                    N.Insert(false);
                end;
            3:
                begin
                    N.Get('OLD3');
                    N.Delete(true);
                end;
            4:
                Deeper();
            5:
                begin
                    R.K := 'INR';
                    R.V := 'inner';
                    R.Insert(true);
                end;
            6:
                begin
                    N.Get('OLD2');
                    N.V := 'mod';
                    N.Modify(true);
                end;
            7:
                Runner.Run();
            8:
                if not TryInsert() then;
            9:
                InsertTemporary();
            10:
                begin
                    N.Get('OLD2');
                    N.Rename('REN');
                end;
            11:
                begin
                    N.Copy(R);
                    N.K := 'INC';
                    N.Insert(true);
                end;
            14:
                begin
                    N.Init();
                    N.K := 'INV';
                    N.V := 'inner';
                    PutByVar(N);
                end;
            13:
                begin
                    N.Get(R.K);
                    N.Delete(true);
                end;
            15:
                InsertInLocalArray();
            16:
                InsertInArrayParameter();
            17:
                begin
                    N.Init();
                    N.K := R.K;
                    N.V := 'dup';
                    N.Insert(true);
                end;
            18:
                begin
                    N.Get(R.K);
                    N.V := 'other';
                    N.Modify(true);
                end;
            12:
                begin
                    N := R;
                    N.K := 'INA';
                    N.Insert(true);
                end;
            19:
                begin
                    N.Get(R.K);
                    N.V := 'other';
                    N.Modify(false);
                end;
            20:
                begin
                    N.SetRange(K, R.K);
                    N.ModifyAll(V, 'other', false);
                end;
            21:
                begin
                    N.Init();
                    N.K := R.K;
                    N.V := 'dup';
                    N.Insert(false);
                end;
        end;
    end;

    // A local record handed on by var into a procedure that runs the statement on it (round 4, HIGH 3): no cell measures it.
    local procedure PutByVar(var M: Record "NNL Row")
    begin
        M.Insert(true);
    end;

    // An element of a local array of records, and an element of an array handed on by var: no cell runs an array element.
    local procedure InsertInLocalArray()
    var
        M: array[2] of Record "NNL Row";
    begin
        M[1].Init();
        M[1].K := 'INA';
        M[1].V := 'inner';
        M[1].Insert(true);
    end;

    local procedure InsertInArrayParameter()
    var
        M: array[2] of Record "NNL Row";
    begin
        M[1].Init();
        M[1].K := 'INA';
        M[1].V := 'inner';
        PutArray(M);
    end;

    local procedure PutArray(var M: array[2] of Record "NNL Row")
    begin
        M[1].Insert(true);
    end;

    local procedure Deeper()
    var
        N: Record "NNL Row";
    begin
        N.Init();
        N.K := 'IN';
        N.V := 'inner';
        N.Insert(true);
    end;

    [TryFunction]
    local procedure TryInsert()
    var
        N: Record "NNL Row";
    begin
        N.Init();
        N.K := 'IN';
        N.V := 'inner';
        N.Insert(true);
    end;

    local procedure InsertTemporary()
    var
        N: Record "NNL Row" temporary;
    begin
        N.Init();
        N.K := 'IN';
        N.V := 'inner';
        N.Insert(true);
    end;
}

codeunit 52405 "NNL Runner"
{
    trigger OnRun()
    var
        N: Record "NNL Row";
    begin
        N.Init();
        N.K := 'IN';
        N.V := 'inner';
        N.Insert(true);
    end;
}

// Subscribers of the table's events: the armed nested act runs in them.
codeunit 52406 "NNL Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"NNL Row", 'OnBeforeInsertEvent', '', false, false)]
    local procedure BeforeInsert(var Rec: Record "NNL Row")
    var
        Nest: Codeunit "NNL Nest";
    begin
        Nest.Run('SBI', Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"NNL Row", 'OnAfterInsertEvent', '', false, false)]
    local procedure AfterInsert(var Rec: Record "NNL Row")
    var
        Nest: Codeunit "NNL Nest";
    begin
        Nest.Run('SAI', Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"NNL Row", 'OnBeforeModifyEvent', '', false, false)]
    local procedure BeforeModify(var Rec: Record "NNL Row")
    var
        Nest: Codeunit "NNL Nest";
    begin
        Nest.Run('SBM', Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"NNL Row", 'OnBeforeRenameEvent', '', false, false)]
    local procedure BeforeRename(var Rec: Record "NNL Row")
    var
        Nest: Codeunit "NNL Nest";
    begin
        Nest.Run('SBR', Rec);
    end;
}

// The trigger moves the buffer of Rec off the row it works on, then a nested statement works on that row (round 4, HIGH 2).
codeunit 52415 "NNL Moved"
{
    procedure DeleteByKey(K: Code[20])
    var
        N: Record "NNL Row";
    begin
        N.Get(K);
        N.Delete(true);
    end;
}

// A table with an AutoIncrement key: the row gets its key after OnInsert (round 5, HIGH 1).
table 52420 "NNL Auto"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; K; Integer) { AutoIncrement = true; }
        field(2; V; Text[30]) { }
    }

    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

tableextension 52421 "NNL Auto Ext" extends "NNL Auto"
{
    // Saves the key the row got, moves Rec's key, then a codeunit deletes the saved key's row: the row the Insert works on.
    trigger OnAfterInsert()
    var
        Moved: Codeunit "NNL Auto Moved";
        Saved: Integer;
    begin
        Saved := Rec.K;
        Rec.K := 9999;
        Moved.DeleteByKey(Saved);
    end;
}

codeunit 52422 "NNL Auto Moved"
{
    procedure DeleteByKey(K: Integer)
    var
        N: Record "NNL Auto";
    begin
        N.Get(K);
        N.Delete(true);
    end;
}

// A table without an extension: its own trigger and a subscriber write the row of the running statement, or leave a duplicate
// Insert pending (round 6, HIGH 3 and 4). No cell measures these writers; main's answer stays.
table 52430 "NNL Plain"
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

    trigger OnModify()
    var
        PlainAct: Codeunit "NNL Plain Act";
    begin
        PlainAct.Run('T', Rec.K);
    end;

    trigger OnDelete()
    var
        PlainAct: Codeunit "NNL Plain Act";
    begin
        PlainAct.Run('T', Rec.K);
    end;
}

codeunit 52431 "NNL Plain Act"
{
    SingleInstance = true;

    var
        ArmedSource: Text;
        ArmedAct: Integer;

    procedure Arm(Source: Text; Act: Integer)
    begin
        ArmedSource := Source;
        ArmedAct := Act;
    end;

    procedure Run(Source: Text; K: Code[20])
    var
        N: Record "NNL Plain";
        Act: Integer;
    begin
        if (ArmedSource <> Source) or (ArmedAct = 0) then
            exit;
        // Once per arm: the nested write of the same table runs the trigger and the subscriber again.
        Act := ArmedAct;
        ArmedAct := 0;
        case Act of
            1:
                begin
                    N.Get(K);
                    N.V := 'w';
                    N.Modify(true);
                end;
            2:
                begin
                    N.Get(K);
                    N.V := 'w';
                    N.Modify(false);
                end;
            3:
                begin
                    N.SetRange(K, K);
                    N.ModifyAll(V, 'w', false);
                end;
            4:
                begin
                    N.Init();
                    N.K := K;
                    N.V := 'dup';
                    N.Insert(true);
                end;
            5:
                begin
                    N.Init();
                    N.K := K;
                    N.V := 'dup';
                    N.Insert(false);
                end;
            6:
                begin
                    N.Init();
                    N.K := 'OTHER';
                    N.V := 'dup';
                    N.Insert(true);
                end;
        end;
    end;
}

codeunit 52432 "NNL Plain Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"NNL Plain", 'OnBeforeModifyEvent', '', false, false)]
    local procedure BeforeModify(var Rec: Record "NNL Plain")
    var
        PlainAct: Codeunit "NNL Plain Act";
    begin
        PlainAct.Run('S', Rec.K);
    end;

    [EventSubscriber(ObjectType::Table, Database::"NNL Plain", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure BeforeDelete(var Rec: Record "NNL Plain")
    var
        PlainAct: Codeunit "NNL Plain Act";
    begin
        PlainAct.Run('S', Rec.K);
    end;
}

// A table whose trigger or subscriber puts a stored row's SystemId into the record that an Insert works on, the key being a
// stored row's too (round 6, HIGH 5): the table's own source, no extension.
table 52433 "NNL Sys"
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
        SysAct: Codeunit "NNL Sys Act";
    begin
        SysAct.Take('T', Rec);
    end;
}

codeunit 52434 "NNL Sys Act"
{
    SingleInstance = true;

    var
        ArmedSource: Text;

    procedure Arm(Source: Text)
    begin
        ArmedSource := Source;
    end;

    procedure Take(Source: Text; var R: Record "NNL Sys")
    var
        N: Record "NNL Sys";
    begin
        if ArmedSource <> Source then
            exit;
        N.Get('A');
        R.SystemId := N.SystemId;
    end;
}

codeunit 52435 "NNL Sys Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"NNL Sys", 'OnBeforeInsertEvent', '', false, false)]
    local procedure BeforeInsert(var Rec: Record "NNL Sys")
    var
        SysAct: Codeunit "NNL Sys Act";
    begin
        SysAct.Take('S', Rec);
    end;
}
