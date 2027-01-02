table 79100 "Pad Fill Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; IntegerValue; Integer) { }
        field(2; DecimalValue; Decimal) { }
        field(3; TextValue; Text[20]) { }
        field(4; BooleanValue; Boolean) { }
    }

    keys
    {
        key(PK; IntegerValue) { Clustered = true; }
    }
}
