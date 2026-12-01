namespace Neighbor.Beta;

table 50100 "Shared Row"
{
    fields
    {
        field(1; K; Integer) { }
    }
}

page 50101 "Shared View"
{
    PageType = Card;
    SourceTable = "Shared Row";
}
