// The key positions of the Date field next to FieldRef.Value(X) and FieldRef.Value := X with X an Integer (al-runner issue
// 9264). Corpus PRs 2219 (FvcIntegerIntoSecondaryKeyDate.al:117-1183 at 810bc681) and 2220 (at 0315e587:
// FvcIntegerIntoDateKeyPositions.al:160-2246, FvcIntegerIntoDateKeyShapes.al:252-3484, FvcIntegerIntoPrimaryKeyDate.al:162-904
// and FvcIntegerIntoKeyDateStates.al:192-2160) measured key positions and record states: every cell gives the answer of a Date
// field in no key. "FND Key Tests", "FND Key Shapes" and "FND Key States" hold measured ones that main and head serve alike,
// "FND Key Primary" the primary key: main refuses it from BC 28, head serves it. "FND Key Other" (main serves them) and "FND Key
// Primary Other" (main refuses them) hold what no cell has and head serves.
table 50340 "FND Key Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
        field(3; DateF; Date) { }
        field(4; N; Integer) { }
        field(5; First; Date) { }
        field(6; Second; Date) { }
        field(7; Both; Date) { }
        field(8; Disabled; Date) { }
        field(9; Sums; Date) { }
        field(10; InExtKey; Date) { }
        field(11; FirstOf3; Date) { }
        field(12; SecondOf3; Date) { }
        field(13; ThirdOf3; Date) { }
        field(14; InUnique; Date) { }
        field(15; InIncluded; Date) { }
        field(16; InNoSqlIndex; Date) { }
        field(17; InNoSiftIndex; Date) { }
        field(18; InPending; Date) { }
        field(19; InSumNoSift; Date) { }
        field(20; InSqlIndex; Date) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(S; D2) { }
        key(FirstOfTwo; First, N) { }
        key(SecondOfTwo; N, Second) { }
        key(BothAlone; Both) { }
        key(BothOfTwo; Both, N) { }
        key(Off; Disabled) { Enabled = false; }
        key(Sum; Sums) { SumIndexFields = N; }
        key(ThreeFirst; FirstOf3, N, Id) { }
        key(ThreeSecond; N, SecondOf3, Id) { }
        key(ThreeThird; N, Id, ThirdOf3) { }
        key(Uni; InUnique) { Unique = true; }
        key(Inc; InIncluded) { IncludedFields = N; }
        key(NoSql; InNoSqlIndex) { MaintainSqlIndex = false; }
        key(NoSift; InNoSiftIndex) { MaintainSiftIndex = false; }
        key(Pend; InPending) { ObsoleteState = Pending; ObsoleteReason = 'test'; ObsoleteTag = '1.0'; }
        key(SumNoSift; InSumNoSift) { SumIndexFields = N; MaintainSiftIndex = false; }
        key(SqlIdx; InSqlIndex) { SqlIndex = InSqlIndex; }
    }
}

tableextension 50341 "FND Key Row Ext" extends "FND Key Row"
{
    keys { key(ExtKey; InExtKey) { } }
}

// A Date field second in the primary key.
table 50342 "FND Two Key Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D2; Date) { }
    }
    keys { key(PK; Id, D2) { Clustered = true; } }
}

// Other primary keys: the Date field first of two; in the primary key and alone in a secondary key; a key not clustered.
table 50346 "FND First Of Two PK Row"
{
    fields
    {
        field(1; D; Date) { }
        field(2; Id; Integer) { }
    }
    keys { key(PK; D, Id) { Clustered = true; } }
}

table 50351 "FND Both Keys Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; D; Date) { }
    }
    keys
    {
        key(PK; Id, D) { Clustered = true; }
        key(S; D) { }
    }
}

table 50347 "FND Unclustered PK Row"
{
    fields
    {
        field(1; D; Date) { }
        field(2; Id; Integer) { }
    }
    keys
    {
        key(PK; D) { Clustered = false; }
        key(S; Id) { Clustered = true; }
    }
}

