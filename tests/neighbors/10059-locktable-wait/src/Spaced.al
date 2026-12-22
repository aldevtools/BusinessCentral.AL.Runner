namespace NlwLock.Space;

// A table declared in a namespace: the text carries the bare name (corpus PR 1858, Table_Spaced).
table 50600 "NLW Spaced"
{
    DataClassification = SystemMetadata;
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { Clustered = true; } }
}
