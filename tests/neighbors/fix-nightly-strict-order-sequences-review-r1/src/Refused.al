codeunit 53701 "NB Setup"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    begin
        NumberSequence.Next('NB-SETUP');
    end;

    [Test]
    procedure Nothing()
    begin
    end;
}

codeunit 53702 "NB Reads Setup"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsSetupAndTakesFromOther()
    begin
        if NumberSequence.Exists('NB-SETUP') then;
        NumberSequence.Next('NB-OTHER');
    end;
}

codeunit 53703 "NB Reads Other"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsSequenceThatExisted()
    begin
        NumberSequence.Next('NB-OTHER');
    end;
}

codeunit 53704 "NB Own Sequence"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsOwnSequence()
    begin
        NumberSequence.Insert('NB-OWN', 1, 1);
        if NumberSequence.Next('NB-OWN') <> 1 then
            Error('wrong');
    end;
}

codeunit 53708 "NB Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
        if not NumberSequence.Exists('NB-SPARE') then
            NumberSequence.Insert('NB-SPARE', 900, 1);
        if not NumberSequence.Exists('NB-OTHER') then
            NumberSequence.Insert('NB-OTHER', 500, 1);
        if not NumberSequence.Exists('NB-SETUP') then
            NumberSequence.Insert('NB-SETUP', 500, 1);
    end;
}

codeunit 53709 "NB Reads Spare"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsSequenceTheRefusedRunDidNotName()
    begin
        NumberSequence.Next('NB-SPARE');
    end;
}
