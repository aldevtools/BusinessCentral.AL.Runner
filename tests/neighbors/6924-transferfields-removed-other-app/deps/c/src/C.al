// App C: no dependency on app A and none from it. A live Boolean field 2.
table 50550 "NXA C Tgt Bool"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Boolean) { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50551 "NXA C Tgt Int"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Integer) { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50552 "NXA C Tgt Ext Host"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}
