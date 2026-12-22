// Neighbors of al-runner issue 8973: a record handed by value inside its own table. Group A: Rec of a table handed to a
// procedure of the same table on its own instance from a field's OnValidate, OnInsert, OnModify or a table procedure. Group E:
// a plain local record of another table handed from a table procedure to a procedure of the same table without a receiver.
// The callee reports the view of its copy (filters, count, key). Each shape is a test codeunit of its own, so a refusal does
// not reach the next one. The two served shapes come first; every other shape keeps main's answer.
table 50100 "NB HO Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Code[10]) { }
        field(3; Value; Text[30])
        {
            trigger OnValidate()
            begin
                CheckUnique(Rec);
            end;
        }
        field(4; Note; Text[30])
        {
            // Group E from a trigger: a local of another table handed on from a field's OnValidate.
            trigger OnValidate()
            var
                Line: Record "NB HO Line";
                Log: Codeunit "NB HO Log";
            begin
                Line.SetRange(Doc, 'D1');
                Line.Init();
                Line.Doc := 'D1';
                Log.Put('next', Format(GetNextLineNo(Line)));
            end;
        }
        field(5; "Line Count"; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NB HO Line" where(Doc = field(Kind)));
        }
        field(6; "Doc Filter"; Code[10]) { FieldClass = FlowFilter; }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByKind; Kind, Id) { }
    }

    var
        GlobalLine: Record "NB HO Line";

    trigger OnDelete()
    begin
        Rec.CheckUnique(Rec);
    end;

    procedure CheckUnique(Other: Record "NB HO Row")
    var
        Log: Codeunit "NB HO Log";
    begin
        Log.Put('callee', StrSubstNo('f={%1} n=%2 key=%3', Other.GetFilters(), Other.Count(), Other.CurrentKey()));
    end;

    // Group A from a table procedure, Proc(Rec).
    procedure CheckFromProcedure()
    begin
        CheckUnique(Rec);
    end;

    // A parameter of the caller handed on, not Rec.
    procedure CheckParameter(Other: Record "NB HO Row")
    begin
        CheckUnique(Other);
    end;

    // Group E: a plain local of another table, the callee without a receiver.
    procedure ApplyLocal(StandInGroup2: Boolean): Integer
    var
        Line: Record "NB HO Line";
    begin
        if StandInGroup2 then
            Line.FilterGroup(2);
        Line.SetRange(Doc, 'D1');
        Line.Init();
        Line.Doc := 'D1';
        exit(GetNextLineNo(Line));
    end;

    procedure ApplyLocalWithReceiver(): Integer
    var
        Line: Record "NB HO Line";
    begin
        Line.SetRange(Doc, 'D1');
        Line.Init();
        Line.Doc := 'D1';
        exit(Rec.GetNextLineNo(Line));
    end;

    procedure ApplyGlobal(): Integer
    begin
        Clear(GlobalLine);
        GlobalLine.SetRange(Doc, 'D1');
        GlobalLine.Init();
        GlobalLine.Doc := 'D1';
        exit(GetNextLineNo(GlobalLine));
    end;

    procedure ApplyParameter(Line: Record "NB HO Line"): Integer
    begin
        exit(GetNextLineNo(Line));
    end;

    procedure GetNextLineNo(Line: Record "NB HO Line"): Integer
    var
        Log: Codeunit "NB HO Log";
    begin
        Log.Put('callee', StrSubstNo('f={%1} n=%2 key=%3', Line.GetFilters(), Line.Count(), Line.CurrentKey()));
        Line.SetRange(Doc, Line.Doc);
        if Line.FindLast() then
            exit(Line."Line No." + 10000);
        exit(10000);
    end;
}

table 50101 "NB HO Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Doc; Code[10]) { }
        field(2; "Line No."; Integer) { }
    }

    keys
    {
        key(PK; Doc, "Line No.") { Clustered = true; }
    }
}

tableextension 50102 "NB HO Row Ext" extends "NB HO Row"
{
    fields
    {
        field(50100; "Ext Note"; Text[30])
        {
            DataClassification = SystemMetadata;

            trigger OnValidate()
            begin
                ExtCheck(Rec);
            end;
        }
    }

    local procedure ExtCheck(Other: Record "NB HO Row")
    var
        Log: Codeunit "NB HO Log";
    begin
        Log.Put('callee', StrSubstNo('f={%1} n=%2 key=%3', Other.GetFilters(), Other.Count(), Other.CurrentKey()));
    end;
}

