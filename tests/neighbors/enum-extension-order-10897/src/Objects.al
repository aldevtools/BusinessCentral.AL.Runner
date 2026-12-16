// The extensions of this enum are below, the one with the highest id first.
enum 51150 "NEO One File"
{
    Extensible = true;

    value(20; V20) { }
    value(5; V5) { }
}

enumextension 51153 "NEO One File C" extends "NEO One File"
{
    value(31; V31) { }
    value(30; V30) { }
}

enumextension 51152 "NEO One File B" extends "NEO One File"
{
    value(11; V11) { }
}

enumextension 51151 "NEO One File A" extends "NEO One File"
{
    value(41; V41) { }
    value(40; V40) { }
}

// Its extensions are in the files A.al and B.al of the folder files; the first file has the higher id.
enum 51154 "NEO Files"
{
    Extensible = true;

    value(0; V0) { }
}

// The ids of the extensions go with their places: the same list either way.
enum 51157 "NEO Same Order"
{
    Extensible = true;

    value(0; V0) { }
}

enumextension 51158 "NEO Same Order A" extends "NEO Same Order"
{
    value(2; V2) { }
}

enumextension 51159 "NEO Same Order B" extends "NEO Same Order"
{
    value(1; V1) { }
}

// The values are 0, 1, 2, 3 in the order of the places, not in the order of the ids.
enum 51160 "NEO Positions"
{
    Extensible = true;

    value(0; V0) { }
    value(1; V1) { }
}

enumextension 51162 "NEO Positions B" extends "NEO Positions"
{
    value(2; V2) { }
}

enumextension 51161 "NEO Positions A" extends "NEO Positions"
{
    value(3; V3) { }
}

table 51150 "NEO Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; OneFile; Enum "NEO One File") { }
        field(3; Files; Enum "NEO Files") { }
        field(4; SameOrder; Enum "NEO Same Order") { }
        field(5; Positions; Enum "NEO Positions") { }
        field(6; Target; Code[10]) { TableRelation = if (Positions = const(V2)) "NEO Target".Code; }
    }

    keys
    {
        key(PK; Id) { }
    }
}

table 51151 "NEO Target"
{
    fields
    {
        field(1; Code; Code[10]) { }
    }

    keys
    {
        key(PK; Code) { }
    }
}

page 51150 "NEO Card"
{
    PageType = Card;
    SourceTable = "NEO Row";

    layout
    {
        area(Content)
        {
            field(OneFile; Rec.OneFile) { ApplicationArea = All; }
            field(Files; Rec.Files) { ApplicationArea = All; }
        }
    }
}
