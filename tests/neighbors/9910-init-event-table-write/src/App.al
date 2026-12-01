// An OnAfterInitialization subscriber of the app under test inserts a row; one test reads the table, one does not.
table 50150 "IE Init Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

codeunit 50153 "IE Row Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterInitialization', '', false, false)]
    local procedure OnAfterInitialization()
    var
        Row: Record "IE Init Row";
    begin
        Row.Insert();
    end;
}

codeunit 50160 "IE Row Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TestReadsTheInitRow()
    var
        Row: Record "IE Init Row";
        Assert: Codeunit "IE Assert";
    begin
        Assert.Equal('1', Format(Row.Count()), 'rows');
    end;
}

codeunit 50161 "IE Row Other Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TestDoesNotReadTheInitRow()
    var
        Assert: Codeunit "IE Assert";
    begin
        Assert.Equal('a', 'a', 'nothing');
    end;
}

codeunit 50165 "IE Assert"
{
    procedure Equal(Expected: Text; Actual: Text; What: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected %2, got %3', What, Expected, Actual);
    end;
}
