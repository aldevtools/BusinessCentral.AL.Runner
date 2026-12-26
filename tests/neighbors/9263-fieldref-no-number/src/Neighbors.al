table 78700 "TL Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Int; Integer) { }
        field(3; Big; BigInteger) { }
        field(4; Dec; Decimal) { }
        field(5; KeyInt; Integer) { }
        field(6; Cod; Code[50]) { }
        field(7; Txt; Text[50]) { }
        field(8; Cnt; Integer) { FieldClass = FlowField; CalcFormula = count("TL Row"); }
        field(9; IntFlt; Integer) { FieldClass = FlowFilter; }
        field(10; DecFlt; Decimal) { FieldClass = FlowFilter; }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
        key(K2; KeyInt) { }
    }
}

tableextension 78700 "TL Row Ext" extends "TL Row"
{
    fields
    {
        field(78710; ExtInt; Integer) { }
    }
}

codeunit 78701 "TL Served"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        GlobalText: Text;
        GlobalCode: Code[50];
        LabelTok: Label 'ABC', Locked = true;

    [Test]
    procedure Form_Int_range()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        C := 'AB1';
        asserterror FR.SetRange(C);
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure Form_Int_ne()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        C := 'AB1';
        asserterror FR.SetFilter('<>%1', C);
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure Form_Int_f1()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        C := 'AB1';
        asserterror FR.SetFilter('%1', C);
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure Form_Int_gt()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        C := 'AB1';
        asserterror FR.SetFilter('>%1', C);
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure Form_Int_lt()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        C := 'AB1';
        asserterror FR.SetFilter('<%1', C);
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure Form_Int_ge()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        C := 'AB1';
        asserterror FR.SetFilter('>=%1', C);
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure Form_Int_le()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        C := 'AB1';
        asserterror FR.SetFilter('<=%1', C);
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure Form_Int_from()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        C := 'AB1';
        asserterror FR.SetFilter('%1..', C);
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure Form_Int_upto()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        C := 'AB1';
        asserterror FR.SetFilter('..%1', C);
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure Form_Int_range2()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        C := 'AB1';
        asserterror FR.SetRange(C, C);
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure Form_Int_or()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        C := 'AB1';
        asserterror FR.SetFilter('%1|%2', C, C);
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure Form_Int_to()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        C := 'AB1';
        asserterror FR.SetFilter('%1..%2', C, C);
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure Form_Int_nand()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        C := 'AB1';
        asserterror FR.SetFilter('<>%1&<>%2', C, C);
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure Form_Big_range()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(3);
        C := 'AB1';
        asserterror FR.SetRange(C);
        Raises('AB1', 'BigInteger');
    end;

    [Test]
    procedure Form_Big_ne()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(3);
        C := 'AB1';
        asserterror FR.SetFilter('<>%1', C);
        Raises('AB1', 'BigInteger');
    end;

    [Test]
    procedure Form_Big_f1()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(3);
        C := 'AB1';
        asserterror FR.SetFilter('%1', C);
        Raises('AB1', 'BigInteger');
    end;

    [Test]
    procedure Form_Big_gt()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(3);
        C := 'AB1';
        asserterror FR.SetFilter('>%1', C);
        Raises('AB1', 'BigInteger');
    end;

    [Test]
    procedure Form_Big_lt()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(3);
        C := 'AB1';
        asserterror FR.SetFilter('<%1', C);
        Raises('AB1', 'BigInteger');
    end;

    [Test]
    procedure Form_Big_ge()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(3);
        C := 'AB1';
        asserterror FR.SetFilter('>=%1', C);
        Raises('AB1', 'BigInteger');
    end;

    [Test]
    procedure Form_Big_le()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(3);
        C := 'AB1';
        asserterror FR.SetFilter('<=%1', C);
        Raises('AB1', 'BigInteger');
    end;

    [Test]
    procedure Form_Big_from()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(3);
        C := 'AB1';
        asserterror FR.SetFilter('%1..', C);
        Raises('AB1', 'BigInteger');
    end;

    [Test]
    procedure Form_Big_upto()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(3);
        C := 'AB1';
        asserterror FR.SetFilter('..%1', C);
        Raises('AB1', 'BigInteger');
    end;

    [Test]
    procedure Form_Big_range2()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(3);
        C := 'AB1';
        asserterror FR.SetRange(C, C);
        Raises('AB1', 'BigInteger');
    end;

    [Test]
    procedure Form_Big_or()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(3);
        C := 'AB1';
        asserterror FR.SetFilter('%1|%2', C, C);
        Raises('AB1', 'BigInteger');
    end;

    [Test]
    procedure Form_Big_to()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(3);
        C := 'AB1';
        asserterror FR.SetFilter('%1..%2', C, C);
        Raises('AB1', 'BigInteger');
    end;

    [Test]
    procedure Form_Big_nand()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(3);
        C := 'AB1';
        asserterror FR.SetFilter('<>%1&<>%2', C, C);
        Raises('AB1', 'BigInteger');
    end;

    [Test]
    procedure Form_Dec_range()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(4);
        C := 'AB1';
        asserterror FR.SetRange(C);
        Raises('AB1', 'Decimal');
    end;

    [Test]
    procedure Form_Dec_ne()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(4);
        C := 'AB1';
        asserterror FR.SetFilter('<>%1', C);
        Raises('AB1', 'Decimal');
    end;

    [Test]
    procedure Form_Dec_f1()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(4);
        C := 'AB1';
        asserterror FR.SetFilter('%1', C);
        Raises('AB1', 'Decimal');
    end;

    [Test]
    procedure Form_Dec_gt()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(4);
        C := 'AB1';
        asserterror FR.SetFilter('>%1', C);
        Raises('AB1', 'Decimal');
    end;

    [Test]
    procedure Form_Dec_lt()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(4);
        C := 'AB1';
        asserterror FR.SetFilter('<%1', C);
        Raises('AB1', 'Decimal');
    end;

    [Test]
    procedure Form_Dec_ge()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(4);
        C := 'AB1';
        asserterror FR.SetFilter('>=%1', C);
        Raises('AB1', 'Decimal');
    end;

    [Test]
    procedure Form_Dec_le()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(4);
        C := 'AB1';
        asserterror FR.SetFilter('<=%1', C);
        Raises('AB1', 'Decimal');
    end;

    [Test]
    procedure Form_Dec_from()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(4);
        C := 'AB1';
        asserterror FR.SetFilter('%1..', C);
        Raises('AB1', 'Decimal');
    end;

    [Test]
    procedure Form_Dec_upto()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(4);
        C := 'AB1';
        asserterror FR.SetFilter('..%1', C);
        Raises('AB1', 'Decimal');
    end;

    [Test]
    procedure Form_Dec_range2()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(4);
        C := 'AB1';
        asserterror FR.SetRange(C, C);
        Raises('AB1', 'Decimal');
    end;

    [Test]
    procedure Form_Dec_or()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(4);
        C := 'AB1';
        asserterror FR.SetFilter('%1|%2', C, C);
        Raises('AB1', 'Decimal');
    end;

    [Test]
    procedure Form_Dec_to()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(4);
        C := 'AB1';
        asserterror FR.SetFilter('%1..%2', C, C);
        Raises('AB1', 'Decimal');
    end;

    [Test]
    procedure Form_Dec_nand()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(4);
        C := 'AB1';
        asserterror FR.SetFilter('<>%1&<>%2', C, C);
        Raises('AB1', 'Decimal');
    end;

    [Test]
    procedure Source_LocalText()
    var
        RR: RecordRef;
        FR: FieldRef;
        L: Text;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        L := 'ABC';
        asserterror FR.SetFilter('<>%1', L);
        Raises('ABC', 'Integer');
    end;

    [Test]
    procedure Source_LocalCode()
    var
        RR: RecordRef;
        FR: FieldRef;
        L: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        L := 'ABC';
        asserterror FR.SetFilter('<>%1', L);
        Raises('ABC', 'Integer');
    end;

    [Test]
    procedure Source_GlobalText()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        GlobalText := 'ABC';
        asserterror FR.SetFilter('<>%1', GlobalText);
        Raises('ABC', 'Integer');
    end;

    [Test]
    procedure Source_GlobalCode()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        GlobalCode := 'ABC';
        asserterror FR.SetFilter('<>%1', GlobalCode);
        Raises('ABC', 'Integer');
    end;

    [Test]
    procedure Source_ArrayElement()
    var
        RR: RecordRef;
        FR: FieldRef;
        A: array[2] of Text;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        A[2] := 'ABC';
        asserterror FR.SetFilter('<>%1', A[2]);
        Raises('ABC', 'Integer');
    end;

    [Test]
    procedure Source_CodeField()
    var
        RR: RecordRef;
        FR: FieldRef;
        Row: Record "TL Row";
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        Row.Cod := 'ABC';
        asserterror FR.SetFilter('<>%1', Row.Cod);
        Raises('ABC', 'Integer');
    end;

    [Test]
    procedure Source_TextField()
    var
        RR: RecordRef;
        FR: FieldRef;
        Row: Record "TL Row";
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        Row.Txt := 'ABC';
        asserterror FR.SetFilter('<>%1', Row.Txt);
        Raises('ABC', 'Integer');
    end;

    [Test]
    procedure Source_FunctionResult()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        GlobalText := 'ABC';
        asserterror FR.SetFilter('<>%1', Read());
        Raises('ABC', 'Integer');
    end;

    [Test]
    procedure Source_Expression()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        asserterror FR.SetFilter('<>%1', CopyStr('ABC', 1, 1) + CopyStr('ABC', 2));
        Raises('ABC', 'Integer');
    end;

    [Test]
    procedure Source_Literal()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        asserterror FR.SetFilter('<>%1', 'ABC');
        Raises('ABC', 'Integer');
    end;

    [Test]
    procedure Source_LabelValue()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        asserterror FR.SetFilter('<>%1', LabelTok);
        Raises('ABC', 'Integer');
    end;

    [Test]
    procedure Source_ValueOfCode()
    var
        RR: RecordRef;
        FR: FieldRef;
        Row: Record "TL Row";
        R2: RecordRef;
        V: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        Row.Cod := 'ABC';
        R2.GetTable(Row);
        V := R2.Field(6);
        asserterror FR.SetFilter('<>%1', V.Value());
        Raises('ABC', 'Integer');
    end;

    [Test]
    procedure Source_ValueOfText()
    var
        RR: RecordRef;
        FR: FieldRef;
        Row: Record "TL Row";
        R2: RecordRef;
        V: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        Row.Txt := 'ABC';
        R2.GetTable(Row);
        V := R2.Field(7);
        asserterror FR.SetFilter('<>%1', V.Value());
        Raises('ABC', 'Integer');
    end;

    [Test]
    procedure Source_VariantOfText()
    var
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        V := 'ABC';
        asserterror FR.SetFilter('<>%1', V);
        Raises('ABC', 'Integer');
    end;

    [Test]
    procedure Source_VariantOfCode()
    var
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        C := 'ABC';
        V := C;
        asserterror FR.SetFilter('<>%1', V);
        Raises('ABC', 'Integer');
    end;

    [Test]
    procedure Source_VariantOfValue()
    var
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
        Row: Record "TL Row";
        R2: RecordRef;
        F: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        Row.Cod := 'ABC';
        R2.GetTable(Row);
        F := R2.Field(6);
        V := F.Value();
        asserterror FR.SetFilter('<>%1', V);
        Raises('ABC', 'Integer');
    end;

    [Test]
    procedure Source_ListElement()
    var
        RR: RecordRef;
        FR: FieldRef;
        L: List of [Text];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        L.Add('ABC');
        asserterror FR.SetFilter('<>%1', L.Get(1));
        Raises('ABC', 'Integer');
    end;

    [Test]
    procedure Text_A()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(4);
        C := 'A';
        asserterror FR.SetFilter('%1..', C);
        Raises('A', 'Decimal');
    end;

    [Test]
    procedure Text_1A()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(4);
        C := '1A';
        asserterror FR.SetFilter('%1..', C);
        Raises('1A', 'Decimal');
    end;

    [Test]
    procedure Text_E5()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(4);
        C := 'E5';
        asserterror FR.SetFilter('%1..', C);
        Raises('E5', 'Decimal');
    end;

    [Test]
    procedure Text_1E5()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(4);
        C := '1E5';
        asserterror FR.SetFilter('%1..', C);
        Raises('1E5', 'Decimal');
    end;

    [Test]
    procedure Text_1E_5()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(4);
        C := '1E+5';
        asserterror FR.SetFilter('%1..', C);
        Raises('1E+5', 'Decimal');
    end;

    [Test]
    procedure Text_0X1F()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(4);
        C := '0X1F';
        asserterror FR.SetFilter('%1..', C);
        Raises('0X1F', 'Decimal');
    end;

    [Test]
    procedure Text_FF()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(4);
        C := 'FF';
        asserterror FR.SetFilter('%1..', C);
        Raises('FF', 'Decimal');
    end;

    [Test]
    procedure Text_INF()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(4);
        C := 'INF';
        asserterror FR.SetFilter('%1..', C);
        Raises('INF', 'Decimal');
    end;

    [Test]
    procedure Text_ITEM_1()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(4);
        C := 'ITEM-1';
        asserterror FR.SetFilter('%1..', C);
        Raises('ITEM-1', 'Decimal');
    end;

    [Test]
    procedure Text_A_1()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(4);
        C := 'A 1';
        asserterror FR.SetFilter('%1..', C);
        Raises('A 1', 'Decimal');
    end;

    [Test]
    procedure Text_A__B()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(4);
        C := 'A..B';
        asserterror FR.SetFilter('%1..', C);
        Raises('A..B', 'Decimal');
    end;

    [Test]
    procedure Text__1A()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(4);
        C := '%1A';
        asserterror FR.SetFilter('%1..', C);
        Raises('%1A', 'Decimal');
    end;

    [Test]
    procedure Text_A_()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(4);
        C := 'A*';
        asserterror FR.SetFilter('%1..', C);
        Raises('A*', 'Decimal');
    end;

    [Test]
    procedure Text_TRUE()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(4);
        C := 'TRUE';
        asserterror FR.SetFilter('%1..', C);
        Raises('TRUE', 'Decimal');
    end;

    [Test]
    procedure Text_9999999999A()
    var
        RR: RecordRef;
        FR: FieldRef;
        C: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(4);
        C := '9999999999A';
        asserterror FR.SetFilter('%1..', C);
        Raises('9999999999A', 'Decimal');
    end;

    [Test]
    procedure State_Temporary()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row", true);
        FR := RR.Field(2);
        asserterror FR.SetFilter('>%1', 'AB1');
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure State_FilterGroup1()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        RR.FilterGroup(1);
        FR := RR.Field(2);
        asserterror FR.SetFilter('>%1', 'AB1');
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure State_FilterGroup2()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        RR.FilterGroup(2);
        FR := RR.Field(2);
        asserterror FR.SetFilter('>%1', 'AB1');
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure State_FilterGroup6()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        RR.FilterGroup(6);
        FR := RR.Field(2);
        asserterror FR.SetFilter('>%1', 'AB1');
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure State_FilterGroupMinus1()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        RR.FilterGroup(-1);
        FR := RR.Field(2);
        asserterror FR.SetFilter('>%1', 'AB1');
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure State_PrimaryKey()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(1);
        asserterror FR.SetFilter('>%1', 'AB1');
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure State_SecondaryKey()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(5);
        asserterror FR.SetFilter('>%1', 'AB1');
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure State_FlowField()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(8);
        asserterror FR.SetFilter('>%1', 'AB1');
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure State_FlowFilterInteger()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(9);
        asserterror FR.SetFilter('>%1', 'AB1');
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure State_FlowFilterDecimal()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(10);
        asserterror FR.SetFilter('>%1', 'AB1');
        Raises('AB1', 'Decimal');
    end;

    [Test]
    procedure State_ExtensionField()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(78710);
        asserterror FR.SetFilter('>%1', 'AB1');
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure State_KeyRefField()
    var
        RR: RecordRef;
        FR: FieldRef;
        KR: KeyRef;
    begin
        RR.Open(Database::"TL Row");
        KR := RR.KeyIndex(1);
        FR := KR.FieldIndex(1);
        asserterror FR.SetFilter('>%1', 'AB1');
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure State_GetTable()
    var
        RR: RecordRef;
        FR: FieldRef;
        Row: Record "TL Row";
    begin
        RR.GetTable(Row);
        FR := RR.Field(2);
        asserterror FR.SetFilter('>%1', 'AB1');
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure State_VirtualTable()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::Integer);
        FR := RR.Field(1);
        asserterror FR.SetFilter('>%1', 'AB1');
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure Second_Code()
    var
        RR: RecordRef;
        FR: FieldRef;
        C2: Code[50];
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        C2 := 'B2';
        asserterror FR.SetFilter('%1|%2', 'A1', C2);
        Raises('A1', 'Integer');
    end;

    [Test]
    procedure Second_Integer()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        asserterror FR.SetFilter('%1|%2', 'A1', 5);
        Raises('A1', 'Integer');
    end;

    [Test]
    procedure Second_Digits()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        asserterror FR.SetFilter('%1|%2', 'A1', '7');
        Raises('A1', 'Integer');
    end;

    [Test]
    procedure Second_Empty()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        asserterror FR.SetFilter('%1|%2', 'A1', '');
        Raises('A1', 'Integer');
    end;

    [Test]
    procedure Second_Variant()
    var
        RR: RecordRef;
        FR: FieldRef;
        V: Variant;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        V := 5;
        asserterror FR.SetFilter('%1|%2', 'A1', V);
        Raises('A1', 'Integer');
    end;

    [Test]
    procedure Second_Decimal()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        asserterror FR.SetFilter('%1|%2', 'A1', 2.5);
        Raises('A1', 'Integer');
    end;

    [Test]
    procedure Second_Boolean()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        asserterror FR.SetFilter('%1|%2', 'A1', true);
        Raises('A1', 'Integer');
    end;

    [Test]
    procedure Record_range()
    var
        Row: Record "TL Row";
        V: Variant;
    begin
        V := 'AB1';
        asserterror Row.SetRange(Int, V);
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure Record_ne()
    var
        Row: Record "TL Row";
        V: Variant;
    begin
        V := 'AB1';
        asserterror Row.SetFilter(Int, '<>%1', V);
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure Record_f1()
    var
        Row: Record "TL Row";
        V: Variant;
    begin
        V := 'AB1';
        asserterror Row.SetFilter(Int, '%1', V);
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure Record_gt()
    var
        Row: Record "TL Row";
        V: Variant;
    begin
        V := 'AB1';
        asserterror Row.SetFilter(Int, '>%1', V);
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure Record_lt()
    var
        Row: Record "TL Row";
        V: Variant;
    begin
        V := 'AB1';
        asserterror Row.SetFilter(Int, '<%1', V);
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure Record_ge()
    var
        Row: Record "TL Row";
        V: Variant;
    begin
        V := 'AB1';
        asserterror Row.SetFilter(Int, '>=%1', V);
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure Record_le()
    var
        Row: Record "TL Row";
        V: Variant;
    begin
        V := 'AB1';
        asserterror Row.SetFilter(Int, '<=%1', V);
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure Record_from()
    var
        Row: Record "TL Row";
        V: Variant;
    begin
        V := 'AB1';
        asserterror Row.SetFilter(Int, '%1..', V);
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure Record_upto()
    var
        Row: Record "TL Row";
        V: Variant;
    begin
        V := 'AB1';
        asserterror Row.SetFilter(Int, '..%1', V);
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure Record_range2()
    var
        Row: Record "TL Row";
        V: Variant;
    begin
        V := 'AB1';
        asserterror Row.SetRange(Int, V, V);
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure Record_or()
    var
        Row: Record "TL Row";
        V: Variant;
    begin
        V := 'AB1';
        asserterror Row.SetFilter(Int, '%1|%2', V, V);
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure Record_to()
    var
        Row: Record "TL Row";
        V: Variant;
    begin
        V := 'AB1';
        asserterror Row.SetFilter(Int, '%1..%2', V, V);
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure Record_nand()
    var
        Row: Record "TL Row";
        V: Variant;
    begin
        V := 'AB1';
        asserterror Row.SetFilter(Int, '<>%1&<>%2', V, V);
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure Record_FlowFilter()
    var
        Row: Record "TL Row";
        V: Variant;
    begin
        V := 'AB1';
        asserterror Row.SetFilter(IntFlt, '<>%1', V);
        Raises('AB1', 'Integer');
    end;

    [Test]
    procedure Record_Temporary()
    var
        Row: Record "TL Row" temporary;
        V: Variant;
    begin
        V := 'AB1';
        asserterror Row.SetFilter(Dec, '<>%1', V);
        Raises('AB1', 'Decimal');
    end;

    [Test]
    procedure EarlierFilterStays()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        FR.SetRange(5);
        asserterror FR.SetFilter('<>%1', 'A1');
        Raises('A1', 'Integer');
        if FR.GetFilter() <> '5' then
            Error('filter %1', FR.GetFilter());
    end;

    [Test]
    procedure TryFunctionUsed()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        if TryNe(FR) then
            Error('no error');
        Raises('A1', 'Integer');
    end;

    local procedure Raises(T: Text; TypeName: Text)
    var
        From28: Boolean;
        Before28: Boolean;
    begin
        From28 := (GetLastErrorText() = StrSubstNo('The value "%1" can''t be evaluated into type %2.', T, TypeName)) and (GetLastErrorCode() = 'Evaluate:Format');
        Before28 := (GetLastErrorText() = StrSubstNo('The type Nav%1 is unknown.', TypeName)) and (GetLastErrorCode() = 'NotSupportedType');
        if not (From28 or Before28) then
            Error('got %1 (%2)', GetLastErrorText(), GetLastErrorCode());
    end;

    [TryFunction]
    local procedure TryNe(var FR: FieldRef)
    begin
        FR.SetFilter('<>%1', 'A1');
    end;

    local procedure Read(): Text
    begin
        exit(GlobalText);
    end;
}

