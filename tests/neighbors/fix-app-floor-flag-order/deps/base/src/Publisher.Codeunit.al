// The publisher and the stand-in base app's own subscriber (higher codeunit id than the floor app's).
codeunit 50285 "NB Order Log"
{
    SingleInstance = true;
    var
        Log: Text;

    procedure Add(S: Text)
    begin
        Log += S + ';';
    end;

    procedure Get(): Text
    begin
        exit(Log);
    end;
}

codeunit 50286 "NB Order Pub"
{
    procedure Raise(): Text
    var
        L: Codeunit "NB Order Log";
    begin
        OnOrder();
        exit(L.Get());
    end;

    [IntegrationEvent(false, false)]
    procedure OnOrder()
    begin
    end;
}

codeunit 50289 "NB Order Base Sub"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB Order Pub", 'OnOrder', '', false, false)]
    local procedure H()
    var
        L: Codeunit "NB Order Log";
    begin
        L.Add('Base');
    end;
}
