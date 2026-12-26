codeunit 50130 "NB App Open"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure OnOpen()
    var
        Log: Record "NB Log";
    begin
        Log.E := 'app';
        Log.Insert();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure OnCompleted()
    var
        Log: Record "NB Log";
    begin
        Log.E := 'completed, undone';
        Log.Insert();
        Error('boom');
    end;
}

codeunit 50131 "NB Test Session Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Dependency_App_First_And_Completed_Error_Swallowed()
    var
        Log: Record "NB Log";
        Actual: Text;
    begin
        if Log.FindSet() then
            repeat
                Actual += Log.E + ';';
            until Log.Next() = 0;
        if Actual <> 'base;app;' then
            Error('base;app; expected, %1 found', Actual);
    end;
}
