table 50100 "TFK Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Grp; Integer) { }
        field(10; SumF; Integer) { FieldClass = FlowField; CalcFormula = sum("TFK Amt".Amt where("Row Id" = field(Id))); }
        field(11; MaxF; Integer) { FieldClass = FlowField; CalcFormula = max("TFK Amt".Amt where("Row Id" = field(Id))); }
        field(12; NegSum; Integer) { FieldClass = FlowField; CalcFormula = - sum("TFK Amt".Amt where("Row Id" = field(Id))); }
        field(13; Lines; Integer) { FieldClass = FlowField; CalcFormula = count("TFK Amt" where("Row Id" = field(Id))); }
        field(14; AllLines; Integer) { FieldClass = FlowField; CalcFormula = count("TFK Amt"); }
    }
    keys
    {
        key(PK; Id) { }
    }
}

table 50101 "TFK Amt"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "Row Id"; Integer) { }
        field(3; Amt; Integer) { }
    }
    keys
    {
        key(PK; "Entry No.") { }
    }
}
