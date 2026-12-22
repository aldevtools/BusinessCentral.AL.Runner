// Stands in for Base Application's table 231 "Reason Code" of the report (al-runner issue 9772): a table of another app
// whose Description has no OnValidate. Base Application itself does not fit the memory cap of a neighbor run.
table 50880 "Reason Code"
{
    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Description; Text[100]) { }
    }
    keys { key(PK; Code) { Clustered = true; } }
}
