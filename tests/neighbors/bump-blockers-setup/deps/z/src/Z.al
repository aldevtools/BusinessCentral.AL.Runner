codeunit 50152 "NB Z Open"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure OnOpen()
    var
        Arm: Record "NB Base Arm";
        Seen: Record "NB Seen";
    begin
        if Arm.Get(2) then begin
            Seen.E := 'z';
            Seen.Insert();
        end;
    end;
}
