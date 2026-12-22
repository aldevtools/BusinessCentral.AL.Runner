codeunit 53608 "IS R6 SetTableView Stop Tests"
{
    Subtype = Test;

    // P32's stopped subscriber called SetTableView on a local report; report and record are gone with its frame, so
    // P32's install code runs as on main.
    [Test]
    procedure PartnerDependency_StopAfterLocalSetTableView_InstallRow()
    var
        Log: Record "IS R6 P32 Log";
    begin
        Log.FindFirst();
        if Log.K <> 'p32' then
            Error('got %1', Log.K);
    end;

    // A test that reads no row of the dependency app: it runs on both binaries, so the result above is compared.
    [Test]
    procedure Control_ReadsNoDependencyRow()
    begin
    end;
}
