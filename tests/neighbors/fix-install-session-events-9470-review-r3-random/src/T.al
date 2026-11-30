codeunit 53470 "IS R3 Tests"
{
    Subtype = Test;

    // P5's install code draws from the Random sequence its stopped subscriber moved: refused (the reader).
    [Test]
    procedure PartnerDependency_RandomReadAfterStop_InstallRow()
    var
        Log: Record "IS R3 P5 Log";
    begin
        Log.FindFirst();
        if CopyStr(Log.K, 1, 3) <> 'p5 ' then
            Error('got %1', Log.K);
    end;

    // A test that reads no row of the dependency app: it runs on both binaries, so the refusal above is compared.
    [Test]
    procedure Control_ReadsNoDependencyRow()
    begin
    end;
}
