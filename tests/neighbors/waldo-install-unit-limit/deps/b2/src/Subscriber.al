codeunit 51122 "Unit Limit B2 Subscriber 8005"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Unit Limit Events 8005", 'OnRegisterPrefix', '', false, false)]
    local procedure HandleRegister(var Map: Dictionary of [Text, Text])
    begin
        if not Map.ContainsKey('B2') then
            Map.Add('B2', 'PFX-B2');
    end;
}
