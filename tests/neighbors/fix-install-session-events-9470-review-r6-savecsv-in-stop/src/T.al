codeunit 53638 "IS R6 SaveAsCsv Stop Tests"
{
    Subtype = Test;

    // P40's stopped subscriber wrote a Query as CSV into a local temporary Blob, which is gone with its frame, so P40's
    // install code runs as on main.
    [Test]
    procedure PartnerDependency_StopAfterLocalSaveAsCsv_InstallRow()
    var
        Log: Record "IS R6 P40 Log";
    begin
        Log.FindFirst();
        if Log.K <> 'p40' then
            Error('got %1', Log.K);
    end;

    // A test that reads no row of the dependency app: it runs on both binaries, so the result above is compared.
    [Test]
    procedure Control_ReadsNoDependencyRow()
    begin
    end;
}
