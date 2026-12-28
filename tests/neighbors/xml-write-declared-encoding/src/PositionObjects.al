// The second writers and the Blob field of Position.al.
table 79605 "WDE Rec"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; PK; Integer) { }
        field(2; Data; Blob) { }
        field(3; Txt; Text[20]) { }
        field(4; Pic; Media) { }
    }
    keys { key(PK; PK) { Clustered = true; } }
}
query 79606 "WDE Query"
{
    QueryType = Normal;
    elements
    {
        dataitem(Rec; "WDE Rec")
        {
            column(PK; PK) { }
            column(Txt; Txt) { }
        }
    }
}
xmlport 79607 "WDE Port"
{
    Direction = Export;
    Format = Xml;
    schema
    {
        textelement(port)
        {
            textelement(v)
            {
                trigger OnBeforePassVariable()
                begin
                    v := 'q';
                end;
            }
        }
    }
}
