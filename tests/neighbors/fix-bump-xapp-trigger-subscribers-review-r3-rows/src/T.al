table 52980 "NRR Auto Row" { DataClassification = SystemMetadata; fields { field(1; Id; Integer) { AutoIncrement = true; } field(2; Name; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 52981 "NRR Auto Ctl" { DataClassification = SystemMetadata; fields { field(1; Id; Integer) { AutoIncrement = true; } field(2; Name; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 52982 "NRR Setup" { DataClassification = SystemMetadata; fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }

codeunit 52980 "NRR Setup Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure OnSetup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
    var
        Setup: Record "NRR Setup";
    begin
        if TableId = Database::"NRR Auto Row" then
            if Setup.ReadPermission() then;
    end;
}

codeunit 52981 "NRR Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure R_RowsReadFirstAutoIncrementInsertAcrossAsk()
    var
        Row: Record "NRR Auto Row";
        Rows: BigInteger;
        Stmts: BigInteger;
    begin
        Commit();
        Rows := SessionInformation.SqlRowsRead();
        Stmts := SessionInformation.SqlStatementsExecuted();
        Row.Name := 'a';
        Row.Insert(true);
        Error('rows %1 stmts %2', SessionInformation.SqlRowsRead() - Rows + 100, SessionInformation.SqlStatementsExecuted() - Stmts + 100);
    end;

    [Test]
    procedure S_RowsReadControlNoReadPermission()
    var
        Row: Record "NRR Auto Ctl";
        Rows: BigInteger;
        Stmts: BigInteger;
    begin
        Commit();
        Rows := SessionInformation.SqlRowsRead();
        Stmts := SessionInformation.SqlStatementsExecuted();
        Row.Name := 'a';
        Row.Insert(true);
        Error('rows %1 stmts %2', SessionInformation.SqlRowsRead() - Rows + 100, SessionInformation.SqlStatementsExecuted() - Stmts + 100);
    end;

    // Control that passes on both binaries, so the tool compares the app: a read is never negative (Counters_NotNegative).
    [Test]
    procedure T_RowsReadNotNegative()
    begin
        if SessionInformation.SqlRowsRead() < 0 then
            Error('negative');
    end;
}
