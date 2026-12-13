// The key positions of the Date field next to FieldRef.Value(X) and FieldRef.Value := X with X an Integer (al-runner issue
// 9264). Corpus PR 2219 (FvcIntegerIntoSecondaryKeyDate.al:117-1183 at 810bc681) measured a Date field that is the only field
// of a secondary key, reached by RR.Field(n), RR.KeyIndex(2).FieldIndex(1) and a KeyRef variable's FieldIndex(1), in both
// frames and by both calls: the answer of a Date field in no key. "FND Key Tests" mirrors those cells, served by main and
// head alike. "FND Key Shapes" holds one shape per key position, key kind or current key no cell has: main served all but the
// primary key shapes, head refuses them from BC 28 (BC 27: main's conversion error on both). "FND Key Kept" holds shapes
// main answers and head keeps.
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
        field(9; WithProperty; Date) { }
        field(10; InExtKey; Date) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(S; D2) { }
        key(FirstOfTwo; First, N) { }
        key(SecondOfTwo; N, Second) { }
        key(BothAlone; Both) { }
        key(BothOfTwo; Both, Id) { }
        key(Off; Disabled) { Enabled = false; }
        key(Sums; WithProperty) { SumIndexFields = N; }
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

    // A Date field first in a key of two fields.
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

    // A Date field second in a key of two fields.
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

    // A Date field alone in one secondary key and first in another of two fields.
    [Test]
    procedure Key_AloneAndInAKeyOfTwo_Try_Assign()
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
    procedure Key_AloneAndInAKeyOfTwo_Assert_Value()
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

    // A Date field alone in a key with Enabled = false.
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

    // A Date field alone in a key with another property.
    [Test]
    procedure Key_KeyWithProperty_Try_Assign()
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
    procedure Key_KeyWithProperty_Assert_Value()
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

    // A Date field of the table, alone in a key a table extension declares.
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

    // The same key positions through the key.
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

    // A Date field alone in a secondary key while that key is the current key.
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

    // A Date field of the primary key, alone and second: refused on main as well.
    [Test]
    procedure Key_PrimaryKey_Try_Assign()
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

    [Test]
    procedure Key_SecondOfPrimaryKey_Try_Assign()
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
}

codeunit 50345 "FND Key Kept"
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

    // The control of corpus PR 2219: the Date field in no key of the table with the keys above.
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

    // The record state is no fact for a Date field in no key (corpus PRs 1979, 2084 and 2021): another current key is served.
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

    // The current key set back to the primary key is the one the cells have.
    [Test]
    procedure Key_CurrentKeySetBack_Try_Assign()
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
        RR.CurrentKeyIndex(1);
        FR := RR.Field(2);
        Ok := TryAssign(FR, X);
        Lib.Check(Ok, Lib.DateText('1'), FR, '');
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
