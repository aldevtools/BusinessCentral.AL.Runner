// An OnAfterLogin subscriber of a session that OnRun starts sets a key, on runner 130450. Not measured on BC: the later
// codeunit answers as main does (not run).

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
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    var
        Id: Integer;
    begin
        StartSession(Id, Codeunit::"SS Login Worker");
    end;

    [Test]
    procedure Passes()
    begin
    end;
}

codeunit 78713 "SS Login Reader"
{
    Subtype = Test;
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
