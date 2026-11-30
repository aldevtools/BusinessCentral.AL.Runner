codeunit 68190 "AOU Tests"
{
    Subtype = Test;

    // Two apps with no dependency path; D1's install reads Object Name of its own Codeunit row by a field read of the buffer that holds the row.
    // Corpus PR 1756 measures the columns of Table and TableData rows only (al-runner issue 9807).
    [Test]
    procedure TiedInstallReadsTheOwnCodeunitName()
    var
        L: Record "AOU D1 Log";
    begin
        L.Get('V');
        if L.Value <> 'AOU D1 Read' then
            Error('name: %1', L.Value);
    end;
}
