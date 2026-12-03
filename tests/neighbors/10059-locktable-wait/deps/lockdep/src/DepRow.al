// A table of a dependency app (corpus PR 1858 measures Base Application's Customer and Currency).
table 50580 "NLW Dep Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; K; Integer) { }
    }

    keys
    {
        key(PK; K) { Clustered = true; }
    }
}
