// The shapes main runs come first: a test after a refused one is marked by the runner, which is no difference to look at.
codeunit 50103 "FRB Main Filter Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "FRB Lib";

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
    procedure Main_KeyRefField_SecondKey()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Boolean;
    begin
        RR.Open(Database::"FRB Row");
        FR := RR.KeyIndex(2).FieldIndex(1);
        FR.SetRange(X);
        Lib.Show(FR.GetFilter());
    end;

    // Last, because the language stays set for the tests after it.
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
}
