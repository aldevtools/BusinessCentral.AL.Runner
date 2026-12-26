codeunit 50210 "NBO M Open"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure OnOpen()
    var
        Log: Record "NBO Log";
    begin
        Log.E := 'open m';
        Log.Insert();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpenCompleted', '', false, false)]
    local procedure OnCompleted()
    var
        Log: Record "NBO Log";
    begin
        Log.E := 'completed m';
        Log.Insert();
    end;
}
