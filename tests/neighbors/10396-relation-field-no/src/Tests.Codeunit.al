// Field.RelationTableNo and RelationFieldNo of a TableRelation that names a table and no field (issue 10396), one test per shape.
codeunit 50150 "NB RFF Tests"
{
    Subtype = Test;

    local procedure Check(TableNo: Integer; FieldNo: Integer; RelTable: Integer)
    var
        F: Record Field;
    begin
        F.Get(TableNo, FieldNo);
        if (F.RelationTableNo <> RelTable) or (F.RelationFieldNo <> 0) then
            Error('got %1/%2, expected %3/0', F.RelationTableNo, F.RelationFieldNo, RelTable);
    end;

    [Test]
    procedure Issue_DimensionValue_DimensionCode()
    begin
        Check(Database::"Dimension Value", 1, Database::Dimension);
    end;

    [Test]
    procedure Issue_SalesInvHeader_DimensionSetID()
    begin
        Check(Database::"Sales Invoice Header", 480, Database::"Dimension Set Entry");
    end;

    [Test]
    procedure Issue_SalesInvHeader_ShipToPostCode()
    begin
        Check(Database::"Sales Invoice Header", 91, Database::"Post Code");
    end;

    [Test]
    procedure Flow_Code2048_Own()
    begin
        Check(Database::"NBF Source", 101, Database::"NBF Bin");
    end;

    [Test]
    procedure Flow_Text100_OwnConst()
    begin
        Check(Database::"NBF Source", 102, Database::"NBF Bin");
    end;

    [Test]
    procedure Flow_Code10_Other()
    begin
        Check(Database::"NBF Source", 103, Database::"NBO Bin");
    end;

    [Test]
    procedure Flow_Code20_OtherConst()
    begin
        Check(Database::"NBF Source", 104, Database::"NBO Bin");
    end;

    [Test]
    procedure Flow_Code10Key_OwnFilter()
    begin
        Check(Database::"NBF Source", 105, Database::"NBF Bin10");
    end;

    [Test]
    procedure Flow_Code10Key_OtherField()
    begin
        Check(Database::"NBF Source", 106, Database::"NBO Bin10");
    end;

    [Test]
    procedure Flow_IntKey_OwnField()
    begin
        Check(Database::"NBF Source", 107, Database::"NBF Num");
    end;

    [Test]
    procedure Flow_IntKey_OtherFilter()
    begin
        Check(Database::"NBF Source", 108, Database::"NBO Num");
    end;

    [Test]
    procedure Flow_Code20_OwnField()
    begin
        Check(Database::"NBF Source", 109, Database::"NBF Bin");
    end;

    [Test]
    procedure Flow_Code20_OtherFilter()
    begin
        Check(Database::"NBF Source", 110, Database::"NBO Bin");
    end;

    [Test]
    procedure TwoFilters_Other()
    begin
        Check(Database::"NBF Source", 111, Database::"NBO Bin");
    end;

    [Test]
    procedure ThreeFilters_Own()
    begin
        Check(Database::"NBF Source", 112, Database::"NBF Bin");
    end;

    [Test]
    procedure Code2048_OtherConst()
    begin
        Check(Database::"NBF Source", 113, Database::"NBO Bin");
    end;

    [Test]
    procedure FlowFilter_OtherField()
    begin
        Check(Database::"NBF Source", 114, Database::"NBO Bin");
    end;

    [Test]
    procedure Disabled_OwnConst()
    begin
        Check(Database::"NBF Source", 115, Database::"NBF Bin");
    end;

    [Test]
    procedure Disabled_OtherConst()
    begin
        Check(Database::"NBF Source", 116, Database::"NBO Bin");
    end;

    [Test]
    procedure NotBlank_Other()
    begin
        Check(Database::"NBF Source", 117, Database::"NBO Bin");
    end;

    [Test]
    procedure Temporary_OtherConst()
    begin
        Check(Database::"NBF Source", 118, Database::"NBO Buffer");
    end;

    [Test]
    procedure Pending_OtherConst()
    begin
        Check(Database::"NBF Source", 119, Database::"NBO Old Bin");
    end;

    [Test]
    procedure Code10_UnreadOwn()
    begin
        Check(Database::"NBF Source", 120, Database::"NBF Bin");
    end;

    [Test]
    procedure Modify_Gives_Code10_Own()
    begin
        Check(Database::"NBO Shelf", 2, Database::"NBF Bin");
    end;

    [Test]
    procedure Modify_Gives_Code2048_Other()
    begin
        Check(Database::"NBO Shelf", 3, Database::"NBO Bin");
    end;

    [Test]
    procedure Modify_Gives_Code20_OwnConst()
    begin
        Check(Database::"NBO Shelf", 4, Database::"NBF Bin");
    end;

    [Test]
    procedure Modify_Gives_Code20_OtherField()
    begin
        Check(Database::"NBO Shelf", 5, Database::"NBO Bin");
    end;

    [Test]
    procedure Modify_Adds_Code10()
    begin
        Check(Database::"NBO Shelf", 6, Database::"NBO Bin");
    end;

    [Test]
    procedure Modify_AddsWhere_Code20()
    begin
        Check(Database::"NBO Shelf", 7, Database::"NBO Bin");
    end;

    [Test]
    procedure Ext_Internal_Plain()
    begin
        Check(Database::"NBO Shelf", 50100, Database::"NBF Hidden");
    end;

    [Test]
    procedure Key_FirstNotBlank_OtherTwo()
    begin
        Check(Database::"NBF Keyed", 1, Database::"NBO Two");
    end;

    [Test]
    procedure Rule_Gives_Filter_ABAB()
    begin
        Check(Database::"NBO Shelf", 20, Database::"NBF Bin");
    end;

    [Test]
    procedure Rule_Gives_ConstField_AAAB()
    begin
        Check(Database::"NBO Shelf", 21, Database::"NBO Bin");
    end;

    [Test]
    procedure Rule_Gives_ThreeKinds_ABAB()
    begin
        Check(Database::"NBO Shelf", 22, Database::"NBF Bin");
    end;

    [Test]
    procedure Rule_Gives_TwoConsts_AAAB()
    begin
        Check(Database::"NBO Shelf", 23, Database::"NBO Bin");
    end;

    [Test]
    procedure Rule_Gives_If_ABAB()
    begin
        Check(Database::"NBO Shelf", 24, 0);
    end;

    [Test]
    procedure Rule_Gives_IfWhere_AAAB()
    begin
        Check(Database::"NBO Shelf", 25, 0);
    end;

    [Test]
    procedure Rule_Adds_ThreeKinds_ABAB()
    begin
        Check(Database::"NBO Shelf", 26, Database::"NBO Bin");
    end;

    [Test]
    procedure Rule_Adds_If_ABAB()
    begin
        Check(Database::"NBO Shelf", 27, Database::"NBO Bin");
    end;

    [Test]
    procedure Rule_Adds_IfWhere_AAAB()
    begin
        Check(Database::"NBO Shelf", 28, Database::"NBO Bin");
    end;

    [Test]
    procedure Rule_Count_Editable()
    begin
        Check(Database::"NBF Source", 130, Database::"NBF Num");
    end;

    [Test]
    procedure Rule_NegSum_Other()
    begin
        Check(Database::"NBF Source", 131, Database::"NBO Num");
    end;

    [Test]
    procedure Rule_SumDec_Editable()
    begin
        Check(Database::"NBF Source", 132, Database::"NBF Dec");
    end;

    [Test]
    procedure Rule_AvgDec_Other()
    begin
        Check(Database::"NBF Source", 133, Database::"NBO Dec");
    end;

    [Test]
    procedure Rule_Exist_Editable()
    begin
        Check(Database::"NBF Source", 134, Database::"NBF Bool");
    end;

    [Test]
    procedure Rule_NegExist_Other()
    begin
        Check(Database::"NBF Source", 135, Database::"NBO Bool");
    end;

    [Test]
    procedure Rule_MaxCode_Editable()
    begin
        Check(Database::"NBF Source", 136, Database::"NBF Bin");
    end;

    [Test]
    procedure Rule_MinInt_Other()
    begin
        Check(Database::"NBF Source", 137, Database::"NBO Num");
    end;

    [Test]
    procedure Rule_NoFormula_Int()
    begin
        Check(Database::"NBF Source", 138, Database::"NBF Num");
    end;

    [Test]
    procedure Rule_NoFormula_Code_Other()
    begin
        Check(Database::"NBF Source", 139, Database::"NBO Bin");
    end;
}

