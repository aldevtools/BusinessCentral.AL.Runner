codeunit 51121 "Unit Limit B1 Subscriber 8005"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Unit Limit Events 8005", 'OnRegisterPrefix', '', false, false)]
    local procedure HandleRegister(var Map: Dictionary of [Text, Text])
    begin
        if not Map.ContainsKey('B1') then
            Map.Add('B1', 'PFX-B1');
    end;
}
