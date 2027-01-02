/// Review of runner PR 13023, round 2: a login that counts its logins and calls a SingleInstance codeunit whose one global
/// is a codeunit that holds nothing (Microsoft's "Client Type Management"). Held codeunits with state:
/// partner_login_read_rule.rs, a_login_that_reaches_a_single_instance_codeunit_that_holds_a_codeunit.
codeunit 88700 "RV Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", OnAfterLogin, '', false, false)]
    local procedure L()
    var
        ClientTypes: Codeunit "Client Type Management";
        T: Text;
        N: Integer;
    begin
        if ClientTypes.GetCurrentClientType() = ClientType::Background then
            exit;
        if IsolatedStorage.Get('Count', T) then
            Evaluate(N, T);
        N += 1;
        IsolatedStorage.Set('Count', Format(N));
    end;
}
