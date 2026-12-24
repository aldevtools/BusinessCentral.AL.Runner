table 50100 "NQT Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Integer) { }
        field(2; G; Text[20]) { }
        field(3; C; Code[20]) { }
        field(4; Amt; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50101 "NQT Head"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Name; Text[20]) { }
        field(2; "No."; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

query 50100 "NQT Grouped"
{
    elements
    {
        dataitem(Row; "NQT Row")
        {
            column(G; G) { }
            column(Cnt) { Method = Count; }
            column(Total; Amt) { Method = Sum; }
        }
    }
}

query 50101 "NQT Grouped Code"
{
    elements
    {
        dataitem(Row; "NQT Row")
        {
            column(C; C) { }
            column(Cnt) { Method = Count; }
        }
    }
}

query 50102 "NQT Plain"
{
    OrderBy = ascending(G);

    elements
    {
        dataitem(Row; "NQT Row")
        {
            column(No; "No.") { }
            column(G; G) { }
        }
    }
}

query 50103 "NQT Joined"
{
    elements
    {
        dataitem(Head; "NQT Head")
        {
            column(Name; Name) { }
            dataitem(Row; "NQT Row")
            {
                DataItemLink = G = Head.Name;
                SqlJoinType = InnerJoin;
                column(Amt; Amt) { }
            }
        }
    }
}
