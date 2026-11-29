codeunit 53585 "IS R5 Stop Tests"
{
    Subtype = Test;

    // P29's stopped subscriber copied a RecordRef into a local; both handles are gone with its frame, so P29's install
    // code runs as on main.
    [Test]
    procedure PartnerDependency_StopAfterOwnRecordRefCopy_InstallRow()
    var
        Log: Record "IS R5 P29 Log";
    begin
        Log.FindFirst();
        if Log.K <> 'p29' then
            Error('got %1', Log.K);
    end;

    // A test that reads no row of the dependency app: it runs on both binaries, so the result above is compared.
    [Test]
    procedure Control_ReadsNoDependencyRow()
    begin
    end;
}
