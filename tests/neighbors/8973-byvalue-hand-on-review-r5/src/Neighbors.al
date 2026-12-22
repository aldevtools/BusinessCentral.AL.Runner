// Review round 5 of al-runner PR 9775 (issue 8973): groups A and E serve a hand-on only between routines without attributes,
// the routines of every cell of corpus PRs 1604 and 1729 (CallOwn, ApplyLines, CheckValue, GetNextLineNo). [TryFunction] or
// another attribute on the caller or on the callee keeps main's answer. The plain procedures are the controls. Each test a
// codeunit of its own.
table 50350 "HV5 Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
        field(3; Status; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    procedure CallOwn()
    begin
        Check(Rec);
    end;

    [TryFunction]
    procedure TryCallOwn()
    begin
        Check(Rec);
    end;

    [NonDebuggable]
    procedure NonDebuggableCallOwn()
    begin
        Check(Rec);
    end;

    procedure CallOwnTryCallee()
    begin
        if TryCheck(Rec) then;
    end;

    [TryFunction]
    local procedure TryCheck(R: Record "HV5 Row")
    var
        Log: Codeunit "HV5 Log";
    begin
        Log.Put('f={' + R.GetFilters() + '} n=' + Format(R.Count()) + ' key=' + R.CurrentKey() + ' asc=' + Format(R.Ascending()));
    end;

    // Group E: a local line with a group 0 filter, handed to a procedure of this table.
    procedure ApplyLocal()
    var
        L: Record "HV5 Line";
    begin
        L.SetRange(Doc, 'D1');
        GetNext(L);
    end;

    [TryFunction]
    procedure TryApplyLocal()
    var
        L: Record "HV5 Line";
    begin
        L.SetRange(Doc, 'D1');
        GetNext(L);
    end;

    procedure ApplyLocalTryCallee()
    var
        L: Record "HV5 Line";
    begin
        L.SetRange(Doc, 'D1');
        if TryGetNext(L) then;
    end;

    local procedure GetNext(L: Record "HV5 Line")
    var
        Log: Codeunit "HV5 Log";
    begin
        Log.Put('f={' + L.GetFilters() + '} n=' + Format(L.Count()) + ' key=' + L.CurrentKey() + ' asc=' + Format(L.Ascending()));
    end;

    [TryFunction]
    local procedure TryGetNext(L: Record "HV5 Line")
    var
        Log: Codeunit "HV5 Log";
    begin
        Log.Put('f={' + L.GetFilters() + '} n=' + Format(L.Count()) + ' key=' + L.CurrentKey() + ' asc=' + Format(L.Ascending()));
    end;

    local procedure Check(R: Record "HV5 Row")
    var
        Log: Codeunit "HV5 Log";
    begin
        Log.Put('f={' + R.GetFilters() + '} n=' + Format(R.Count()) + ' key=' + R.CurrentKey() + ' asc=' + Format(R.Ascending()));
    end;
}

table 50356 "HV5 Line"
{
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

codeunit 50351 "HV5 Log"
{
    SingleInstance = true;
    var
        Last: Text;

    procedure Put(Value: Text)
    begin
        Last := Value;
    end;

    procedure Take(): Text
    begin
        exit(Last);
    end;
}

codeunit 50352 "NB HV5 A_CallOwn_Control"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV5 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV5 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV5 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_CallOwn_Control()
    var
        R: Record "HV5 Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.CallOwn();
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;
}

codeunit 50353 "NB HV5 A_TryFunctionProc"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV5 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV5 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV5 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_TryFunctionProc_KeepsMain()
    var
        R: Record "HV5 Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.TryCallOwn();
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;
}

codeunit 50354 "NB HV5 A_TryFunctionProcIf"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV5 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV5 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV5 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_TryFunctionProcIf_KeepsMain()
    var
        R: Record "HV5 Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        if not R.TryCallOwn() then Error('try failed');
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;
}

codeunit 50355 "NB HV5 A_NonDebuggableProc"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV5 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV5 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV5 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_NonDebuggableProc_KeepsMain()
    var
        R: Record "HV5 Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.NonDebuggableCallOwn();
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;
}

codeunit 50357 "NB HV5 A_TryFunctionCallee"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV5 Row";
    begin
        R.DeleteAll();
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV5 Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV5 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure A_TryFunctionCallee_KeepsMain()
    var
        R: Record "HV5 Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.CallOwnTryCallee();
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;
}

codeunit 50358 "NB HV5 E_Table_Control"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV5 Row";
        L: Record "HV5 Line";
    begin
        R.DeleteAll();
        L.DeleteAll();
        R.Id := 1;
        R.Insert();
        L.Doc := 'D1';
        L."Line No." := 10000;
        L.Insert();
        L.Doc := 'D2';
        L."Line No." := 10000;
        L.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV5 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure E_Table_Control()
    var
        R: Record "HV5 Row";
    begin
        Seed();
        R.Get(1);
        R.ApplyLocal();
        ExpectLogged('f={} n=2 key=Doc,Line No. asc=Yes');
    end;
}

codeunit 50359 "NB HV5 E_TryFunctionCaller"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV5 Row";
        L: Record "HV5 Line";
    begin
        R.DeleteAll();
        L.DeleteAll();
        R.Id := 1;
        R.Insert();
        L.Doc := 'D1';
        L."Line No." := 10000;
        L.Insert();
        L.Doc := 'D2';
        L."Line No." := 10000;
        L.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV5 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure E_TryFunctionCaller_KeepsMain()
    var
        R: Record "HV5 Row";
    begin
        Seed();
        R.Get(1);
        R.TryApplyLocal();
        ExpectLogged('f={} n=2 key=Doc,Line No. asc=Yes');
    end;
}

codeunit 50360 "NB HV5 E_TryFunctionCallee"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV5 Row";
        L: Record "HV5 Line";
    begin
        R.DeleteAll();
        L.DeleteAll();
        R.Id := 1;
        R.Insert();
        L.Doc := 'D1';
        L."Line No." := 10000;
        L.Insert();
        L.Doc := 'D2';
        L."Line No." := 10000;
        L.Insert();
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV5 Log";
        Got: Text;
    begin
        Got := Log.Take();
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure E_TryFunctionCallee_KeepsMain()
    var
        R: Record "HV5 Row";
    begin
        Seed();
        R.Get(1);
        R.ApplyLocalTryCallee();
        ExpectLogged('f={} n=2 key=Doc,Line No. asc=Yes');
    end;
}
