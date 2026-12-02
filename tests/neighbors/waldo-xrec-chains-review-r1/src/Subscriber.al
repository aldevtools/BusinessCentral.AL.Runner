// The one subscriber of Customer's OnBeforeVATRegistrationValidation, in the app under test as in corpus PR 1837
// (XRecChainsObjects.al), with one mode per chain B neighbor.
codeunit 54900 "NWR Cust Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::Customer, 'OnBeforeVATRegistrationValidation', '', false, false)]
    local procedure OnBeforeVATRegistrationValidation(var Customer: Record Customer; var IsHandled: Boolean)
    var
        Log: Codeunit "NWR Log";
    begin
        case Log.Mode() of
            '':
                exit;
            'b':
                Customer.ValidateRegistrationNoNwr();
            'bassign':
                Customer.AssignXRecNwr();
            'bcuassign':
                Customer.CodeunitAssignsNwr();
            'bother':
                Customer.OtherAppNwr();
        end;
        IsHandled := true;
    end;
}
