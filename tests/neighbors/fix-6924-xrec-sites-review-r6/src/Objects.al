// Review round 6 of the xRec sites (al-runner issue 6924, runner PR 10433): the table states around an Insert and the table
// state under a never-read variable that corpus PR 2170 (XRecOwnHistoryStates.al) measures; every neighbor of them keeps main's refusal.
table 56700 "NR7 Row"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Name; Text[30]) { }
        field(3; Plain; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }

    trigger OnInsert()
    var
        Side: Record "NR7 Row";
        Log: Codeunit "NR7 Log";
    begin
        if Log.Mode() = 'insert-writes-row' then begin
            Side.Code := 'Z';
            Side.Insert();
        end;
    end;

    procedure ReadX()
    var
        Log: Codeunit "NR7 Log";
    begin
        Log.Put('X x=' + xRec.Name + ' r=' + Rec.Name);
    end;
}

tableextension 56701 "NR7 Row Ext" extends "NR7 Row"
{
    fields
    {
        field(56700; "Ext Plain"; Code[20]) { }
        field(56701; "Ext Trig"; Code[20])
        {
            trigger OnValidate()
            begin
            end;
        }
    }
}

table 56702 "NR7 Other"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 56703 "NR7 Log"
{
    SingleInstance = true;

    var
        Got: Text;
        CurMode: Text;

    procedure Reset(NewMode: Text)
    begin
        Got := '';
        CurMode := NewMode;
    end;

    procedure Mode(): Text
    begin
        exit(CurMode);
    end;

    procedure Put(Value: Text)
    begin
        Got += Value + ';';
    end;

    procedure Value(): Text
    begin
        exit(Got);
    end;
}

codeunit 56704 "NR7 Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"NR7 Row", 'OnAfterValidateEvent', 'Ext Plain', false, false)]
    local procedure AfterExtPlain(var Rec: Record "NR7 Row"; var xRec: Record "NR7 Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NR7 Log";
    begin
        Log.Put('A');
        Rec.ReadX();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NR7 Row", 'OnAfterValidateEvent', 'Ext Trig', false, false)]
    local procedure AfterExtTrig(var Rec: Record "NR7 Row"; var xRec: Record "NR7 Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NR7 Log";
    begin
        Log.Put('A');
        Rec.ReadX();
    end;
}

// The subscriber form of a base field (corpus PR 2170 measures it for a never-read variable over a database table; corpus PR 2196 does not).
codeunit 56707 "NR7 Subs Base"
{
    SingleInstance = true;

    [EventSubscriber(ObjectType::Table, Database::"NR7 Row", 'OnAfterValidateEvent', 'Plain', false, false)]
    local procedure AfterPlain(var Rec: Record "NR7 Row"; var xRec: Record "NR7 Row")
    var
        Log: Codeunit "NR7 Log";
    begin
        Log.Put('A');
        Rec.ReadX();
    end;
}

codeunit 56705 "NR7 Help"
{
    var
        Log: Codeunit "NR7 Log";

    procedure Stored(var R: Record "NR7 Row")
    begin
        R.DeleteAll();
        R.Init();
        R."Code" := 'A';
        R.Name := 'n0';
        R.Insert();
    end;

    // A value parameter is a copy: the Insert is the callee's (corpus PR 2196 XRecFreshTableStates.al, InsertByValue).
    procedure InsertByValue(R: Record "NR7 Row"; K: Code[20])
    begin
        R.Init();
        R."Code" := K;
        R.Name := 'n9';
        R.Insert();
    end;

    procedure ServedKey()
    begin
        if Log.Value() <> 'A;X x= r=;' then
            Error('xRec read %1, expected the key-only buffer', Log.Value());
    end;

    // The buffer of row C with the key A (corpus PR 2196, KeyOnly cells of Tmp_*_SameVariableInsertedOtherRow).
    procedure ServedRefilledKey()
    begin
        if Log.Value() <> 'A;X x=n0 r=n0;' then
            Error('xRec read %1, expected the buffer of row C', Log.Value());
    end;

    procedure Served()
    begin
        if Log.Value() <> 'A;X x=mid r=mid;' then
            Error('xRec read %1, expected the stored row', Log.Value());
    end;

    // The test fails when the subscriber's read ran: no cell measures the shape, so the runner must not run it.
    procedure Refused()
    begin
        if Log.Value() <> 'unmeasured' then
            Error('xRec read %1, expected none', Log.Value());
    end;
}
