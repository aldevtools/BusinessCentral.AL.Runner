// Review round 2 of PR 9925: an OnAfterInitialization subscriber of the app under test raises a dependency app's event,
// and the app under test's subscriber of that event changes session state (numbers). The static reach does not show it;
// the run does, and the codeunit opens again without the raise: main's result for every test.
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

codeunit 50151 "IE Fires Dep Event"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterInitialization', '', false, false)]
    local procedure OnAfterInitialization()
    var
        Publisher: Codeunit "IE Dep Publisher";
    begin
        Publisher.Fire();
    end;
}

codeunit 50152 "IE Dep Event Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"IE Dep Publisher", 'OnFired', '', false, false)]
    local procedure OnFired()
    begin
        if not NumberSequence.Exists('IE9910R2') then NumberSequence.Insert('IE9910R2', 1, 1);
    end;
}

codeunit 50160 "IE R2 Tests"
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

    // Reads the state the dependency event subscriber changed: main's result.
    [Test]
    procedure ReadsTheChangedState()
    var
        Assert: Codeunit "IE Assert";
    begin
        Assert.Equal('false', Format(NumberSequence.Exists('IE9910R2'), 0, 9), 'number sequence made by the dependency event subscriber');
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
