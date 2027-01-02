// A login subscriber sets the application areas, in test codeunits under Disabled isolation. An app of its own, because the
// subscriber acts on every codeunit of the app. The values are main's: OnRun reads the subscriber's value and every test
// starts with no area. BC gives #Suite in the tests too (issue 12938).
codeunit 50100 "DLS Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure AfterLogin()
    begin
        ApplicationArea('#Suite');
    end;
}

codeunit 50101 "DLS Check"
{
    procedure Same(Expected: Text; Actual: Text; Place: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected <%2>, but got <%3>', Place, Expected, Actual);
    end;
}

codeunit 50102 "DLS First"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Check: Codeunit "DLS Check";
        AtOnRun: Text;

    trigger OnRun()
    begin
        AtOnRun := ApplicationArea();
    end;

    [Test]
    procedure Main_A1_OnRun_ValueOfTheSubscriber()
    begin
        Check.Same('#Suite', AtOnRun, 'OnRun');
    end;

    [Test]
    procedure Main_A2_Test_Empty()
    begin
        Check.Same('', ApplicationArea(), 'second test');
        ApplicationArea('#Basic');
    end;

    [Test]
    procedure Main_A3_AfterATestThatSet_Empty()
    begin
        Check.Same('', ApplicationArea(), 'after a test that set #Basic');
    end;
}

codeunit 50103 "DLS Second"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Check: Codeunit "DLS Check";
        AtOnRun: Text;

    trigger OnRun()
    begin
        AtOnRun := ApplicationArea();
        ApplicationArea('#Basic');
    end;

    [Test]
    procedure Main_B1_OnRun_ValueOfTheSubscriber()
    begin
        Check.Same('#Suite', AtOnRun, 'OnRun');
    end;
}

codeunit 50104 "DLS Third"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Check: Codeunit "DLS Check";

    trigger OnRun()
    begin
        ApplicationArea('#Basic');
    end;

    [Test]
    procedure Main_C1_FirstTestAfterOnRunSet_Empty()
    begin
        Check.Same('', ApplicationArea(), 'first test');
    end;
}
