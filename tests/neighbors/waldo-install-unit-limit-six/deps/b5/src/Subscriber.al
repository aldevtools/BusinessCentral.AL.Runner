codeunit 51225 "Unit Limit B5 Subscriber 8006"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Unit Limit Events 8006", 'OnRegisterPrefix', '', false, false)]
    local procedure HandleRegister(var Map: Dictionary of [Text, Text])
    begin
        if not Map.ContainsKey('B5') then
            Map.Add('B5', 'PFX-B5');
    end;
}
