codeunit 51223 "Unit Limit B3 Subscriber 8006"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Unit Limit Events 8006", 'OnRegisterPrefix', '', false, false)]
    local procedure HandleRegister(var Map: Dictionary of [Text, Text])
    begin
        if not Map.ContainsKey('B3') then
            Map.Add('B3', 'PFX-B3');
    end;
}
