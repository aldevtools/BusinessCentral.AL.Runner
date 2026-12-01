codeunit 51226 "Unit Limit B6 Subscriber 8006"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Unit Limit Events 8006", 'OnRegisterPrefix', '', false, false)]
    local procedure HandleRegister(var Map: Dictionary of [Text, Text])
    begin
        if not Map.ContainsKey('B6') then
            Map.Add('B6', 'PFX-B6');
    end;
}
