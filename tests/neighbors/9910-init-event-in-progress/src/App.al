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

// A Company Triggers subscriber of the app runs after codeunit 151's raise: IsInProgress() reads No there.
codeunit 50154 "IE Company Open Seen"
{
    SingleInstance = true;

    var
        SeenAtCompanyOpen: Text;

    procedure AtCompanyOpen(): Text
    begin
        exit(SeenAtCompanyOpen);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure OnCompanyOpen()
    var
        SysInit: Codeunit "System Initialization";
    begin
        SeenAtCompanyOpen := Format(SysInit.IsInProgress());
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

    [Test]
    procedure Test_ReadsNotInProgress()
    var
        SysInit: Codeunit "System Initialization";
        Assert: Codeunit "IE Assert";
    begin
        Assert.Equal('No', Format(SysInit.IsInProgress()), 'in progress in the test');
    end;

    [Test]
    procedure CompanyOpenSubscriber_ReadsNotInProgress()
    var
        Seen: Codeunit "IE Company Open Seen";
        Assert: Codeunit "IE Assert";
    begin
        Assert.Equal('No', Seen.AtCompanyOpen(), 'in progress in an OnCompanyOpen subscriber');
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
