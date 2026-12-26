table 78660 "DR Rel"
{
    DrillDownPageId = "DR Rel List";
    LookupPageId = "DR Rel List";

    fields
    {
        field(1; "No."; Integer) { }
        field(2; Grp; Code[20]) { }
        field(4; Amt; Decimal) { }
    }
    keys
    {
        key(PK; "No.") { }
        key(G; Grp) { }
    }
}

table 78661 "DR Hdr"
{
    fields
    {
        field(1; Code; Code[10]) { }
        field(2; Grp; Code[20]) { }
        field(10; A1; Code[20]) { }
        field(11; A2; Code[20]) { }
        field(12; A3; Code[20]) { }
        field(13; A4; Code[20]) { }
        field(14; A5; Code[20]) { }
        field(15; A6; Code[20]) { }
        field(16; A7; Code[20]) { }
        field(17; X1; Code[20]) { }
        field(18; Y1; Code[20]) { }
        field(19; Y2; Code[20]) { }
        field(20; Y3; Code[20]) { }
        field(21; Y4; Code[20]) { }
        field(22; R1; Integer) { TableRelation = "DQ Dflt"."No."; }
        field(23; R2; Integer) { TableRelation = "DQ Dflt"."No."; }
        field(24; R3; Integer) { TableRelation = "DQ Dflt"."No."; }
        field(25; R4; Integer) { TableRelation = "DQ Dflt"."No."; }
        field(26; R5; Integer) { TableRelation = "DQ Dflt"."No."; }
        field(27; Cnt; Integer) { FieldClass = FlowField; Editable = false; CalcFormula = count("DQ Dflt" where(Grp = field(Grp)));  }
        field(28; CntRel; Integer) { FieldClass = FlowField; Editable = false; CalcFormula = count("DQ Dflt" where(Grp = field(Grp))); TableRelation = "DR Rel"."No."; }
        field(29; CntRel2; Integer) { FieldClass = FlowField; Editable = false; CalcFormula = count("DQ Dflt" where(Grp = field(Grp))); TableRelation = "DR Rel"."No."; }
        field(30; LkRel; Code[20]) { FieldClass = FlowField; Editable = false; CalcFormula = lookup("DQ Dflt".Grp where(Grp = field(Grp))); TableRelation = "DR Rel".Grp; }
        field(31; LkRel2; Code[20]) { FieldClass = FlowField; Editable = false; CalcFormula = lookup("DQ Dflt".Grp where(Grp = field(Grp))); TableRelation = "DR Rel".Grp; }
        field(32; LkG; Code[20]) { FieldClass = FlowField; Editable = false; CalcFormula = lookup("DQ Bare".Grp where("No." = const(3)));  }
        field(33; OnG; Integer) { FieldClass = FlowField; Editable = false; CalcFormula = count("DQ Dflt" where(Grp = field(LkG)));  }
        field(34; LkH; Code[20]) { FieldClass = FlowField; Editable = false; CalcFormula = lookup("DQ Bare".Grp where("No." = const(3)));  }
        field(35; OnH; Integer) { FieldClass = FlowField; Editable = false; CalcFormula = count("DQ Dflt" where(Grp = field(LkH)));  }
    }
    keys
    {
        key(PK; Code) { }
    }
}
