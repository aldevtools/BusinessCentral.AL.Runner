namespace NBN1;

using NBN2;

// The host reaches the target of another namespace through a using, and by its full name.
table 50121 "NB Ns Host"
{
    fields
    {
        field(1; Id; Integer) { }
        field(10; ThroughUsing; Integer) { TableRelation = "NB Ns Target".Id where(Kind = const(A)); }
        field(11; FullName; Integer) { TableRelation = NBN2."NB Ns Target".Id where(Kind = filter(A|B)); }
        field(12; TableOnly; Code[20]) { TableRelation = "NB Ns Target" where(Kind = const(B)); }
    }
    keys { key(PK; Id) { Clustered = true; } }
}
