table 50970 "NRP Target"
{
    fields { field(1; "No."; Code[10]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50971 "NRP Source"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Kind; Option) { OptionMembers = A,B; }
        field(3; CondOne; Code[10]) { TableRelation = if (Kind = const(A)) "NRP Target"; }
        field(4; NoRelation; Code[10]) { }
        field(5; Plain; Code[10]) { TableRelation = "NRP Target"; }
        field(6; CaptionedCond; Code[10]) { Caption = 'Captioned Cond'; TableRelation = if (Kind = const(A)) "NRP Target"; }
        field(7; CaptionedNoRel; Code[10]) { Caption = 'Captioned No Rel'; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50972 "NRP Captioned Source"
{
    Caption = 'Captioned Source Table';
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; NoRelation; Code[10]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50973 "NRP Item"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Kind; Code[10]) { }
        field(3; Amount; Decimal) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50974 "NRP Row"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}
