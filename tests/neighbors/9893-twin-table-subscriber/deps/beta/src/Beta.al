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
