// The classes of a record buffer at the start of a Validate (al-runner issue 6924, runner PR 10433, assumption
// xrec-buffer-classes): the validate events of three field kinds whose subscriber calls a table procedure that reads xRec.
// Every cell of corpus PRs 1870, 2170, 2196 and 2197 gives xRec = the buffer at the call, whatever wrote the row.
table 56800 "NR8 Row"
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
        Side: Record "NR8 Row" temporary;
        Log: Codeunit "NR8 Log";
    begin
        if Log.Mode() = 'modify-writes-temp' then begin
            Side.Code := 'Z';
            Side.Insert();
        end;
    end;

    procedure ReadX()
    var
        Log: Codeunit "NR8 Log";
    begin
        Log.Put('X x=' + xRec.Name + ' r=' + Rec.Name);
    end;
}

tableextension 56801 "NR8 Row Ext" extends "NR8 Row"
{
    fields
    {
        field(56800; "Ext Plain"; Code[20]) { }
        field(56801; "Ext Trig"; Code[20])
        {
            trigger OnValidate()
            begin
            end;
        }
        field(56802; "Ext Before"; Code[20]) { }
        field(56803; "Ext Single"; Code[20])
        {
            trigger OnValidate()
            begin
            end;
        }
    }
}

codeunit 56803 "NR8 Log"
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

// The extension fields, the subscriber form of corpus PR 1870 XRecRouteMatrixFieldKindsCallersStates.al :88-:121.
codeunit 56804 "NR8 Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"NR8 Row", 'OnAfterValidateEvent', 'Ext Plain', false, false)]
    local procedure AfterExtPlain(var Rec: Record "NR8 Row"; var xRec: Record "NR8 Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NR8 Log";
    begin
        Log.Put('A');
        Rec.ReadX();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NR8 Row", 'OnAfterValidateEvent', 'Ext Trig', false, false)]
    local procedure AfterExtTrig(var Rec: Record "NR8 Row"; var xRec: Record "NR8 Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NR8 Log";
    begin
        Log.Put('A');
        Rec.ReadX();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NR8 Row", 'OnBeforeValidateEvent', 'Ext Before', false, false)]
    local procedure BeforeExtBefore(var Rec: Record "NR8 Row"; var xRec: Record "NR8 Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NR8 Log";
    begin
        Log.Put('A');
        Rec.ReadX();
    end;
}

// The base field and the SingleInstance extension field: (var Rec; var xRec) in a SingleInstance codeunit (the same file :247, :259;
// XRecRouteMatrixValidateEvent.al:856).
codeunit 56805 "NR8 Subs Single"
{
    SingleInstance = true;

    [EventSubscriber(ObjectType::Table, Database::"NR8 Row", 'OnAfterValidateEvent', 'Plain', false, false)]
    local procedure AfterPlain(var Rec: Record "NR8 Row"; var xRec: Record "NR8 Row")
    var
        Log: Codeunit "NR8 Log";
    begin
        Log.Put('A');
        Rec.ReadX();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NR8 Row", 'OnAfterValidateEvent', 'Ext Single', false, false)]
    local procedure AfterExtSingle(var Rec: Record "NR8 Row"; var xRec: Record "NR8 Row")
    var
        Log: Codeunit "NR8 Log";
    begin
        Log.Put('A');
        Rec.ReadX();
    end;
}

codeunit 56806 "NR8 Help"
{
    var
        Log: Codeunit "NR8 Log";

    procedure Clean()
    var
        R: Record "NR8 Row";
    begin
        R.DeleteAll();
    end;

    // A row at the key A that the open transaction wrote.
    procedure OpenTx(var R: Record "NR8 Row")
    begin
        Clean();
        R.Init();
        R."Code" := 'A';
        R.Name := 'n0';
        R.Insert();
    end;

    // The same row after a Commit.
    procedure Committed(var R: Record "NR8 Row")
    begin
        OpenTx(R);
        Commit();
    end;

    // The variable only holds the key A; the table holds no row.
    procedure NoRow(var R: Record "NR8 Row")
    begin
        Clean();
        R.Init();
        R."Code" := 'A';
    end;

    procedure Served()
    begin
        if Log.Value() <> 'A;X x=mid r=mid;' then
            Error('xRec read %1, expected the buffer at the call', Log.Value());
    end;

    // The test fails when the subscriber's read ran: no cell measures the shape, so the runner must not run it.
    procedure Refused()
    begin
        if Log.Value() <> 'unmeasured' then
            Error('xRec read %1, expected none', Log.Value());
    end;
}
