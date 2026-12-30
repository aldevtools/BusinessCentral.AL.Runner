// Names Base Application, which `--no-deps` does not load: the runner does not run these tests.
codeunit 50101 "Awaiting Fixture Needs App"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure NeedsApp_One()
    begin
        Check();
    end;

    local procedure Check()
    var
        Cust: Record Customer;
    begin
        Cust.DeleteAll();
    end;
}
