// A key that an OnCompanyOpen subscriber of a started session sets, from a test method. Not measured on BC: the later
// codeunit answers as main does (not run).

codeunit 78700 "SS Open Sets"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure OnOpen()
    begin
        if CurrentClientType() = ClientType::Background then
            IsolatedStorage.Set('SS-OPEN', 's', DataScope::Module);
    end;
}

codeunit 78701 "SS Open Worker"
{
}

codeunit 78702 "SS Open Writer"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Starts()
    var
        Id: Integer;
    begin
        StartSession(Id, Codeunit::"SS Open Worker");
    end;
}

codeunit 78703 "SS Open Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Reads()
    var
        Found: Text;
    begin
        if not IsolatedStorage.Get('SS-OPEN', DataScope::Module, Found) then
            Error('SS-OPEN is absent');
    end;
}