codeunit 78702 "TL Main Kept"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Main_LettersInRange()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        asserterror FR.SetRange('ABC');
        Raises('ABC', 'Integer');
    end;

    [Test]
    procedure Main_LettersInPct1()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        asserterror FR.SetFilter('%1', 'ABC');
        Raises('ABC', 'Integer');
    end;

    [Test]
    procedure Main_EmptyInRange()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        asserterror FR.SetRange('');
        Raises('', 'Integer');
    end;

    [Test]
    procedure Main_DigitsStay_ne()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        FR.SetFilter('<>%1', '5');
        if FR.GetFilter() <> '<>5' then
            Error('filter %1', FR.GetFilter());
    end;

    [Test]
    procedure Main_DigitsStay_from()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        FR.SetFilter('%1..', '5');
        if FR.GetFilter() <> '5..' then
            Error('filter %1', FR.GetFilter());
    end;

    [Test]
    procedure Main_DigitsStay_gt()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        FR.SetFilter('>%1', '5');
        if FR.GetFilter() <> '>5' then
            Error('filter %1', FR.GetFilter());
    end;

    local procedure Raises(T: Text; TypeName: Text)
    var
        From28: Boolean;
        Before28: Boolean;
    begin
        From28 := (GetLastErrorText() = StrSubstNo('The value "%1" can''t be evaluated into type %2.', T, TypeName)) and (GetLastErrorCode() = 'Evaluate:Format');
        Before28 := (GetLastErrorText() = StrSubstNo('The type Nav%1 is unknown.', TypeName)) and (GetLastErrorCode() = 'NotSupportedType');
        if not (From28 or Before28) then
            Error('got %1 (%2)', GetLastErrorText(), GetLastErrorCode());
    end;

    [TryFunction]
    local procedure TryNe(var FR: FieldRef)
    begin
        FR.SetFilter('<>%1', 'A1');
    end;
}

