table 50150 "Y Uni"
{
    DataClassification = CustomerContent;
    fields
    {
        field(1; K; Code[10]) { }
        field(2; U; Code[10]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
        key(UK; U) { Unique = true; }
    }
}
