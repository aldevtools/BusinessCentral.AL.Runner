codeunit 68090 "AOC Tests"
{
    Subtype = Test;

    // Four apps with no dependency path read AllObj and AllObjWithCaption in their install code (al-runner issue 9807).
    // Each install logs what it read; the test compares it with the same read in the test session.
    local procedure Check(Kind: Code[20])
    var
        L: Record "AOC D1 Log";
        R: Codeunit "AOC D1 Read";
    begin
        L.Get(Kind);
        if L.Value <> R.Describe(Kind) then
            Error('%1: install %2, session %3', Kind, L.Value, R.Describe(Kind));
        if L.Value = 'No' then
            Error('%1: no row', Kind);
    end;

    [Test]
    procedure TiedInstallReadsTheOwnTableNameAndRuntimePackage()
    begin
        Check('NAME');
    end;

    [Test]
    procedure TiedInstallReadsTheOwnTableDataCaptionColumns()
    begin
        Check('CAP');
    end;

    [Test]
    procedure TiedInstallReadsThePlatformAllObjTableRow()
    begin
        Check('PLAT');
    end;

    [Test]
    procedure TiedInstallReadsThePlatformCompanyCaption()
    begin
        Check('COMP');
    end;
}
