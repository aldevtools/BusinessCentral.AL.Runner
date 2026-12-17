// Moved stubs that differ from their live table in one fact (shape of corpus MvXbShapeStubs.al, corpus PR 1939):
// 50382 its own OnInsert, 50383 a field the live table lacks, 50384 Name as Code[20] where the live table has Text[30].
table 50382 "NB Moved Trigger Row"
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

    trigger OnInsert()
    begin
        Name := 'stub';
    end;
}

table 50383 "NB Moved Extra Row"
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
        field(3; Extra; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 50384 "NB Moved Type Row"
{
    DataClassification = SystemMetadata;
    ObsoleteState = Moved;
    ObsoleteReason = 'Moved to NB Moved Live';
    ObsoleteTag = '1.0';
    MovedTo = '7914a000-0000-4000-8000-0000000000a1';

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Code[20]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}
