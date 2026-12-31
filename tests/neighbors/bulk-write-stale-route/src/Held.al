// One test per measured cell (local BC): "P" = BWS Plain (one statement), "S" = BWS Watched (row by row). The procedure
// name ends with the cell id.
codeunit 61010 "BWS Held Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Stale: Label 'Sorry, we just updated this page. Reopen it, and try again.', Locked = true;
        Changed: Label 'The changes to the ', Locked = true;

    local procedure NewPlain(Committed: Boolean)
    var
        P: Record "BWS Plain";
    begin
        P.DeleteAll();
        Commit();
        P.Id := 'a';
        P.Qty := 5;
        P.Insert();
        if Committed then
            Commit();
    end;

    local procedure NewWatched(Committed: Boolean)
    var
        W: Record "BWS Watched";
    begin
        W.DeleteAll();
        Commit();
        W.Id := 'a';
        W.Qty := 5;
        W.Insert();
        if Committed then
            Commit();
    end;

    local procedure BulkPlain()
    var
        B: Record "BWS Plain";
    begin
        B.SetRange(Id, 'a');
        B.ModifyAll(Qty, 7);
    end;

    local procedure BulkWatched()
    var
        B: Record "BWS Watched";
    begin
        B.SetRange(Id, 'a');
        B.ModifyAll(Qty, 7);
    end;

    local procedure Expect(Start: Text)
    begin
        if CopyStr(GetLastErrorText(), 1, StrLen(Start)) <> Start then
            Error('expected %1, got %2', Start, GetLastErrorText());
    end;

    [Test]
    procedure P_LockTable_Modify_L05()
    var
        V: Record "BWS Plain";
    begin
        NewPlain(true);
        V.LockTable();
        V.Get('a');
        BulkPlain();
        V.Qty := 9;
        V.Modify();
    end;

    [Test]
    procedure S_LockTable_Modify_L05()
    var
        V: Record "BWS Watched";
    begin
        NewWatched(true);
        V.LockTable();
        V.Get('a');
        BulkWatched();
        V.Qty := 9;
        V.Modify();
    end;

    [Test]
    procedure P_LockTable_Delete_L06()
    var
        V: Record "BWS Plain";
    begin
        NewPlain(true);
        V.LockTable();
        V.Get('a');
        BulkPlain();
        V.Delete();
    end;

    [Test]
    procedure S_LockTable_Delete_L06()
    var
        V: Record "BWS Watched";
    begin
        NewWatched(true);
        V.LockTable();
        V.Get('a');
        BulkWatched();
        V.Delete();
    end;

    [Test]
    procedure P_Inserted_LockTable_Modify_L07()
    var
        V: Record "BWS Plain";
    begin
        NewPlain(false);
        V.LockTable();
        V.Get('a');
        BulkPlain();
        V.Qty := 9;
        V.Modify();
    end;

    [Test]
    procedure P_Inserted_LockTableAfterGet_Modify_L11()
    var
        V: Record "BWS Plain";
    begin
        NewPlain(false);
        V.Get('a');
        V.LockTable();
        BulkPlain();
        V.Qty := 9;
        V.Modify();
    end;

    [Test]
    procedure P_UpdLock_Delete_L14()
    var
        V: Record "BWS Plain";
    begin
        NewPlain(true);
        V.ReadIsolation := IsolationLevel::UpdLock;
        V.Get('a');
        BulkPlain();
        V.Delete();
    end;

    [Test]
    procedure S_UpdLock_Delete_L14()
    var
        V: Record "BWS Watched";
    begin
        NewWatched(true);
        V.ReadIsolation := IsolationLevel::UpdLock;
        V.Get('a');
        BulkWatched();
        V.Delete();
    end;

    [Test]
    procedure P_RecordRefLock_Modify_L17()
    var
        V: Record "BWS Plain";
        Ref: RecordRef;
    begin
        NewPlain(true);
        Ref.Open(Database::"BWS Plain");
        Ref.LockTable();
        V.Get('a');
        BulkPlain();
        V.Qty := 9;
        V.Modify();
    end;

    [Test]
    procedure S_RecordRefLock_Modify_L17()
    var
        V: Record "BWS Watched";
        Ref: RecordRef;
    begin
        NewWatched(true);
        Ref.Open(Database::"BWS Watched");
        Ref.LockTable();
        V.Get('a');
        BulkWatched();
        V.Qty := 9;
        V.Modify();
    end;

    [Test]
    procedure P_RecordRefLock_Delete_L18()
    var
        V: Record "BWS Plain";
        Ref: RecordRef;
    begin
        NewPlain(true);
        Ref.Open(Database::"BWS Plain");
        Ref.LockTable();
        V.Get('a');
        BulkPlain();
        V.Delete();
    end;

    [Test]
    procedure S_RecordRefLock_Delete_L18()
    var
        V: Record "BWS Watched";
        Ref: RecordRef;
    begin
        NewWatched(true);
        Ref.Open(Database::"BWS Watched");
        Ref.LockTable();
        V.Get('a');
        BulkWatched();
        V.Delete();
    end;

    [Test]
    procedure P_Inserted_RecordRefLock_Modify_L19()
    var
        V: Record "BWS Plain";
        Ref: RecordRef;
    begin
        NewPlain(false);
        Ref.Open(Database::"BWS Plain");
        Ref.LockTable();
        V.Get('a');
        BulkPlain();
        V.Qty := 9;
        V.Modify();
    end;

    [Test]
    procedure P_OwnModify_Committed_Delete_R11()
    var
        V: Record "BWS Plain";
    begin
        NewPlain(true);
        V.Get('a');
        V.Qty := 6;
        V.Modify();
        Commit();
        BulkPlain();
        V.Delete();
    end;

    [Test]
    procedure S_OwnModify_Committed_Delete_R11()
    var
        V: Record "BWS Watched";
    begin
        NewWatched(true);
        V.Get('a');
        V.Qty := 6;
        V.Modify();
        Commit();
        BulkWatched();
        V.Delete();
    end;

    [Test]
    procedure S_UpdLock_Modify_L13()
    var
        V: Record "BWS Watched";
    begin
        NewWatched(true);
        V.ReadIsolation := IsolationLevel::UpdLock;
        V.Get('a');
        BulkWatched();
        V.Qty := 9;
        V.Modify();
    end;

    [Test]
    procedure S_Inserted_OwnModify_Committed_Modify_R14()
    var
        V: Record "BWS Watched";
    begin
        NewWatched(false);
        V.Get('a');
        V.Qty := 6;
        V.Modify();
        Commit();
        BulkWatched();
        V.Qty := 9;
        V.Modify();
    end;

    [Test]
    procedure S_Inserted_Committed_Modify_R15()
    var
        V: Record "BWS Watched";
    begin
        NewWatched(false);
        V.Get('a');
        Commit();
        BulkWatched();
        V.Qty := 9;
        V.Modify();
    end;

    [Test]
    procedure S_OwnModify_Committed_Modify_W14()
    var
        V: Record "BWS Watched";
    begin
        NewWatched(true);
        V.Get('a');
        V.Qty := 6;
        V.Modify();
        Commit();
        BulkWatched();
        V.Qty := 9;
        V.Modify();
    end;

    // The other lines of the rule.
    [Test]
    procedure P_OwnModify_Modify_W01()
    var
        V: Record "BWS Plain";
    begin
        NewPlain(true);
        V.Get('a');
        V.Qty := 6;
        V.Modify();
        BulkPlain();
        V.Qty := 9;
        asserterror V.Modify();
        Expect(Stale);
    end;

    [Test]
    procedure P_UpdLock_Modify_L13()
    var
        V: Record "BWS Plain";
    begin
        NewPlain(true);
        V.ReadIsolation := IsolationLevel::UpdLock;
        V.Get('a');
        BulkPlain();
        V.Qty := 9;
        asserterror V.Modify();
        Expect(Stale);
    end;

    [Test]
    procedure P_LockTableAfterGet_Modify_L09()
    var
        V: Record "BWS Plain";
    begin
        NewPlain(true);
        V.Get('a');
        V.LockTable();
        BulkPlain();
        V.Qty := 9;
        asserterror V.Modify();
        Expect(Stale);
    end;

    // Business Central's measured answer (corpus PR 3137, cell L02, watched table). The runner writes, as main does:
    // al-runner issue 12686.
    [Test]
    procedure S_NotHeld_Delete_L02()
    var
        V: Record "BWS Watched";
    begin
        NewWatched(true);
        V.Get('a');
        BulkWatched();
        asserterror V.Delete();
        Expect(Changed);
    end;

    [Test]
    procedure P_Held_NoWriteInTxn_Modify_R03()
    var
        V: Record "BWS Plain";
        O: Record "BWS Plain";
    begin
        NewPlain(true);
        V.Get('a');
        V.Qty := 6;
        V.Modify();
        Commit();
        O.Get('a');
        O.Qty := 8;
        O.Modify();
        Commit();
        V.Qty := 9;
        asserterror V.Modify();
        Expect(Changed);
    end;

    [Test]
    procedure S_Held_LockTableAfterCommit_Modify_Q03()
    var
        V: Record "BWS Watched";
        O: Record "BWS Watched";
    begin
        NewWatched(true);
        V.Get('a');
        V.Qty := 6;
        V.Modify();
        Commit();
        O.Get('a');
        O.Qty := 8;
        O.Modify();
        Commit();
        V.LockTable();
        V.Qty := 9;
        V.Modify();
    end;

    [Test]
    procedure P_DeleteAll_Modify_T04()
    var
        V: Record "BWS Plain";
        B: Record "BWS Plain";
    begin
        NewPlain(true);
        V.Get('a');
        B.DeleteAll();
        V.Qty := 9;
        asserterror V.Modify();
        if StrPos(GetLastErrorText(), 'does not exist') = 0 then
            Error('got %1', GetLastErrorText());
    end;

    [Test]
    procedure P_ModifyAll_OtherWrite_Modify_X19()
    var
        V: Record "BWS Plain";
        O: Record "BWS Plain";
    begin
        NewPlain(true);
        V.Get('a');
        BulkPlain();
        O.Get('a');
        O.Qty := 8;
        O.Modify();
        V.Qty := 9;
        asserterror V.Modify();
        Expect(Changed);
    end;

    [Test]
    procedure P_Inserted_ModifyAll_OtherWrite_Modify_X22()
    var
        V: Record "BWS Plain";
        O: Record "BWS Plain";
    begin
        NewPlain(false);
        V.Get('a');
        BulkPlain();
        O.Get('a');
        O.Qty := 8;
        O.Modify();
        V.Qty := 9;
        V.Modify();
    end;

    [Test]
    procedure P_UpdLock_Committed_Modify_R29()
    var
        V: Record "BWS Plain";
    begin
        NewPlain(true);
        V.ReadIsolation := IsolationLevel::UpdLock;
        V.Get('a');
        BulkPlain();
        Commit();
        V.Qty := 9;
        asserterror V.Modify();
        Expect(Stale);
    end;

    // Cell L13: the variable's own UpdLock, also assigned before the last Commit.
    [Test]
    procedure P_UpdLockAssignedBeforeCommit_Modify_L13()
    var
        V: Record "BWS Plain";
    begin
        NewPlain(true);
        V.ReadIsolation := IsolationLevel::UpdLock;
        Commit();
        V.Get('a');
        BulkPlain();
        V.Qty := 9;
        asserterror V.Modify();
        Expect(Stale);
    end;

    // No cell: a ReadIsolation lock of another variable. Main's answer stays.
    [Test]
    procedure P_OtherVariableUpdLock_Modify()
    var
        V: Record "BWS Plain";
        L: Record "BWS Plain";
    begin
        NewPlain(true);
        L.ReadIsolation := IsolationLevel::UpdLock;
        L.Get('a');
        V.Get('a');
        BulkPlain();
        V.Qty := 9;
        V.Modify();
    end;
}