codeunit 78710 "TL Refused DecimalPointIntoDec"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Refused_DecimalPointIntoDecimal()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(4);
        FR.SetFilter('<>%1', '1.5');
    end;
}

codeunit 78711 "TL Refused DecimalPointIntoInt"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Refused_DecimalPointIntoInteger()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        FR.SetFilter('<>%1', '1.5');
    end;
}

codeunit 78712 "TL Refused GroupIntoDecimal"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Refused_GroupIntoDecimal()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(4);
        FR.SetFilter('>%1', '1,000');
    end;
}

codeunit 78713 "TL Refused Empty"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Refused_Empty()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        FR.SetFilter('<>%1', '');
    end;
}

codeunit 78714 "TL Refused Sign"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Refused_Sign()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        FR.SetFilter('<>%1', '-1');
    end;
}

codeunit 78715 "TL Refused SignAlone"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Refused_SignAlone()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        FR.SetFilter('<>%1', '-');
    end;
}

codeunit 78716 "TL Refused Blank"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Refused_Blank()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        FR.SetFilter('<>%1', ' 5');
    end;
}

codeunit 78717 "TL Refused NotAscii"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Refused_NotAscii()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        FR.SetFilter('<>%1', 'Ä1');
    end;
}

codeunit 78718 "TL Refused LetterAsSecondValue"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Refused_LetterAsSecondValue()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        FR.SetFilter('%1|%2', 5, 'A1');
    end;
}

