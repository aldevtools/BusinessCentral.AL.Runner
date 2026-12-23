namespace Neighbor.Beta;

table 50100 "Shared Row"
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

page 50101 "Shared View"
{
    PageType = Card;
    SourceTable = "Shared Row";
}

table 50102 "Shared Wide"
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

    procedure Int()
    begin
        OnInt();
    end;

    [InternalEvent(false)]
    local procedure OnInt()
    begin
    end;
}

table 50103 "Shared Internal"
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

codeunit 50104 "Shared Pub Cu"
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

table 50105 "Both Row"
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

codeunit 50106 "Both Cu"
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

codeunit 50107 "Raise Beta Both"
{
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
