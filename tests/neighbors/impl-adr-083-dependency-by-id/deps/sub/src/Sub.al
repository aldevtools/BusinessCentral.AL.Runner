// A dependency app's subscriber to Company Triggers 2000000003 written with the bare id (al-vm
// `Registry::dependency_platform_by_id`): a refused step every test of the run runs after.
codeunit 58390 "ARD By Id Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, 2000000003, 'OnCompanyOpen', '', false, false)]
    local procedure OnCompanyOpen()
    begin
    end;
}
