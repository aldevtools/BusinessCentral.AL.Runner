// The shapes next to the ones corpus PR 1858 measures for LockTable (record/crud/RcLockTableWaitShapes.al). Head serves the
// measured shapes through the assumptions record-locktable-true-true and locktable-in-used-try; a test named _KeepsMain is a
// shape PR 1858 does not measure, where head keeps main's answer (a refusal, or main's value).
using NlwLock.Space;

codeunit 50594 "NLW Neighbors"
{
    Subtype = Test;

    var
        T: Codeunit "NLW Tries";

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got <%1>, want <%2>', Got, Want);
    end;

    local procedure Wait(TableName: Text): Text
    begin
        exit('The request to lock the ' + TableName + ' table with a Wait parameter of FALSE is not supported.');
    end;

    local procedure Expected(): Text
    begin
        exit(Wait('NLW Row') + '|AL:LockTableBadParm');
    end;

    // Outside a TryFunction: literal arguments.
    [Test]
    procedure TrueTrue_Literal()
    var
        Row: Record "NLW Row";
    begin
        asserterror Row.LockTable(true, true);
        Check(GetLastErrorText() + '|' + GetLastErrorCode(), Expected());
    end;

    // Boolean variables (Variables_Norm).
    [Test]
    procedure TrueTrue_BooleanVariables()
    var
        Row: Record "NLW Row";
        W: Boolean;
        V: Boolean;
    begin
        W := true;
        V := true;
        asserterror Row.LockTable(W, V);
        Check(GetLastErrorText() + '|' + GetLastErrorCode(), Expected());
    end;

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

    // Caught by Codeunit.Run (Table_Norm `rec run`).
    [Test]
    procedure TrueTrue_CodeunitRunCaught()
    begin
        ClearLastError();
        if Codeunit.Run(Codeunit::"NLW Locker") then
            Error('no error');
        Check(GetLastErrorText() + '|' + GetLastErrorCode(), Expected());
    end;

    // Tables: namespace (Table_Spaced), table extension (Table_Ext), dependency app (Table_Cust, Table_Currency),
    // TableType = Temporary (Table_TempType), platform table Company (Table_Company).
    [Test]
    procedure TrueTrue_NamespacedTable()
    var
        Row: Record "NLW Spaced";
    begin
        asserterror Row.LockTable(true, true);
        Check(GetLastErrorText(), Wait('NLW Spaced'));
    end;

    [Test]
    procedure TrueTrue_ExtendedTable()
    var
        Row: Record "NLW Extended";
    begin
        asserterror Row.LockTable(true, true);
        Check(GetLastErrorText(), Wait('NLW Extended'));
    end;

    [Test]
    procedure TrueTrue_DependencyTable()
    var
        Row: Record "NLW Dep Row";
    begin
        asserterror Row.LockTable(true, true);
        Check(GetLastErrorText(), Wait('NLW Dep Row'));
    end;

    [Test]
    procedure TrueTrue_TableTypeTemporary()
    var
        Row: Record "NLW Temp Type";
    begin
        asserterror Row.LockTable(true, true);
        Check(GetLastErrorText(), Wait('NLW Temp Type'));
    end;

    [Test]
    procedure TrueTrue_PlatformTable()
    var
        Row: Record Company;
    begin
        asserterror Row.LockTable(true, true);
        Check(GetLastErrorText(), Wait('Company'));
    end;

    // A TryFunction called as a statement does not trap it (Direct_TryFunction_Forms `direct as statement`).
    [Test]
    procedure TrueTrue_InTryFunctionStatement()
    begin
        asserterror T.TryLock(4);
        Check(GetLastErrorText() + '|' + GetLastErrorCode(), Expected());
    end;

    // Inside a TryFunction whose result is used, on a table that is not temporary: TryFunctionWrite for every form
    // (Table_Norm `rec try`, Direct_TryFunction_Forms).
    [Test]
    procedure TrueTrue_InUsedTryFunction()
    begin
        asserterror if T.TryLock(4) then;
        Check(GetLastErrorCode(), 'TryFunctionWrite');
    end;

    [Test]
    procedure NoArgument_InUsedTryFunction()
    begin
        asserterror if T.TryLock(1) then;
        Check(GetLastErrorCode(), 'TryFunctionWrite');
    end;

    [Test]
    procedure False_InUsedTryFunction()
    begin
        asserterror if T.TryLock(3) then;
        Check(GetLastErrorCode(), 'TryFunctionWrite');
    end;

    [Test]
    procedure RecordRef_NoArgument_InUsedTryFunction()
    begin
        asserterror if T.TryLockRef(1) then;
        Check(GetLastErrorCode(), 'TryFunctionWrite');
    end;

    [Test]
    procedure RecordRef_TrueTrue_InUsedTryFunction()
    begin
        asserterror if T.TryLockRef(4) then;
        Check(GetLastErrorCode(), 'TryFunctionWrite');
    end;

    // The try reaches the call through another codeunit (Table_Norm `rec try`: TryLck calls LT RcLWS Disp).
    [Test]
    procedure NoArgument_InUsedTryFunction_OtherCodeunit()
    begin
        asserterror if T.TryLockElsewhere() then;
        Check(GetLastErrorCode(), 'TryFunctionWrite');
    end;

    [Test]
    procedure DependencyTable_InUsedTryFunction()
    begin
        asserterror if T.TryLockDep() then;
        Check(GetLastErrorCode(), 'TryFunctionWrite');
    end;

    // On a temporary record or a TableType = Temporary table the try returns false with the wait text
    // (Table_NormTempVar, Table_TempType `rec try`), and the forms without Wait = false return true.
    [Test]
    procedure TrueTrue_InUsedTryFunction_TemporaryRecord()
    begin
        ClearLastError();
        if T.TryLockTemp(4) then
            Error('no error');
        Check(GetLastErrorText(), Wait('NLW Row'));
    end;

    [Test]
    procedure TrueTrue_InUsedTryFunction_TableTypeTemporary()
    begin
        ClearLastError();
        if T.TryLockTempType() then
            Error('no error');
        Check(GetLastErrorText(), Wait('NLW Temp Type'));
    end;
}

