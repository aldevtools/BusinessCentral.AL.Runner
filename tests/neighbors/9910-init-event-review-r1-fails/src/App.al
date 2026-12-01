// A SingleInstance codeunit that counts its own OnAfterInitialization calls (al-runner issue 9910).
codeunit 50151 "IE Counter"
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

// Review of PR 9925, round 4: a SingleInstance cache that an OnAfterInitialization subscriber fills and that loads itself
// lazily when empty. A test that reads it passes on main (not raised) and must pass here too.
codeunit 50152 "IE Cache"
{
    SingleInstance = true;

    var
        Currency: Code[10];

    procedure GetCurrency(): Code[10]
    begin
        if Currency = '' then
            Currency := 'EUR';
        exit(Currency);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterInitialization', '', false, false)]
    local procedure OnAfterInitialization()
    begin
        Currency := 'EUR';
    end;
}

// Review of PR 9925, H1: an OnAfterInitialization subscriber that fails while it runs, after the counter ran.
codeunit 50153 "IE Fails Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterInitialization', '', false, false)]
    local procedure OnAfterInitialization()
    begin
        Error('subscriber failed');
    end;
}

codeunit 50160 "IE Fails Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CounterReadsOne()
    var
        Counter: Codeunit "IE Counter";
        Assert: Codeunit "IE Assert";
    begin
        Assert.Equal('1', Format(Counter.Count()), 'OnAfterInitialization calls');
    end;

    [Test]
    procedure LazyCacheReadsEur()
    var
        Cache: Codeunit "IE Cache";
        Assert: Codeunit "IE Assert";
    begin
        Assert.Equal('EUR', Cache.GetCurrency(), 'lazy cache');
    end;

    [Test]
    procedure ReadsNothingOfTheRaise()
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
