// Invented tables (issue 8592): source tables whose only key field is the related field, with TableRelations that name a
// table and no field, and the targets of those relations.
table 50100 "NBK Key Five"
{
    fields { field(1; Desc; Text[30]) { } field(5; No; Integer) { } }
    keys { key(PK; No) { Clustered = true; } }
}

table 50101 "NBK Int Code"
{
    fields { field(1; K1; Integer) { } field(2; K2; Code[20]) { } }
    keys { key(PK; K1, K2) { Clustered = true; } }
}

table 50102 "NBK Code Int"
{
    fields { field(1; K1; Code[20]) { } field(2; K2; Integer) { } }
    keys { key(PK; K1, K2) { Clustered = true; } }
}

table 50103 "NBK Code Code"
{
    fields { field(1; K1; Code[20]) { } field(2; K2; Code[20]) { } }
    keys { key(PK; K1, K2) { Clustered = true; } }
}

table 50104 "NBK Int Code10"
{
    fields { field(1; K1; Integer) { } field(2; K2; Code[10]) { } }
    keys { key(PK; K1, K2) { Clustered = true; } }
}

table 50110 "NBK IntPK IntCode"
{
    fields { field(1; KeyField; Integer) { TableRelation = "NBK Int Code"; } field(2; Info; Text[30]) { } }
    keys { key(PK; KeyField) { Clustered = true; } }
}

table 50111 "NBK IntPK CodeInt"
{
    fields { field(1; KeyField; Integer) { TableRelation = "NBK Code Int"; } field(2; Info; Text[30]) { } }
    keys { key(PK; KeyField) { Clustered = true; } }
}

table 50112 "NBK IntPK IntCode NB"
{
    fields { field(1; KeyField; Integer) { NotBlank = true; TableRelation = "NBK Int Code"; } field(2; Info; Text[30]) { } }
    keys { key(PK; KeyField) { Clustered = true; } }
}

table 50113 "NBK IntPK CodeInt NB"
{
    fields { field(1; KeyField; Integer) { NotBlank = true; TableRelation = "NBK Code Int"; } field(2; Info; Text[30]) { } }
    keys { key(PK; KeyField) { Clustered = true; } }
}

table 50114 "NBK CodePK IntCode"
{
    fields { field(1; KeyField; Code[20]) { TableRelation = "NBK Int Code"; } field(2; Info; Text[30]) { } }
    keys { key(PK; KeyField) { Clustered = true; } }
}

table 50115 "NBK CodePK CodeInt"
{
    fields { field(1; KeyField; Code[20]) { TableRelation = "NBK Code Int"; } field(2; Info; Text[30]) { } }
    keys { key(PK; KeyField) { Clustered = true; } }
}

table 50120 "NBK IntPK KeyFive"
{
    fields { field(1; KeyField; Integer) { TableRelation = "NBK Key Five"; } field(2; Info; Text[30]) { } }
    keys { key(PK; KeyField) { Clustered = true; } }
}

// A target keyed by one Integer field that is its field 1, not field 5 as in the measured control.
table 50105 "NBK Key One"
{
    fields { field(1; No; Integer) { } field(5; Desc; Text[30]) { } }
    keys { key(PK; No) { Clustered = true; } }
}

table 50118 "NBK IntPK KeyOne"
{
    fields { field(1; KeyField; Integer) { TableRelation = "NBK Key One"; } field(2; Info; Text[30]) { } }
    keys { key(PK; KeyField) { Clustered = true; } }
}

table 50119 "NBK IntPK KeyFive NB"
{
    fields { field(1; KeyField; Integer) { NotBlank = true; TableRelation = "NBK Key Five"; } field(2; Info; Text[30]) { } }
    keys { key(PK; KeyField) { Clustered = true; } }
}

table 50121 "NBK BigIntPK IntCode"
{
    fields { field(1; KeyField; BigInteger) { TableRelation = "NBK Int Code"; } field(2; Info; Text[30]) { } }
    keys { key(PK; KeyField) { Clustered = true; } }
}

table 50122 "NBK Code10PK IntCode"
{
    fields { field(1; KeyField; Code[10]) { TableRelation = "NBK Int Code"; } field(2; Info; Text[30]) { } }
    keys { key(PK; KeyField) { Clustered = true; } }
}

table 50123 "NBK TextPK IntCode"
{
    fields { field(1; KeyField; Text[30]) { TableRelation = "NBK Int Code"; } field(2; Info; Text[30]) { } }
    keys { key(PK; KeyField) { Clustered = true; } }
}

table 50124 "NBK CodePK IntCode NB"
{
    fields { field(1; KeyField; Code[20]) { NotBlank = true; TableRelation = "NBK Int Code"; } field(2; Info; Text[30]) { } }
    keys { key(PK; KeyField) { Clustered = true; } }
}

table 50125 "NBK IntPK IntCode Where"
{
    fields { field(1; KeyField; Integer) { TableRelation = "NBK Int Code" where(K1 = const(1)); } field(2; Info; Text[30]) { } }
    keys { key(PK; KeyField) { Clustered = true; } }
}

table 50126 "NBK IntPK IntCode10"
{
    fields { field(1; KeyField; Integer) { TableRelation = "NBK Int Code10"; } field(2; Info; Text[30]) { } }
    keys { key(PK; KeyField) { Clustered = true; } }
}

table 50127 "NBK CodePK CodeCode"
{
    fields { field(1; KeyField; Code[20]) { TableRelation = "NBK Code Code"; } field(2; Info; Text[30]) { } }
    keys { key(PK; KeyField) { Clustered = true; } }
}

table 50128 "NBK IntCodePK First"
{
    fields { field(1; KeyField; Integer) { TableRelation = "NBK Int Code"; } field(2; Second; Code[20]) { } }
    keys { key(PK; KeyField, Second) { Clustered = true; } }
}

table 50129 "NBK IntIntPK First"
{
    fields { field(1; KeyField; Integer) { TableRelation = "NBK Int Code"; } field(2; Second; Integer) { } }
    keys { key(PK; KeyField, Second) { Clustered = true; } }
}
