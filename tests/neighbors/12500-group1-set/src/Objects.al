table 79850 "NB G1 Parent"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Integer) { }
    }
    keys { key(PK; Id) { } }
}

table 79851 "NB G1 Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Tag; Integer) { }
        field(3; Kind; Integer) { }
        field(4; Amount; Integer) { }
        field(5; "Lookup Kind"; Integer) { FieldClass = FlowField; CalcFormula = lookup("NB G1 Parent".Kind where(Id = field(Id))); }
        field(6; "Has Parent"; Boolean) { FieldClass = FlowField; CalcFormula = exist("NB G1 Parent" where(Id = field(Id), Kind = const(1))); }
    }
    keys { key(PK; Id) { } }
}