codeunit 50343 "FND Key Tests"
{
    Subtype = Test;

    var
        Lib: Codeunit "FND Lib";

    [TryFunction]
    local procedure TryAssign(var FR: FieldRef; X: Integer)
    begin
        FR.Value := X;
    end;

    [TryFunction]
    local procedure TryValue(var FR: FieldRef; X: Integer)
    begin
        FR.Value(X);
    end;

    [Test]
    procedure Key_Field_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(2);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_Field_Try_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(2);
        Ok := TryValue(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_Field_Assert_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(2);
        asserterror FR.Value := X;
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Key_Field_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(2);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Key_KeyIndex_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.KeyIndex(2).FieldIndex(1);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_KeyIndex_Try_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.KeyIndex(2).FieldIndex(1);
        Ok := TryValue(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_KeyIndex_Assert_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.KeyIndex(2).FieldIndex(1);
        asserterror FR.Value := X;
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Key_KeyIndex_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.KeyIndex(2).FieldIndex(1);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Key_KeyRef_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        KR: KeyRef;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        KR := RR.KeyIndex(2);
        FR := KR.FieldIndex(1);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_KeyRef_Try_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        KR: KeyRef;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        KR := RR.KeyIndex(2);
        FR := KR.FieldIndex(1);
        Ok := TryValue(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_KeyRef_Assert_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        KR: KeyRef;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        KR := RR.KeyIndex(2);
        FR := KR.FieldIndex(1);
        asserterror FR.Value := X;
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Key_KeyRef_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        KR: KeyRef;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        KR := RR.KeyIndex(2);
        FR := KR.FieldIndex(1);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Key_KeyIndex_Try_Assign_0()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 0;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.KeyIndex(2).FieldIndex(1);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('0'), FR, '');
    end;

    [Test]
    procedure Key_KeyRef_Assert_Value_31()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        KR: KeyRef;
    begin
        X := 31;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        KR := RR.KeyIndex(2);
        FR := KR.FieldIndex(1);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('31'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    // The control of corpus PR 2219: the Date field in no key of the same table.
    [Test]
    procedure Key_NoKey_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(3);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_NoKey_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(3);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    // The Integer 32 into the Date field of the secondary key: no served value, main's answer.
    [Test]
    procedure Key_Int32_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        Ok: Boolean;
    begin
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(2);
        Ok := TryAssign(FR, 32);
        Lib.Check(Ok, Lib.DateText('32'), FR, '');
    end;
}

codeunit 50344 "FND Key Shapes"
{
    Subtype = Test;

    var
        Lib: Codeunit "FND Lib";

    [TryFunction]
    local procedure TryAssign(var FR: FieldRef; X: Integer)
    begin
        FR.Value := X;
    end;

    [TryFunction]
    local procedure TryValue(var FR: FieldRef; X: Integer)
    begin
        FR.Value(X);
    end;

    // A Date field first in a key of two fields (FvcIntegerIntoDateKeyPositions.al:160-506).
    [Test]
    procedure Key_FirstOfTwo_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(5);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_FirstOfTwo_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(5);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    // A Date field second in a key of two fields (:508-854).
    [Test]
    procedure Key_SecondOfTwo_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(6);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_SecondOfTwo_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(6);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    // A Date field alone in one secondary key and first in another of two fields (:856-1202).
    [Test]
    procedure Key_TwoKeys_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(7);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_TwoKeys_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(7);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    // A Date field alone in a key with Enabled = false (:1204-1550).
    [Test]
    procedure Key_DisabledKey_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(8);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_DisabledKey_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(8);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    // A Date field alone in a key with SumIndexFields (:1552-1898).
    [Test]
    procedure Key_SumIndexKey_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(9);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_SumIndexKey_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(9);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    // A Date field of the table, alone in a key a table extension declares (:1900-2246).
    [Test]
    procedure Key_ExtensionKey_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(10);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_ExtensionKey_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(10);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    // First, second and third in a key of three fields (FvcIntegerIntoDateKeyShapes.al:252-988).
    [Test]
    procedure Key_FirstOfThree_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(11);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_FirstOfThree_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(11);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Key_SecondOfThree_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(12);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_SecondOfThree_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(12);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Key_ThirdOfThree_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(13);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_ThirdOfThree_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(13);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    // Alone in a key with one property (FvcIntegerIntoDateKeyShapes.al:990-2710).
    [Test]
    procedure Key_Unique_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(14);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_Unique_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(14);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Key_IncludedFields_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(15);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_IncludedFields_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(15);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Key_NoSqlIndex_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(16);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_NoSqlIndex_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(16);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Key_NoSiftIndex_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(17);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_NoSiftIndex_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(17);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Key_ObsoletePending_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(18);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_ObsoletePending_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(18);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Key_SumNoSiftIndex_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(19);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_SumNoSiftIndex_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(19);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Key_SqlIndex_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(20);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_SqlIndex_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.Field(20);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;
}

codeunit 50345 "FND Key States"
{
    Subtype = Test;

    var
        Lib: Codeunit "FND Lib";

    [TryFunction]
    local procedure TryAssign(var FR: FieldRef; X: Integer)
    begin
        FR.Value := X;
    end;

    [TryFunction]
    local procedure TryValue(var FR: FieldRef; X: Integer)
    begin
        FR.Value(X);
    end;

    // Three stored rows, as the cells insert them (FvcIntegerIntoKeyDateStates.al:83-97 at 0315e587).
    local procedure InsertRows()
    var
        Row: Record "FND Key Row";
    begin
        Row.DeleteAll();
        InsertRow(1, 20260115D);
        InsertRow(2, 20260216D);
        InsertRow(3, 20260317D);
    end;

    local procedure InsertRow(Id: Integer; D: Date)
    var
        Row: Record "FND Key Row";
    begin
        Row.Id := Id;
        Row.D2 := D;
        Row.Insert();
    end;

    // The state SetCurrentKey (FvcIntegerIntoKeyDateStates.al:192-562).
    [Test]
    procedure Key_SetCurrentKey_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Row: Record "FND Key Row";
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        Row.SetCurrentKey(D2);
        RR.GetTable(Row);
        FR := RR.Field(2);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_SetCurrentKey_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Row: Record "FND Key Row";
    begin
        X := 1;
        ClearLastError();
        Row.SetCurrentKey(D2);
        RR.GetTable(Row);
        FR := RR.Field(2);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    // The state CurrentKeyIndex (:584-942).
    [Test]
    procedure Key_CurrentKeyIndex_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        RR.CurrentKeyIndex(2);
        FR := RR.Field(2);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_CurrentKeyIndex_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        RR.CurrentKeyIndex(2);
        FR := RR.Field(2);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    // The state FilterFindFirst (:966-1348).
    [Test]
    procedure Key_FilterFindFirst_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        InsertRows();
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        FR := RR.Field(2);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '2026-02-16');
    end;

    [Test]
    procedure Key_FilterFindFirst_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        InsertRows();
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        RR.Field(1).SetRange(2);
        RR.FindFirst();
        FR := RR.Field(2);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '2026-02-16' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    // The state GetTableAfterGet (:1372-1754).
    [Test]
    procedure Key_GetTableAfterGet_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Row: Record "FND Key Row";
        Ok: Boolean;
    begin
        InsertRows();
        X := 1;
        ClearLastError();
        Row.Get(2);
        RR.GetTable(Row);
        FR := RR.Field(2);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '2026-02-16');
    end;

    [Test]
    procedure Key_GetTableAfterGet_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Row: Record "FND Key Row";
    begin
        InsertRows();
        X := 1;
        ClearLastError();
        Row.Get(2);
        RR.GetTable(Row);
        FR := RR.Field(2);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '2026-02-16' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    // The state FindSetNext (:1778-2160).
    [Test]
    procedure Key_FindSetNext_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        InsertRows();
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        RR.FindSet();
        RR.Next();
        FR := RR.Field(2);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '2026-02-16');
    end;

    [Test]
    procedure Key_FindSetNext_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        InsertRows();
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        RR.FindSet();
        RR.Next();
        FR := RR.Field(2);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '2026-02-16' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;
}