codeunit 50103 "NB HO Log"
{
    SingleInstance = true;

    var
        Entries: Dictionary of [Text, Text];

    procedure Put(Slot: Text; Value: Text)
    begin
        Entries.Set(Slot, Value);
    end;

    procedure Take(Slot: Text): Text
    var
        Value: Text;
    begin
        if not Entries.Get(Slot, Value) then
            exit('(not called)');
        exit(Value);
    end;

    procedure Setup()
    var
        R: Record "NB HO Row";
        L: Record "NB HO Line";
    begin
        Clear(Entries);
        R.DeleteAll();
        L.DeleteAll();
        AddRow(1, 'K1');
        AddRow(2, 'K1');
        AddRow(3, 'K2');
        L.Doc := 'D1';
        L."Line No." := 10000;
        L.Insert();
        L.Doc := 'D2';
        L.Insert();
    end;

    local procedure AddRow(NewId: Integer; NewKind: Code[10])
    var
        R: Record "NB HO Row";
    begin
        R.Id := NewId;
        R.Kind := NewKind;
        R.Insert();
    end;

    procedure Expect(Slot: Text; Expected: Text)
    begin
        if Take(Slot) <> Expected then
            Error('%1: expected %2, got %3', Slot, Expected, Take(Slot));
    end;
}

// Served (group A): OnValidate hands Rec with a group 0 filter after FindFirst.
codeunit 50110 "NB HO A Validate"
{
    Subtype = Test;

    [Test]
    procedure ValidateGroup0Filter_Flagged()
    var
        R: Record "NB HO Row";
        Log: Codeunit "NB HO Log";
    begin
        Log.Setup();
        R.SetRange(Kind, 'K1');
        R.FindFirst();
        R.Validate(Value, 'x');
        Log.Expect('callee', 'f={} n=3 key=Id');
        if R.GetFilters() <> 'Kind: K1' then
            Error('caller view changed: %1', R.GetFilters());
    end;
}

// Served (group A): a table procedure hands Rec, the caller in filter group 2.
codeunit 50111 "NB HO A Procedure"
{
    Subtype = Test;

    [Test]
    procedure ProcedureGroup2Filter_Flagged()
    var
        R: Record "NB HO Row";
        Log: Codeunit "NB HO Log";
    begin
        Log.Setup();
        R.FilterGroup(2);
        R.SetRange(Kind, 'K1');
        R.FindFirst();
        R.CheckFromProcedure();
        Log.Expect('callee', 'f={} n=3 key=Id');
    end;
}

// Served (group E): a table procedure hands a local line with a group 0 filter after Init.
codeunit 50112 "NB HO E Procedure"
{
    Subtype = Test;

    [Test]
    procedure ProcedureLocalOtherTable_Flagged()
    var
        R: Record "NB HO Row";
        Log: Codeunit "NB HO Log";
    begin
        Log.Setup();
        R.Get(1);
        if R.ApplyLocal(false) <> 20000 then
            Error('next line no.');
        Log.Expect('callee', 'f={} n=2 key=Doc,Line No.');
    end;
}

// Neighbors of group A: each keeps main's answer.
codeunit 50113 "NB HO A OnDelete"
{
    Subtype = Test;

    [Test]
    procedure OnDeleteCaller()
    var
        R: Record "NB HO Row";
        Log: Codeunit "NB HO Log";
    begin
        Log.Setup();
        R.SetRange(Kind, 'K1');
        R.FindFirst();
        R.Delete(true);
        Log.Expect('callee', 'f={} n=2 key=Id');
    end;
}

codeunit 50114 "NB HO A Extension Field"
{
    Subtype = Test;

    [Test]
    procedure ExtensionFieldTrigger()
    var
        R: Record "NB HO Row";
        Log: Codeunit "NB HO Log";
    begin
        Log.Setup();
        R.SetRange(Kind, 'K1');
        R.FindFirst();
        R.Validate("Ext Note", 'e');
        Log.Expect('callee', 'f={} n=3 key=Id');
    end;
}

