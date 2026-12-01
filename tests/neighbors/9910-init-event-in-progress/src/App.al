// An OnAfterInitialization subscriber of the app under test asks System Initialization whether it is in progress.
codeunit 50153 "IE Progress Seen"
{
    SingleInstance = true;

    var
        Seen: Text;

    procedure AsText(): Text
    begin
        exit(Seen);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterInitialization', '', false, false)]
    local procedure OnAfterInitialization()
    var
        SysInit: Codeunit "System Initialization";
    begin
        Seen := Format(SysInit.IsInProgress());
    end;
}

codeunit 50160 "IE Progress Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure InitSubscriber_ReadsInProgress()
    var
        Seen: Codeunit "IE Progress Seen";
        Assert: Codeunit "IE Assert";
    begin
        Assert.Equal('Yes', Seen.AsText(), 'in progress inside OnAfterInitialization');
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
