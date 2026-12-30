codeunit 50100 "Awaiting Fixture Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Fixture_Passes()
    begin
        if 1 + 1 <> 2 then
            Error('arithmetic');
    end;

    [Test]
    procedure Fixture_AlsoPasses()
    var
        Text: Text;
    begin
        Text := 'a' + 'b';
        if Text <> 'ab' then
            Error('text');
    end;
}
