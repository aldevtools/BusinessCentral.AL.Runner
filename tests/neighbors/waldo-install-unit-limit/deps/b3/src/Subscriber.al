codeunit 51123 "Unit Limit B3 Subscriber 8005"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Unit Limit Events 8005", 'OnRegisterPrefix', '', false, false)]
    local procedure HandleRegister(var Map: Dictionary of [Text, Text])
    begin
        if not Map.ContainsKey('B3') then
            Map.Add('B3', 'PFX-B3');
    end;
}
