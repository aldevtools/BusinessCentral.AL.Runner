// The live table (shape of corpus MvXaNsTable.al:4-18, corpus PR 1939).
namespace NB.StubRuntime;

table 50390 "NB Ns Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}