codeunit 50348 "FND Key Other"
{
    Subtype = Test;

    var
        Lib: Codeunit "FND Lib";

    [TryFunction]
    local procedure TryAssign(var FR: FieldRef; X: Integer)
    begin
        FR.Value := X;
    end;

    [TryFunction]
    local procedure TryValue(var FR: FieldRef; X: Integer)
    begin
        FR.Value(X);
    end;

    // A key of two fields reached through the key.
    [Test]
    procedure Key_FirstOfTwo_KeyIndex_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        FR := RR.KeyIndex(3).FieldIndex(1);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_SecondOfTwo_KeyRef_Assert_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        KR: KeyRef;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        KR := RR.KeyIndex(4);
        FR := KR.FieldIndex(2);
        asserterror FR.Value := X;
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    // A current key that does not hold the Date field.
    [Test]
    procedure Key_CurrentKeyIsAnotherKey_Try_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        RR.CurrentKeyIndex(3);
        FR := RR.Field(2);
        Ok := TryValue(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_NoKey_CurrentKeyChanged_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Key Row");
        RR.CurrentKeyIndex(2);
        FR := RR.Field(3);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;
}

codeunit 50349 "FND Key Primary"
{
    Subtype = Test;

    var
        Lib: Codeunit "FND Lib";

    [TryFunction]
    local procedure TryAssign(var FR: FieldRef; X: Integer)
    begin
        FR.Value := X;
    end;

    [TryFunction]
    local procedure TryValue(var FR: FieldRef; X: Integer)
    begin
        FR.Value(X);
    end;

    // A Date field of the primary key (FvcIntegerIntoPrimaryKeyDate.al:162-532).
    [Test]
    procedure Key_PrimaryKeyAlone_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Date Key Row");
        FR := RR.Field(1);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_PrimaryKeyAlone_Try_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Date Key Row");
        FR := RR.Field(1);
        Ok := TryValue(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_PrimaryKeyAlone_Assert_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Date Key Row");
        FR := RR.Field(1);
        asserterror FR.Value := X;
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Key_PrimaryKeyAlone_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Date Key Row");
        FR := RR.Field(1);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Key_PrimaryKeyAlone_Try_Assign_0()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 0;
        ClearLastError();
        RR.Open(Database::"FND Date Key Row");
        FR := RR.Field(1);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('0'), FR, '');
    end;

    [Test]
    procedure Key_PrimaryKeyAlone_Assert_Value_31()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 31;
        ClearLastError();
        RR.Open(Database::"FND Date Key Row");
        FR := RR.Field(1);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('31'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    // A Date field of the primary key (:534-904).
    [Test]
    procedure Key_PrimaryKeySecond_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Two Key Row");
        FR := RR.Field(2);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_PrimaryKeySecond_Try_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Two Key Row");
        FR := RR.Field(2);
        Ok := TryValue(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_PrimaryKeySecond_Assert_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Two Key Row");
        FR := RR.Field(2);
        asserterror FR.Value := X;
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Key_PrimaryKeySecond_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Two Key Row");
        FR := RR.Field(2);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    [Test]
    procedure Key_PrimaryKeySecond_Try_Assign_0()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 0;
        ClearLastError();
        RR.Open(Database::"FND Two Key Row");
        FR := RR.Field(2);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('0'), FR, '');
    end;

    [Test]
    procedure Key_PrimaryKeySecond_Assert_Value_31()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 31;
        ClearLastError();
        RR.Open(Database::"FND Two Key Row");
        FR := RR.Field(2);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('31'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    // First in a primary key of two fields (FvcIntegerIntoDateKeyShapes.al:2712-2968).
    [Test]
    procedure Key_PrimaryKeyFirstOfTwo_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND First Of Two PK Row");
        FR := RR.Field(1);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_PrimaryKeyFirstOfTwo_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND First Of Two PK Row");
        FR := RR.Field(1);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    // Second in the primary key and alone in a secondary key (FvcIntegerIntoDateKeyShapes.al:2970-3226).
    [Test]
    procedure Key_PrimaryKeyAndSecondary_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Both Keys Row");
        FR := RR.Field(2);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_PrimaryKeyAndSecondary_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Both Keys Row");
        FR := RR.Field(2);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    // A primary key that is not clustered (FvcIntegerIntoDateKeyShapes.al:3228-3484).
    [Test]
    procedure Key_PrimaryKeyNotClustered_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Unclustered PK Row");
        FR := RR.Field(1);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
    end;

    [Test]
    procedure Key_PrimaryKeyNotClustered_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Unclustered PK Row");
        FR := RR.Field(1);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;
}

codeunit 50350 "FND Key Primary Other"
{
    Subtype = Test;

    var
        Lib: Codeunit "FND Lib";

    [TryFunction]
    local procedure TryAssign(var FR: FieldRef; X: Integer)
    begin
        FR.Value := X;
    end;

    [TryFunction]
    local procedure TryValue(var FR: FieldRef; X: Integer)
    begin
        FR.Value(X);
    end;

    // The primary key reached through the key.
    [Test]
    procedure Key_PrimaryKey_KeyIndex_Assert_Value()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
    begin
        X := 1;
        ClearLastError();
        RR.Open(Database::"FND Date Key Row");
        FR := RR.KeyIndex(1).FieldIndex(1);
        asserterror FR.Value(X);
        Lib.Expect(Lib.DateText('1'));
        if Format(FR.Value, 0, 9) <> '' then
            Error('after: got [%1]', Format(FR.Value, 0, 9));
    end;

    // A stored row of a Date primary key.
    [Test]
    procedure Key_PrimaryKey_StoredRow_Try_Assign()
    var
        RR: RecordRef;
        FR: FieldRef;
        X: Integer;
        Row: Record "FND Date Key Row";
        Ok: Boolean;
    begin
        X := 1;
        ClearLastError();
        Row.DeleteAll();
        Row.D := 20260216D;
        Row.Insert();
        RR.Open(Database::"FND Date Key Row");
        RR.FindFirst();
        FR := RR.Field(1);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '2026-02-16');
    end;
}
