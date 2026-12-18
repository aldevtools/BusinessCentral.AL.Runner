// The tables of another app that the relations of the neighbor app name, extend or modify (issue 10396).
table 50200 "NBO Bin"
{
    fields { field(1; "Code"; Code[20]) { } field(2; Name; Text[50]) { } field(3; "Alt Code"; Code[20]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 50201 "NBO Old Bin"
{
    ObsoleteState = Pending;
    ObsoleteReason = 'Neighbor of issue 10396.';
    fields { field(1; "Code"; Code[20]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 50202 "NBO Hidden Bin"
{
    Access = Internal;
    fields { field(1; "Code"; Code[20]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 50203 "NBO Buffer Bin"
{
    TableType = Temporary;
    fields { field(1; "Code"; Code[20]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

// Extended and modified by the neighbor app.
table 50204 "NBO Shelf"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; "No Relation"; Code[20]) { }
        field(3; "Bin Code"; Code[20]) { TableRelation = "NBO Bin"; }
        field(4; "No Relation 10"; Code[10]) { }
        field(5; "No Relation 20"; Code[20]) { }
        field(6; "Bin Then Condition"; Code[20]) { TableRelation = "NBO Bin"; }
        field(7; "No Relation Where"; Code[20]) { }
        field(8; "Bin Key Then Condition"; Code[20]) { TableRelation = "NBO Bin"."Code"; }
        field(9; "Bin Alt Then Condition"; Code[20]) { TableRelation = "NBO Bin"."Alt Code"; }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50205 "NBO Old Shelf"
{
    ObsoleteState = Pending;
    ObsoleteReason = 'Neighbor of issue 10396.';
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
