// Review round 7 of PR 10933: what a served nested statement itself produced decides the errors, not that one was served.
// A served step (a statement of a codeunit that an extension's trigger calls) is followed by a different writer of the
// outer row (the trigger body, a subscriber, Modify(false), ModifyAll, a duplicate Insert(false)); and the outer statement
// stands inside a TryFunction. Every test compares what it observes with the answer of main (MRK Answers).
table 53100 "MRK Row"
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

tableextension 53101 "MRK Row Ext" extends "MRK Row"
{
    trigger OnBeforeModify()
    var
        Nest: Codeunit "MRK Nest";
    begin
        Nest.Run('EBM', Rec);
    end;

    trigger OnModify()
    var
        Nest: Codeunit "MRK Nest";
        Setup: Codeunit "MRK Setup";
        O: Record "MRK Row";
    begin
        Nest.Run('EM', Rec);
        if Setup.Take('BODY') <> 0 then begin
            O.Get(Rec.K);
            O.V := 'body';
            O.Modify();
        end;
        Nest.Run('EM2', Rec);
    end;

    trigger OnRename()
    var
        Nest: Codeunit "MRK Nest";
    begin
        Nest.Run('ER', Rec);
    end;

    trigger OnDelete()
    var
        Nest: Codeunit "MRK Nest";
        Setup: Codeunit "MRK Setup";
        O: Record "MRK Row";
    begin
        Nest.Run('ED', Rec);
        if Setup.Take('BODYD') <> 0 then begin
            O.Get(Rec.K);
            O.V := 'body';
            O.Modify();
        end;
    end;
}

codeunit 53102 "MRK Setup"
{
    SingleInstance = true;

    var
        Armed: Dictionary of [Text, Integer];
        InStep: Integer;

    procedure Reset()
    begin
        Clear(Armed);
        InStep := 0;
    end;

    procedure Arm(Where: Text; Act: Integer)
    begin
        Armed.Set(Where, Act);
    end;

    // The triggers of a step's own statement take nothing: the armed acts belong to the outer statement's triggers.
    procedure Enter()
    begin
        InStep += 1;
    end;

    procedure Leave()
    begin
        InStep -= 1;
    end;

    // The act armed for Where, once; 0 when none.
    procedure Take(Where: Text): Integer
    var
        Act: Integer;
    begin
        if InStep > 0 then
            exit(0);
        if not Armed.Get(Where, Act) then
            exit(0);
        Armed.Remove(Where);
        exit(Act);
    end;
}

codeunit 53103 "MRK Nest"
{
    procedure Run(Where: Text; R: Record "MRK Row")
    var
        Setup: Codeunit "MRK Setup";
        Act: Integer;
        N: Record "MRK Row";
    begin
        Act := Setup.Take(Where);
        Setup.Enter();
        case Act of
            1:
                begin
                    N.Get('OLD3');
                    N.V := 'step';
                    N.Modify(true);
                end;
            2:
                begin
                    N.Get(R.K);
                    N.V := 'step';
                    N.Modify(true);
                end;
            3:
                begin
                    N.Init();
                    N.K := 'NEW';
                    N.V := 'step';
                    N.Insert(true);
                end;
            4:
                begin
                    N.Init();
                    N.K := R.K;
                    N.V := 'dup';
                    N.Insert(true);
                end;
            5:
                begin
                    N.SetRange(K, R.K);
                    N.ModifyAll(V, 'all', false);
                end;
            6:
                begin
                    N.Get(R.K);
                    N.V := 'other';
                    N.Modify(false);
                end;
            7:
                begin
                    N.Init();
                    N.K := R.K;
                    N.V := 'dup';
                    N.Insert(false);
                end;
        end;
        Setup.Leave();
    end;
}

codeunit 53104 "MRK Log"
{
    SingleInstance = true;

    var
        Lines: Text;

    procedure Reset()
    begin
        Lines := '';
    end;

    procedure Add(Line: Text)
    begin
        Lines += ' | ' + Line;
    end;

    procedure Dump(): Text
    begin
        exit(Lines);
    end;
}

codeunit 53105 "MRK Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"MRK Row", 'OnBeforeModifyEvent', '', false, false)]
    local procedure BeforeModify(var Rec: Record "MRK Row")
    var
        Nest: Codeunit "MRK Nest";
    begin
        Nest.Run('SBM', Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"MRK Row", 'OnAfterModifyEvent', '', false, false)]
    local procedure AfterModify(var Rec: Record "MRK Row")
    var
        Log: Codeunit "MRK Log";
    begin
        Log.Add('AfterModify ' + Rec.K + '/' + Rec.V);
    end;

    [EventSubscriber(ObjectType::Table, Database::"MRK Row", 'OnAfterDeleteEvent', '', false, false)]
    local procedure AfterDelete(var Rec: Record "MRK Row")
    var
        Log: Codeunit "MRK Log";
    begin
        Log.Add('AfterDelete ' + Rec.K);
    end;
}

codeunit 53106 "MRK Try"
{
    [TryFunction]
    procedure ModifyTrue(var R: Record "MRK Row")
    begin
        R.Modify(true);
    end;

    [TryFunction]
    procedure RenameTo(var R: Record "MRK Row"; NewK: Code[20])
    begin
        R.Rename(NewK);
    end;

    [TryFunction]
    procedure DeleteTrue(var R: Record "MRK Row")
    begin
        R.Delete(true);
    end;
}
