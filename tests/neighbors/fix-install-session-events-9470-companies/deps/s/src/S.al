// A dependency app with a Company Triggers subscriber: without backup data it runs only in the session company.
codeunit 52996 "IS Companies S Subs"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure OnOpen()
    begin
    end;
}
