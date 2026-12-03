// A dependency app's event. The static reach of an OnAfterInitialization subscriber does not follow its subscribers in
// the app under test.
codeunit 50100 "IE Dep Publisher"
{
    procedure Fire()
    begin
        OnFired();
    end;

    [IntegrationEvent(false, false)]
    procedure OnFired()
    begin
    end;
}
