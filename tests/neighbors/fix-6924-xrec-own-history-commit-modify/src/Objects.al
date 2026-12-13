// The states of corpus PR 2197 (XRecOwnHistoryCommitModify.al; al-runner issue 6924, follow-up 10733): a Commit statement between
// the Insert and the Validate, a Modify of the record itself, a Get of a row another variable stored are served (assumption
// xrec-own-history-commit-modify); every other order of those events and every other writer keeps main's refusal.
table 56750 "XCM Row"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Name; Text[30]) { }
        field(3; Plain; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }

    trigger OnModify()
    var
        Side: Record "XCM Other";
        Twin: Record "XCM Row" temporary;
        Log: Codeunit "XCM Log";
    begin
        if Log.Mode() = 'modify-writes-twin' then begin
            Twin.Copy(Rec, true);
            Twin.Code := 'T9';
            Twin.Insert();
        end;
        if Log.Mode() = 'modify-writes-other' then begin
            Side.Code := 'O9';
            Side.Insert();
        end;
    end;

    procedure ReadX()
    var
        Log: Codeunit "XCM Log";
    begin
        Log.Put('X x=' + xRec.Name + ' r=' + Rec.Name);
    end;
}

tableextension 56751 "XCM Row Ext" extends "XCM Row"
{
    fields
    {
        field(56750; "Ext Plain"; Code[20]) { }
    }
}

table 56752 "XCM Other"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Note; Text[30]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 56753 "XCM Log"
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

codeunit 56754 "XCM Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"XCM Row", 'OnAfterValidateEvent', 'Ext Plain', false, false)]
    local procedure AfterExtPlain(var Rec: Record "XCM Row"; var xRec: Record "XCM Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "XCM Log";
    begin
        Log.Put('A');
        Rec.ReadX();
    end;
}

codeunit 56755 "XCM Help"
{
    var
        Log: Codeunit "XCM Log";

    procedure Put(var R: Record "XCM Row"; K: Code[20])
    begin
        R.Init();
        R."Code" := K;
        R.Name := 'n0';
        R.Insert();
    end;

    procedure Clean()
    var
        R: Record "XCM Row";
        O: Record "XCM Other";
    begin
        R.DeleteAll();
        O.DeleteAll();
    end;

    procedure Served()
    begin
        if Log.Value() <> 'A;X x=mid r=mid;' then
            Error('xRec read %1, expected the buffer', Log.Value());
    end;

    // The test fails when the subscriber's read ran: no cell measures the shape, so the runner must not run it.
    procedure Refused()
    begin
        if Log.Value() <> 'unmeasured' then
            Error('xRec read %1, expected none', Log.Value());
    end;
}
