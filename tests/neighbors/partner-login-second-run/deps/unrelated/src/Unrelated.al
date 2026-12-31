// A dependency app that does not depend on the holders' app and still reaches its code, by a codeunit id.
codeunit 60940 "PL Unrelated"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure Completed()
    begin
        Codeunit.Run(60914);
    end;
}
