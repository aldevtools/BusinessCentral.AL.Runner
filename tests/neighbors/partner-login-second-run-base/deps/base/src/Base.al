// A stand-in under the Base Application's app id (invented code): its login code writes a row of table 9150, so the setup
// of that table is asked before "System Initialization".OnAfterLogin.
table 9150 "My Customer"
{
    fields { field(1; No; Integer) { } }
}

codeunit 49 "Base Login Writes"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Write()
    var
        M: Record "My Customer";
    begin
        if M.Insert() then;
    end;
}
