namespace Neighbor.Epsilon;

table 50130 "Access Row"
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

codeunit 50131 "Access Cu"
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

codeunit 50132 "Raise Epsilon"
{
    procedure Table()
    var
        Row: Record "Access Row";
    begin
        Row.Ping();
    end;

    procedure Cu()
    var
        Publisher: Codeunit "Access Cu";
    begin
        Publisher.Ping();
    end;
}
