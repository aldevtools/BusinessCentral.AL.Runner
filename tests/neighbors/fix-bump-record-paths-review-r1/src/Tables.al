table 50990 "NRR Item"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Kind; Code[10]) { }
        field(3; Amount; Decimal) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
        key(ByKind; Kind) { }
    }
}

table 50991 "NRR Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50992 "NRR Target"
{
    fields { field(1; "No."; Code[10]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50993 "NRR Source"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Kind; Option) { OptionMembers = A,B; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

tableextension 50994 "NRR Source Ext" extends "NRR Source"
{
    fields
    {
        field(50990; ExtNoRelation; Code[10]) { }
        field(50991; ExtCond; Code[10]) { TableRelation = if (Kind = const(A)) "NRR Target"; }
    }
}
