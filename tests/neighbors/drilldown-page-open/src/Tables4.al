table 78662 "DS Hdr"
{
    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Grp; Code[20]) { }
        field(10; A1; Code[20]) { }
        field(11; A2; Code[20]) { }
        field(12; A3; Code[20]) { }
        field(13; X1; Code[20]) { }
        field(14; X2; Code[20]) { }
        field(15; X3; Code[20]) { }
        field(16; Pg; Code[20]) { }
        field(17; Cd; Code[20]) { }
        field(18; Ws; Code[20]) { }
        field(19; Bare; Integer) { FieldClass = FlowField; Editable = false; CalcFormula = count("DQ Bare" where(Grp = field(Grp))); }
        field(20; Dflt; Integer) { FieldClass = FlowField; Editable = false; CalcFormula = count("DQ Dflt" where(Grp = field(Grp))); }
        field(21; DfltW; Integer) { FieldClass = FlowField; Editable = false; CalcFormula = count("DQ Dflt" where(Grp = field(Grp))); }
        field(22; LkK; Code[20]) { FieldClass = FlowField; Editable = false; CalcFormula = lookup("DQ Bare".Grp where("No." = const(3))); }
        field(23; OnK; Integer) { FieldClass = FlowField; Editable = false; CalcFormula = count("DQ Dflt" where(Grp = field(LkK))); }
        field(24; LkL; Code[20]) { FieldClass = FlowField; Editable = false; CalcFormula = lookup("DQ Bare".Grp where("No." = const(3))); }
        field(25; OnL; Integer) { FieldClass = FlowField; Editable = false; CalcFormula = count("DQ Dflt" where(Grp = field(LkL))); }
        field(26; LkM; Code[20]) { FieldClass = FlowField; Editable = false; CalcFormula = lookup("DQ Bare".Grp where("No." = const(3))); }
        field(27; OnM; Integer) { FieldClass = FlowField; Editable = false; CalcFormula = count("DQ Dflt" where(Grp = field(LkM))); }
        field(28; LkN; Code[20]) { FieldClass = FlowField; Editable = false; CalcFormula = lookup("DQ Bare".Grp where("No." = const(3))); }
        field(29; OnN; Integer) { FieldClass = FlowField; Editable = false; CalcFormula = count("DQ Dflt" where(Grp = field(LkN))); }
        field(30; LkO; Code[20]) { FieldClass = FlowField; Editable = false; CalcFormula = lookup("DQ Bare".Grp where("No." = const(3))); }
        field(31; OnO; Integer) { FieldClass = FlowField; Editable = false; CalcFormula = count("DQ Dflt" where(Grp = field(LkO))); }
    }
    keys
    {
        key(PK; Code) { }
    }
}
