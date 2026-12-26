// The table and the related tables of another app than the table extension that changes the relation.
table 79580 "MRA Other A"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

table 79581 "MRA Other B"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { Clustered = true; } }
}

table 79582 "MRA Other Line"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Option) { OptionMembers = X,Y,Z; }
        field(3; Ref; Code[20]) { TableRelation = if (Kind = const(X)) "MRA Other A"; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}
