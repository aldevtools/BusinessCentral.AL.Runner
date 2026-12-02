// One fact flipped per test from the shape corpus PR 1858 measures for Record.LockTable(true, true): a table declared in
// an app with no TableType property, outside any TryFunction. Head serves the measured shape through the assumption
// record-locktable-true-true and keeps main's answer (a refusal, or main's value) for the rest.
table 50592 "NLW Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; K; Integer) { }
    }

    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

table 50593 "NLW Temp Type"
{
    DataClassification = SystemMetadata;
    TableType = Temporary;

    fields
    {
        field(1; K; Integer) { }
    }

    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

codeunit 50594 "NLW Neighbors"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got <%1>, want <%2>', Got, Want);
    end;

    local procedure Expected(): Text
    begin
        exit('The request to lock the NLW Row table with a Wait parameter of FALSE is not supported.|AL:LockTableBadParm');
    end;

    // The measured shape, literal arguments: served.
    [Test]
    procedure TrueTrue_Literal()
    var
        Row: Record "NLW Row";
    begin
        asserterror Row.LockTable(true, true);
        Check(GetLastErrorText() + '|' + GetLastErrorCode(), Expected());
    end;

    // The arguments as Boolean variables: the call gets the same values.
    [Test]
    procedure TrueTrue_BooleanVariables()
    var
        Row: Record "NLW Row";
        Wait: Boolean;
        VersionCheck: Boolean;
    begin
        Wait := true;
        VersionCheck := true;
        asserterror Row.LockTable(Wait, VersionCheck);
        Check(GetLastErrorText() + '|' + GetLastErrorCode(), Expected());
    end;

    // The record passed by var into a procedure that locks it.
    [Test]
    procedure TrueTrue_VarParameter()
    var
        Row: Record "NLW Row";
    begin
        asserterror LockByVar(Row);
        Check(GetLastErrorText() + '|' + GetLastErrorCode(), Expected());
    end;

    local procedure LockByVar(var Row: Record "NLW Row")
    begin
        Row.LockTable(true, true);
    end;

    // Not caught: the test fails with the error.
    [Test]
    procedure TrueTrue_Uncaught()
    var
        Row: Record "NLW Row";
    begin
        Row.LockTable(true, true);
    end;

    // Caught by a Codeunit.Run whose result is used, not by asserterror.
    [Test]
    procedure TrueTrue_CodeunitRunCaught()
    begin
        ClearLastError();
        if Codeunit.Run(Codeunit::"NLW Locker") then
            Error('no error');
        Check(GetLastErrorText() + '|' + GetLastErrorCode(), Expected());
    end;

    // Inside a TryFunction whose result is used: not measured (BC rejects LockTable there), refused on both.
    [Test]
    procedure TrueTrue_InUsedTryFunction()
    begin
        if TryLock() then
            Error('no error');
        Check(GetLastErrorText() + '|' + GetLastErrorCode(), Expected());
    end;

    // Inside a TryFunction called as a statement: not measured, refused on both.
    [Test]
    procedure TrueTrue_InTryFunctionStatement()
    begin
        asserterror TryLock();
        Check(GetLastErrorText() + '|' + GetLastErrorCode(), Expected());
    end;

    [TryFunction]
    local procedure TryLock()
    var
        Row: Record "NLW Row";
    begin
        Row.LockTable(true, true);
    end;

    // A table with TableType = Temporary: not measured, refused on both.
    [Test]
    procedure TrueTrue_TableTypeTemporary()
    var
        Row: Record "NLW Temp Type";
    begin
        asserterror Row.LockTable(true, true);
        Check(GetLastErrorText(), 'The request to lock the NLW Temp Type table with a Wait parameter of FALSE is not supported.');
    end;

    // A platform table: not measured, refused on both.
    [Test]
    procedure TrueTrue_PlatformTable()
    var
        Row: Record Company;
    begin
        asserterror Row.LockTable(true, true);
        Check(GetLastErrorText(), 'The request to lock the Company table with a Wait parameter of FALSE is not supported.');
    end;

    // The forms that raise nothing, and Wait = false (pinned): main's answer on both.
    [Test]
    procedure TrueFalse_NoError()
    var
        Row: Record "NLW Row";
    begin
        Row.LockTable(true, false);
        Row.LockTable(true);
        Row.LockTable();
    end;

    [Test]
    procedure FalseTrue_Raises()
    var
        Row: Record "NLW Row";
    begin
        asserterror Row.LockTable(false, true);
        Check(GetLastErrorText() + '|' + GetLastErrorCode(), Expected());
    end;

    // RecordRef (true, true) inside a TryFunction statement: the RecordRef form is pinned, main's answer on both.
    [Test]
    procedure RecordRef_TrueTrue_InTryFunctionStatement()
    begin
        asserterror TryLockRef();
        Check(GetLastErrorText() + '|' + GetLastErrorCode(), Expected());
    end;

    [TryFunction]
    local procedure TryLockRef()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"NLW Row");
        Ref.LockTable(true, true);
    end;
}

codeunit 50595 "NLW Locker"
{
    trigger OnRun()
    var
        Row: Record "NLW Row";
    begin
        Row.LockTable(true, true);
    end;
}
