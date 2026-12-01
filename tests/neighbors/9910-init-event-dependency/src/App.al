codeunit 50160 "IE Counter Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CounterReadsOne()
    var
        Counter: Codeunit "IE Counter";
        Assert: Codeunit "IE Assert";
    begin
        Assert.Equal('1', Format(Counter.Count()), 'OnAfterInitialization raised');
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

codeunit 50161 "IE Sentinel Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Sentinel_Passes()
    begin
    end;
}
