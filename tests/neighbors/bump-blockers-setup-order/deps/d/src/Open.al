codeunit 50220 "NBO D Open"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure OnOpen()
    var
        Log: Record "NBO Log";
    begin
        Log.E := 'open d';
        Log.Insert();
    end;
}
