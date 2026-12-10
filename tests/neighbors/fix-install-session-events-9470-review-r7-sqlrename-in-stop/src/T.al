codeunit 53671 "IS R7 Sql Rename Tests"
{
    Subtype = Test;

    // P48's subscriber stopped on the SQL range error of a Rename; the renamed record died with its frame, so P48's
    // install code runs as on main.
    [Test]
    procedure PartnerDependency_StopBySqlRangeRename_InstallRow()
    var
        Log: Record "IS R7 P48 Log";
    begin
        Log.Get('p48');
    end;

    // A test that reads no row of the dependency app: it runs on both binaries, so the result above is compared.
    [Test]
    procedure Control_ReadsNoDependencyRow()
    begin
    end;
}