// The shapes that stay refused. A codeunit of their own, so that no served test runs after a refused one.
codeunit 50151 "NB RFF Next Tests"
{
    Subtype = Test;

    local procedure Check(TableNo: Integer; FieldNo: Integer; RelTable: Integer)
    var
        F: Record Field;
    begin
        F.Get(TableNo, FieldNo);
        if (F.RelationTableNo <> RelTable) or (F.RelationFieldNo <> 0) then
            Error('got %1/%2, expected %3/0', F.RelationTableNo, F.RelationFieldNo, RelTable);
    end;

    [Test]
    procedure Next_Flow_TwoConsts()
    begin
        Check(Database::"NBF Source", 121, Database::"NBF Bin");
    end;

    [Test]
    procedure Next_Flow_TwoKeys()
    begin
        Check(Database::"NBF Source", 122, Database::"NBF Two");
    end;

    [Test]
    procedure Next_Flow_Code7()
    begin
        Check(Database::"NBF Source", 123, Database::"NBF Bin");
    end;

    [Test]
    procedure Next_Flow_NotBlank()
    begin
        Check(Database::"NBF Source", 124, Database::"NBF Bin");
    end;

    [Test]
    procedure Next_Flow_Temporary()
    begin
        Check(Database::"NBF Source", 125, Database::"NBO Buffer");
    end;

    [Test]
    procedure Next_Flow_Int_Code10Key()
    begin
        Check(Database::"NBF Source", 126, Database::"NBF Bin10");
    end;

    [Test]
    procedure Next_Flow_Ext()
    begin
        Check(Database::"NBO Shelf", 50101, Database::"NBF Bin");
    end;
}
