table 50100 "NB Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Total; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = sum("NB Line".Qty where(RowId = field(Id)));
        }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
        key(N; Name) { }
    }
}

codeunit 50101 "NB Noop"
{
    trigger OnRun()
    begin
    end;
}

codeunit 50100 "NB FindSet Isolation Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure PlainFindSet()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet();
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure FindSetFalse()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(false);
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure FindSetTrue()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure FindSetTrueThenNext()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        R.Next();
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure FindSetTrueTrue()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true, true);
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure FindSetTrueFalse()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true, false);
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure FindSetFalseTrue()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(false, true);
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure FindSetFalseFalse()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(false, false);
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure FindSetTrueEmptyBoolean()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.SetRange(Id, 99);
        if not R.FindSet(true) then
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure FindSetTrueEmptyError()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.SetRange(Id, 99);
        asserterror R.FindSet(true);
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure SetReadUncommittedThenFindSetTrue()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.ReadIsolation := IsolationLevel::ReadUncommitted;
        R.FindSet(true);
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure SetReadCommittedThenFindSetTrue()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.ReadIsolation := IsolationLevel::ReadCommitted;
        R.FindSet(true);
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure SetRepeatableReadThenFindSetTrue()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.ReadIsolation := IsolationLevel::RepeatableRead;
        R.FindSet(true);
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure SetUpdLockThenFindSetTrue()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.ReadIsolation := IsolationLevel::UpdLock;
        R.FindSet(true);
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure SetReadCommittedThenFindSet()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.ReadIsolation := IsolationLevel::ReadCommitted;
        R.FindSet();
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'ReadCommitted');
    end;

    [Test]
    procedure FindSetTrueThenSetReadCommitted()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        R.ReadIsolation := IsolationLevel::ReadCommitted;
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'ReadCommitted');
    end;

    [Test]
    procedure FindSetTrueThenSetDefault()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        R.ReadIsolation := IsolationLevel::Default;
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure FindSetTrueThenFindSetFalse()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        R.FindSet(false);
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure FindSetTrueThenFindSet()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        R.FindSet();
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure FindSetTrueThenFindFirst()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        R.FindFirst();
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure FindSetTrueThenGet()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        R.Get(2);
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure FindSetTrueThenReset()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        R.Reset();
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure FindSetTrueThenInit()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        R.Init();
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure FindSetTrueThenClear()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        Clear(R);
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure FindSetTrueThenLockTable()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        R.LockTable();
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure FindSetTrueThenSetRange()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        R.SetRange(Id, 1);
        R.SetCurrentKey(Name);
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure FindSetTrueCopyTarget()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        Other.Copy(R);
        Obs := Format(Other.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure FindSetTrueAssignTarget()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        Other := R;
        Obs := Format(Other.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure FindSetTrueTransferFieldsTarget()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        Other.TransferFields(R);
        Obs := Format(Other.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure FindSetTrueByValue()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        Obs := ByValue(R) + ' caller=' + Format(R.ReadIsolation());
        Check(Obs, 'Default caller=UpdLock');
    end;

    [Test]
    procedure FindSetTrueByVar()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        Obs := ByVar(R);
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure CalleeFindSetTrueByValue()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        Obs := FindByValue(R) + ' caller=' + Format(R.ReadIsolation());
        Check(Obs, 'UpdLock caller=Default');
    end;

    [Test]
    procedure CalleeFindSetTrueByVar()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        Obs := FindByVar(R) + ' caller=' + Format(R.ReadIsolation());
        Check(Obs, 'UpdLock caller=UpdLock');
    end;

    [Test]
    procedure LockTableThenFindSet()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.LockTable();
        R.FindSet();
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure LockTableThenFindSetTrue()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.LockTable();
        R.FindSet(true);
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure LockTableThenFindFirst()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.LockTable();
        R.FindFirst();
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure LockTableThenFindDash()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.LockTable();
        R.Find('-');
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure LoadFieldsFindSetTrue()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.SetLoadFields(Name);
        R.FindSet(true);
        Obs := Format(R.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure TemporaryFindSetTrue()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        Temp.Id := 1;
        Temp.Insert();
        Temp.FindSet(true);
        Obs := Format(Temp.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure TemporaryFindSetTrueTrue()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        Temp.Id := 1;
        Temp.Insert();
        Temp.FindSet(true, true);
        Obs := Format(Temp.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure TemporarySetReadCommittedFindSetTrue()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        Temp.Id := 1;
        Temp.Insert();
        Temp.ReadIsolation := IsolationLevel::ReadCommitted;
        Temp.FindSet(true);
        Obs := Format(Temp.ReadIsolation());
        Check(Obs, 'ReadCommitted');
    end;

    [Test]
    procedure RecordRefFindSetTrue()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure RecordRefFindSet()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet();
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'Default');
    end;

    [Test]
    procedure RecordRefFindSetTrueTrue()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true, true);
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure GetTableAfterFindSetTrue()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        RecRef.GetTable(R);
        Obs := Format(RecRef.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure SetTableAfterRecordRefFindSetTrue()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        RecRef.SetTable(Other);
        Obs := Format(Other.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    procedure RecordRefDuplicateAfterFindSetTrue()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        RecRef.Open(Database::"NB Row");
        RecRef.FindSet(true);
        Dup := RecRef.Duplicate();
        Obs := Format(Dup.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    procedure WriteTxAfterFindSetTrue()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        Commit();
        R.FindSet(true);
        Obs := Format(Database.IsInWriteTransaction()) + ' ' + Format(R.ReadIsolation());
        Check(Obs, 'Yes UpdLock');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    procedure WriteTxFindSetTrueCommitFindSet()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        Commit();
        R.FindSet();
        Obs := Format(Database.IsInWriteTransaction()) + ' ' + Format(R.ReadIsolation());
        Check(Obs, 'No UpdLock');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    procedure WriteTxFindSetTrueCommitFindFirst()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        Commit();
        R.FindFirst();
        Obs := Format(Database.IsInWriteTransaction()) + ' ' + Format(R.ReadIsolation());
        Check(Obs, 'No UpdLock');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    procedure WriteTxFindSetTrueCommitGet()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        Commit();
        R.Get(2);
        Obs := Format(Database.IsInWriteTransaction()) + ' ' + Format(R.ReadIsolation());
        Check(Obs, 'No UpdLock');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    procedure GuardedRunAfterFindSetTrueCommitFindSet()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        Commit();
        R.FindSet();
        if Codeunit.Run(Codeunit::"NB Noop") then Obs := 'ran' else Obs := 'no:' + GetLastErrorText();
        Check(Obs, 'ran');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    procedure WriteTxSetUpdLockCommitFindSet()
    var
        R: Record "NB Row";
        Other: Record "NB Row";
        Temp: Record "NB Row" temporary;
        RecRef: RecordRef;
        Dup: RecordRef;
        Obs: Text;
    begin
        Seed();
        R.ReadIsolation := IsolationLevel::UpdLock;
        Commit();
        R.FindSet();
        Obs := Format(Database.IsInWriteTransaction()) + ' ' + Format(R.ReadIsolation());
        Check(Obs, 'No UpdLock');
    end;

    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    procedure AssignUpdLockAfterFindSetTrueCommit()
    var
        R: Record "NB Row";
        Temp: Record "NB Row" temporary;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        Commit();
        R.ReadIsolation := IsolationLevel::UpdLock;
        Obs := Format(Database.IsInWriteTransaction());
        Check(Obs, 'No');
    end;

    [Test]
    procedure CopyToTemporaryAfterFindSetTrue()
    var
        R: Record "NB Row";
        Temp: Record "NB Row" temporary;
        Obs: Text;
    begin
        Seed();
        R.FindSet(true);
        Temp.Copy(R);
        Obs := Format(Temp.ReadIsolation());
        Check(Obs, 'UpdLock');
    end;

    local procedure Seed()
    var
        R: Record "NB Row";
        i: Integer;
    begin
        R.DeleteAll();
        for i := 1 to 3 do begin
            R.Id := i;
            R.Name := Format(4 - i);
            R.Insert();
        end;
    end;

    local procedure ByValue(X: Record "NB Row"): Text
    begin
        exit(Format(X.ReadIsolation()));
    end;

    local procedure ByVar(var X: Record "NB Row"): Text
    begin
        exit(Format(X.ReadIsolation()));
    end;

    local procedure FindByValue(X: Record "NB Row"): Text
    begin
        X.FindSet(true);
        exit(Format(X.ReadIsolation()));
    end;

    local procedure FindByVar(var X: Record "NB Row"): Text
    begin
        X.FindSet(true);
        exit(Format(X.ReadIsolation()));
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('OBS {%1} expected {%2}', Actual, Expected);
    end;
}
