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

// Review of PR 9925, H3: an OnAfterInitialization subscriber that reads "Signup Context Values", which System
// Application's codeunit 151 fills before it raises the event.
codeunit 50153 "IE Signup Seen"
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
        SignupContextValues: Record "Signup Context Values";
    begin
        if SignupContextValues.Get() then
            Seen := Format(SignupContextValues."Signup Context")
        else
            Seen := 'no row';
    end;
}

codeunit 50160 "IE Signup Tests"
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
    procedure ReadsWhatTheSubscriberSaw()
    var
        Seen: Codeunit "IE Signup Seen";
        Assert: Codeunit "IE Assert";
    begin
        Assert.Equal(' ', Seen.AsText(), 'Signup Context the subscriber saw');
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
