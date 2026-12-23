namespace Neighbor.Delta;

table 50120 "Access Row"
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

codeunit 50121 "Access Cu"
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

table 50123 "Lone Row"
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

codeunit 50124 "Lone Cu"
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

codeunit 50122 "Raise Delta"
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

    procedure LoneTable()
    var
        Row: Record "Lone Row";
    begin
        Row.Ping();
    end;

    procedure LoneCu()
    var
        Publisher: Codeunit "Lone Cu";
    begin
        Publisher.Ping();
    end;
}
