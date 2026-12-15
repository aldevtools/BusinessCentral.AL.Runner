table 50100 "NB CFB Shelf"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Aisle; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 50101 "NB CFB Parcel"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Option) { OptionMembers = A,B,C; }
        field(3; Level; Integer) { }
        field(4; "Group Code"; Code[20]) { }
        field(5; Plain; Code[20]) { TableRelation = "NB CFB Shelf"."Code"; }
        field(6; WhereFilter; Code[20]) { TableRelation = "NB CFB Shelf"."Code" where(Aisle = filter(<> '')); }
        field(7; ConstBranch; Code[20]) { TableRelation = if (Kind = const(A)) "NB CFB Shelf"."Code"; }
        field(8; FilterElse; Code[20]) { TableRelation = if (Kind = filter(A | B)) "NB CFB Shelf"."Code" else Vendor; }
        field(10; FilterBranch; Code[20]) { TableRelation = if (Kind = filter(A | B)) "NB CFB Shelf"; }
        field(11; FilterNotBlank; Code[20]) { TableRelation = if ("Group Code" = filter(<> '')) "NB CFB Shelf"; }
        field(12; FilterNamed; Code[20]) { TableRelation = if (Kind = filter(A | B)) "NB CFB Shelf".Aisle; }
        field(13; FilterNamedWhere; Code[20]) { TableRelation = if ("Group Code" = filter(<> '')) "NB CFB Shelf"."Code" where(Aisle = field("Group Code")); }
        field(14; ConstAndFilter; Code[20]) { TableRelation = if (Kind = const(A), Level = filter(1 .. 5)) "NB CFB Shelf"; }
        field(15; TwoFilters; Code[20]) { TableRelation = if (Kind = filter(A | B), "Group Code" = filter(<> '')) "NB CFB Shelf"; }
        field(16; FlowFilterSource; Code[20]) { FieldClass = FlowFilter; TableRelation = if (Kind = filter(A | B)) "NB CFB Shelf"; }
        field(17; NoRelation; Code[20]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

tableextension 50102 "NB CFB Parcel Ext" extends "NB CFB Parcel"
{
    fields
    {
        field(50102; ExtFilterBranch; Code[20]) { TableRelation = if (Kind = filter(A | B)) "NB CFB Shelf"; }
        modify(NoRelation) { TableRelation = if (Kind = filter(A | B)) "NB CFB Shelf"; }
    }
}
