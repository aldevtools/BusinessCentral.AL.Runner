// An OnAfterLogin subscriber of a session that a test method starts sets a key. Not measured on BC: the later codeunit
// answers as main does (not run).

codeunit 78710 "SS Login Sets"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure OnLogin()
    begin
        if CurrentClientType() = ClientType::Background then
            IsolatedStorage.Set('SS-LOGIN', 's', DataScope::Module);
    end;
}

codeunit 78711 "SS Login Worker"
{
}

codeunit 78712 "SS Login Writer"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Starts()
    var
        Id: Integer;
    begin
        StartSession(Id, Codeunit::"SS Login Worker");
    end;
}

codeunit 78713 "SS Login Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Reads()
    var
        Found: Text;
    begin
        if not IsolatedStorage.Get('SS-LOGIN', DataScope::Module, Found) then
            Error('SS-LOGIN is absent');
    end;
}
