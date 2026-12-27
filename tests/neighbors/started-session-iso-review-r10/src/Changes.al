// Shapes of review round 10 of al-runner pull request 12131 that no cell measured: a company-open subscriber that raises an
// isolated event of its own, whose subscriber changes isolated storage and fails. Every test expects what main answers, the
// session as if no subscriber had run, so no row may differ. A mode is '<change>-<event>'.
// The task shapes of the round have no row: with TaskScheduler.CancelTask in a subscriber the test session's own login is
// not raised and every test is skipped, on main too. al-testrun's
// another_change_of_the_tasks_in_the_open_keeps_mains_answer holds them.
// BC 27 refuses StartSession in a test, so no test below passes there. The run is compared by this one.
table 50150 "NBR Setup"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Mode; Text[30]) { }
    }
    keys { key(PK; Id) { } }
}

codeunit 50150 "NBR Empty"
{
    trigger OnRun()
    begin
    end;
}

codeunit 50151 "NBR Control"
{
    Subtype = Test;

    [Test]
    procedure Control()
    begin
    end;
}

codeunit 50152 "NBR Own"
{
    procedure Raise()
    begin
        OnOwn();
    end;

    [IntegrationEvent(false, false, true)]
    local procedure OnOwn()
    begin
    end;
}

codeunit 50153 "NBR Listener"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NBR Own", 'OnOwn', '', false, false)]
    local procedure OnOwn()
    var
        Setup: Record "NBR Setup";
    begin
        if not Setup.Get(1) then
            exit;
        case CopyStr(Setup.Mode, 1, 3) of
            'SET', 'OVR':
                IsolatedStorage.Set('nbr', 'new');
            'DEL':
                IsolatedStorage.Delete('nbr');
        end;
        Error('boom');
    end;
}

codeunit 50154 "NBR Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure OnOpen()
    begin
        Step('OPEN');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure OnLogin()
    begin
        Step('LOGIN');
    end;

    local procedure Step(Ev: Text)
    var
        Setup: Record "NBR Setup";
        Own: Codeunit "NBR Own";
    begin
        if Setup.Get(1) then
            if Setup.Mode.EndsWith('-' + Ev) then
                Own.Raise();
    end;
}

codeunit 50155 "NBR Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    local procedure Check(Mode: Text[30])
    var
        Setup: Record "NBR Setup";
        Id: Integer;
        Value: Text;
        Actual: Text;
    begin
        Setup.DeleteAll();
        IsolatedStorage.Set('nbr', 'old');
        Setup.Id := 1;
        Setup.Mode := Mode;
        Setup.Insert();
        Commit();
        Actual := Format(StartSession(Id, Codeunit::"NBR Empty"), 0, 9);
        if not IsolatedStorage.Get('nbr', Value) then
            Value := 'absent';
        Actual += ' k=' + Value;
        Setup.DeleteAll();
        Commit();
        if Actual <> 'true k=old' then
            Error('main answers true k=old, found %1', Actual);
    end;

    [Test]
    procedure Own_Set_Open()
    begin
        Check('SET-OPEN');
    end;

    [Test]
    procedure Own_Overwrite_Open()
    begin
        Check('OVR-OPEN');
    end;

    [Test]
    procedure Own_Delete_Open()
    begin
        Check('DEL-OPEN');
    end;

    [Test]
    procedure Own_Set_Login()
    begin
        Check('SET-LOGIN');
    end;

    [Test]
    procedure Own_Overwrite_Login()
    begin
        Check('OVR-LOGIN');
    end;

    [Test]
    procedure Own_Delete_Login()
    begin
        Check('DEL-LOGIN');
    end;
}
