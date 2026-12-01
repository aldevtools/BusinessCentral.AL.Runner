// Review of PR 9925 (merge train 9939, Copilot): an OnAfterInitialization subscriber sets a filter in filter group 1, which holds on
// every record of the table for the session. The run shows it: the codeunit opens again without the raise, main's result.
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

codeunit 50151 "IE Group One Setter"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterInitialization', '', false, false)]
    local procedure OnAfterInitialization()
    var
        Row: Record "IE R5 Row";
    begin
        Row.FilterGroup(1);
        Row.SetRange("Entry No.", 1);
    end;
}

codeunit 50160 "IE R5 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Reads the counter: main's result (not raised, 0).
    [Test]
    procedure CounterReadsNotRaised()
    var
        Counter: Codeunit "IE Counter";
        Assert: Codeunit "IE Assert";
    begin
        Assert.Equal('0', Format(Counter.Count()), 'counter');
    end;

    // Counts the rows of the filtered table: main's result (no filter, 2).
    [Test]
    procedure CountsTheFilteredTable()
    var
        Row: Record "IE R5 Row";
        Assert: Codeunit "IE Assert";
    begin
        Row."Entry No." := 1;
        Row.Insert();
        Row."Entry No." := 2;
        Row.Insert();
        Assert.Equal('2', Format(Row.Count()), 'rows seen');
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
