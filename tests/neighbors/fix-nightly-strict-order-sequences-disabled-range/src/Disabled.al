codeunit 53821 "ND Ranges"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure TakesRange()
    begin
        NumberSequence.Range('ND-RANGED', 3);
        Commit();
    end;
}

codeunit 53822 "ND Reads Ranged"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ReadsRanged()
    begin
        NumberSequence.Current('ND-RANGED');
    end;
}

codeunit 53823 "ND Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
        NumberSequence.Insert('ND-RANGED', 600, 1);
    end;
}
