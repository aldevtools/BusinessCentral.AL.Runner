namespace NRR.Spaced;

table 50995 "NRR Spaced Source"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Kind; Option) { OptionMembers = A,B; }
        field(3; NoRelation; Code[10]) { }
        field(4; CondOne; Code[10]) { TableRelation = if (Kind = const(A)) "NRR Spaced Source"; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}