// The shapes where head gives main's answer: the forms that raise nothing, the pinned Wait = false forms, and the shapes
// PR 1858 does not measure (_KeepsMain). A codeunit of their own, so that no refusal on main flags them.
codeunit 50604 "NLW Kept"
{
    Subtype = Test;

    var
        T: Codeunit "NLW Tries";

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got <%1>, want <%2>', Got, Want);
    end;

    local procedure Wait(TableName: Text): Text
    begin
        exit('The request to lock the ' + TableName + ' table with a Wait parameter of FALSE is not supported.');
    end;

    local procedure Expected(): Text
    begin
        exit(Wait('NLW Row') + '|AL:LockTableBadParm');
    end;

    [Test]
    procedure NoArgument_InTryFunctionStatement()
    begin
        T.TryLock(1);
    end;

    [Test]
    procedure NoArgument_InUsedTryFunction_TemporaryRecord()
    begin
        if not T.TryLockTemp(1) then
            Error('try false');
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

    [Test]
    procedure RecordRef_TrueTrue_InTryFunctionStatement()
    begin
        asserterror T.TryLockRef(4);
        Check(GetLastErrorText() + '|' + GetLastErrorCode(), Expected());
    end;

    // Not measured by PR 1858: head keeps main's answer.
    // A table that states TableType = Normal.
    [Test]
    procedure TrueTrue_NormalTableType_KeepsMain()
    var
        Row: Record "NLW Normal Type";
    begin
        asserterror Row.LockTable(true, true);
        Check(GetLastErrorText(), Wait('NLW Normal Type'));
    end;

    // A platform table other than Integer, Date and Company.
    [Test]
    procedure TrueTrue_OtherPlatformTable_KeepsMain()
    var
        Row: Record "Field";
    begin
        asserterror Row.LockTable(true, true);
        Check(GetLastErrorText(), Wait('Field'));
    end;

    [Test]
    procedure NoArgument_InUsedTryFunction_OtherPlatformTable_KeepsMain()
    begin
        if not T.TryLockField() then
            Error('try false');
    end;

    // A temporary record of a TableType = CRM table (PR 1858 measures CRM only through its connection).
    [Test]
    procedure TrueTrue_CrmTemporary_KeepsMain()
    var
        Row: Record "NLW Crm" temporary;
    begin
        asserterror Row.LockTable(true, true);
        Check(GetLastErrorText(), Wait('NLW Crm'));
    end;

    // A CRM table with no registered connection: the connection error (main's answer; Table_Crm measures it).
    [Test]
    procedure TrueTrue_Crm_KeepsMain()
    var
        Row: Record "NLW Crm";
    begin
        asserterror Row.LockTable(true, true);
        Check(GetLastErrorCode(), 'Argument');
    end;

    // A used TryFunction inside the OnRun of a Codeunit.Run.
    [Test]
    procedure NoArgument_InUsedTryInsideCodeunitRun_KeepsMain()
    begin
        if not Codeunit.Run(Codeunit::"NLW Try In Run") then
            Error('run false: %1', GetLastErrorCode());
    end;

    // A Codeunit.Run that the used TryFunction starts.
    [Test]
    procedure NoArgument_InCodeunitRunInsideUsedTry_KeepsMain()
    begin
        if not T.TryRunNoArgLocker() then
            Error('try false: %1', GetLastErrorCode());
    end;

    // TransactionModel AutoRollback.
    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure NoArgument_InUsedTryAutoRollback_KeepsMain()
    begin
        if not T.TryLock(1) then
            Error('try false: %1', GetLastErrorCode());
    end;

    // A used TryFunction that starts inside an open write transaction (an Insert ran before it): PR 1858 runs every
    // `try` row with no write transaction open.
    [Test]
    procedure NoArgument_InUsedTry_AfterInsert_KeepsMain()
    var
        Row: Record "NLW Row";
    begin
        Row.K := 101;
        Row.Insert();
        if not T.TryLock(1) then
            Error('try false: %1', GetLastErrorCode());
    end;

    [Test]
    procedure False_InUsedTry_AfterInsert_KeepsMain()
    var
        Row: Record "NLW Row";
    begin
        Row.K := 102;
        Row.Insert();
        ClearLastError();
        if T.TryLock(3) then
            Error('no error');
        Check(GetLastErrorText() + '|' + GetLastErrorCode(), Expected());
    end;

    [Test]
    procedure RecordRef_NoArgument_InUsedTry_AfterInsert_KeepsMain()
    var
        Row: Record "NLW Row";
    begin
        Row.K := 103;
        Row.Insert();
        if not T.TryLockRef(1) then
            Error('try false: %1', GetLastErrorCode());
    end;

    // A locking read (UpdLock set, Commit, then Get) before the used TryFunction: PR 1858 runs every `try` row with no
    // read under a locking ReadIsolation first.
    [Test]
    procedure NoArgument_InUsedTry_AfterLockingReadGet_KeepsMain()
    var
        Row: Record "NLW Row";
    begin
        Row.K := 104;
        Row.ReadIsolation := IsolationLevel::UpdLock;
        Row.Insert();
        Commit();
        Row.Get(104);
        if not T.TryLock(1) then
            Error('try false: %1', GetLastErrorCode());
    end;

    [Test]
    procedure RecordRef_NoArgument_InUsedTry_AfterLockingReadGet_KeepsMain()
    var
        Row: Record "NLW Row";
    begin
        Row.K := 105;
        Row.ReadIsolation := IsolationLevel::UpdLock;
        Row.Insert();
        Commit();
        Row.Get(105);
        if not T.TryLockRef(1) then
            Error('try false: %1', GetLastErrorCode());
    end;

    // A RecordRef with a ReadIsolation set: PR 1858 locks a fresh RecordRef in its `ref try` rows.
    [Test]
    procedure RecordRef_NoArgument_InUsedTry_ReadIsolationSet_KeepsMain()
    begin
        if not T.TryLockRefIsolated(1) then
            Error('try false: %1', GetLastErrorCode());
    end;

    [Test]
    procedure RecordRef_False_InUsedTry_ReadIsolationSet_KeepsMain()
    begin
        ClearLastError();
        if T.TryLockRefIsolated(3) then
            Error('no error');
        Check(GetLastErrorText() + '|' + GetLastErrorCode(), Expected());
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoRollback)]
    procedure TrueTrue_InUsedTryAutoRollback_KeepsMain()
    begin
        ClearLastError();
        if T.TryLock(4) then
            Error('no error');
        Check(GetLastErrorText() + '|' + GetLastErrorCode(), Expected());
    end;
}

