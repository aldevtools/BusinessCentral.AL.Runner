// al-runner issue 10439: a user's OnCompanyOpenCompleted subscriber reaches GetPermissionSetRelations through a role check.
// The subscriber runs before the first test of every company, so a refusal here stops the whole suite.
codeunit 54412 "NB39 Company Open"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Completed()
    var
        Helper: DotNet NB10439Helper;
        Arr: DotNet NB10439Relations;
        App: Guid;
    begin
        Evaluate(App, '7c2e9a41-0b3d-4f6e-8a12-104390000001');
        Arr := Helper.GetPermissionSetRelations('NB39 ROOT', App, 0, 0);
        if Arr.Length <> 3 then
            Error('OnCompanyOpenCompleted read %1 relations of NB39 ROOT', Arr.Length);
    end;
}
