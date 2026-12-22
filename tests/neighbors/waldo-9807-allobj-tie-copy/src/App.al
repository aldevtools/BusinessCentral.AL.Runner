codeunit 68290 "AOY Tests"
{
    Subtype = Test;

    // Two apps with no dependency path; D1's install reads Object Name of its own Codeunit row by a field read of a := copy of the buffer.
    // Corpus PR 1756 measures the columns of Table and TableData rows only (al-runner issue 9807).
    [Test]
    procedure TiedInstallReadsTheOwnCodeunitName()
    var
        L: Record "AOY D1 Log";
    begin
        L.Get('V');
        if L.Value <> 'AOY D1 Read' then
            Error('name: %1', L.Value);
    end;
}
