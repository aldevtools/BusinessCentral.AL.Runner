// Review round 4 of the xRec sites (al-runner issue 6924, runner PR 10433): shapes no cell measures, which keep main's refusal.
// A subscriber of the OnAfterValidateEvent of a field calls a table procedure that reads xRec.
table 56400 "NR4 Row"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Name; Text[30]) { }
        field(3; Plain; Code[20]) { }
        field(4; "Plain Rec"; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }

    procedure ReadX()
    var
        Log: Codeunit "NR4 Log";
    begin
        Log.Put('X x=' + xRec.Name + ' r=' + Rec.Name);
    end;
}

tableextension 56401 "NR4 Row Ext" extends "NR4 Row"
{
    fields
    {
        field(56400; "Ext Plain"; Code[20]) { }
        field(56401; "Ext Plain Rec"; Code[20]) { }
        field(56402; "Ext Trig"; Code[20])
        {
            trigger OnValidate()
            begin
            end;
        }
        field(56403; "Ext Trig Rec"; Code[20])
        {
            trigger OnValidate()
            begin
            end;
        }
    }
}

codeunit 56402 "NR4 Log"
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

// Three parameters in a codeunit that is not SingleInstance: the form of the cells of the table extension fields.
codeunit 56403 "NR4 Subs Three"
{
    [EventSubscriber(ObjectType::Table, Database::"NR4 Row", 'OnAfterValidateEvent', 'Ext Plain', false, false)]
    local procedure AfterExtPlain(var Rec: Record "NR4 Row"; var xRec: Record "NR4 Row"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NR4 Log";
    begin
        Log.Put('A');
        Rec.ReadX();
    end;
}

// (var Rec; var xRec) in a SingleInstance codeunit: the form of the cells of the base field; on a table extension field with
// its own trigger one cell only (after Insert).
codeunit 56404 "NR4 Subs Single"
{
    SingleInstance = true;

    [EventSubscriber(ObjectType::Table, Database::"NR4 Row", 'OnAfterValidateEvent', 'Ext Trig', false, false)]
    local procedure AfterExtTrig(var Rec: Record "NR4 Row"; var xRec: Record "NR4 Row")
    var
        Log: Codeunit "NR4 Log";
    begin
        Log.Put('A');
        Rec.ReadX();
    end;
}

// (var Rec) alone: no cell measures it on a table extension field or on a base field without trigger.
codeunit 56405 "NR4 Subs Rec Only"
{
    [EventSubscriber(ObjectType::Table, Database::"NR4 Row", 'OnAfterValidateEvent', 'Plain Rec', false, false)]
    local procedure AfterPlain(var Rec: Record "NR4 Row")
    var
        Log: Codeunit "NR4 Log";
    begin
        Log.Put('A');
        Rec.ReadX();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NR4 Row", 'OnAfterValidateEvent', 'Ext Plain Rec', false, false)]
    local procedure AfterExtPlain(var Rec: Record "NR4 Row")
    var
        Log: Codeunit "NR4 Log";
    begin
        Log.Put('A');
        Rec.ReadX();
    end;

    [EventSubscriber(ObjectType::Table, Database::"NR4 Row", 'OnAfterValidateEvent', 'Ext Trig Rec', false, false)]
    local procedure AfterExtTrig(var Rec: Record "NR4 Row")
    var
        Log: Codeunit "NR4 Log";
    begin
        Log.Put('A');
        Rec.ReadX();
    end;
}

// Validates a field of the record in the OnAfterModifyEvent of the table.
codeunit 56406 "NR4 Modify Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"NR4 Row", 'OnAfterModifyEvent', '', false, false)]
    local procedure AfterModify(var Rec: Record "NR4 Row"; var xRec: Record "NR4 Row"; RunTrigger: Boolean)
    var
        Log: Codeunit "NR4 Log";
    begin
        if Log.Mode() = 'modify-ext-plain' then
            Rec.Validate("Ext Plain", 'e1');
    end;
}

codeunit 56407 "NR4 Help"
{
    var
        Log: Codeunit "NR4 Log";

    procedure Stored(var R: Record "NR4 Row")
    begin
        R.DeleteAll();
        R.Init();
        R."Code" := 'A';
        R.Name := 'n0';
        R.Insert();
    end;

    // The test fails when the subscriber's read ran: no cell measures the shape, so the runner must not run it.
    procedure Expect(Want: Text)
    begin
        if Log.Value() <> Want then
            Error('xRec read %1, expected %2', Log.Value(), Want);
    end;
}

// A table that relates to itself: a Rename rewrites rows of the same table, which its own write log does not hold.
table 56409 "NR4 Self"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Name; Text[30]) { }
        field(3; Parent; Code[20]) { TableRelation = "NR4 Self"."Code"; }
        field(4; Plain; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }

    procedure ReadX()
    var
        Log: Codeunit "NR4 Log";
    begin
        Log.Put('X x=' + xRec.Name + ' r=' + Rec.Name);
    end;
}

codeunit 56410 "NR4 Subs Self"
{
    [EventSubscriber(ObjectType::Table, Database::"NR4 Self", 'OnAfterValidateEvent', 'Plain', false, false)]
    local procedure AfterPlain(var Rec: Record "NR4 Self"; var xRec: Record "NR4 Self"; CurrFieldNo: Integer)
    var
        Log: Codeunit "NR4 Log";
    begin
        Log.Put('A');
        Rec.ReadX();
    end;
}
