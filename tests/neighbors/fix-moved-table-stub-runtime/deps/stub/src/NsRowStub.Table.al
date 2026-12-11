// Moved stub of the live table in the same namespace, with a field 3 the live table lacks (shape of corpus MvXbNsStub.al,
// corpus PR 1939).
namespace NB.StubRuntime;

table 50390 "NB Ns Row"
{
    DataClassification = SystemMetadata;
    ObsoleteState = Moved;
    ObsoleteReason = 'Moved to NB Stub Runtime Live';
    ObsoleteTag = '1.0';
    MovedTo = '7914a000-0000-4000-8000-0000000000d1';

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; "Stub Note"; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}
