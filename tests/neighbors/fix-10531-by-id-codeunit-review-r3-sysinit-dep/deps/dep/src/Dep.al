// A dependency app's by-id subscribers to System Initialization 150: raised at the login only, which the runtime does not model for
// it (the name form included); the head keeps main's refusal.
codeunit 50750 "NB R3 Sys Dep Subs"
{
    [EventSubscriber(ObjectType::Codeunit, 150, 'OnAfterLogin', '', false, false)]
    local procedure Login()
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, 150, 'OnAfterInitialization', '', true, true)]
    local procedure Init()
    begin
    end;
}
