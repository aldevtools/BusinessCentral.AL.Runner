codeunit 50101 "FRB Filter Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "FRB Lib";

    [Test]
    procedure Range_LiteralFalse_Big()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(2);
        FR.SetRange(false);
        Lib.Want(FR.GetFilter(), '0');
    end;

    [Test]
    procedure Filter_LiteralFalse_Big()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(2);
        FR.SetFilter('%1', false);
        Lib.Want(FR.GetFilter(), '0');
    end;

    [Test]
    procedure Range_LiteralTrue_Int()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(3);
        FR.SetRange(true);
        Lib.Want(FR.GetFilter(), '1');
    end;

    [Test]
    procedure Filter_LiteralTrue_Int()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(3);
        FR.SetFilter('%1', true);
        Lib.Want(FR.GetFilter(), '1');
    end;

    [Test]
    procedure Range_LiteralFalse_Dec()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(4);
        FR.SetRange(false);
        Lib.Want(FR.GetFilter(), '0');
    end;

    [Test]
    procedure Filter_LiteralFalse_Dec()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(4);
        FR.SetFilter('%1', false);
        Lib.Want(FR.GetFilter(), '0');
    end;

    [Test]
    procedure Range_LiteralTrue_Opt()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(5);
        FR.SetRange(true);
        Lib.Want(FR.GetFilter(), 'B');
    end;

    [Test]
    procedure Filter_LiteralTrue_Opt()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(5);
        FR.SetFilter('%1', true);
        Lib.Want(FR.GetFilter(), 'B');
    end;

    [Test]
    procedure Range_False_FindsTheRow()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        Lib.Rows();
        RR.Field(3).SetRange(X);
        Lib.Want(Format(RR.Count()), '1');
        RR.FindFirst();
        Lib.Want(Format(RR.Field(1).Value()), '0');
    end;

    [Test]
    procedure Range_True_Opt_FindsTheRow()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        Lib.Rows();
        RR.Field(5).SetRange(true);
        RR.FindFirst();
        Lib.Want(Format(RR.Field(1).Value()), '1');
    end;

    [Test]
    procedure Range_PrimaryKeyField()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.Field(1).SetRange(X);
        Lib.Want(RR.GetFilters(), 'Id: 0');
    end;

    [Test]
    procedure Range_SecondaryKeyField()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.Field(17).SetRange(X);
        Lib.Want(RR.GetFilters(), 'SecondKey: 0');
    end;

    [Test]
    procedure Range_ReplacesAFilter()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(3);
        FR.SetRange(1, 5);
        FR.SetRange(X);
        Lib.Want(FR.GetFilter(), '0');
    end;

    [Test]
    procedure Range_RecordFieldValue()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
        R: Record "FRB Row";
    begin
        RR.Open(Database::"FRB Row");
        RR.Field(2).SetRange(R.Flag);
        Lib.Want(RR.Field(2).GetFilter(), '0');
    end;

    [Test]
    procedure Range_RecordRefOfARecord()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
        R: Record "FRB Row";
    begin
        RR.Open(Database::"FRB Row");
        RR.Close();
        RR.GetTable(R);
        RR.Field(2).SetRange(X);
        Lib.Want(RR.Field(2).GetFilter(), '0');
    end;

    [Test]
    procedure Range_Guid_AssertError()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(6);
        asserterror FR.SetRange(X);
        Lib.Show(Lib.LastError());
    end;

    [Test]
    procedure Range_Guid_NoTrap()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.Field(6).SetRange(true);
    end;

    [Test]
    procedure Range_Date_AssertError()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(7);
        asserterror FR.SetRange(X);
        Lib.Show(Lib.LastError());
    end;

    [Test]
    procedure Filter_Date_True_AssertError()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(7);
        asserterror FR.SetFilter('%1', true);
        Lib.Show(Lib.LastError());
    end;

    [Test]
    procedure Range_Guid_KeepsTheOldFilter()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.Field(6);
        FR.SetRange(CreateGuid());
        asserterror FR.SetRange(X);
        Lib.Show(Format(FR.GetFilter() <> ''));
    end;

    [Test]
    procedure Main_Variant_False_Big()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
        V: Variant;
    begin
        RR.Open(Database::"FRB Row");
        V := X;
        RR.Field(2).SetRange(V);
        Lib.Show(RR.Field(2).GetFilter());
    end;

    [Test]
    procedure Main_Variant_True_Dec()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
        V: Variant;
    begin
        RR.Open(Database::"FRB Row");
        V := true;
        RR.Field(4).SetRange(V);
        Lib.Show(RR.Field(4).GetFilter());
    end;

    [Test]
    procedure Main_Variant_True_Date()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
        V: Variant;
    begin
        RR.Open(Database::"FRB Row");
        V := true;
        asserterror RR.Field(7).SetRange(V);
        Lib.Show(Lib.LastError());
    end;

    [Test]
    procedure Main_TwoValues_Int()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.Field(3).SetRange(false, true);
        Lib.Show(RR.Field(3).GetFilter());
    end;

    [Test]
    procedure Main_TwoValues_TrueTrue_Dec()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.Field(4).SetRange(true, true);
        Lib.Show(RR.Field(4).GetFilter());
    end;

    [Test]
    procedure Main_TwoValues_Date()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        asserterror RR.Field(7).SetRange(true, true);
        Lib.Show(Lib.LastError());
    end;

    [Test]
    procedure Main_NotEqual_Int()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.Field(3).SetFilter('<>%1', X);
        Lib.Show(RR.Field(3).GetFilter());
    end;

    [Test]
    procedure Main_Or_Int()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.Field(3).SetFilter('%1|%2', false, true);
        Lib.Show(RR.Field(3).GetFilter());
    end;

    [Test]
    procedure Main_NotEqual_True_Dec()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.Field(4).SetFilter('<>%1', true);
        Lib.Show(RR.Field(4).GetFilter());
    end;

    [Test]
    procedure Main_KeyRefField_Int()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.KeyIndex(1).FieldIndex(1);
        FR.SetRange(X);
        Lib.Show(FR.GetFilter());
    end;

    [Test]
    procedure Main_FieldRefArgument()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.Field(2).SetRange(RR.Field(16));
        Lib.Show(RR.Field(2).GetFilter());
    end;

    [Test]
    procedure Main_FieldRefValueArgument()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.Field(2).SetRange(RR.Field(16).Value());
        Lib.Show(RR.Field(2).GetFilter());
    end;

    [Test]
    procedure Main_Temporary_False_Int()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.Close();
        RR.Open(Database::"FRB Row", true);
        RR.Field(3).SetRange(X);
        Lib.Show(RR.Field(3).GetFilter());
    end;

    [Test]
    procedure Main_Temporary_True_Dec()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.Close();
        RR.Open(Database::"FRB Row", true);
        RR.Field(4).SetRange(true);
        Lib.Show(RR.Field(4).GetFilter());
    end;

    [Test]
    procedure Main_FilterGroup2_Int()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.FilterGroup(2);
        RR.Field(3).SetRange(X);
        Lib.Show(RR.Field(3).GetFilter());
    end;

    [Test]
    procedure Main_Danish_Guid()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        GlobalLanguage(1030);
        asserterror RR.Field(6).SetRange(X);
        Lib.Show(Lib.LastError());
    end;

    [Test]
    procedure Main_FlowField_Int()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.Field(15).SetRange(X);
        Lib.Show(RR.Field(15).GetFilter());
    end;

    [Test]
    procedure Main_FlowFilter_Int()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.Field(18).SetRange(X);
        Lib.Show(RR.Field(18).GetFilter());
    end;

    [Test]
    procedure Main_Enum()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.Field(11).SetRange(X);
        Lib.Show(RR.Field(11).GetFilter());
    end;

    [Test]
    procedure Main_Duration()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.Field(10).SetRange(X);
        Lib.Show(RR.Field(10).GetFilter());
    end;

    [Test]
    procedure Main_Time_True()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        asserterror RR.Field(8).SetRange(true);
        Lib.Show(Lib.LastError());
    end;

    [Test]
    procedure Main_Time_False()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        asserterror RR.Field(8).SetRange(false);
        Lib.Show(Lib.LastError());
    end;

    [Test]
    procedure Main_DateTime_True()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        asserterror RR.Field(9).SetRange(true);
        Lib.Show(Lib.LastError());
    end;

    [Test]
    procedure Main_CaptionedOption()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.Field(12).SetRange(X);
        Lib.Show(RR.Field(12).GetFilter());
    end;

    [Test]
    procedure Main_BlankMember()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.Field(13).SetRange(X);
        Lib.Show(RR.Field(13).GetFilter());
    end;

    [Test]
    procedure Main_OneMember_True()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.Field(14).SetRange(true);
        Lib.Show(RR.Field(14).GetFilter());
    end;

    [Test]
    procedure Main_BooleanField()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        RR.Field(16).SetRange(X);
        Lib.Show(RR.Field(16).GetFilter());
    end;

    [Test]
    procedure Main_RecordSetRange_Variant()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
        V: Variant;
        R: Record "FRB Row";
    begin
        RR.Open(Database::"FRB Row");
        V := X;
        R.SetRange(Int, V);
        Lib.Show(R.GetFilter(Int));
    end;

    [Test]
    procedure Main_VariantIntoBigInteger()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
        V: Variant;
        B: BigInteger;
    begin
        RR.Open(Database::"FRB Row");
        V := X;
        B := V;
        Lib.Show(Format(B));
    end;

    [Test]
    procedure Main_VariantIntoInteger()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
        V: Variant;
        I: Integer;
    begin
        RR.Open(Database::"FRB Row");
        V := X;
        I := V;
        Lib.Show(Format(I));
    end;
}