codeunit 78719 "TL Refused ThreeValues"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Refused_ThreeValues()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        FR.SetFilter('%1|%2|%3', 'A1', 'A1', 'A1');
    end;
}

codeunit 78720 "TL Refused UnusedSecondValue"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Refused_UnusedSecondValue()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        FR.SetFilter('%1', 'A1', 'A1');
    end;
}

codeunit 78721 "TL Refused SecondPlaceholderFi"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Refused_SecondPlaceholderFirst()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        FR.SetFilter('%2|%1', 'A1', 'A1');
    end;
}

codeunit 78722 "TL Refused QuotedPlaceholder"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Refused_QuotedPlaceholder()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        FR.SetFilter('''%1''', 'A1');
    end;
}

codeunit 78723 "TL Refused NoPlaceholder"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Refused_NoPlaceholder()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        FR.SetFilter('5', 'A1');
    end;
}

codeunit 78724 "TL Refused WildcardPlaceholder"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Refused_WildcardPlaceholder()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        FR.SetFilter('%1*', 'A1');
    end;
}

codeunit 78725 "TL Refused German"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Refused_German()
    var
        RR: RecordRef;
        FR: FieldRef;
        Old: Integer;
    begin
        RR.Open(Database::"TL Row");
        FR := RR.Field(2);
        Old := GlobalLanguage();
        GlobalLanguage(1031);
        if TryNe(FR) then;
        GlobalLanguage(Old);
    end;

    local procedure Raises(T: Text; TypeName: Text)
    var
        From28: Boolean;
        Before28: Boolean;
    begin
        From28 := (GetLastErrorText() = StrSubstNo('The value "%1" can''t be evaluated into type %2.', T, TypeName)) and (GetLastErrorCode() = 'Evaluate:Format');
        Before28 := (GetLastErrorText() = StrSubstNo('The type Nav%1 is unknown.', TypeName)) and (GetLastErrorCode() = 'NotSupportedType');
        if not (From28 or Before28) then
            Error('got %1 (%2)', GetLastErrorText(), GetLastErrorCode());
    end;

    [TryFunction]
    local procedure TryNe(var FR: FieldRef)
    begin
        FR.SetFilter('<>%1', 'A1');
    end;
}

codeunit 78726 "TL Refused RecordFilterGroup6"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Refused_RecordFilterGroup6()
    var
        Row: Record "TL Row";
        V: Variant;
    begin
        V := 'A1';
        Row.FilterGroup(6);
        Row.SetFilter(Int, '<>%1', V);
    end;
}

codeunit 78727 "TL Refused RecordValueOfFieldR"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Refused_RecordValueOfFieldRef()
    var
        Row: Record "TL Row";
        RR: RecordRef;
        FR: FieldRef;
    begin
        Row.Cod := 'A1';
        RR.GetTable(Row);
        FR := RR.Field(6);
        Row.SetFilter(Int, '<>%1', FR.Value());
    end;
}
