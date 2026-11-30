codeunit 71380 "IPC Tests"
{
    Subtype = Test;

    // Two apps with no dependency path. D1's install reads D2's codeunit in CodeUnit Metadata. BC lists D2's rows in
    // D1's install only when D2 was installed first (corpus PR 1730: no row of an app installed later).
    [Test]
    procedure TiedInstallReadsTheOtherAppsCodeunitMetadata()
    var
        L: Record "IPC D1 Log";
        R: Codeunit "IPC D1 Read";
    begin
        L.Get('OTHERCM');
        if L.Value <> R.Describe('OTHERCM') then
            Error('install %1, session %2', L.Value, R.Describe('OTHERCM'));
    end;

    // Reads no log table: it runs on both sides, so the two runs are compared.
    [Test]
    procedure TestThatReadsNoLog()
    begin
    end;
}
