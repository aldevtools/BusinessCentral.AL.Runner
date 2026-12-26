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

    // Codeunit isolation: StartSession is refused with BC's text, as before.
    [Test]
    procedure StartSession_Outside_Disabled_Isolation()
    var
        Id: Integer;
    begin
        asserterror StartSession(Id, Codeunit::"NB Started");
        if GetLastErrorText() <> 'Sessions can only be started in tests that are run by a TestRunner that has TestIsolation set to Disabled.' then
            Error(GetLastErrorText());
    end;
}

codeunit 50132 "NB Started"
{
    trigger OnRun()
    begin
    end;
}
