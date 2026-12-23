// Related tables of another app, and a table that the neighbor app extends and modifies (issue 10396).
table 50200 "NBO Bin"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(10; F1; Code[20]) { }
        field(11; F2; Code[20]) { }
        field(12; F3; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 50201 "NBO Bin10"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(10; F1; Code[20]) { }
        field(11; F2; Code[20]) { }
        field(12; F3; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 50202 "NBO Num"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(10; F1; Code[20]) { }
        field(11; F2; Code[20]) { }
        field(12; F3; Code[20]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50203 "NBO Two"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(10; F1; Code[20]) { }
        field(11; F2; Code[20]) { }
        field(12; F3; Code[20]) { }
    }
    keys { key(PK; "Code", "Line No.") { Clustered = true; } }
}

table 50204 "NBO Buffer"
{
    TableType = Temporary;

    fields
    {
        field(1; "Code"; Code[20]) { }
        field(10; F1; Code[20]) { }
        field(11; F2; Code[20]) { }
        field(12; F3; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 50205 "NBO Old Bin"
{
    ObsoleteState = Pending;
    ObsoleteReason = 'Neighbor of issue 10396.';

    fields
    {
        field(1; "Code"; Code[20]) { }
        field(10; F1; Code[20]) { }
        field(11; F2; Code[20]) { }
        field(12; F3; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 50210 "NBO Shelf"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; "Plain 10"; Code[10]) { }
        field(3; "Plain 2048"; Code[2048]) { }
        field(4; "Plain 20"; Code[20]) { }
        field(5; "Plain 20 B"; Code[20]) { }
        field(6; "Bin 10"; Code[10]) { TableRelation = "NBO Bin"; }
        field(7; "Bin 20"; Code[20]) { TableRelation = "NBO Bin"; }
        field(10; F1; Code[20]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}
