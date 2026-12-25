table 50100 "NQT Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Integer) { }
        field(2; G; Text[20]) { }
        field(3; C; Code[20]) { }
        field(4; Amt; Integer) { }
        field(5; N; Text[20]) { }
        field(6; T; Time) { }
        field(7; Heads; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NQT Head" where("No." = field("No.")));
        }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(TKey; T) { }
    }
}

table 50101 "NQT Head"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Name; Text[20]) { }
        field(2; "No."; Integer) { }
        field(3; "Ends A"; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NQT Row" where(G = filter('*A')));
        }
        field(4; "G Filter"; Text[20]) { FieldClass = FlowFilter; }
        field(5; "Flow Filtered"; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("NQT Row" where(G = field("G Filter")));
        }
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
            filter(RowG; G) { }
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

query 50104 "NQT Grouped Key"
{
    elements
    {
        dataitem(Row; "NQT Row")
        {
            column(Amt; Amt) { }
            column(G; G) { }
            column(Cnt) { Method = Count; }
        }
    }
}

query 50105 "NQT Grouped Static"
{
    elements
    {
        dataitem(Row; "NQT Row")
        {
            column(G; G) { ColumnFilter = G = filter('*A'); }
            column(Cnt) { Method = Count; }
        }
    }
}

query 50106 "NQT Grouped ItemFilter"
{
    elements
    {
        dataitem(Row; "NQT Row")
        {
            DataItemTableFilter = G = filter('*A');
            column(G; G) { }
            column(Cnt) { Method = Count; }
        }
    }
}

query 50107 "NQT Grouped Element"
{
    elements
    {
        dataitem(Row; "NQT Row")
        {
            column(G; G) { }
            column(Cnt) { Method = Count; }
            filter(RowG; G) { }
        }
    }
}

table 50102 "NQT Ref"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Integer) { }
        field(2; Star; Integer) { TableRelation = "NQT Row"."No." where(G = filter('*A')); }
        field(3; Plain; Integer) { TableRelation = "NQT Row"."No." where(G = filter('A')); }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

query 50108 "NQT Left Grouped"
{
    elements
    {
        dataitem(Head; "NQT Head")
        {
            dataitem(Row; "NQT Row")
            {
                DataItemLink = G = Head.Name;
                SqlJoinType = LeftOuterJoin;
                column(G; G) { }
                column(Cnt) { Method = Count; }
            }
        }
    }
}

query 50109 "NQT Grouped Two"
{
    elements
    {
        dataitem(Row; "NQT Row")
        {
            column(G; G) { }
            column(N; N) { }
            column(Cnt) { Method = Count; }
        }
    }
}

table 50103 "NQT Keyed"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; K; Text[20]) { }
        field(2; G; Text[20]) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

query 50110 "NQT Grouped Keyed"
{
    elements
    {
        dataitem(Keyed; "NQT Keyed")
        {
            column(G; G) { }
            column(Cnt) { Method = Count; }
        }
    }
}

// Group keys a scan cannot read from one row of the last data item: the filter stays a row filter, as on main.
query 50111 "NQT Grouped Two Items"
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
                column(G; G) { }
                column(Cnt) { Method = Count; }
            }
        }
    }
}

query 50112 "NQT Grouped Parent"
{
    elements
    {
        dataitem(Row; "NQT Row")
        {
            column(G; G) { }
            dataitem(Head; "NQT Head")
            {
                DataItemLink = "No." = Row."No.";
                SqlJoinType = InnerJoin;
                column(Cnt) { Method = Count; }
            }
        }
    }
}

query 50113 "NQT Grouped FlowField"
{
    elements
    {
        dataitem(Row; "NQT Row")
        {
            column(G; G) { }
            column(Heads; Heads) { }
            column(Cnt) { Method = Count; }
        }
    }
}

query 50114 "NQT Grouped Virtual"
{
    elements
    {
        dataitem(Obj; AllObj)
        {
            column(Name; "Object Name") { }
            column(Cnt) { Method = Count; }
        }
    }
}
