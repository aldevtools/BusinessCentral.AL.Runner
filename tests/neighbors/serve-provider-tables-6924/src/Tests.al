codeunit 69490 "CMFK Tests"
{
    Subtype = Test;

    local procedure Logged(Value: Text; Expected: Text; What: Text)
    begin
        if Value <> Expected then
            Error('%1: %2, expected %3', What, Value, Expected);
    end;

    [Test]
    procedure EachPartnerInstallCountsItsOwnTests()
    var
        L1: Record "CMFK D1 Log";
        L2: Record "CMFK D2 Log";
        L3: Record "CMFK D3 Log";
        L4: Record "CMFK D4 Log";
    begin
        L1.Get('TESTS');
        L2.Get('TESTS');
        L3.Get('TESTS');
        L4.Get('TESTS');
        Logged(L1.Value + L2.Value + L3.Value + L4.Value, '1111', 'tests per app');
    end;

    [Test]
    procedure InstallGetsItsOwnCodeunit()
    var
        L1: Record "CMFK D1 Log";
    begin
        L1.Get('OWN');
        Logged(L1.Value, 'CMFK D1 Install', 'own codeunit');
    end;

    [Test]
    procedure InstallDoesNotGetACodeunitOfAnAppInstalledLater()
    var
        L1: Record "CMFK D1 Log";
    begin
        L1.Get('LATER');
        Logged(L1.Value, 'No', 'codeunit of the test app');
    end;

    [Test]
    procedure InstallFeatureKeysByEnabledAreTheTestSessions()
    var
        L2: Record "CMFK D2 Log";
        FK: Record "Feature Key";
    begin
        L2.Get('KEYS');
        FK.SetFilter(ID, '<>%1', '');
        FK.SetRange(Enabled, FK.Enabled::"All Users");
        Logged(L2.Value, Format(FK.Count()), 'enabled feature keys');
    end;
}
