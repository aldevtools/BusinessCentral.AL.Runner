codeunit 51100 "Unit Limit Events 8005"
{
    SingleInstance = true;

    var
        Prefixes: Dictionary of [Text, Text];

    // called from A's install: asks every subscriber for its prefix and keeps them (SingleInstance state, not a row)
    procedure InitializeMappings()
    begin
        OnRegisterPrefix(Prefixes);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRegisterPrefix(var Map: Dictionary of [Text, Text])
    begin
    end;
}
