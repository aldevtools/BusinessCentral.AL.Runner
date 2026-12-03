// Review of PR 9925 (merge train 9939, Copilot): an OnAfterInitialization subscriber reads a table through a RecordRef, which may open
// any table (one 151 writes before the raise). Its reach is outside the allow-list: main's result for every test.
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

codeunit 50151 "IE RecordRef Reader"
{
    SingleInstance = true;

    var
        SawRows: Boolean;

    procedure Saw(): Boolean
    begin
        exit(SawRows);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterInitialization', '', false, false)]
    local procedure OnAfterInitialization()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"IE R5 Row");
        SawRows := not Ref.IsEmpty();
        Ref.Close();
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

    // Reads what the RecordRef subscriber kept: main's result (not raised, false).
    [Test]
    procedure ReadsWhatTheRecordRefSaw()
    var
        Reader: Codeunit "IE RecordRef Reader";
        Assert: Codeunit "IE Assert";
    begin
        Assert.Equal('false', Format(Reader.Saw(), 0, 9), 'what the RecordRef subscriber saw');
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
