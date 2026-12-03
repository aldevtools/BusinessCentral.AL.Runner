// Review of PR 9925, round 5: an OnAfterInitialization subscriber keeps session values (WorkDate, the language, whether a
// GUI is allowed, the client type, the execution context) in a SingleInstance codeunit, and a test compares each with
// its own. The raise does not measure these reads, so the reach is outside the allow-list (login_init.rs): main's result
// (not raised) for every test.
codeunit 50150 "IE Seen"
{
    SingleInstance = true;

    var
        Ran: Integer;
        SeenWorkDate: Date;
        SeenLanguage: Integer;
        SeenGuiAllowed: Boolean;
        SeenClientType: ClientType;
        SeenContext: ExecutionContext;

    procedure Runs(): Integer
    begin
        exit(Ran);
    end;

    procedure WorkDateText(): Text
    begin
        exit(Format(SeenWorkDate, 0, 9));
    end;

    procedure LanguageText(): Text
    begin
        exit(Format(SeenLanguage, 0, 9));
    end;

    procedure GuiAllowedText(): Text
    begin
        exit(Format(SeenGuiAllowed, 0, 9));
    end;

    procedure ClientTypeText(): Text
    begin
        exit(Format(SeenClientType, 0, 9));
    end;

    procedure ContextText(): Text
    begin
        exit(Format(SeenContext, 0, 9));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterInitialization', '', false, false)]
    local procedure OnAfterInitialization()
    begin
        Ran += 1;
        SeenWorkDate := WorkDate();
        SeenLanguage := GlobalLanguage();
        SeenGuiAllowed := GuiAllowed();
        SeenClientType := CurrentClientType();
        SeenContext := Session.GetExecutionContext();
    end;
}

codeunit 50160 "IE R6 Session Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Whether the subscriber ran: main's result (not raised, 0).
    [Test]
    procedure SubscriberRan()
    var
        Seen: Codeunit "IE Seen";
        Assert: Codeunit "IE Assert";
    begin
        Assert.Equal('0', Format(Seen.Runs()), 'subscriber runs');
    end;

    [Test]
    procedure SeenWorkDateIsTheTestsWorkDate()
    var
        Seen: Codeunit "IE Seen";
        Assert: Codeunit "IE Assert";
    begin
        Assert.Equal(Format(WorkDate(), 0, 9), Seen.WorkDateText(), 'WorkDate');
    end;

    [Test]
    procedure SeenLanguageIsTheTestsLanguage()
    var
        Seen: Codeunit "IE Seen";
        Assert: Codeunit "IE Assert";
    begin
        Assert.Equal(Format(GlobalLanguage(), 0, 9), Seen.LanguageText(), 'GlobalLanguage');
    end;

    [Test]
    procedure SeenGuiAllowedIsTheTests()
    var
        Seen: Codeunit "IE Seen";
        Assert: Codeunit "IE Assert";
    begin
        Assert.Equal(Format(GuiAllowed(), 0, 9), Seen.GuiAllowedText(), 'GuiAllowed');
    end;

    [Test]
    procedure SeenClientTypeIsTheTests()
    var
        Seen: Codeunit "IE Seen";
        Assert: Codeunit "IE Assert";
    begin
        Assert.Equal(Format(CurrentClientType(), 0, 9), Seen.ClientTypeText(), 'CurrentClientType');
    end;

    [Test]
    procedure SeenExecutionContextIsTheTests()
    var
        Seen: Codeunit "IE Seen";
        Assert: Codeunit "IE Assert";
    begin
        Assert.Equal(Format(Session.GetExecutionContext(), 0, 9), Seen.ContextText(), 'GetExecutionContext');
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