codeunit 50115 "NB HO A Group3"
{
    Subtype = Test;

    [Test]
    procedure FilterInGroup3()
    var
        R: Record "NB HO Row";
        Log: Codeunit "NB HO Log";
    begin
        Log.Setup();
        R.FilterGroup(3);
        R.SetRange(Kind, 'K1');
        R.FilterGroup(0);
        R.FindFirst();
        R.Validate(Value, 'x');
        Log.Expect('callee', 'f={} n=3 key=Id');
    end;
}

codeunit 50116 "NB HO A Caller Group4"
{
    Subtype = Test;

    [Test]
    procedure CallerStandsInGroup4()
    var
        R: Record "NB HO Row";
        Log: Codeunit "NB HO Log";
    begin
        Log.Setup();
        R.FilterGroup(4);
        R.SetRange(Kind, 'K1');
        R.FindFirst();
        R.Validate(Value, 'x');
        Log.Expect('callee', 'f={} n=3 key=Id');
    end;
}

codeunit 50117 "NB HO A SetAscending"
{
    Subtype = Test;

    [Test]
    procedure FieldSortedDescending()
    var
        R: Record "NB HO Row";
        Log: Codeunit "NB HO Log";
    begin
        Log.Setup();
        R.SetRange(Kind, 'K1');
        R.SetAscending(Id, false);
        R.FindFirst();
        R.Validate(Value, 'x');
        Log.Expect('callee', 'f={} n=3 key=Id');
    end;
}

codeunit 50118 "NB HO A LoadFields"
{
    Subtype = Test;

    [Test]
    procedure SetLoadFieldsThenRead()
    var
        R: Record "NB HO Row";
        Log: Codeunit "NB HO Log";
    begin
        Log.Setup();
        R.SetRange(Kind, 'K1');
        R.SetLoadFields(Kind);
        R.FindFirst();
        R.Validate(Value, 'x');
        Log.Expect('callee', 'f={} n=3 key=Id');
    end;
}

codeunit 50119 "NB HO A AutoCalc"
{
    Subtype = Test;

    [Test]
    procedure SetAutoCalcFields()
    var
        R: Record "NB HO Row";
        Log: Codeunit "NB HO Log";
    begin
        Log.Setup();
        R.SetRange(Kind, 'K1');
        R.SetAutoCalcFields("Line Count");
        R.FindFirst();
        R.Validate(Value, 'x');
        Log.Expect('callee', 'f={} n=3 key=Id');
    end;
}

codeunit 50120 "NB HO A ReadIsolation"
{
    Subtype = Test;

    [Test]
    procedure ReadIsolationSet()
    var
        R: Record "NB HO Row";
        Log: Codeunit "NB HO Log";
    begin
        Log.Setup();
        R.ReadIsolation := IsolationLevel::ReadCommitted;
        R.SetRange(Kind, 'K1');
        R.FindFirst();
        R.Validate(Value, 'x');
        Log.Expect('callee', 'f={} n=3 key=Id');
    end;
}

codeunit 50121 "NB HO A Adhoc Key"
{
    Subtype = Test;

    [Test]
    procedure AdhocKey()
    var
        R: Record "NB HO Row";
        Log: Codeunit "NB HO Log";
    begin
        Log.Setup();
        R.SetCurrentKey(Value);
        R.SetRange(Kind, 'K1');
        R.FindFirst();
        R.Validate(Value, 'x');
        Log.Expect('callee', 'f={} n=3 key=Id');
    end;
}

codeunit 50122 "NB HO A FlowField Filter"
{
    Subtype = Test;

    [Test]
    procedure FilterOnFlowField()
    var
        R: Record "NB HO Row";
        Log: Codeunit "NB HO Log";
    begin
        Log.Setup();
        R.SetRange("Line Count", 0);
        R.FindFirst();
        R.Validate(Value, 'x');
        Log.Expect('callee', 'f={} n=3 key=Id');
    end;
}

codeunit 50123 "NB HO A FlowFilter"
{
    Subtype = Test;

    [Test]
    procedure FilterOnFlowFilter()
    var
        R: Record "NB HO Row";
        Log: Codeunit "NB HO Log";
    begin
        Log.Setup();
        R.SetRange("Doc Filter", 'D1');
        R.FindFirst();
        R.Validate(Value, 'x');
        Log.Expect('callee', 'f={} n=3 key=Id');
    end;
}

