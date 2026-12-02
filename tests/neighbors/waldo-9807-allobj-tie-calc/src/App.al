codeunit 68390 "AOK Tests"
{
    Subtype = Test;

    // Two apps with no dependency path; D1's install reads Object Name of its own Codeunit row by a lookup FlowField over AllObjWithCaption (CalcFields).
    // Corpus PR 1756 measures the columns of Table and TableData rows only (al-runner issue 9807).
    [Test]
    procedure TiedInstallReadsTheOwnCodeunitName()
    var
        L: Record "AOK D1 Log";
    begin
        L.Get('V');
        if L.Value <> 'AOK D1 Read' then
            Error('name: %1', L.Value);
    end;
}
