codeunit 51222 "Unit Limit B2 Subscriber 8006"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Unit Limit Events 8006", 'OnRegisterPrefix', '', false, false)]
    local procedure HandleRegister(var Map: Dictionary of [Text, Text])
    begin
        if not Map.ContainsKey('B2') then
            Map.Add('B2', 'PFX-B2');
    end;
}
