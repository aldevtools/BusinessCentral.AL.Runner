codeunit 50151 "NB B Open"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Company Triggers", 'OnCompanyOpen', '', false, false)]
    local procedure OnOpen()
    var
        Arm: Record "NB Base Arm";
        Seen: Record "NB Seen";
    begin
        if Arm.Get(2) then begin
            Seen.E := 'b';
            Seen.Insert();
        end;
    end;
}
