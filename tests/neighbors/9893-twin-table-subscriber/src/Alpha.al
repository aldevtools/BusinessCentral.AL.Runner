namespace Neighbor.Alpha;

table 50150 "Shared Row"
{
    fields
    {
        field(1; K; Integer) { }
    }
}

page 50151 "Shared View"
{
    PageType = Card;
    SourceTable = "Shared Row";
}
