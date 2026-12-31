// A stand-in for Microsoft's login code (invented code, publisher Microsoft): it writes a row of its own, so the setup of
// its table is asked, and then raises "System Initialization".OnAfterLogin.
table 154 "Sys Log"
{
    fields { field(1; No; Integer) { } }
}

codeunit 150 "System Initialization"
{
    procedure Raise()
    begin
        OnAfterLogin();
    end;

    [IntegrationEvent(false, false, false)]
    procedure OnAfterLogin()
    begin
    end;
}

codeunit 151 "System Initialization Impl."
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure InitCompany()
    var
        S: Codeunit "System Initialization";
        L: Record "Sys Log";
    begin
        if L.Insert() then;
        S.Raise();
    end;
}
