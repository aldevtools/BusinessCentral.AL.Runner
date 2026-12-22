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

// The related table of an external TableType (review of PR 10861, round 3, HIGH 1).
table 50206 "NBO Crm Bin"
{
    TableType = CRM;
    ExternalName = 'nbobin';
    fields { field(1; Id; Guid) { ExternalName = 'nbobinid'; ExternalType = 'Uniqueidentifier'; } }
    keys { key(PK; Id) { Clustered = true; } }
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
        field(10; "Pending Move Then Condition"; Code[20]) { ObsoleteState = PendingMove; ObsoleteReason = 'x'; TableRelation = "NBO Bin"; }
        field(11; "Crm Then Condition"; Guid) { TableRelation = "NBO Crm Bin"; }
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
