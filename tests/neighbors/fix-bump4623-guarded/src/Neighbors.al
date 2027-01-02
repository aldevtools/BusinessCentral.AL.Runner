// Neighbors of the held-mark check (al-vm consistent_marks/held.rs): a guarded Codeunit.Run that starts while a
// Consistent(false) mark is held raises before OnRun runs. The starts corpus codeunit "GRA Tests" pins pass clean; every
// other one carries the assumption guarded-run-consistent-start (corpus PR 2622). Each test reads the run's error and the
// log OnRun writes into a SingleInstance codeunit (not rolled back).

table 50140 "GCS X"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; Id) { } }
}

table 50141 "GCS Z"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; Id) { } }
}

table 50142 "GCS Y"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; Id) { } }
}

codeunit 50143 "GCS Log"
{
    SingleInstance = true;
    var
        Lines: Text;
        Fail: Boolean;

    procedure Reset(NewFail: Boolean)
    begin
        Lines := '';
        Fail := NewFail;
    end;

    procedure Log(Line: Text)
    begin
        Lines += Line + ';';
    end;

    procedure Get(): Text
    begin
        exit(Lines);
    end;

    procedure ShouldFail(): Boolean
    begin
        exit(Fail);
    end;
}

// Without a record: logs 'in', then fails or ends.
codeunit 50144 "GCS Inner N"
{
    trigger OnRun()
    var
        L: Codeunit "GCS Log";
    begin
        L.Log('in');
        if L.ShouldFail() then
            Error('inner failed');
        L.Log('out');
    end;
}

codeunit 50145 "GCS Inner Z"
{
    TableNo = "GCS Z";
    trigger OnRun()
    var
        L: Codeunit "GCS Log";
    begin
        L.Log('in');
        if L.ShouldFail() then
            Error('inner failed');
        L.Log('out');
    end;
}

codeunit 50146 "GCS Inner X"
{
    TableNo = "GCS X";
    trigger OnRun()
    var
        L: Codeunit "GCS Log";
    begin
        L.Log('in');
        if L.ShouldFail() then
            Error('inner failed');
        L.Log('out');
    end;
}

// A codeunit without OnRun.
codeunit 50147 "GCS No OnRun"
{
}

// Runs GCS Inner N guarded inside its own OnRun (the inner run is nested).
codeunit 50148 "GCS Outer"
{
    trigger OnRun()
    var
        L: Codeunit "GCS Log";
        Ok: Boolean;
    begin
        L.Log('outer');
        Ok := Codeunit.Run(Codeunit::"GCS Inner N");
        L.Log('outer ok=' + Format(Ok));
    end;
}

// Marks GCS X, then runs GCS Inner N guarded (nested, with a mark the outer run set).
codeunit 50149 "GCS Outer Marks"
{
    trigger OnRun()
    var
        L: Codeunit "GCS Log";
        X: Record "GCS X";
        Ok: Boolean;
    begin
        L.Log('outer');
        X.Consistent(false);
        Ok := Codeunit.Run(Codeunit::"GCS Inner N");
        L.Log('outer ok=' + Format(Ok));
        X.Consistent(true);
    end;
}

// Marks GCS X, then runs GCS Inner N guarded inside a TryFunction whose result is used.
codeunit 50155 "GCS Outer Try"
{
    trigger OnRun()
    var
        L: Codeunit "GCS Log";
        X: Record "GCS X";
        Ok: Boolean;
    begin
        L.Log('outer');
        X.Consistent(false);
        Ok := TryInner();
        L.Log('try=' + Format(Ok));
    end;

    [TryFunction]
    local procedure TryInner()
    var
        Ok: Boolean;
    begin
        Ok := Codeunit.Run(Codeunit::"GCS Inner N");
    end;
}

// Marks GCS X, then calls a TryFunction as a statement that runs GCS Inner N guarded.
codeunit 50156 "GCS Outer Stmt"
{
    trigger OnRun()
    var
        L: Codeunit "GCS Log";
        X: Record "GCS X";
    begin
        L.Log('outer');
        X.Consistent(false);
        TryInner();
        L.Log('after-try');
    end;

    [TryFunction]
    local procedure TryInner()
    var
        Ok: Boolean;
    begin
        Ok := Codeunit.Run(Codeunit::"GCS Inner N");
    end;
}

