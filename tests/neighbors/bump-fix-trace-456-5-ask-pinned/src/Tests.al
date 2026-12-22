// Counter values across the setup ask of a table's first Insert, where a dependency app's ask subscriber calls ReadPermission.
codeunit 52057 "NB5 Ask Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Stmts: BigInteger;
        Rows: BigInteger;

    local procedure Mark()
    begin
        Commit();
        Stmts := SessionInformation.SqlStatementsExecuted();
        Rows := SessionInformation.SqlRowsRead();
    end;

    // The pinned shape: the first Insert after a Commit, statements, Format of the difference (SkSqlBudget.al:432, :439).
    [Test]
    procedure FirstInsertStatements()
    var
        R: Record "NB5 Plain";
    begin
        Mark();
        R.Id := 1;
        R.Insert();
        if Format(SessionInformation.SqlStatementsExecuted() - Stmts) <> '1' then
            Error('statements');
    end;

    // OnDatabaseInsert enabled: at least 2 (SkSqlBudget.al:439 "gt first >= 2").
    [Test]
    procedure FirstInsertWithInsertTriggerAtLeastTwo()
    var
        R: Record "NB5 Gt";
    begin
        Mark();
        R.Id := 1;
        R.Insert();
        if not (SessionInformation.SqlStatementsExecuted() - Stmts >= 2) then
            Error('at least two');
    end;

    // Neighbor: one first Insert(true) into an AutoIncrement table, both counters: only the sum of the loop below is measured (refused on main and head).
    [Test]
    procedure FirstAutoIncrementInsertBothCounters()
    var
        R: Record "NB5 Auto";
    begin
        Mark();
        R.Insert(true);
        if Format(SessionInformation.SqlStatementsExecuted() - Stmts) + '/' + Format(SessionInformation.SqlRowsRead() - Rows) <> '2/1' then
            Error('both counters');
    end;

    // The loop of SkSqlBudget.al:600-625: five times a FindFirst that finds nothing and an Insert(true), 11/5 together.
    [Test]
    procedure AutoIncrementLoopSum()
    var
        i: Integer;
    begin
        Mark();
        for i := 1 to 5 do
            GetOrCreate('n' + Format(i));
        if Format(SessionInformation.SqlStatementsExecuted() - Stmts) + '/' + Format(SessionInformation.SqlRowsRead() - Rows) <> '11/5' then
            Error('loop');
    end;

    local procedure GetOrCreate(NodeName: Text[30])
    var
        R: Record "NB5 Auto Loop";
    begin
        R.SetRange(Name, NodeName);
        if R.FindFirst() then
            exit;
        R.Init();
        R.Name := NodeName;
        R.Insert(true);
    end;

    // Neighbor: the rows read across a plain first Insert keep the assumption (refused on main and head).
    [Test]
    procedure FirstInsertRowsRead()
    var
        R: Record "NB5 Rows";
    begin
        Mark();
        R.Id := 1;
        R.Insert();
        if Format(SessionInformation.SqlRowsRead() - Rows) <> '0' then
            Error('rows');
    end;

    // Neighbor: the second Insert asks no setup (a plain count 0).
    [Test]
    procedure SecondInsertNoAsk()
    var
        R: Record "NB5 Twice";
    begin
        R.Id := 1;
        R.Insert();
        Mark();
        R.Id := 2;
        R.Insert();
        if Format(SessionInformation.SqlStatementsExecuted() - Stmts) <> '0' then
            Error('second');
    end;
}

// Neighbor: the same first Insert in a test codeunit that does not disable permissions keeps the assumption.
codeunit 52058 "NB5 Ask Restrictive Tests"
{
    Subtype = Test;
    TestPermissions = Restrictive;

    [Test]
    procedure FirstInsertStatementsRestrictive()
    var
        R: Record "NB5 Restr";
        Before: BigInteger;
    begin
        Commit();
        Before := SessionInformation.SqlStatementsExecuted();
        R.Id := 1;
        R.Insert();
        if Format(SessionInformation.SqlStatementsExecuted() - Before) <> '1' then
            Error('statements');
    end;
}
