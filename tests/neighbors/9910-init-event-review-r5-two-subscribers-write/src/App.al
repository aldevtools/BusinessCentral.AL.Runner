// Review of PR 9925 (merge train 9939, Copilot): two OnAfterInitialization subscribers, the second inserts a row. The raise runs both in
// one call, so the refusal of a reader of the row names both (install.rs).
codeunit 50150 "IE Counter"
{
    SingleInstance = true;

    var
        Raised: Integer;

    procedure Count(): Integer
    begin
        exit(Raised);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterInitialization', '', false, false)]
    local procedure OnAfterInitialization()
    begin
        Raised += 1;
    end;
}

table 50170 "IE R5 Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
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
        Row: Record "IE R5 Row";
    begin
        Row."Entry No." := 1;
        Row.Insert();
    end;
}

codeunit 50160 "IE R5 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Reads the counter: raised once (the issue's shape).
    [Test]
    procedure CounterReadsOne()
    var
        Counter: Codeunit "IE Counter";
        Assert: Codeunit "IE Assert";
    begin
        Assert.Equal('1', Format(Counter.Count()), 'counter');
    end;

    // Reads the row the second subscriber wrote: refused, and the reason names both subscribers.
    [Test]
    procedure ReadsTheInitRow()
    var
        Row: Record "IE R5 Row";
        Assert: Codeunit "IE Assert";
    begin
        Assert.Equal('0', Format(Row.Count()), 'rows');
    end;

    // Reads nothing of the raise.
    [Test]
    procedure ReadsNothing()
    var
        Assert: Codeunit "IE Assert";
    begin
        Assert.Equal('a', 'a', 'nothing of the raise');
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
