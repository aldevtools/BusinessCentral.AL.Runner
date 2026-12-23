namespace Neighbor.Zeta;

table 50140 "Access Row"
{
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

codeunit 50141 "Access Cu"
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

table 50143 "Lone Row"
{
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

codeunit 50144 "Lone Cu"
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

codeunit 50142 "Raise Zeta"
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

    procedure WrittenTable()
    var
        Row: Record "Written Row";
    begin
        Row.Ping();
    end;

    procedure WrittenCu()
    var
        Publisher: Codeunit "Written Cu";
    begin
        Publisher.Ping();
    end;

    procedure BothTable()
    var
        Row: Record "Both Row";
    begin
        Row.Ping();
    end;

    procedure BothCu()
    var
        Publisher: Codeunit "Both Cu";
    begin
        Publisher.Ping();
    end;
}

table 50145 "Bare Row"
{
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

codeunit 50146 "Bare Cu"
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

table 50147 "Written Row"
{
    Access = Public;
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

codeunit 50147 "Written Cu"
{
    Access = Public;

    procedure Ping()
    begin
        OnCuPing();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnCuPing()
    begin
    end;
}

table 50148 "Both Row"
{
    Access = Public;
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

codeunit 50148 "Both Cu"
{
    Access = Public;

    procedure Ping()
    begin
        OnCuPing();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnCuPing()
    begin
    end;
}

table 50149 "Ext Row"
{
    fields
    {
        field(1; K; Integer) { }
    }
}
