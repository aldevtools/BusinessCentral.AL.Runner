table 50701 "Nb Sku Id Holder"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Short; Text[37]) { }
        field(3; Fits; Text[38]) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}
