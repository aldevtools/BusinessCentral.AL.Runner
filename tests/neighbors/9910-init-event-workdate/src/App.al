// An OnAfterInitialization subscriber of the app under test sets WorkDate.
codeunit 50153 "IE WorkDate Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterInitialization', '', false, false)]
    local procedure OnAfterInitialization()
    begin
        WorkDate(20300101D);
    end;
}

codeunit 50160 "IE WorkDate Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure WorkDateSetInInit()
    var
        Assert: Codeunit "IE Assert";
    begin
        Assert.Equal(Format(20300101D), Format(WorkDate()), 'WorkDate');
    end;

    // Review of PR 9925, H1: a test that does not read WorkDate.
    [Test]
    procedure DoesNotReadWorkDate()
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
