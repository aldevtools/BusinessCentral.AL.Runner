// The keys of three shapes the test client hashes or keeps apart: a Code, an Option with a Date (Base App's Load Buffer),
// and a Decimal. A fourth table walks many rows on an Integer key.
table 88460 "NB RK Code Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Amount; Integer) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 88461 "NB RK Pair Row"
{
    fields
    {
        field(1; Kind; Option) { OptionMembers = Day,Week; }
        field(2; Start; Date) { }
        field(3; Amount; Integer) { }
    }
    keys
    {
        key(PK; Kind, Start) { Clustered = true; }
    }
}

table 88462 "NB RK Dec Row"
{
    fields
    {
        field(1; Value; Decimal) { }
        field(2; Amount; Integer) { }
    }
    keys
    {
        key(PK; Value) { Clustered = true; }
    }
}

table 88463 "NB RK Int Row"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Amount; Integer) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}
