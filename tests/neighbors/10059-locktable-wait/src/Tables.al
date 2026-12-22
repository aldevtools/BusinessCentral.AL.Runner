// The tables of the neighbor tests: one per table fact corpus PR 1858 measures or leaves out.
table 50592 "NLW Row"
{
    DataClassification = SystemMetadata;
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 50593 "NLW Temp Type"
{
    DataClassification = SystemMetadata;
    TableType = Temporary;
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 50596 "NLW Extended"
{
    DataClassification = SystemMetadata;
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }
}

tableextension 50597 "NLW Extended X" extends "NLW Extended"
{
    fields { field(50597; Extra; Integer) { } }
}

table 50598 "NLW Normal Type"
{
    DataClassification = SystemMetadata;
    TableType = Normal;
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 50599 "NLW Crm"
{
    DataClassification = SystemMetadata;
    TableType = CRM;
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }
}
