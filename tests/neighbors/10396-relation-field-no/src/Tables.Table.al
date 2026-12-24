// Fields whose TableRelation names a table and no field (issue 10396).
table 50100 "NBF Source"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Ref; Code[20]) { }
        field(101; "Flow_Code2048_Own"; Code[2048]) { FieldClass = FlowField; CalcFormula = lookup("NBF Bin".F1 where("Code" = field(Ref))); Editable = false; TableRelation = "NBF Bin"; }
        field(102; "Flow_Text100_OwnConst"; Text[100]) { FieldClass = FlowField; CalcFormula = lookup("NBF Bin".F1 where("Code" = field(Ref))); Editable = false; TableRelation = "NBF Bin" where(F1 = const('A')); }
        field(103; "Flow_Code10_Other"; Code[10]) { FieldClass = FlowField; CalcFormula = lookup("NBF Bin".F1 where("Code" = field(Ref))); Editable = false; TableRelation = "NBO Bin"; }
        field(104; "Flow_Code20_OtherConst"; Code[20]) { FieldClass = FlowField; CalcFormula = lookup("NBF Bin".F1 where("Code" = field(Ref))); Editable = false; TableRelation = "NBO Bin" where(F1 = const('A')); }
        field(105; "Flow_Code10Key_OwnFilter"; Code[10]) { FieldClass = FlowField; CalcFormula = lookup("NBF Bin".F1 where("Code" = field(Ref))); Editable = false; TableRelation = "NBF Bin10" where(F1 = filter('B')); }
        field(106; "Flow_Code10Key_OtherField"; Code[10]) { FieldClass = FlowField; CalcFormula = lookup("NBF Bin".F1 where("Code" = field(Ref))); Editable = false; TableRelation = "NBO Bin10" where(F1 = field(Ref)); }
        field(107; "Flow_IntKey_OwnField"; Integer) { FieldClass = FlowField; CalcFormula = lookup("NBF Bin".F1 where("Code" = field(Ref))); Editable = false; TableRelation = "NBF Num" where(F1 = field(Ref)); }
        field(108; "Flow_IntKey_OtherFilter"; Integer) { FieldClass = FlowField; CalcFormula = lookup("NBF Bin".F1 where("Code" = field(Ref))); Editable = false; TableRelation = "NBO Num" where(F1 = filter('B')); }
        field(109; "Flow_Code20_OwnField"; Code[20]) { FieldClass = FlowField; CalcFormula = lookup("NBF Bin".F1 where("Code" = field(Ref))); Editable = false; TableRelation = "NBF Bin" where(F1 = field(Ref)); }
        field(110; "Flow_Code20_OtherFilter"; Code[20]) { FieldClass = FlowField; CalcFormula = lookup("NBF Bin".F1 where("Code" = field(Ref))); Editable = false; TableRelation = "NBO Bin" where(F1 = filter('B')); }
        field(111; "TwoFilters_Other"; Code[20]) { TableRelation = "NBO Bin" where(F1 = filter('B'), F2 = filter('B')); }
        field(112; "ThreeFilters_Own"; Code[20]) { TableRelation = "NBF Bin" where(F1 = filter('B'), F2 = filter('B'), F3 = filter('B')); }
        field(113; "Code2048_OtherConst"; Code[2048]) { TableRelation = "NBO Bin" where(F1 = const('A')); }
        field(114; "FlowFilter_OtherField"; Code[20]) { FieldClass = FlowFilter; TableRelation = "NBO Bin" where(F1 = field(Ref)); }
        field(115; "Disabled_OwnConst"; Code[20]) { TableRelation = "NBF Bin" where(F1 = const('A')); Enabled = false; }
        field(116; "Disabled_OtherConst"; Code[20]) { TableRelation = "NBO Bin" where(F1 = const('A')); Enabled = false; }
        field(117; "NotBlank_Other"; Code[20]) { TableRelation = "NBO Bin"; NotBlank = true; }
        field(118; "Temporary_OtherConst"; Code[20]) { TableRelation = "NBO Buffer" where(F1 = const('A')); }
        field(119; "Pending_OtherConst"; Code[20]) { TableRelation = "NBO Old Bin" where(F1 = const('A')); }
        field(120; "Code10_UnreadOwn"; Code[10]) { TableRelation = "NBF Bin" where(F1 = filter('B')); }
        field(121; "Next_Flow_TwoConsts"; Code[20]) { FieldClass = FlowField; CalcFormula = lookup("NBF Bin".F1 where("Code" = field(Ref))); Editable = false; TableRelation = "NBF Bin" where(F1 = const('A'), F2 = const('A')); }
        field(122; "Next_Flow_TwoKeys"; Code[20]) { FieldClass = FlowField; CalcFormula = lookup("NBF Bin".F1 where("Code" = field(Ref))); Editable = false; TableRelation = "NBF Two"; }
        field(123; "Next_Flow_Code7"; Code[7]) { FieldClass = FlowField; CalcFormula = lookup("NBF Bin".F1 where("Code" = field(Ref))); Editable = false; TableRelation = "NBF Bin"; }
        field(124; "Next_Flow_NotBlank"; Code[20]) { FieldClass = FlowField; CalcFormula = lookup("NBF Bin".F1 where("Code" = field(Ref))); Editable = false; TableRelation = "NBF Bin"; NotBlank = true; }
        field(125; "Next_Flow_Temporary"; Code[20]) { FieldClass = FlowField; CalcFormula = lookup("NBF Bin".F1 where("Code" = field(Ref))); Editable = false; TableRelation = "NBO Buffer"; }
        field(126; "Next_Flow_Int_Code10Key"; Integer) { FieldClass = FlowField; CalcFormula = lookup("NBF Bin".F1 where("Code" = field(Ref))); Editable = false; TableRelation = "NBF Bin10"; }
        field(130; Rule_Count_Editable; Integer) { FieldClass = FlowField; CalcFormula = count("NBF Line"); Editable = true; TableRelation = "NBF Num"; }
        field(131; Rule_NegSum_Other; Integer) { FieldClass = FlowField; CalcFormula = - sum("NBF Line".IntVal); Editable = false; TableRelation = "NBO Num"; }
        field(132; Rule_SumDec_Editable; Decimal) { FieldClass = FlowField; CalcFormula = sum("NBF Line".DecVal); Editable = true; TableRelation = "NBF Dec"; }
        field(133; Rule_AvgDec_Other; Decimal) { FieldClass = FlowField; CalcFormula = average("NBF Line".DecVal); Editable = false; TableRelation = "NBO Dec"; }
        field(134; Rule_Exist_Editable; Boolean) { FieldClass = FlowField; CalcFormula = exist("NBF Line"); Editable = true; TableRelation = "NBF Bool"; }
        field(135; Rule_NegExist_Other; Boolean) { FieldClass = FlowField; CalcFormula = - exist("NBF Line"); Editable = false; TableRelation = "NBO Bool"; }
        field(136; Rule_MaxCode_Editable; Code[20]) { FieldClass = FlowField; CalcFormula = max("NBF Line".CodeVal); Editable = true; TableRelation = "NBF Bin"; }
        field(137; Rule_MinInt_Other; Integer) { FieldClass = FlowField; CalcFormula = min("NBF Line".IntVal); Editable = true; TableRelation = "NBO Num"; }
        field(138; Rule_NoFormula_Int; Integer) { FieldClass = FlowField; Editable = true; TableRelation = "NBF Num"; }
        field(139; Rule_NoFormula_Code_Other; Code[20]) { FieldClass = FlowField; Editable = false; TableRelation = "NBO Bin"; }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 50101 "NBF Keyed"
{
    fields
    {
        field(1; "Key Code"; Code[20]) { TableRelation = "NBO Two"; NotBlank = true; }
        field(2; "Line No."; Integer) { }
    }
    keys { key(PK; "Key Code", "Line No.") { Clustered = true; } }
}

