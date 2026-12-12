// Review round 5 of the xRec sites (al-runner issue 6924, runner PR 10433): the record variable carries its own history.
// A variable that inserted a row into a table that held no row, with nothing written to the store since, is served
// (the corpus PR 1870 cell after Insert); every other writer or state keeps main's refusal.
table 56450 "NR5 Row"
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
        Side: Record "NR5 Row";
        Log: Codeunit "NR5 Log";
    begin
        if Log.Mode() = 'insert-writes-row' then begin
            Side.Code := 'Z';
            Side.Insert();
        end;
    end;

    procedure ReadX()
    var
        Log: Codeunit "NR5 Log";
    begin
        Log.Put('X x=' + xRec.Name + ' r=' + Rec.Name);
    end;
}

tableextension 56451 "NR5 Row Ext" extends "NR5 Row"
{
    fields
    {
        field(56450; "Ext Plain"; Code[20]) { }
    }
}

table 56452 "NR5 Other"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

codeunit 56453 "NR5 Log"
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

codeunit 56454 "NR5 Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"NR5 Row", 'OnAfterValidateEvent', 'Ext Plain', false, false)]
    local procedure AfterExtPlain(var Rec: Record "NR5 Row"; var xRec: Record "NR5 Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NR5 Log";
    begin
        Log.Put('A');
        Rec.ReadX();
    end;
}

codeunit 56455 "NR5 Help"
{
    var
        Log: Codeunit "NR5 Log";

    procedure Stored(var R: Record "NR5 Row")
    begin
        R.DeleteAll();
        R.Init();
        R."Code" := 'A';
        R.Name := 'n0';
        R.Insert();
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
