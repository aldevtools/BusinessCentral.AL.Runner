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
}