table 50102 "NBF Bin"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(10; F1; Code[20]) { }
        field(11; F2; Code[20]) { }
        field(12; F3; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 50103 "NBF Bin10"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(10; F1; Code[20]) { }
        field(11; F2; Code[20]) { }
        field(12; F3; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 50104 "NBF Num"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(10; F1; Code[20]) { }
        field(11; F2; Code[20]) { }
        field(12; F3; Code[20]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50105 "NBF Two"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(10; F1; Code[20]) { }
        field(11; F2; Code[20]) { }
        field(12; F3; Code[20]) { }
    }
    keys { key(PK; "Code", "Line No.") { Clustered = true; } }
}

table 50106 "NBF Hidden"
{
    Access = Internal;

    fields
    {
        field(1; "Code"; Code[20]) { }
        field(10; F1; Code[20]) { }
        field(11; F2; Code[20]) { }
        field(12; F3; Code[20]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 50107 "NBF Bool"
{
    fields
    {
        field(1; K; Boolean) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

table 50108 "NBF Dec"
{
    fields
    {
        field(1; K; Decimal) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

table 50109 "NBF Line"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; IntVal; Integer) { }
        field(3; DecVal; Decimal) { }
        field(4; CodeVal; Code[20]) { }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

tableextension 50120 "NBF Shelf Ext" extends "NBO Shelf"
{
    fields
    {
        modify("Plain 10") { TableRelation = "NBF Bin"; }
        modify("Plain 2048") { TableRelation = "NBO Bin"; }
        modify("Plain 20") { TableRelation = "NBF Bin" where(F1 = const('A')); }
        modify("Plain 20 B") { TableRelation = "NBO Bin" where(F1 = field(F1)); }
        modify("Bin 10") { TableRelation = "NBO Bin"; }
        modify("Bin 20") { TableRelation = "NBO Bin" where(F1 = const('A')); }
        modify(Rule_Gives_Filter_ABAB) { TableRelation = "NBF Bin" where(F1 = filter('A*')); }
        modify(Rule_Gives_ConstField_AAAB) { TableRelation = "NBO Bin" where(F1 = const('A'), F2 = field(F1)); }
        modify(Rule_Gives_ThreeKinds_ABAB) { TableRelation = "NBF Bin" where(F1 = const('A'), F2 = field(F1), F3 = filter('B*')); }
        modify(Rule_Gives_TwoConsts_AAAB) { TableRelation = "NBO Bin" where(F1 = const('A'), F2 = const('B')); }
        modify(Rule_Gives_If_ABAB) { TableRelation = if (F1 = const('A')) "NBF Bin"; }
        modify(Rule_Gives_IfWhere_AAAB) { TableRelation = if (F1 = const('A')) "NBO Bin" where(F1 = const('A')); }
        modify(Rule_Adds_ThreeKinds_ABAB) { TableRelation = "NBF Bin" where(F1 = const('A'), F2 = field(F1), F3 = filter('B*')); }
        modify(Rule_Adds_If_ABAB) { TableRelation = if (F1 = const('A')) "NBF Bin"; }
        modify(Rule_Adds_IfWhere_AAAB) { TableRelation = if (F1 = const('A')) "NBO Bin" where(F1 = const('A')); }
        field(50100; "Hidden"; Code[20]) { TableRelation = "NBF Hidden"; }
        field(50101; "Next_Flow_Ext"; Code[20])
        {
            FieldClass = FlowField;
            CalcFormula = lookup("NBF Bin".F1 where("Code" = field("No.")));
            Editable = false;
            TableRelation = "NBF Bin";
        }
    }
}