codeunit 50124 "NB HO A Marks No MarkedOnly"
{
    Subtype = Test;

    [Test]
    procedure MarksWithoutMarkedOnly()
    var
        R: Record "NB HO Row";
        Log: Codeunit "NB HO Log";
    begin
        Log.Setup();
        R.SetRange(Kind, 'K1');
        R.FindFirst();
        R.Mark(true);
        R.Validate(Value, 'x');
        Log.Expect('callee', 'f={} n=3 key=Id');
    end;
}

codeunit 50125 "NB HO A Parameter"
{
    Subtype = Test;

    [Test]
    procedure CallerParameterAsArgument()
    var
        R: Record "NB HO Row";
        Other: Record "NB HO Row";
        Log: Codeunit "NB HO Log";
    begin
        Log.Setup();
        Other.SetRange(Kind, 'K1');
        Other.FindFirst();
        R.Get(1);
        R.CheckParameter(Other);
        Log.Expect('callee', 'f={} n=3 key=Id');
    end;
}

codeunit 50131 "NB HO A No Row"
{
    Subtype = Test;

    // Every group A cell read a row before the hand-off.
    [Test]
    procedure ProcedureWithoutRowRead()
    var
        R: Record "NB HO Row";
        Log: Codeunit "NB HO Log";
    begin
        Log.Setup();
        R.SetRange(Kind, 'K1');
        R.CheckFromProcedure();
        Log.Expect('callee', 'f={} n=3 key=Id');
    end;
}

// Neighbors of group E: each keeps main's answer.
codeunit 50126 "NB HO E Trigger"
{
    Subtype = Test;

    [Test]
    procedure TriggerCaller()
    var
        R: Record "NB HO Row";
        Log: Codeunit "NB HO Log";
    begin
        Log.Setup();
        R.Get(1);
        R.Validate(Note, 'n');
        Log.Expect('next', '20000');
        Log.Expect('callee', 'f={} n=2 key=Doc,Line No.');
    end;
}

codeunit 50127 "NB HO E Global"
{
    Subtype = Test;

    [Test]
    procedure GlobalRecord()
    var
        R: Record "NB HO Row";
        Log: Codeunit "NB HO Log";
    begin
        Log.Setup();
        R.Get(1);
        if R.ApplyGlobal() <> 20000 then
            Error('next line no.');
        Log.Expect('callee', 'f={} n=2 key=Doc,Line No.');
    end;
}

codeunit 50128 "NB HO E Receiver"
{
    Subtype = Test;

    [Test]
    procedure CalleeWithReceiver()
    var
        R: Record "NB HO Row";
        Log: Codeunit "NB HO Log";
    begin
        Log.Setup();
        R.Get(1);
        if R.ApplyLocalWithReceiver() <> 20000 then
            Error('next line no.');
        Log.Expect('callee', 'f={} n=2 key=Doc,Line No.');
    end;
}

codeunit 50129 "NB HO E Parameter"
{
    Subtype = Test;

    [Test]
    procedure CallerParameterAsArgument()
    var
        R: Record "NB HO Row";
        Line: Record "NB HO Line";
        Log: Codeunit "NB HO Log";
    begin
        Log.Setup();
        R.Get(1);
        Line.SetRange(Doc, 'D1');
        Line.Init();
        Line.Doc := 'D1';
        if R.ApplyParameter(Line) <> 20000 then
            Error('next line no.');
        Log.Expect('callee', 'f={} n=2 key=Doc,Line No.');
    end;
}

codeunit 50130 "NB HO E Caller Group2"
{
    Subtype = Test;

    // Group E measures the caller in group 0 only.
    [Test]
    procedure CallerStandsInGroup2()
    var
        R: Record "NB HO Row";
        Log: Codeunit "NB HO Log";
    begin
        Log.Setup();
        R.Get(1);
        if R.ApplyLocal(true) <> 20000 then
            Error('next line no.');
        Log.Expect('callee', 'f={} n=2 key=Doc,Line No.');
    end;
}
