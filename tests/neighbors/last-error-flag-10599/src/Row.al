table 130440 "NB LEF Row"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Name; Text[50]) { }
        field(3; Amount; Decimal) { }
        field(4; Line; Integer) { }
    }
    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}
