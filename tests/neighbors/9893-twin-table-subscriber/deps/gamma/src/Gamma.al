namespace Neighbor.Gamma;

table 50110 "Shared Wide"
{

    fields
    {
        field(1; K; Integer) { }
    }

    keys
    {
        key(PK; K) { }
    }

    procedure Ping()
    begin
        OnPing();
    end;

    procedure Biz()
    begin
        OnBiz();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPing()
    begin
    end;

    [BusinessEvent(false)]
    local procedure OnBiz()
    begin
    end;
}

codeunit 50111 "Shared Pub Cu"
{
    procedure Ping()
    begin
        OnCuPing();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnCuPing()
    begin
    end;
}
