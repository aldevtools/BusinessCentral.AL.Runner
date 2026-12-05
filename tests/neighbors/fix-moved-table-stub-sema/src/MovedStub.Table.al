// The Moved stub of the dependency's live table (shape of corpus MvXbMovedStub.al:6-12 at corpus commit 00450b0a).
table 50380 "NB Moved Row"
{
    DataClassification = SystemMetadata;
    ObsoleteState = Moved;
    ObsoleteReason = 'Moved to NB Moved Live';
    ObsoleteTag = '1.0';
    MovedTo = '7914a000-0000-4000-8000-0000000000a1';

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
