codeunit 51124 "Unit Limit B4 Subscriber 8005"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Unit Limit Events 8005", 'OnRegisterPrefix', '', false, false)]
    local procedure HandleRegister(var Map: Dictionary of [Text, Text])
    begin
        if not Map.ContainsKey('B4') then
            Map.Add('B4', 'PFX-B4');
    end;
}
