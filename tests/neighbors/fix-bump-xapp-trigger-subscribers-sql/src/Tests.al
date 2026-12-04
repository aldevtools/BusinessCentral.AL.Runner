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
