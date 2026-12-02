codeunit 69690 "AOX Tests"
{
    Subtype = Test;

    [Test]
    procedure TiedInstallReadsTheOwnTableName()
    var
        L: Record "AOX D1 Log";
    begin
        L.Get('NAME');
        if L.Value <> 'AOX D1 Log' then
            Error('name: %1', L.Value);
    end;

    [Test]
    procedure TiedInstallSeesTheOtherAppsTable()
    var
        L: Record "AOX D1 Log";
    begin
        L.Get('OTHER');
        if L.Value <> 'Yes' then
            Error('other: %1', L.Value);
    end;

    [Test]
    procedure TiedInstallCountsTheOtherAppsRows()
    var
        L: Record "AOX D1 Count Log";
    begin
        L.Get('COUNT');
        if L.Value = '0' then
            Error('count: %1', L.Value);
    end;
}
