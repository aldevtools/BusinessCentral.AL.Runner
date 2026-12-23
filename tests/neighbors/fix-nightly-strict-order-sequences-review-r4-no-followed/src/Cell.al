// Review round 4, HIGH 1: no earlier codeunit left a sequence followed by name. A codeunit that is refused between and whose
// reach can take a number does not make the sequences of install code unknown: the later reader runs, as on main.
codeunit 53910 "NR4A Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
        if not NumberSequence.Exists('NR4A-I') then
            NumberSequence.Insert('NR4A-I', 100, 1);
    end;
}

codeunit 53911 "NR4A Sets Storage"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure SetsStorageOnly()
    begin
        IsolatedStorage.Set('NR4A-K', 'v');
    end;
}

codeunit 53912 "NR4A Reads Storage"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure TakesWhenNoKey()
    begin
        if not IsolatedStorage.Contains('NR4A-K') then
            NumberSequence.Next('NR4A-OTHER');
    end;
}

codeunit 53913 "NR4A Reads Install Sequence"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TakesFromInstallSequence()
    begin
        if NumberSequence.Next('NR4A-I') <> 100 then
            Error('wrong');
    end;
}
