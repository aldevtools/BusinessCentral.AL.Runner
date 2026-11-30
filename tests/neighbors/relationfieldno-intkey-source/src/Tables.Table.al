// Invented tables (issue 8592): a source table keyed by one Integer field, with TableRelations that name a table and no
// field, and the targets of those relations.
table 50100 "NBI One Code"
{
    fields { field(1; K1; Code[20]) { } }
    keys { key(PK; K1) { Clustered = true; } }
}

table 50101 "NBI Int Code"
{
    fields { field(1; K1; Integer) { } field(2; K2; Code[20]) { } }
    keys { key(PK; K1, K2) { Clustered = true; } }
}

table 50102 "NBI Code Int"
{
    fields { field(1; K1; Code[20]) { } field(2; K2; Integer) { } }
    keys { key(PK; K1, K2) { Clustered = true; } }
}

table 50103 "NBI Code Code"
{
    fields { field(1; K1; Code[20]) { } field(2; K2; Code[20]) { } }
    keys { key(PK; K1, K2) { Clustered = true; } }
}

table 50104 "NBI Int Code10"
{
    fields { field(1; K1; Integer) { } field(2; K2; Code[10]) { } }
    keys { key(PK; K1, K2) { Clustered = true; } }
}

table 50105 "NBI Int Int"
{
    fields { field(1; K1; Integer) { } field(2; K2; Integer) { } }
    keys { key(PK; K1, K2) { Clustered = true; } }
}

// The source of corpus PR 1745's shapes: primary key one Integer field.
table 50110 "NBI Int Src"
{
    fields
    {
        field(1; Id; Integer) { TableRelation = "NBI Int Code"; }
        field(10; CodeToIntCode; Code[20]) { TableRelation = "NBI Int Code"; }
        field(11; CodeToCodeInt; Code[20]) { TableRelation = "NBI Code Int"; }
        field(12; IntToIntCode; Integer) { TableRelation = "NBI Int Code"; }
        field(13; IntToCodeInt; Integer) { TableRelation = "NBI Code Int"; }
        field(14; Code10ToIntCode; Code[10]) { TableRelation = "NBI Int Code"; }
        field(15; Code10ToCodeInt; Code[10]) { TableRelation = "NBI Code Int"; }
        field(20; ControlOneCode; Code[20]) { TableRelation = "NBI One Code"; }
        field(21; NamedK2; Code[20]) { TableRelation = "NBI Int Code".K2; }
        field(22; CodeToCodeCode; Code[20]) { TableRelation = "NBI Code Code"; }
        field(30; TextToIntCode; Text[30]) { TableRelation = "NBI Int Code"; }
        field(31; Code30ToIntCode; Code[30]) { TableRelation = "NBI Int Code"; }
        field(32; NotBlankCodeToIntCode; Code[20]) { NotBlank = true; TableRelation = "NBI Int Code"; }
        field(33; CodeToIntCode10; Code[20]) { TableRelation = "NBI Int Code10"; }
        field(34; IntToIntInt; Integer) { TableRelation = "NBI Int Int"; }
        field(35; ConstWhereCodeToIntCode; Code[20]) { TableRelation = "NBI Int Code" where(K1 = const(1)); }
        field(36; BigIntToIntCode; BigInteger) { TableRelation = "NBI Int Code"; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

// Neighbors of the source key: one BigInteger field, two Integer fields.
table 50111 "NBI BigInt Src"
{
    fields { field(1; Id; BigInteger) { } field(10; CodeToIntCode; Code[20]) { TableRelation = "NBI Int Code"; } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50112 "NBI Int Int Src"
{
    fields { field(1; Id; Integer) { } field(2; Line; Integer) { } field(10; CodeToIntCode; Code[20]) { TableRelation = "NBI Int Code"; } }
    keys { key(PK; Id, Line) { Clustered = true; } }
}
