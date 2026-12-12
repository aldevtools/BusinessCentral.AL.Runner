// A stand-in app with the publisher Microsoft (Base Application does not fit the memory limit of the neighbor run); its codeunit is
// no codeunit of the measured list (Format Address of Base Application, System Initialization of the System Application).
codeunit 50620 "NB Cu Ms Pub"
{
    procedure Raise(): Text
    var
        Collected: Text;
    begin
        OnMs(Collected);
        exit(Collected);
    end;

    [IntegrationEvent(false, false)]
    procedure OnMs(var Collected: Text)
    begin
    end;
}
