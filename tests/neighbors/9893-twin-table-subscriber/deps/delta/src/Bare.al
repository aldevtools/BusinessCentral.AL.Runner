table 50125 "Bare Row"
{
    Access = Internal;
    fields
    {
        field(1; K; Integer) { }
    }

    procedure Ping()
    begin
        OnPing();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPing()
    begin
    end;
}

codeunit 50126 "Bare Cu"
{
    Access = Internal;
    procedure Ping()
    begin
        OnCuPing();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnCuPing()
    begin
    end;
}

codeunit 50127 "Raise Bare"
{
    procedure BareTable()
    var
        Row: Record "Bare Row";
    begin
        Row.Ping();
    end;

    procedure BareCu()
    var
        Publisher: Codeunit "Bare Cu";
    begin
        Publisher.Ping();
    end;
}
