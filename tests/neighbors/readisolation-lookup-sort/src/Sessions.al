// A lock taken under a lookup key and a second session. No cell measures a second session beside a lock, so the start is
// refused while the lock is held, under the lookup key as under the primary key. After a Commit the session starts.
codeunit 76011 "RIN Session Worker"
{
    trigger OnRun()
    begin
    end;
}

codeunit 76012 "RIN Session Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure LookupKey_LockTable_StartSession()
    begin
        LockAndStart(true, 'LockTable', false);
    end;

    [Test]
    procedure LookupKey_UpdLockRead_StartSession()
    begin
        LockAndStart(true, 'UpdLock', false);
    end;

    [Test]
    procedure LookupKey_RepeatableRead_StartSession()
    begin
        LockAndStart(true, 'RepeatableRead', false);
    end;

    [Test]
    procedure LookupKey_FindSetForUpdate_StartSession()
    begin
        LockAndStart(true, 'FindSet', false);
    end;

    [Test]
    procedure PrimaryKey_LockTable_StartSession()
    begin
        LockAndStart(false, 'LockTable', false);
    end;

    [Test]
    procedure PrimaryKey_UpdLockRead_StartSession()
    begin
        LockAndStart(false, 'UpdLock', false);
    end;

    [Test]
    procedure PrimaryKey_RepeatableRead_StartSession()
    begin
        LockAndStart(false, 'RepeatableRead', false);
    end;

    [Test]
    procedure PrimaryKey_FindSetForUpdate_StartSession()
    begin
        LockAndStart(false, 'FindSet', false);
    end;

    [Test]
    procedure LookupKey_LockTable_Commit_StartSession()
    begin
        LockAndStart(true, 'LockTable', true);
    end;

    [Test]
    procedure LookupKey_UpdLockRead_Commit_StartSession()
    begin
        LockAndStart(true, 'UpdLock', true);
    end;

    local procedure LockAndStart(OnLookupKey: Boolean; Way: Text; CommitFirst: Boolean)
    var
        Line: Record "RIN Line";
        SessionId: Integer;
    begin
        if not Line.Get('S', 10000) then begin
            Line."Document No." := 'S';
            Line."Line No." := 10000;
            Line.Insert();
        end;
        Commit();
        if OnLookupKey then
            Line.SetCurrentKey("Posting Date", "Document No.", "Line No.");
        case Way of
            'LockTable':
                Line.LockTable();
            'UpdLock':
                Line.ReadIsolation := IsolationLevel::UpdLock;
            'RepeatableRead':
                Line.ReadIsolation := IsolationLevel::RepeatableRead;
        end;
        if Way = 'FindSet' then
            Line.FindSet(true)
        else
            Line.FindLast();
        if CommitFirst then
            Commit();
        if not StartSession(SessionId, Codeunit::"RIN Session Worker") then
            Error('no session');
    end;
}
