codeunit 53560 "IS R4 Tests"
{
    Subtype = Test;

    // P24's install code draws after its stopped subscriber seeded the sequence again (P23's subscriber seeded it in P23's
    // install session): refused (the reader).
    [Test]
    procedure PartnerDependency_RandomReseededAfterEarlierSeed_InstallRow()
    var
        Log: Record "IS R4 P24 Log";
    begin
        Log.FindFirst();
        if CopyStr(Log.K, 1, 4) <> 'p24 ' then
            Error('got %1', Log.K);
    end;

    // A test that reads no row of the dependency apps: it runs on both binaries, so the result above is compared.
    [Test]
    procedure Control_ReadsNoDependencyRow()
    begin
    end;
}
