codeunit 50160 "IE Tests A"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "IE Assert";
        LogAtOnRun: Text;

    trigger OnRun()
    var
        Log: Codeunit "IE Log";
    begin
        LogAtOnRun := Log.AsText();
    end;

    [Test]
    procedure IssueShape_CounterReadsOne()
    var
        Counter: Codeunit "IE Counter";
    begin
        Assert.Equal('1', Format(Counter.Count()), 'OnAfterInitialization raised');
    end;

    [Test]
    procedure Order_InitCompanyOpenLoginCompleted()
    var
        Log: Codeunit "IE Log";
    begin
        Assert.Equal('Init;CompanyOpen;Login;CompanyOpenCompleted;', Log.AsText(), 'log');
        Assert.Equal('Init;CompanyOpen;Login;CompanyOpenCompleted;', LogAtOnRun, 'log at OnRun');
    end;

    [Test]
    procedure SkipFlagsSubscriber_RunsOnce()
    var
        Log: Codeunit "IE Log";
    begin
        Assert.Equal('1', Format(Log.Skips()), 'skip flags subscriber');
    end;

    [Test]
    procedure ManualSubscriber_BoundLater_NotCalled()
    var
        Manual: Codeunit "IE Manual Subs";
        Log: Codeunit "IE Log";
    begin
        BindSubscription(Manual);
        Assert.Equal('0', Format(Manual.Count()), 'manual');
        Assert.Equal('1', Format(Log.CountOf('Init')), 'init count');
        UnbindSubscription(Manual);
    end;
}

codeunit 50161 "IE Tests B"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SecondCodeunit_CountOne()
    var
        Counter: Codeunit "IE Counter";
        Log: Codeunit "IE Log";
    begin
        Assert.Equal('1', Format(Counter.Count()), 'counter');
        Assert.Equal('1', Format(Log.CountOf('Init')), 'init count');
    end;

    var
        Assert: Codeunit "IE Assert";
}

codeunit 50162 "IE Tests Req Function"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure RequiredFunction_First()
    var
        Counter: Codeunit "IE Counter";
    begin
        Assert.Equal('1', Format(Counter.Count()), 'counter');
    end;

    [Test]
    procedure RequiredFunction_Second()
    var
        Counter: Codeunit "IE Counter";
    begin
        Assert.Equal('1', Format(Counter.Count()), 'counter');
    end;

    var
        Assert: Codeunit "IE Assert";
}

codeunit 50163 "IE Tests Req Disabled"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure RequiredDisabled_CountOne()
    var
        Counter: Codeunit "IE Counter";
    begin
        Assert.Equal('1', Format(Counter.Count()), 'counter');
    end;

    var
        Assert: Codeunit "IE Assert";
}

codeunit 50164 "IE Tests Req Codeunit"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Codeunit;

    [Test]
    procedure RequiredCodeunit_CountOne()
    var
        Counter: Codeunit "IE Counter";
    begin
        Assert.Equal('1', Format(Counter.Count()), 'counter');
    end;

    var
        Assert: Codeunit "IE Assert";
}

codeunit 50165 "IE Assert"
{
    procedure Equal(Expected: Text; Actual: Text; What: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected %2, got %3', What, Expected, Actual);
    end;
}
