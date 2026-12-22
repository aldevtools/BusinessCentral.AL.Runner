codeunit 53601 "NR Setup"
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
        // A Restart keeps the sequence unpinned after a Disabled codeunit (an insert or a Next alone would not).
        NumberSequence.Restart('NR-SETUP', 100);
    end;
}

codeunit 53602 "NR Reads Setup"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsSetupAndTakesFromOther()
    begin
        if NumberSequence.Exists('NR-SETUP') then;
        NumberSequence.Next('NR-OTHER');
        if not NumberSequence.Exists('NR-MADE') then
            NumberSequence.Insert('NR-MADE', 1, 1);
    end;
}

codeunit 53603 "NR Reads Other"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsSequenceThatExisted()
    begin
        NumberSequence.Next('NR-OTHER');
    end;
}

codeunit 53604 "NR Reads Made"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsSequenceTheRefusedRunNamed()
    begin
        if NumberSequence.Exists('NR-MADE') then;
    end;
}

codeunit 53605 "NR Own Sequence"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsOwnSequence()
    begin
        NumberSequence.Insert('NR-OWN', 1, 1);
        if NumberSequence.Next('NR-OWN') <> 1 then
            Error('wrong');
    end;
}

codeunit 53606 "NR Exists Untouched"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ExistsOfAnUntouchedName()
    begin
        if NumberSequence.Exists('NR-NOBODY') then
            Error('exists');
    end;
}

codeunit 53608 "NR Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
        if not NumberSequence.Exists('NR-SPARE') then
            NumberSequence.Insert('NR-SPARE', 900, 1);
        if not NumberSequence.Exists('NR-OTHER') then
            NumberSequence.Insert('NR-OTHER', 500, 1);
    end;
}

codeunit 53609 "NR Reads Spare"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsSequenceTheRefusedRunDidNotName()
    begin
        NumberSequence.Next('NR-SPARE');
    end;
}
