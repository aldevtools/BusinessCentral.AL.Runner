// The values read across a setup ask whose ReadPermission keeps it clean (`free_in_setup_ask`): which uses read them.
codeunit 52977 "NRV Setup Ask Value Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Stmts: BigInteger;
        Diff: BigInteger;

    local procedure Mark()
    begin
        Stmts := SessionInformation.SqlStatementsExecuted();
    end;

    local procedure Spent(): BigInteger
    begin
        exit(SessionInformation.SqlStatementsExecuted() - Stmts);
    end;

    // The ask's segment is read on both sides and both values are thrown away: nothing uses the count (main: a clean pass).
    [Test]
    procedure G_ReadAfterAskDiscarded()
    var
        Row: Record "NRV Discard Row";
        After: BigInteger;
    begin
        Commit();
        Mark();
        Row.Id := 1;
        Row.Insert();
        After := SessionInformation.SqlStatementsExecuted();
    end;

    // The difference across the ask's segment is stored in a global and never used (main: a clean pass).
    [Test]
    procedure H_DifferenceStoredNeverUsed()
    var
        Row: Record "NRV Delta Row";
    begin
        Commit();
        Mark();
        Row.Id := 1;
        Row.Insert();
        Diff := Spent();
    end;

    // A read after the ask compared with 0: only that a counter is not negative is read (main: a clean pass).
    [Test]
    procedure L_ReadAfterAskNotNegative()
    var
        Row: Record "NRV Store Row";
    begin
        Commit();
        Mark();
        Row.Id := 1;
        Row.Insert();
        if SessionInformation.SqlStatementsExecuted() < 0 then
            Error('negative');
    end;

    // Format of the difference across the ask's segment reads its digits (SkSqlBudget.al:432 `Format(PlainFirst)`).
    [Test]
    procedure I_DifferenceFormatted()
    var
        Row: Record "NRV Format Row";
    begin
        Commit();
        Mark();
        Row.Id := 1;
        Row.Insert();
        if Format(Spent()) <> '1' then
            Error('format: %1', Format(Spent()));
    end;

    // Arithmetic and a comparison with a number read the difference across the ask's segment.
    [Test]
    procedure J_DifferenceComparedAfterArithmetic()
    var
        Row: Record "NRV Compare Row";
    begin
        Commit();
        Mark();
        Row.Id := 1;
        Row.Insert();
        Diff := Spent();
        if Diff + 1 <> 2 then
            Error('compare');
    end;

    // The difference across the ask's segment stored in a record field (main refuses a counter value there).
    [Test]
    procedure K_DifferenceInRecordField()
    var
        Row: Record "NRV Field Row";
        Holder: Record "NRV Holder" temporary;
    begin
        Commit();
        Mark();
        Row.Id := 1;
        Row.Insert();
        Holder.Count := Spent();
    end;
}
