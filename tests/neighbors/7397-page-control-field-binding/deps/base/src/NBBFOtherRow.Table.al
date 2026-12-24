table 77300 "NB BF Other Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Amount; Decimal) { Caption = 'Other Amount Cap'; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}
