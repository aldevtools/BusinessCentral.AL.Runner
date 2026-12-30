// A second dependency app: its login subscriber changes a holder of the first one.
codeunit 60930 "PL Login Two"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure Login()
    var
        Two: Codeunit "PL Two Logins";
    begin
        Two.Fill('two');
    end;
}
