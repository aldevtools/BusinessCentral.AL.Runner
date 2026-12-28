// An isolation set in a transaction that has ended keeps main's answer, whatever else locks afterwards.
codeunit 60114 "NB Old Then LockTable"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure IsolationBeforeCommitThenLockTable()
    var
        Row: Record "NB Row";
        R: Record "NB Row";
        S: Record "NB Side";
        H: Codeunit "NB Help";
    begin
        H.MakeStale(Row);
        R.ReadIsolation := IsolationLevel::UpdLock;
        Commit();
        S.LockTable();
        R.Get('B');
        H.Finish(Row, 'DB:RecordChanged');
    end;
}

codeunit 60115 "NB Old Then Isolation"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure IsolationBeforeCommitThenOtherIsolation()
    var
        Row: Record "NB Row";
        R: Record "NB Row";
        R2: Record "NB Row";
        H: Codeunit "NB Help";
    begin
        H.MakeStale(Row);
        R.ReadIsolation := IsolationLevel::UpdLock;
        Commit();
        R2.ReadIsolation := IsolationLevel::UpdLock;
        R.Get('B');
        H.Finish(Row, 'DB:RecordChanged');
    end;
}

codeunit 60116 "NB Old Then Rollback"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure IsolationBeforeRollbackThenLockTable()
    var
        Row: Record "NB Row";
        R: Record "NB Row";
        S: Record "NB Side";
        H: Codeunit "NB Help";
    begin
        H.MakeStale(Row);
        R.ReadIsolation := IsolationLevel::UpdLock;
        asserterror Error('rolled back');
        S.LockTable();
        R.Get('B');
        H.Finish(Row, 'DB:RecordChanged');
    end;
}

codeunit 60117 "NB Old Then Copy"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CopyOfAnIsolationSetBeforeCommit()
    var
        Row: Record "NB Row";
        R: Record "NB Row";
        C: Record "NB Row";
        S: Record "NB Side";
        H: Codeunit "NB Help";
    begin
        H.MakeStale(Row);
        R.ReadIsolation := IsolationLevel::UpdLock;
        Commit();
        S.LockTable();
        C.Copy(R);
        C.Get('B');
        H.Finish(Row, 'DB:RecordChanged');
    end;
}
