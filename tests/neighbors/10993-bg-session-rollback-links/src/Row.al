table 64200 "BGR Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Key"; Code[30]) { }
        field(2; Value; Text[50]) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }
}
