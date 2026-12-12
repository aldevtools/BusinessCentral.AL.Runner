// The states around the Insert of corpus PR 2170 (XRecOwnHistoryStates.al; al-runner issue 6924, follow-up 10733): rows of other
// variables before the Insert, an Insert or Modify of another table after it, a temporary table emptied again are served
// (assumption xrec-own-history-states); every other writer or state keeps main's refusal.
table 56500 "NR6 Row"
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
        Side: Record "NR6 Row";
        Log: Codeunit "NR6 Log";
    begin
        if Log.Mode() = 'insert-writes-row' then begin
            Side.Code := 'Z';
            Side.Insert();
        end;
    end;

    procedure ReadX()
    var
        Log: Codeunit "NR6 Log";
    begin
        Log.Put('X x=' + xRec.Name + ' r=' + Rec.Name);
    end;
}

tableextension 56501 "NR6 Row Ext" extends "NR6 Row"
{
    fields
    {
        field(56500; "Ext Plain"; Code[20]) { }
    }
}

table 56502 "NR6 Other"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Note; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 56503 "NR6 Log"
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

codeunit 56504 "NR6 Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"NR6 Row", 'OnAfterValidateEvent', 'Ext Plain', false, false)]
    local procedure AfterExtPlain(var Rec: Record "NR6 Row"; var xRec: Record "NR6 Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NR6 Log";
    begin
        Log.Put('A');
        Rec.ReadX();
    end;
}

codeunit 56505 "NR6 Help"
{
    var
        Log: Codeunit "NR6 Log";

    procedure Put(var R: Record "NR6 Row"; K: Code[20])
    begin
        R.Init();
        R."Code" := K;
        R.Name := 'n0';
        R.Insert();
    end;

    procedure Clean()
    var
        R: Record "NR6 Row";
        O: Record "NR6 Other";
    begin
        R.DeleteAll();
        O.DeleteAll();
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
