codeunit 50130 "NB App Open"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure OnCompleted()
    begin
        Error('boom');
    end;
}

codeunit 50131 "NB Test Session Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Completed_Error_Swallowed_And_The_Test_Runs()
    begin
    end;
}
