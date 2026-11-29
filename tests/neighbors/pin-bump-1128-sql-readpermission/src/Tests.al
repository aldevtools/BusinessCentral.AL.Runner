codeunit 50120 "NB SQ Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Stmts: BigInteger;

    local procedure Mark()
    begin
        Stmts := SessionInformation.SqlStatementsExecuted();
    end;

    // The first Insert's cost, read as text, as the corpus does (SkSqlBudget.al:404-407, :419-421, :432, :438).
    local procedure Check()
    var
        Cost: BigInteger;
    begin
        Cost := SessionInformation.SqlStatementsExecuted() - Stmts;
        if StrPos(Format(Cost), '1') <> 1 then
            Error('first insert cost %1', Cost);
    end;

    [Test]
    procedure Plain_NoSubscriber()
    var
        Row: Record "NB SQ T Plain";
    begin
        Commit();
        Mark();
        Row.Id := 1;
        Row.Insert();
        Check();
    end;

    [Test]
    procedure SetupAsk_ReadPermission()
    var
        Sub: Codeunit "NB SQ Sub ReadPerm";
        Row: Record "NB SQ T ReadPerm";
    begin
        BindSubscription(Sub);
        Commit();
        Mark();
        Row.Id := 1;
        Row.Insert();
        Check();
    end;

    [Test]
    procedure SetupAsk_WritePermission()
    var
        Sub: Codeunit "NB SQ Sub WritePerm";
        Row: Record "NB SQ T WritePerm";
    begin
        BindSubscription(Sub);
        Commit();
        Mark();
        Row.Id := 1;
        Row.Insert();
        Check();
    end;

    [Test]
    procedure SetupAsk_ReadOfAppTable()
    var
        Sub: Codeunit "NB SQ Sub Read";
        Row: Record "NB SQ T Read";
    begin
        BindSubscription(Sub);
        Commit();
        Mark();
        Row.Id := 1;
        Row.Insert();
        Check();
    end;

    [Test]
    procedure DatabaseEvent_ReadPermission()
    var
        Sub: Codeunit "NB SQ Sub DbEvent";
        Row: Record "NB SQ T DbEvent";
    begin
        BindSubscription(Sub);
        Commit();
        Mark();
        Row.Id := 1;
        Row.Insert();
        Check();
    end;

    [Test]
    procedure MaskAsk_ReadPermission()
    var
        Sub: Codeunit "NB SQ Sub Mask";
        Row: Record "NB SQ T Mask";
    begin
        BindSubscription(Sub);
        Commit();
        Mark();
        Row.Id := 1;
        Row.Insert();
        Check();
    end;

}
