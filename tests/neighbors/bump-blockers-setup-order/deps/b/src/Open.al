codeunit 50250 "NBO B Open"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure OnOpen()
    var
        Log: Record "NBO Log";
    begin
        Log.E := 'open b';
        Log.Insert();
    end;
}
