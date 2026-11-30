codeunit 71280 "IPO Tests"
{
    Subtype = Test;

    // Four apps with no dependency path. D1's install reads the caption of D2's codeunit through a lookup FlowField.
    // BC shows D2's Codeunit row in D1's install only when D2 was installed first (corpus PR 1608 AoCheck).
    [Test]
    procedure TiedInstallCalcFieldsTheOtherAppsCodeunitCaption()
    var
        L: Record "IPO D1 Log";
        R: Codeunit "IPO D1 Read";
    begin
        L.Get('OTHERCAP');
        if L.Value <> R.Describe('OTHERCAP') then
            Error('install %1, session %2', L.Value, R.Describe('OTHERCAP'));
    end;
}
