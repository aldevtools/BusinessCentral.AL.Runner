table 78650 "DQ Dflt"
{
    DrillDownPageId = "DQ Dflt List";
    LookupPageId = "DQ Dflt List";

    fields
    {
        field(1; "No."; Integer) { }
        field(2; Grp; Code[20]) { }
        field(3; Kind; Option) { OptionMembers = A,B; }
        field(4; Amt; Decimal) { }
    }
    keys
    {
        key(PK; "No.") { }
        key(Sort; Amt) { }
    }
}

table 78651 "DQ LkOnly"
{
    LookupPageId = "DQ LkOnly List";

    fields
    {
        field(1; "No."; Integer) { }
        field(2; Grp; Code[20]) { }
        field(3; Kind; Option) { OptionMembers = A,B; }
        field(4; Amt; Decimal) { }
    }
    keys
    {
        key(PK; "No.") { }
        key(Sort; Amt) { }
    }
}

table 78652 "DQ Bare"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Grp; Code[20]) { }
        field(3; Kind; Option) { OptionMembers = A,B; }
        field(4; Amt; Decimal) { }
    }
    keys
    {
        key(PK; "No.") { }
        key(Sort; Amt) { }
    }
}

table 78653 "DQ Hdr"
{
    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Grp; Code[20]) { }
        field(3; CV; Code[20]) { }
        field(4; IV; Integer) { }
        field(5; TV; Text[20]) { }
        field(6; NV; Decimal) { }
        field(7; BV; Boolean) { }
        field(8; OV; Option) { OptionMembers = " ",One; }
        field(9; DV; Date) { }
        field(10; RV; Integer) { TableRelation = "DQ Dflt"."No."; }
        field(11; GV; Guid) { }
        field(20; CntLk; Integer) { FieldClass = FlowField; CalcFormula = count("DQ LkOnly" where(Grp = field(Grp))); Editable = false; }
        field(21; CntBare; Integer) { FieldClass = FlowField; CalcFormula = count("DQ Bare" where(Grp = field(Grp))); Editable = false; }
        field(22; LkGrp; Code[20]) { FieldClass = FlowField; CalcFormula = lookup("DQ Bare".Grp where("No." = const(3))); Editable = false; }
        field(23; CntOnFF; Integer) { FieldClass = FlowField; CalcFormula = count("DQ Dflt" where(Grp = field(LkGrp))); Editable = false; }
        field(24; Cnt; Integer) { FieldClass = FlowField; CalcFormula = count("DQ Dflt" where(Grp = field(Grp))); Editable = false; }
        field(25; NegSum; Decimal) { FieldClass = FlowField; CalcFormula = - sum("DQ Dflt".Amt where(Grp = field(Grp), Kind = const(A))); Editable = false; }
    }
    keys
    {
        key(PK; Code) { }
    }
}
