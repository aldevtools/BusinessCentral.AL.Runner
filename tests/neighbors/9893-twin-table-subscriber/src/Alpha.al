namespace Neighbor.Alpha;

table 50150 "Shared Row"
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

page 50151 "Shared View"
{
    PageType = Card;
    SourceTable = "Shared Row";
}

table 50154 "Shared Wide"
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

table 50155 "Shared Internal"
{
    Access = Internal;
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

tableextension 50156 "Shared Wide Ext" extends "Shared Wide"
{
    procedure ExtPing()
    begin
        OnExtPing();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnExtPing()
    begin
    end;

    procedure ExtBiz()
    begin
        OnExtBiz();
    end;

    [BusinessEvent(false)]
    local procedure OnExtBiz()
    begin
    end;

    procedure ExtInt()
    begin
        OnExtInt();
    end;

    [InternalEvent(false)]
    local procedure OnExtInt()
    begin
    end;
}
