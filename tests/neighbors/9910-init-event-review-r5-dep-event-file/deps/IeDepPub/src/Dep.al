// A dependency app's event, raised by an OnAfterInitialization subscriber of the app under test.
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
