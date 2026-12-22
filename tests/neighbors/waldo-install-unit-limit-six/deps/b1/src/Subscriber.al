codeunit 51221 "Unit Limit B1 Subscriber 8006"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Unit Limit Events 8006", 'OnRegisterPrefix', '', false, false)]
    local procedure HandleRegister(var Map: Dictionary of [Text, Text])
    begin
        if not Map.ContainsKey('B1') then
            Map.Add('B1', 'PFX-B1');
    end;
}