codeunit 50150 "GCS Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "GCS Log";
        Msg: Text;

    local procedure Init(Fail: Boolean)
    var
        X: Record "GCS X";
        Z: Record "GCS Z";
        Y: Record "GCS Y";
    begin
        X.DeleteAll();
        Z.DeleteAll();
        Y.DeleteAll();
        X.Id := 1;
        X.Name := 'caller';
        X.Insert();
        Z.Id := 1;
        Z.Name := 'caller';
        Z.Insert();
        Commit();
        L.Reset(Fail);
    end;

    local procedure Outcome(): Text
    begin
        exit('log=' + L.Get() + ' | ' + GetLastErrorCode() + ' | ' + CopyStr(GetLastErrorText(), 1, 80));
    end;

    local procedure RunN(): Boolean
    begin
        exit(Codeunit.Run(Codeunit::"GCS Inner N"));
    end;

    // ---- the measured starts (the change: the error before OnRun) ----

    [Test]
    procedure NoRec_DbMarkHeld_Ends()
    var
        X: Record "GCS X";
        Ok: Boolean;
    begin
        Init(false);
        X.Consistent(false);
        asserterror Ok := RunN();
        Msg := Outcome();
        Error(Msg);
    end;

    [Test]
    procedure NoRec_DbMarkHeld_Fails()
    var
        X: Record "GCS X";
        Ok: Boolean;
    begin
        Init(true);
        X.Consistent(false);
        asserterror Ok := RunN();
        Msg := Outcome();
        Error(Msg);
    end;

    [Test]
    procedure NoRec_ReleasedByAnother_Ends()
    var
        X: Record "GCS X";
        X2: Record "GCS X";
        Ok: Boolean;
    begin
        Init(false);
        X.Consistent(false);
        X2.Consistent(true);
        asserterror Ok := RunN();
        Msg := Outcome();
        Error(Msg);
    end;

    [Test]
    procedure NoRec_TempMarkHeld_Ends()
    var
        TempX: Record "GCS X" temporary;
        Ok: Boolean;
    begin
        Init(false);
        TempX.Consistent(false);
        asserterror Ok := RunN();
        Msg := Outcome();
        Error(Msg);
    end;

    [Test]
    procedure RecZ_NoFilter_DbMarkHeld_Ends()
    var
        X: Record "GCS X";
        Z: Record "GCS Z";
        Ok: Boolean;
    begin
        Init(false);
        Z.Get(1);
        X.Consistent(false);
        asserterror Ok := Codeunit.Run(Codeunit::"GCS Inner Z", Z);
        Msg := Outcome();
        Error(Msg);
    end;

    [Test]
    procedure RecZ_TwoFilters_DbMarkHeld_Fails()
    var
        X: Record "GCS X";
        Z: Record "GCS Z";
        Ok: Boolean;
    begin
        Init(true);
        Z.Get(1);
        Z.SetRange(Id, 1);
        Z.SetRange(Name, 'caller');
        X.Consistent(false);
        asserterror Ok := Codeunit.Run(Codeunit::"GCS Inner Z", Z);
        Msg := Outcome();
        Error(Msg);
    end;

    // ---- neighbors of the pinned starts ----

    // Released by the same variable: no mark, OnRun runs.
    [Test]
    procedure NoRec_ReleasedBySetter_Ends()
    var
        X: Record "GCS X";
        Ok: Boolean;
    begin
        Init(false);
        X.Consistent(false);
        X.Consistent(true);
        Ok := RunN();
        Msg := 'ok=' + Format(Ok) + ' ' + Outcome();
        Error(Msg);
    end;

    // The run on a codeunit variable (not by id).
    [Test]
    procedure Instance_DbMarkHeld_Ends()
    var
        X: Record "GCS X";
        Inner: Codeunit "GCS Inner N";
        Ok: Boolean;
    begin
        Init(false);
        X.Consistent(false);
        asserterror Ok := Inner.Run();
        Msg := Outcome();
        Error(Msg);
    end;

    // The run of a codeunit without OnRun.
    [Test]
    procedure NoOnRun_DbMarkHeld()
    var
        X: Record "GCS X";
        Ok: Boolean;
    begin
        Init(false);
        X.Consistent(false);
        asserterror Ok := Codeunit.Run(Codeunit::"GCS No OnRun");
        Msg := Outcome();
        Error(Msg);
    end;

    // Unguarded Codeunit.Run (no return value used).
    [Test]
    procedure Unguarded_DbMarkHeld_Ends()
    var
        X: Record "GCS X";
    begin
        Init(false);
        X.Consistent(false);
        asserterror Codeunit.Run(Codeunit::"GCS Inner N");
        Msg := Outcome();
        Error(Msg);
    end;

    // Two caller marks.
    [Test]
    procedure NoRec_TwoMarks_Ends()
    var
        X: Record "GCS X";
        Y: Record "GCS Y";
        Ok: Boolean;
    begin
        Init(false);
        X.Consistent(false);
        Y.Consistent(false);
        asserterror Ok := RunN();
        Msg := Outcome();
        Error(Msg);
    end;

    // A temporary setter released by a database variable.
    [Test]
    procedure NoRec_TempMarkReleasedByDb_Ends()
    var
        TempX: Record "GCS X" temporary;
        X: Record "GCS X";
        Ok: Boolean;
    begin
        Init(false);
        TempX.Consistent(false);
        X.Consistent(true);
        asserterror Ok := RunN();
        Msg := Outcome();
        Error(Msg);
    end;

    // A mark marked again by another database variable.
    [Test]
    procedure NoRec_MarkedAgainByAnother_Ends()
    var
        X: Record "GCS X";
        X2: Record "GCS X";
        Ok: Boolean;
    begin
        Init(false);
        X.Consistent(false);
        X2.Consistent(false);
        asserterror Ok := RunN();
        Msg := Outcome();
        Error(Msg);
    end;

    // The argument's table is the marked one.
    [Test]
    procedure RecX_MarkedTable_Ends()
    var
        X: Record "GCS X";
        Arg: Record "GCS X";
        Ok: Boolean;
    begin
        Init(false);
        Arg.Get(1);
        X.Consistent(false);
        asserterror Ok := Codeunit.Run(Codeunit::"GCS Inner X", Arg);
        Msg := Outcome();
        Error(Msg);
    end;

    // A temporary record argument.
    [Test]
    procedure RecTempZ_DbMarkHeld_Ends()
    var
        X: Record "GCS X";
        TempZ: Record "GCS Z" temporary;
        Ok: Boolean;
    begin
        Init(false);
        TempZ.Id := 1;
        TempZ.Insert();
        X.Consistent(false);
        asserterror Ok := Codeunit.Run(Codeunit::"GCS Inner Z", TempZ);
        Msg := Outcome();
        Error(Msg);
    end;

    // One filter (the Key shape).
    [Test]
    procedure RecZ_KeyFilter_DbMarkHeld_Ends()
    var
        X: Record "GCS X";
        Z: Record "GCS Z";
        Ok: Boolean;
    begin
        Init(false);
        Z.Get(1);
        Z.SetRange(Id, 1);
        X.Consistent(false);
        asserterror Ok := Codeunit.Run(Codeunit::"GCS Inner Z", Z);
        Msg := Outcome();
        Error(Msg);
    end;

    // Two filters, the Name filter first and the key filter second (the reverse of the pinned order).
    [Test]
    procedure RecZ_NameThenKeyFilter_DbMarkHeld_Ends()
    var
        X: Record "GCS X";
        Z: Record "GCS Z";
        Ok: Boolean;
    begin
        Init(false);
        Z.Get(1);
        Z.SetRange(Name, 'caller');
        Z.SetFilter(Name, 'caller');
        Z.SetRange(Id, 1, 1);
        X.Consistent(false);
        asserterror Ok := Codeunit.Run(Codeunit::"GCS Inner Z", Z);
        Msg := Outcome();
        Error(Msg);
    end;

    // Two filters, one in filter group 2.
    [Test]
    procedure RecZ_TwoFiltersGroup2_DbMarkHeld_Ends()
    var
        X: Record "GCS X";
        Z: Record "GCS Z";
        Ok: Boolean;
    begin
        Init(false);
        Z.Get(1);
        Z.SetRange(Id, 1);
        Z.FilterGroup(2);
        Z.SetRange(Name, 'caller');
        Z.FilterGroup(0);
        X.Consistent(false);
        asserterror Ok := Codeunit.Run(Codeunit::"GCS Inner Z", Z);
        Msg := Outcome();
        Error(Msg);
    end;

    // The two pinned filters, set in the other order.
    [Test]
    procedure RecZ_TwoFiltersReversed_DbMarkHeld_Ends()
    var
        X: Record "GCS X";
        Z: Record "GCS Z";
        Ok: Boolean;
    begin
        Init(false);
        Z.Get(1);
        Z.SetRange(Name, 'caller');
        Z.SetRange(Id, 1);
        X.Consistent(false);
        asserterror Ok := Codeunit.Run(Codeunit::"GCS Inner Z", Z);
        Msg := Outcome();
        Error(Msg);
    end;

    // An argument that read no row.
    [Test]
    procedure RecZ_NoRow_DbMarkHeld_Ends()
    var
        X: Record "GCS X";
        Z: Record "GCS Z";
        Ok: Boolean;
    begin
        Init(false);
        X.Consistent(false);
        asserterror Ok := Codeunit.Run(Codeunit::"GCS Inner Z", Z);
        Msg := Outcome();
        Error(Msg);
    end;

    // An argument with a descending key.
    [Test]
    procedure RecZ_Descending_DbMarkHeld_Ends()
    var
        X: Record "GCS X";
        Z: Record "GCS Z";
        Ok: Boolean;
    begin
        Init(false);
        Z.Get(1);
        Z.Ascending(false);
        X.Consistent(false);
        asserterror Ok := Codeunit.Run(Codeunit::"GCS Inner Z", Z);
        Msg := Outcome();
        Error(Msg);
    end;

    // A codeunit with TableNo run without a record.
    [Test]
    procedure NoRec_TableNo_DbMarkHeld_Ends()
    var
        X: Record "GCS X";
        Z: Record "GCS Z";
        Ok: Boolean;
    begin
        Init(false);
        X.Consistent(false);
        asserterror Ok := Codeunit.Run(Codeunit::"GCS Inner Z");
        Msg := Outcome();
        Error(Msg);
    end;

    // The start inside a TryFunction.
    [Test]
    procedure NoRec_InTryFunction_DbMarkHeld_Ends()
    var
        X: Record "GCS X";
        Ok: Boolean;
    begin
        Init(false);
        X.Consistent(false);
        Ok := TryRunN();
        Msg := 'try=' + Format(Ok) + ' ' + Outcome();
        Error(Msg);
    end;

    [TryFunction]
    local procedure TryRunN()
    var
        Ok: Boolean;
    begin
        Ok := RunN();
    end;

    // After a start inside a TryFunction: what a later Commit and run find (BC 29 keeps the mark).
    [Test]
    procedure NoRec_InTryFunction_ThenCommit_Ends()
    var
        X: Record "GCS X";
        Ok: Boolean;
    begin
        Init(false);
        X.Consistent(false);
        Ok := TryRunN();
        Msg := 'try=' + Format(Ok) + ' ' + Outcome();
        asserterror
        begin
            Commit();
            Error('COMMITTED');
        end;
        Msg += ' | commit ' + GetLastErrorCode() + ' ' + CopyStr(GetLastErrorText(), 1, 80);
        Error(Msg);
    end;

    [Test]
    procedure NoRec_UnusedTryFunction_ThenCommit_Ends()
    var
        X: Record "GCS X";
        Ok: Boolean;
    begin
        Init(false);
        X.Consistent(false);
        asserterror TryRunN();
        Msg := Outcome();
        asserterror
        begin
            Commit();
            Error('COMMITTED');
        end;
        Msg += ' | commit ' + GetLastErrorCode() + ' ' + CopyStr(GetLastErrorText(), 1, 80);
        Error(Msg);
    end;

    [Test]
    procedure NoRec_InTryFunction_ThenRun_Ends()
    var
        X: Record "GCS X";
        Ok: Boolean;
    begin
        Init(false);
        X.Consistent(false);
        Ok := TryRunN();
        asserterror Ok := RunN();
        Msg := Outcome();
        Error(Msg);
    end;

    [Test]
    procedure OuterRun_InnerTryRaises_Ends()
    var
        X: Record "GCS X";
        Ok: Boolean;
    begin
        Init(false);
        asserterror Ok := Codeunit.Run(Codeunit::"GCS Outer Try");
        Msg := Outcome();
        Error(Msg);
    end;

    // The statement form of a TryFunction around the start, inside a guarded run.
    [Test]
    procedure OuterRun_InnerStmtTryRaises()
    var
        X: Record "GCS X";
        Ok: Boolean;
    begin
        Init(false);
        Ok := Codeunit.Run(Codeunit::"GCS Outer Stmt");
        Msg := 'ok=' + Format(Ok) + ' ' + Outcome();
        asserterror
        begin
            Commit();
            Error('COMMITTED');
        end;
        Msg += ' | commit ' + GetLastErrorCode() + ' ' + CopyStr(GetLastErrorText(), 1, 80);
        Error(Msg);
    end;

    // The statement form inside a TryFunction whose result is used.
    [Test]
    procedure NoRec_StmtTryInUsedTry_ThenCommit()
    var
        X: Record "GCS X";
        Ok: Boolean;
    begin
        Init(false);
        X.Consistent(false);
        Ok := TryStmtRunN();
        Msg := 'try=' + Format(Ok) + ' ' + Outcome();
        asserterror
        begin
            Commit();
            Error('COMMITTED');
        end;
        Msg += ' | commit ' + GetLastErrorCode() + ' ' + CopyStr(GetLastErrorText(), 1, 80);
        Error(Msg);
    end;

    [TryFunction]
    local procedure TryStmtRunN()
    begin
        TryRunN();
    end;

    // The first mark is released by another variable after a second variable marked again; a second table is held.
    [Test]
    procedure NoRec_FirstReleased_SecondTableHeld()
    var
        XA: Record "GCS X";
        XB: Record "GCS X";
        Z: Record "GCS Z";
        Ok: Boolean;
    begin
        Init(false);
        XA.Consistent(false);
        XB.Consistent(false);
        XB.Consistent(true);
        Z.Consistent(false);
        asserterror Ok := Codeunit.Run(Codeunit::"GCS Inner N");
        Msg := Outcome();
        Error(Msg);
    end;

    // A Variant that holds a RecordRef of the argument's table.
    [Test]
    procedure RecRefZ_DbMarkHeld_Ends()
    var
        X: Record "GCS X";
        RecRef: RecordRef;
        V: Variant;
        Ok: Boolean;
    begin
        Init(false);
        RecRef.Open(Database::"GCS Z");
        RecRef.FindFirst();
        V := RecRef;
        X.Consistent(false);
        asserterror Ok := Codeunit.Run(Codeunit::"GCS Inner Z", V);
        Msg := Outcome();
        Error(Msg);
    end;
}

// The nested shapes: a refusal in a codeunit marks the later tests of that codeunit, so they run in their own.
codeunit 50151 "GCS Nested Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "GCS Log";
        Msg: Text;

    local procedure Init()
    var
        X: Record "GCS X";
    begin
        X.DeleteAll();
        Commit();
        L.Reset(false);
    end;

    local procedure Outcome(): Text
    begin
        exit('log=' + L.Get() + ' | ' + GetLastErrorCode() + ' | ' + CopyStr(GetLastErrorText(), 1, 80));
    end;

    // A nested guarded run while the caller of the outer run holds a mark.
    [Test]
    procedure Nested_CallerMarkHeld_Ends()
    var
        X: Record "GCS X";
        Ok: Boolean;
    begin
        Init();
        X.Consistent(false);
        asserterror Ok := Codeunit.Run(Codeunit::"GCS Outer");
        Msg := Outcome();
        Error(Msg);
    end;

    // A nested guarded run that starts while the outer run holds a mark it set.
    [Test]
    procedure Nested_OuterMarkHeld_Ends()
    var
        Ok: Boolean;
    begin
        Init();
        asserterror Ok := Codeunit.Run(Codeunit::"GCS Outer Marks");
        Msg := Outcome();
        Error(Msg);
    end;
}
