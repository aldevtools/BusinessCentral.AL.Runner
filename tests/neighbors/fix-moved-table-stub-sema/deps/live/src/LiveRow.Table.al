// The live table whose Moved stub the neighbor app declares (shape of corpus MvXaLiveTable.al at corpus commit 00450b0a).
table 50380 "NB Moved Row"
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
