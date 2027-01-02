// OnRun sets a value and the runner does not run the first test, or refuses OnRun itself.
codeunit 50105 "DLA First Not Run"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Check: Codeunit "DLA Check";

    trigger OnRun()
    begin
        ApplicationArea('#Basic');
    end;

    // The runner refuses this statement before the test starts.
    [Test]
    procedure E1_NotRun()
    var
        Names: List of [Text];
        Name: Text;
    begin
        foreach Name in Names do
            if Name = '' then
                continue
            else
                Name := '';
    end;

    [Test]
    procedure E2_SecondTest_LoginList()
    begin
        Check.IsLoginList(ApplicationArea(), 'second test');
    end;
}

codeunit 50106 "DLA OnRun Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Check: Codeunit "DLA Check";

    // The runner refuses the Message: what OnRun set does not stay.
    trigger OnRun()
    begin
        ApplicationArea('#Basic');
        Message('a #1### text', 1);
    end;

    [Test]
    procedure F1_FirstTest_LoginList()
    begin
        Check.IsLoginList(ApplicationArea(), 'first test');
    end;

    [Test]
    procedure F2_SecondTest_LoginList()
    begin
        Check.IsLoginList(ApplicationArea(), 'second test');
    end;
}
