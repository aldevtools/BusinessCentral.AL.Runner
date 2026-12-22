namespace NBN2;

table 50120 "NB Ns Target"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Option) { OptionMembers = A,B; }
        field(3; Amt; Decimal) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}