// The TryFunctions of the tests, called from the test codeunits (as Direct_TryFunction_Forms calls LT RcLWS Disp).
codeunit 50605 "NLW Tries"
{
    [TryFunction]
    procedure TryLock(Arm: Integer)
    var
        Row: Record "NLW Row";
    begin
        case Arm of
            1: Row.LockTable();
            3: Row.LockTable(false);
            4: Row.LockTable(true, true);
        end;
    end;

    [TryFunction]
    procedure TryLockRef(Arm: Integer)
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"NLW Row");
        case Arm of
            1: Ref.LockTable();
            4: Ref.LockTable(true, true);
        end;
    end;

    [TryFunction]
    procedure TryLockRefIsolated(Arm: Integer)
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"NLW Row");
        Ref.ReadIsolation := IsolationLevel::ReadCommitted;
        case Arm of
            1: Ref.LockTable();
            3: Ref.LockTable(false);
        end;
    end;

    [TryFunction]
    procedure TryLockElsewhere()
    var
        Other: Codeunit "NLW Other Locker";
    begin
        Other.Lock();
    end;

    [TryFunction]
    procedure TryLockDep()
    var
        Row: Record "NLW Dep Row";
    begin
        Row.LockTable();
    end;

    [TryFunction]
    procedure TryLockTemp(Arm: Integer)
    var
        Row: Record "NLW Row" temporary;
    begin
        case Arm of
            1: Row.LockTable();
            4: Row.LockTable(true, true);
        end;
    end;

    [TryFunction]
    procedure TryLockTempType()
    var
        Row: Record "NLW Temp Type";
    begin
        Row.LockTable(true, true);
    end;

    [TryFunction]
    procedure TryLockField()
    var
        Row: Record "Field";
    begin
        Row.LockTable();
    end;

    [TryFunction]
    procedure TryRunNoArgLocker()
    begin
        Codeunit.Run(Codeunit::"NLW NoArg Locker");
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

codeunit 50601 "NLW Other Locker"
{
    procedure Lock()
    var
        Row: Record "NLW Row";
    begin
        Row.LockTable();
    end;
}

codeunit 50602 "NLW NoArg Locker"
{
    trigger OnRun()
    var
        Row: Record "NLW Row";
    begin
        Row.LockTable();
    end;
}

codeunit 50603 "NLW Try In Run"
{
    trigger OnRun()
    begin
        if TryLock() then;
    end;

    [TryFunction]
    local procedure TryLock()
    var
        Row: Record "NLW Row";
    begin
        Row.LockTable();
    end;
}
