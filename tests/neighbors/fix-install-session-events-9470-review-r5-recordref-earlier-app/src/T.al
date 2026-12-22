codeunit 53580 "IS R5 Tests"
{
    Subtype = Test;

    // P27's install code copied a RecordRef by assignment; both handles are gone. P28's stopped subscriber changed
    // nothing, so P28's install code runs as on main.
    [Test]
    procedure PartnerDependency_StopAfterEarlierRecordRefCopy_InstallRow()
    var
        Log: Record "IS R5 P28 Log";
    begin
        Log.FindFirst();
        if Log.K <> 'p28' then
            Error('got %1', Log.K);
    end;

    // A test that reads no row of the dependency apps: it runs on both binaries, so the result above is compared.
    [Test]
    procedure Control_ReadsNoDependencyRow()
    begin
    end;
}
