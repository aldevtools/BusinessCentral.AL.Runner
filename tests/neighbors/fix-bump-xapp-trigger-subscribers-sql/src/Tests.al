codeunit 52960 "NRP Setup Ask Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Stmts: BigInteger;

    local procedure Mark()
    begin
        Stmts := SessionInformation.SqlStatementsExecuted();
    end;

    local procedure Spent(): BigInteger
    begin
        exit(SessionInformation.SqlStatementsExecuted() - Stmts);
    end;

    // The pinned shape: ReadPermission in the setup ask of the first Insert into a plain table (SkSqlBudget.al:419-439).
    [Test]
    procedure A_ReadPermissionInSetupAsk()
    var
        Row: Record "NRP Read Row";
    begin
        Commit();
        Mark();
        Row.Id := 1;
        Row.Insert();
        if Spent() <> 1 then
            Error('plain first: %1', Spent());
    end;

    // WritePermission in the setup ask: not measured.
    [Test]
    procedure B_WritePermissionInSetupAsk()
    var
        Row: Record "NRP Write Row";
    begin
        Commit();
        Mark();
        Row.Id := 1;
        Row.Insert();
        if Spent() <> 1 then
            Error('plain first: %1', Spent());
    end;

    // ReadPermission in a database event (OnDatabaseInsert), not in the setup ask: not measured.
    [Test]
    procedure C_ReadPermissionInDatabaseEvent()
    var
        Row: Record "NRP Db Event Row";
    begin
        Row.Id := 1;
        Row.Insert();
        Commit();
        Mark();
        Row.Id := 2;
        Row.Insert();
        if Spent() <> 0 then
            Error('second insert: %1', Spent());
    end;

    // ReadPermission and then a read of the setup table in the setup ask: the read is not measured.
    [Test]
    procedure D_ReadPermissionThenReadInSetupAsk()
    var
        Row: Record "NRP Read Then Count Row";
    begin
        Commit();
        Mark();
        Row.Id := 1;
        Row.Insert();
        if Spent() <> 1 then
            Error('plain first: %1', Spent());
    end;
}

// The setup ask's assumption is carried by the logged Insert: only a comparison of a segment that holds it is flagged.
codeunit 52961 "NRP Setup Ask Later Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Stmts: BigInteger;

    local procedure Mark()
    begin
        Stmts := SessionInformation.SqlStatementsExecuted();
    end;

    local procedure Spent(): BigInteger
    begin
        exit(SessionInformation.SqlStatementsExecuted() - Stmts);
    end;

    // The counter is read, then the first Insert's setup ask runs ReadPermission, then only a later segment (a Get after a
    // Commit, 1 statement: SkSqlBudget.al:709-716) is compared: that segment does not hold the ask.
    [Test]
    procedure E_ReadPermissionAskBeforeComparedSegment()
    var
        Row: Record "NRP Later Row";
    begin
        Commit();
        Mark();
        Row.Id := 1;
        Row.Insert();
        Commit();
        Mark();
        Row.Get(1);
        if Spent() <> 1 then
            Error('get: %1', Spent());
    end;

    // The counter is read, then the first Insert's setup ask runs ReadPermission, and no segment is compared.
    [Test]
    procedure F_ReadPermissionAskNeverCompared()
    var
        Row: Record "NRP Unread Row";
    begin
        Commit();
        Mark();
        Row.Id := 1;
        Row.Insert();
    end;
}
