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
        field(18; FilterWhereFilter; Code[20]) { TableRelation = if (Kind = filter(A | B)) "NB CFB Shelf" where(Aisle = filter('A*')); }
        field(19; Place; Option) { OptionMembers = A," ",B; }
        field(20; Moment; DateTime) { }
        field(21; ConstBlankMember; Code[20]) { TableRelation = if (Place = const(" ")) "NB CFB Shelf"; }
        field(22; ConstDateTime; Code[20]) { TableRelation = if (Moment = const(0DT)) "NB CFB Shelf"; }
        // Fields 30 to 34: one const() the runtime applies, 0/0 on both. Fields 35 to 39: beside a filter, and three or more conditions
        // (corpus PR 2370). Fields 40 to 42: no cell has the kind beside a filter.
        field(23; Slot; Option) { OptionMembers = " ",A,B; }
        field(24; Sort; Enum "NB CFB Sort") { }
        field(25; Flag; Boolean) { }
        field(26; Label; Text[20]) { }
        field(30; ConstBlankFirst; Code[20]) { TableRelation = if (Slot = const(" ")) "NB CFB Shelf"; }
        field(31; ConstEnum; Code[20]) { TableRelation = if (Sort = const(Y)) "NB CFB Shelf"; }
        field(32; ConstBoolean; Code[20]) { TableRelation = if (Flag = const(true)) "NB CFB Shelf"; }
        field(33; ConstCode; Code[20]) { TableRelation = if ("Group Code" = const('X')) "NB CFB Shelf"; }
        field(34; ConstText; Code[20]) { TableRelation = if (Label = const('X')) "NB CFB Shelf"; }
        field(35; CodeConstAndFilter; Code[20]) { TableRelation = if ("Group Code" = const('X'), Kind = filter(A | B)) "NB CFB Shelf"; }
        field(36; ThreeFilters; Code[20]) { TableRelation = if (Kind = filter(A | B), Level = filter(1 .. 5), "Group Code" = filter(<> '')) "NB CFB Shelf"; }
        field(37; EnumConstAndFilter; Code[20]) { TableRelation = if (Sort = const(Y), Kind = filter(A | B)) "NB CFB Shelf"; }
        field(38; ConstAndTwoFilters; Code[20]) { TableRelation = if (Kind = const(A), Level = filter(1 .. 5), "Group Code" = filter(<> '')) "NB CFB Shelf"; }
        field(39; FourFilters; Code[20]) { TableRelation = if (Kind = filter(A | B), Level = filter(1 .. 5), "Group Code" = filter(<> ''), Label = filter(<> '')) "NB CFB Shelf"; }
        field(40; BooleanConstAndFilter; Code[20]) { TableRelation = if (Flag = const(true), Kind = filter(A | B)) "NB CFB Shelf"; }
        field(41; TextConstAndFilter; Code[20]) { TableRelation = if (Label = const('X'), Kind = filter(A | B)) "NB CFB Shelf"; }
        field(42; BlankFirstConstAndFilter; Code[20]) { TableRelation = if (Slot = const(" "), Kind = filter(A | B)) "NB CFB Shelf"; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

enum 50104 "NB CFB Sort" { value(0; X) { } value(1; Y) { } }

tableextension 50103 "NB CFB Category Ext" extends "Item Category"
{
    fields
    {
        field(50103; "NB CFB Filter Branch"; Code[20]) { TableRelation = if ("Parent Category" = filter(<> '')) "NB CFB Shelf"; }
    }
}

tableextension 50102 "NB CFB Parcel Ext" extends "NB CFB Parcel"
{
    fields
    {
        field(50102; ExtFilterBranch; Code[20]) { TableRelation = if (Kind = filter(A | B)) "NB CFB Shelf"; }
        modify(NoRelation) { TableRelation = if (Kind = filter(A | B)) "NB CFB Shelf"; }
    }
}
