codeunit 53600 "NR Setup"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    begin
        if not NumberSequence.Exists('NR-SETUP') then
            NumberSequence.Insert('NR-SETUP', 100, 1);
        Commit();
    end;

    [Test]
    procedure MakesSequence()
    begin
        NumberSequence.Next('NR-SETUP');
    end;
}

codeunit 53601 "NR Reads Setup"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsSetupSequence()
    begin
        if NumberSequence.Exists('NR-SETUP') then;
    end;
}

codeunit 53602 "NR Own Sequence"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsOwnSequence()
    begin
        NumberSequence.Insert('NR-OWN', 1, 1);
        if not NumberSequence.Exists('NR-OWN') then
            Error('missing');
    end;
}

codeunit 53603 "NR Reads Setup Again"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsSetupSequenceAgain()
    begin
        if NumberSequence.Exists('NR-SETUP') then;
    end;
}
