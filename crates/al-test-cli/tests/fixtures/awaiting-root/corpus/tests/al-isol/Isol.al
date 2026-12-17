codeunit 50200 "Awaiting Fixture Isolation"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Isolation_One()
    begin
        if 2 * 2 <> 4 then
            Error('arithmetic');
    end;

    [Test]
    procedure Isolation_Two()
    begin
        if 3 * 3 <> 9 then
            Error('arithmetic');
    end;
}
