// Neighbors of review round 2 of the missing-object caller change (al-runner issue 9715, corpus probe PR 1716,
// tests/al-language/errors/MissingObjectCaller.al). The probe measures the subscriber cell with an
// [IntegrationEvent(false, false)] publisher, and the HelperLocal, Deep and subscriber cells with Codeunit.Run(Id) as a
// statement. The neighbors: an isolated integration event (the error becomes the last error), an IncludeSender event,
// and the guarded Codeunit.Run in the three cells measured as statements only. Each keeps main's answer, the test
// codeunit.

codeunit 50161 "NMS Inner"
{
    procedure RunCodeunitViaLocalGuarded(Id: Integer): Boolean
    begin
        exit(LocalRunCodeunitGuarded(Id));
    end;

    local procedure LocalRunCodeunitGuarded(Id: Integer): Boolean
    begin
        exit(Codeunit.Run(Id));
    end;

    procedure RunCodeunitGuarded(Id: Integer): Boolean
    begin
        exit(Codeunit.Run(Id));
    end;
}

codeunit 50162 "NMS Outer"
{
    procedure RunCodeunitGuarded(Id: Integer): Boolean
    var
        Inner: Codeunit "NMS Inner";
    begin
        exit(Inner.RunCodeunitGuarded(Id));
    end;
}

codeunit 50163 "NMS Top"
{
    procedure RunCodeunitGuarded(Id: Integer): Boolean
    var
        Outer: Codeunit "NMS Outer";
    begin
        exit(Outer.RunCodeunitGuarded(Id));
    end;
}

codeunit 50164 "NMS Publisher"
{
    procedure RaiseIsolated(Id: Integer)
    begin
        OnRunMissingIsolated(Id);
    end;

    procedure RaiseWithSender(Id: Integer)
    begin
        OnRunMissingWithSender(Id);
    end;

    procedure RaiseGuarded(Id: Integer)
    begin
        OnRunMissingGuarded(Id);
    end;

    [IntegrationEvent(false, false, true)]
    local procedure OnRunMissingIsolated(Id: Integer)
    begin
    end;

    [IntegrationEvent(true, false)]
    local procedure OnRunMissingWithSender(Id: Integer)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRunMissingGuarded(Id: Integer)
    begin
    end;
}

codeunit 50165 "NMS Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NMS Publisher", 'OnRunMissingIsolated', '', false, false)]
    local procedure RunMissingOnIsolated(Id: Integer)
    begin
        Codeunit.Run(Id);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NMS Publisher", 'OnRunMissingWithSender', '', false, false)]
    local procedure RunMissingWithSender(sender: Codeunit "NMS Publisher"; Id: Integer)
    begin
        Codeunit.Run(Id);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NMS Publisher", 'OnRunMissingGuarded', '', false, false)]
    local procedure RunMissingGuarded(Id: Integer)
    begin
        if Codeunit.Run(Id) then;
    end;
}

codeunit 50166 "NMS Expect"
{
    procedure Caller(Kind: Text; Id: Integer; Caller: Text)
    var
        Prefix: Text;
    begin
        Prefix := StrSubstNo('You tried to invoke the %1 object with the ID %2 from the object %3. An object with that ID does not exist', Kind, Id, Caller);
        if StrPos(GetLastErrorText(), Prefix) <> 1 then
            Error('expected [%1...] but was [%2]', Prefix, GetLastErrorText());
    end;
}

// One test codeunit per test: a refused test stops the tests after it in its codeunit.
codeunit 50170 "NMS Subscriber_Isolated"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Subscriber_IsolatedEvent()
    var
        Expect: Codeunit "NMS Expect";
        Publisher: Codeunit "NMS Publisher";
    begin
        // The isolated event keeps the subscriber's error as the last error; the call itself raises nothing.
        Publisher.RaiseIsolated(99999999);
        Expect.Caller('CodeUnit', 99999999, 'NMS Subscriber_Isolated');
    end;
}

codeunit 50171 "NMS Subscriber_Sender"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Subscriber_IncludeSender()
    var
        Expect: Codeunit "NMS Expect";
        Publisher: Codeunit "NMS Publisher";
    begin
        asserterror Publisher.RaiseWithSender(99999999);
        Expect.Caller('CodeUnit', 99999999, 'NMS Subscriber_Sender');
    end;
}

codeunit 50172 "NMS Subscriber_Guarded"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Subscriber_CodeunitGuarded()
    var
        Expect: Codeunit "NMS Expect";
        Publisher: Codeunit "NMS Publisher";
    begin
        asserterror Publisher.RaiseGuarded(99999999);
        Expect.Caller('CodeUnit', 99999999, 'NMS Subscriber_Guarded');
    end;
}

codeunit 50173 "NMS HelperLocal_Guarded"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure HelperLocal_CodeunitGuarded()
    var
        Expect: Codeunit "NMS Expect";
        Inner: Codeunit "NMS Inner";
    begin
        asserterror Inner.RunCodeunitViaLocalGuarded(99999999);
        Expect.Caller('CodeUnit', 99999999, 'NMS HelperLocal_Guarded');
    end;
}

codeunit 50174 "NMS Deep_Guarded"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Deep_CodeunitGuarded()
    var
        Expect: Codeunit "NMS Expect";
        Top: Codeunit "NMS Top";
    begin
        asserterror Top.RunCodeunitGuarded(99999999);
        Expect.Caller('CodeUnit', 99999999, 'NMS Deep_Guarded');
    end;
}
