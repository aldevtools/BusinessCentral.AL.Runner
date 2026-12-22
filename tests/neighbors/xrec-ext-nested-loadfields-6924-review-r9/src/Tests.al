codeunit 53210 "NR9 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NR9 Log";
        Sub: Codeunit "NR9 Sub";

    local procedure Start(S1: Text; S2: Text)
    var
        Row: Record "NR9 Row";
    begin
        Row.DeleteAll(false);
        Put('A');
        Put('B');
        Put('C');
        Log.Reset(S1, S2);
        Commit();
        if UnbindSubscription(Sub) then;
        BindSubscription(Sub);
    end;

    local procedure Put(K: Code[20])
    var
        Row: Record "NR9 Row";
    begin
        Row.K := K;
        Row.V := 'stored' + K;
        Row.Insert(false);
    end;

    // The outcome both binaries must agree on unless the row has an entry: the rows as they are, and the xRec text.
    local procedure Done()
    var
        Row: Record "NR9 Row";
        T: Text;
    begin
        if Row.FindSet() then
            repeat
                T += Row.K + '=' + Row.V + ' ';
            until Row.Next() = 0;
        Error('rows: %1 read: %2', T, Log.GetText());
    end;

    // The error of the statement or of Done, and what the log saw: whether the statement returned before the error.
    local procedure Outcome()
    begin
        Error('%1 || %2', GetLastErrorText(), Log.GetText());
    end;

    local procedure ModifyA()
    var
        Row: Record "NR9 Row";
    begin
        Row.Get('A');
        Row.V := 'outer';
        Row.Modify(true);
        Log.SetText('statement returned');
        Done();
    end;

    local procedure InsertNew()
    var
        Row: Record "NR9 Row";
    begin
        Row.K := 'NEW';
        Row.V := 'buf';
        Row.Insert(true);
        Log.SetText('statement returned');
        Done();
    end;

    // Finding 1: the row version. Control: the nested Modify(true) alone.
    [Test]
    procedure Modify_NestedModifySame()
    begin
        Start('MOD-MODSAME', '');
        asserterror ModifyA();
        Outcome();
    end;

    [Test]
    procedure Modify_NestedModifySame_SubscriberRewritesRow_Reloads()
    begin
        Start('MOD-MODSAME', 'SUB-REWRITE-A');
        asserterror ModifyA();
        Outcome();
    end;

    [Test]
    procedure Modify_NestedModifySame_SubscriberRewritesRow()
    begin
        Start('MOD-MODSAME', 'SUB-REWRITE-A-NORELOAD');
        asserterror ModifyA();
        Outcome();
    end;

    [Test]
    procedure Modify_NestedModifySame_SubscriberRewritesOtherRow()
    begin
        Start('MOD-MODSAME', 'SUB-REWRITE-C');
        asserterror ModifyA();
        Outcome();
    end;

    // Finding 2: the pending Insert error. Control: the nested Insert(true) is the duplicate itself.
    [Test]
    procedure Modify_NestedInsertDuplicate()
    begin
        Start('MOD-INSDUP', '');
        asserterror ModifyA();
        Outcome();
    end;

    [Test]
    procedure Modify_NestedInsertFresh()
    begin
        Start('MOD-INSFRESH', '');
        asserterror ModifyA();
        Outcome();
    end;

    [Test]
    procedure Modify_NestedInsertFresh_SubscriberInsertsDuplicate()
    begin
        Start('MOD-INSFRESH', 'SUB-DUP');
        asserterror ModifyA();
        Outcome();
    end;

    [Test]
    procedure Modify_NestedInsertFresh_ExtTriggerInsertsDuplicate()
    begin
        Start('MOD-INSFRESH', 'AI-DUP');
        asserterror ModifyA();
        Outcome();
    end;

    // Finding 3: the row a nested Modify left. Control: the row is still that row.
    [Test]
    procedure Insert_NestedModifyOther_RecTakesRow()
    begin
        Start('INS-MODB', '');
        asserterror InsertNew();
        Outcome();
    end;

    [Test]
    procedure Insert_NestedModifyOther_RowDeletedAndReinserted()
    begin
        Start('INS-MODB', 'REPLACE');
        asserterror InsertNew();
        Outcome();
    end;

    [Test]
    procedure Insert_NestedModifyOther_RowRenamedAwayKeyReused()
    begin
        Start('INS-MODB', 'RENAMED-IN');
        asserterror InsertNew();
        Outcome();
    end;

    // Finding 4: the handed xRec after a Rename. Control: the Rename in a codeunit the extension's OnAfterInsert calls.
    [Test]
    procedure Insert_RenameInCodeunit_ReadXRec()
    begin
        Start('AI-REN-NEST', '');
        asserterror InsertNew();
        Outcome();
    end;

    [Test]
    procedure Insert_RenameInTrigger_ReadXRec()
    begin
        Start('AI-REN-DIRECT', '');
        asserterror InsertNew();
        Outcome();
    end;

    [Test]
    procedure Insert_RenameInSubscriber_ReadXRec()
    begin
        Start('AI-REN-SUB', '');
        asserterror InsertNew();
        Outcome();
    end;

    [Test]
    procedure Insert_FailedRename_ReadXRec()
    begin
        Start('AI-REN-FAIL', '');
        asserterror InsertNew();
        Outcome();
    end;
}
