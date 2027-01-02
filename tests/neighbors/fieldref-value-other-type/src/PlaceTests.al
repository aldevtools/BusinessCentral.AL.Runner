// The table's conversions at other places than a plain call on a fresh RecordRef: other filter texts, a second and a third value,
// an asserterror, a stored, temporary or filtered record, a key field, a FlowFilter, an extension field, a system field,
// a Record call, the sources of a text for a Guid field and another GlobalLanguage.
codeunit 78803 "FC Place Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SetRange_SecondNoDate()
    var
        Rec: RecordRef;
        F: FieldRef;
        D: Date;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(8);
        D := 20260117D;
        asserterror F.SetRange(D, 5);
        Raised('The format of the Date ''5'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure SetRange_PrimaryKey()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(1);
        V := 'XY';
        asserterror F.SetRange(V);
        Raised('The value "XY" can''t be evaluated into type Integer. | Evaluate:Format');
    end;

    [Test]
    procedure SetFilter_PrimaryKey()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(1);
        V := 'XY';
        asserterror F.SetFilter('%1', V);
        Raised('The value "XY" can''t be evaluated into type Integer. | Evaluate:Format');
    end;

    [Test]
    procedure Value_PrimaryKey()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(1);
        V := 'XY';
        asserterror F.Value := V;
        Raised('The value "XY" can''t be evaluated into type Integer. | Evaluate:Format');
    end;

    [Test]
    procedure Validate_PrimaryKey()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(1);
        V := 'XY';
        asserterror F.Validate(V);
        Raised('The value "XY" can''t be evaluated into type Integer. | Evaluate:Format');
    end;

    [Test]
    procedure SetRange_FlowFilter()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(20);
        V := 'XY';
        asserterror F.SetRange(V);
        Raised('The value "XY" can''t be evaluated into type Integer. | Evaluate:Format');
    end;

    [Test]
    procedure SetFilter_FlowFilter()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(20);
        V := 'XY';
        asserterror F.SetFilter('%1', V);
        Raised('The value "XY" can''t be evaluated into type Integer. | Evaluate:Format');
    end;

    [Test]
    procedure Value_FlowFilter()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(20);
        V := 'XY';
        asserterror F.Value := V;
        Raised('The value "XY" can''t be evaluated into type Integer. | Evaluate:Format');
    end;

    [Test]
    procedure Validate_FlowFilter()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(20);
        V := 'XY';
        asserterror F.Validate(V);
        Raised('The value "XY" can''t be evaluated into type Integer. | Evaluate:Format');
    end;

    [Test]
    procedure SetRange_ExtensionField()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(78800);
        V := 5;
        asserterror F.SetRange(V);
        Raised('The format of the Date ''5'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure SetFilter_ExtensionField()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(78800);
        V := 5;
        asserterror F.SetFilter('%1', V);
        Raised('The format of the Date ''5'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure Value_StoredRow()
    var
        Rec: RecordRef;
        F: FieldRef;
        Row: Record "FC Row";
        D: Date;
    begin
        Row.Id := 1;
        Row."Integer Field" := 3;
        Row.Insert();
        Rec.Open(Database::"FC Row");
        Rec.FindFirst();
        F := Rec.Field(3);
        D := 20260117D;
        F.Value := D;
        Rec.Modify();
        Row.Get(1);
        Is(Format(Row."Integer Field", 0, 9), '1479997');
    end;

    [Test]
    procedure SetRange_KeepsTheOldFilter()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(8);
        F.SetRange(20260117D);
        asserterror F.SetRange(5);
        Is(F.GetFilter(), '01/17/26');
    end;

    [Test]
    procedure Record_SetRange_VariantIntegerIntoDate()
    var
        Row: Record "FC Row";
        V: Variant;
    begin
        V := 5;
        asserterror Row.SetRange("Date Field", V);
        Raised('The format of the Date ''5'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure Guid_TextLiteral()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(12);
        F.Value := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        Is(Format(F.Value), '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}');
    end;

    [Test]
    procedure Guid_FromFieldRefValue()
    var
        Rec: RecordRef;
        F: FieldRef;
        S: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(12);
        S := Rec.Field(6);
        S.Value := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        F.Value := S.Value;
        Is(Format(F.Value), '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}');
    end;

    [Test]
    procedure RecordId_IntoGuid()
    var
        Rec: RecordRef;
        F: FieldRef;
        Row: Record "FC Row";
        Id: RecordId;
    begin
        Row.Id := 5;
        Id := Row.RecordId;
        Rec.Open(Database::"FC Row");
        F := Rec.Field(12);
        asserterror F.Value := Id;
        Raised('The value "FC Row: 5" can''t be evaluated into type GUID. | Evaluate:Argument');
    end;

    [Test]
    procedure Value_DecimalOverInt64_IntoBigInteger()
    var
        Rec: RecordRef;
        F: FieldRef;
        D: Decimal;
    begin
        D := 99999999999999999999.0;
        Rec.Open(Database::"FC Row");
        F := Rec.Field(4);
        asserterror F.Value := D;
        Raised('Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value 100000000000000000000 to System.Int64. | ConversionCast');
    end;

    [Test]
    procedure Validate_DecimalOverInt64_IntoBigInteger()
    var
        Rec: RecordRef;
        F: FieldRef;
        D: Decimal;
    begin
        D := 99999999999999999999.0;
        Rec.Open(Database::"FC Row");
        F := Rec.Field(4);
        asserterror F.Validate(D);
        Raised('Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value 100000000000000000000 to System.Int64. | ConversionCast');
    end;

    [Test]
    procedure Value_DecimalOverInt64_IntoDuration()
    var
        Rec: RecordRef;
        F: FieldRef;
        D: Decimal;
    begin
        D := 99999999999999999999.0;
        Rec.Open(Database::"FC Row");
        F := Rec.Field(11);
        asserterror F.Value := D;
        Raised('Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value 100000000000000000000 to System.Int64. | ConversionCast');
    end;

    [Test]
    procedure Validate_DecimalOverInt64_IntoDuration()
    var
        Rec: RecordRef;
        F: FieldRef;
        D: Decimal;
    begin
        D := 99999999999999999999.0;
        Rec.Open(Database::"FC Row");
        F := Rec.Field(11);
        asserterror F.Validate(D);
        Raised('Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value 100000000000000000000 to System.Int64. | ConversionCast');
    end;

    [Test]
    procedure Option_NotAscii_Member_1033()
    var
        Rec: RecordRef;
        F: FieldRef;
        T: Text;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(21);
        T := 'Größe';
        asserterror F.Value := T;
        Raised('The value "Größe" can''t be evaluated into type Option. | Evaluate:Format');
        Is(Format(F.Value, 0, 9), '0');
    end;

    [Test]
    procedure Option_NotAscii_NoMember_1033()
    var
        Rec: RecordRef;
        F: FieldRef;
        T: Text;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(14);
        T := 'Größe';
        asserterror F.Value := T;
        Raised('The value "Größe" can''t be evaluated into type Option. | Evaluate:Format');
        Is(Format(F.Value, 0, 9), '0');
    end;

    [Test]
    procedure Option_LetterAndDigit_Member_1033()
    var
        Rec: RecordRef;
        F: FieldRef;
        T: Text;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(21);
        T := 'Level 1';
        asserterror F.Value := T;
        Raised('The value "Level 1" can''t be evaluated into type Option. | Evaluate:Format');
        Is(Format(F.Value, 0, 9), '0');
    end;

    [Test]
    procedure Option_LetterAndDigit_NoMember_1033()
    var
        Rec: RecordRef;
        F: FieldRef;
        T: Text;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(14);
        T := 'Level 1';
        asserterror F.Value := T;
        Raised('The value "Level 1" can''t be evaluated into type Option. | Evaluate:Format');
        Is(Format(F.Value, 0, 9), '0');
    end;

    [Test]
    procedure Option_SignAndDigit_Member_1033()
    var
        Rec: RecordRef;
        F: FieldRef;
        T: Text;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(21);
        T := 'A-1';
        asserterror F.Value := T;
        Raised('The value "A-1" can''t be evaluated into type Option. | Evaluate:Format');
        Is(Format(F.Value, 0, 9), '0');
    end;

    [Test]
    procedure Option_SignAndDigit_NoMember_1033()
    var
        Rec: RecordRef;
        F: FieldRef;
        T: Text;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(14);
        T := 'A-1';
        asserterror F.Value := T;
        Raised('The value "A-1" can''t be evaluated into type Option. | Evaluate:Format');
        Is(Format(F.Value, 0, 9), '0');
    end;

    [Test]
    procedure Option_NotAscii_Member_1031()
    var
        Rec: RecordRef;
        F: FieldRef;
        T: Text;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(21);
        GlobalLanguage(1031);
        T := 'Größe';
        asserterror F.Value := T;
        Is(Format(F.Value, 0, 9), '0');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Option_NotAscii_NoMember_1031()
    var
        Rec: RecordRef;
        F: FieldRef;
        T: Text;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(14);
        GlobalLanguage(1031);
        T := 'Größe';
        asserterror F.Value := T;
        Is(Format(F.Value, 0, 9), '0');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Option_LetterAndDigit_Member_1031()
    var
        Rec: RecordRef;
        F: FieldRef;
        T: Text;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(21);
        GlobalLanguage(1031);
        T := 'Level 1';
        asserterror F.Value := T;
        Is(Format(F.Value, 0, 9), '0');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Option_LetterAndDigit_NoMember_1031()
    var
        Rec: RecordRef;
        F: FieldRef;
        T: Text;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(14);
        GlobalLanguage(1031);
        T := 'Level 1';
        asserterror F.Value := T;
        Is(Format(F.Value, 0, 9), '0');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Option_SignAndDigit_Member_1031()
    var
        Rec: RecordRef;
        F: FieldRef;
        T: Text;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(21);
        GlobalLanguage(1031);
        T := 'A-1';
        asserterror F.Value := T;
        Is(Format(F.Value, 0, 9), '0');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Option_SignAndDigit_NoMember_1031()
    var
        Rec: RecordRef;
        F: FieldRef;
        T: Text;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(14);
        GlobalLanguage(1031);
        T := 'A-1';
        asserterror F.Value := T;
        Is(Format(F.Value, 0, 9), '0');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Value_Text5_IntoDate_1033()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(8);
        asserterror F.Value := '5';
    end;

    [Test]
    procedure Validate_Text5_IntoDateTime_1033()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(10);
        asserterror F.Validate('5');
    end;

    [Test]
    procedure Value_Decimal3Billion_IntoInteger_1031()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(3);
        GlobalLanguage(1031);
        asserterror F.Value := 3000000000.0;
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Validate_Text3Billion_IntoInteger_1031()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(3);
        GlobalLanguage(1031);
        asserterror F.Validate('3000000000');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Value_Decimal3Billion_IntoOption_1031()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(14);
        GlobalLanguage(1031);
        asserterror F.Value := 3000000000.0;
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Validate_Text3Billion_IntoOption_1031()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(14);
        GlobalLanguage(1031);
        asserterror F.Validate('3000000000');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure SetFilter_ExtensionField_TypedInteger()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(78800);
        asserterror F.SetFilter('%1', 5);
        Raised('The format of the Date ''5'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure SetFilter_Two_NotNamedNumber()
    var
        Rec: RecordRef;
        F: FieldRef;
        T: Text;
        U: Text;
        G: Text;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(3);
        T := 'XY';
        U := 'AB';
        G := '5';
        V := T;
        F.SetFilter('%1', 5, 7);
        Is(F.GetFilter(), '5');
    end;

    [Test]
    procedure SetFilter_Two_NotNamedNumberIntoDecimal()
    var
        Rec: RecordRef;
        F: FieldRef;
        T: Text;
        U: Text;
        G: Text;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(5);
        T := 'XY';
        U := 'AB';
        G := '5';
        V := T;
        F.SetFilter('%1', 5, 7);
        Is(F.GetFilter(), '5');
    end;

    [Test]
    procedure SetFilter_Three_NumbersIntoDecimal()
    var
        Rec: RecordRef;
        F: FieldRef;
        T: Text;
        U: Text;
        G: Text;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(5);
        T := 'XY';
        U := 'AB';
        G := '5';
        V := T;
        F.SetFilter('%3|%1', 5, 7, 9);
        Is(F.GetFilter(), '9|5');
    end;

    [Test]
    procedure SetFilter_Three_WildcardText()
    var
        Rec: RecordRef;
        F: FieldRef;
        T: Text;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(3);
        T := '5';
        F.SetFilter('(%1|%2)&<>%3', T, T, T);
    end;

    [Test]
    procedure DateFormula_IntoGuid()
    var
        Rec: RecordRef;
        F: FieldRef;
        Formula: DateFormula;
    begin
        Evaluate(Formula, '<1D>');
        Rec.Open(Database::"FC Row");
        F := Rec.Field(12);
        asserterror F.Value := Formula;
    end;

    [Test]
    procedure SetFilter_NotEqual_DateIntoInteger()
    var
        Rec: RecordRef;
        F: FieldRef;
        D: Date;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(3);
        D := 20260117D;
        F.SetFilter('<>%1', D);
        Is(F.GetFilter(), '<>1479997');
    end;

    [Test]
    procedure SetFilter_NotEqual_IntegerIntoDate()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(8);
        asserterror F.SetFilter('<>%1', 5);
        Raised('The format of the Date ''5'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure SetFilter_Greater_DateIntoInteger()
    var
        Rec: RecordRef;
        F: FieldRef;
        D: Date;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(3);
        D := 20260117D;
        F.SetFilter('>%1', D);
        Is(F.GetFilter(), '>1479997');
    end;

    [Test]
    procedure SetFilter_Greater_IntegerIntoDate()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(8);
        asserterror F.SetFilter('>%1', 5);
        Raised('The format of the Date ''5'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure SetFilter_From_DateIntoInteger()
    var
        Rec: RecordRef;
        F: FieldRef;
        D: Date;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(3);
        D := 20260117D;
        F.SetFilter('%1..', D);
        Is(F.GetFilter(), '1479997..');
    end;

    [Test]
    procedure SetFilter_From_IntegerIntoDate()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(8);
        asserterror F.SetFilter('%1..', 5);
        Raised('The format of the Date ''5'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure SetFilter_UpTo_DateIntoInteger()
    var
        Rec: RecordRef;
        F: FieldRef;
        D: Date;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(3);
        D := 20260117D;
        F.SetFilter('..%1', D);
        Is(F.GetFilter(), '..1479997');
    end;

    [Test]
    procedure SetFilter_UpTo_IntegerIntoDate()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(8);
        asserterror F.SetFilter('..%1', 5);
        Raised('The format of the Date ''5'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure SetFilter_Two_DateIntoInteger()
    var
        Rec: RecordRef;
        F: FieldRef;
        D: Date;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(3);
        D := 20260117D;
        F.SetFilter('%1|%2', D, D);
        Is(F.GetFilter(), '1479997|1479997');
    end;

    [Test]
    procedure SetFilter_Three_DateIntoInteger()
    var
        Rec: RecordRef;
        F: FieldRef;
        D: Date;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(3);
        D := 20260117D;
        F.SetFilter('%1|%2|%3', D, D, D);
        Is(F.GetFilter(), '1479997|1479997|1479997');
    end;

    [Test]
    procedure SetRange_Two_DateIntoInteger()
    var
        Rec: RecordRef;
        F: FieldRef;
        D: Date;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(3);
        D := 20260117D;
        F.SetRange(D, D + 1);
        Is(F.GetFilter(), '1479997..1479999');
    end;

    [Test]
    procedure SetRange_Temporary()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row", true);
        F := Rec.Field(8);
        V := 5;
        asserterror F.SetRange(V);
        Raised('The format of the Date ''5'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure SetFilter_Temporary()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row", true);
        F := Rec.Field(8);
        V := 5;
        asserterror F.SetFilter('%1', V);
        Raised('The format of the Date ''5'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure Value_Temporary()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row", true);
        F := Rec.Field(8);
        V := 5;
        asserterror F.Value := V;
        Raised('The format of the Date ''5'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure Validate_Temporary()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row", true);
        F := Rec.Field(8);
        V := 5;
        asserterror F.Validate(V);
        Raised('The format of the Date ''5'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure SetRange_FilterGroup2()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        Rec.FilterGroup(2);
        F := Rec.Field(8);
        V := 5;
        asserterror F.SetRange(V);
        Raised('The format of the Date ''5'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure SetFilter_FilterGroup2()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        Rec.FilterGroup(2);
        F := Rec.Field(8);
        V := 5;
        asserterror F.SetFilter('%1', V);
        Raised('The format of the Date ''5'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure Value_FilterGroup2()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        Rec.FilterGroup(2);
        F := Rec.Field(8);
        V := 5;
        asserterror F.Value := V;
        Raised('The format of the Date ''5'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure Validate_FilterGroup2()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        Rec.FilterGroup(2);
        F := Rec.Field(8);
        V := 5;
        asserterror F.Validate(V);
        Raised('The format of the Date ''5'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure SetRange_FilterGroup6()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        Rec.FilterGroup(6);
        F := Rec.Field(8);
        V := 5;
        asserterror F.SetRange(V);
        Raised('The format of the Date ''5'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure SetFilter_FilterGroup6()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        Rec.FilterGroup(6);
        F := Rec.Field(8);
        V := 5;
        asserterror F.SetFilter('%1', V);
        Raised('The format of the Date ''5'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure Value_FilterGroup6()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        Rec.FilterGroup(6);
        F := Rec.Field(8);
        V := 5;
        asserterror F.Value := V;
        Raised('The format of the Date ''5'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure Validate_FilterGroup6()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        Rec.FilterGroup(6);
        F := Rec.Field(8);
        V := 5;
        asserterror F.Validate(V);
        Raised('The format of the Date ''5'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure Value_ExtensionField()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(78800);
        V := 5;
        asserterror F.Value := V;
        Raised('The format of the Date ''5'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure Validate_ExtensionField()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(78800);
        V := 5;
        asserterror F.Validate(V);
        Raised('The format of the Date ''5'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure Value_KeepsTheOldValue()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(8);
        F.Value := 20260117D;
        asserterror F.Value := 5;
        Is(Format(F.Value, 0, 9), '2026-01-17');
    end;

    [Test]
    procedure Record_SetFilter_VariantIntegerIntoDate()
    var
        Row: Record "FC Row";
        V: Variant;
    begin
        V := 5;
        asserterror Row.SetFilter("Date Field", '%1', V);
        Raised('The format of the Date ''5'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure Record_Validate_VariantIntegerIntoDate()
    var
        Row: Record "FC Row";
        V: Variant;
    begin
        V := 5;
        asserterror Row.Validate("Date Field", V);
        Raised('The format of the Date ''5'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''. | Evaluate:Conversion');
    end;

    [Test]
    procedure Guid_TextVariant()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(12);
        V := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        asserterror F.Value := V;
        Raised('The value "{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}" can''t be evaluated into type GUID. | Evaluate:Argument');
    end;

    [Test]
    procedure Value_Integer2_IntoDate_1033()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(8);
        asserterror F.Value := 2;
    end;

    [Test]
    procedure Validate_Integer1_IntoDate_1033()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(8);
        asserterror F.Validate(1);
    end;

    [Test]
    procedure Value_Integer1_IntoDateTemporary_1033()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row", true);
        F := Rec.Field(8);
        asserterror F.Value := 1;
    end;

    [Test]
    procedure Value_Integer2_IntoTime_1033()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(9);
        asserterror F.Value := 2;
    end;

    [Test]
    procedure Value_Decimal3Billion_IntoInteger_1033()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(3);
        asserterror F.Value := 3000000000.0;
        Raised('Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value 3000000000.0 to System.Int32. | ConversionCast');
    end;

    [Test]
    procedure Validate_Text3Billion_IntoInteger_1033()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(3);
        asserterror F.Validate('3000000000');
        Raised('Value was either too large or too small for an Int32. | AL:Overflow');
    end;

    [Test]
    procedure Value_Decimal3Billion_IntoOption_1033()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(14);
        asserterror F.Value := 3000000000.0;
        Raised('Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value 3000000000.0 to System.Int32. | ConversionCast');
    end;

    [Test]
    procedure Validate_Text3Billion_IntoOption_1033()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(14);
        asserterror F.Validate('3000000000');
        Raised('Value was either too large or too small for an Int32. | AL:Overflow');
    end;

    [Test]
    procedure SetRange_FlowFilter_TypedDate()
    var
        Rec: RecordRef;
        F: FieldRef;
        D: Date;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(20);
        D := 20260117D;
        F.SetRange(D);
        Is(F.GetFilter(), '1479997');
    end;

    [Test]
    procedure SetFilter_Three_TextIntoOption()
    var
        Rec: RecordRef;
        F: FieldRef;
        T: Text;
        U: Text;
        G: Text;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(14);
        T := 'XY';
        U := 'AB';
        G := '1';
        V := T;
        asserterror F.SetFilter('%1|%2|%3', T, T, T);
        Raised('The value "XY" can''t be evaluated into type Option. | Evaluate:Format');
    end;

    [Test]
    procedure SetFilter_Three_LastTextIntoOption()
    var
        Rec: RecordRef;
        F: FieldRef;
        T: Text;
        U: Text;
        G: Text;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(14);
        T := 'XY';
        U := 'AB';
        G := '1';
        V := T;
        asserterror F.SetFilter('%1|%2|%3', G, G, T);
        Raised('The value "XY" can''t be evaluated into type Option. | Evaluate:Format');
    end;

    [Test]
    procedure SetFilter_Three_LastVariantIntoInteger()
    var
        Rec: RecordRef;
        F: FieldRef;
        T: Text;
        U: Text;
        G: Text;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(3);
        T := 'XY';
        U := 'AB';
        G := '5';
        V := T;
        asserterror F.SetFilter('<>%1&<>%2&<>%3', G, G, V);
        Raised('The value "XY" can''t be evaluated into type Integer. | Evaluate:Format');
    end;

    [Test]
    procedure SetFilter_Ten_LastTextIntoInteger()
    var
        Rec: RecordRef;
        F: FieldRef;
        T: Text;
        U: Text;
        G: Text;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(3);
        T := 'XY';
        U := 'AB';
        G := '5';
        V := T;
        asserterror F.SetFilter('%1|%2|%3|%4|%5|%6|%7|%8|%9|%10', G, G, G, G, G, G, G, G, G, T);
        Raised('The value "XY" can''t be evaluated into type Integer. | Evaluate:Format');
    end;

    [Test]
    procedure SetFilter_Ten_DigitsIntoInteger()
    var
        Rec: RecordRef;
        F: FieldRef;
        T: Text;
        U: Text;
        G: Text;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(3);
        T := 'XY';
        U := 'AB';
        G := '5';
        V := T;
        F.SetFilter('%1|%2|%3|%4|%5|%6|%7|%8|%9|%10', G, G, G, G, G, G, G, G, G, G);
        Is(F.GetFilter(), '5|5|5|5|5|5|5|5|5|5');
    end;

    [Test]
    procedure SetFilter_Three_ReversedOrder()
    var
        Rec: RecordRef;
        F: FieldRef;
        T: Text;
        U: Text;
        G: Text;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(3);
        T := 'XY';
        U := 'AB';
        G := '5';
        V := T;
        asserterror F.SetFilter('%3|%2|%1', T, U, G);
        Raised('The value "AB" can''t be evaluated into type Integer. | Evaluate:Format');
    end;

    [Test]
    procedure SetFilter_Two_ReversedOrder()
    var
        Rec: RecordRef;
        F: FieldRef;
        T: Text;
        U: Text;
        G: Text;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(3);
        T := 'XY';
        U := 'AB';
        G := '5';
        V := T;
        asserterror F.SetFilter('%2|%1', T, U);
        Raised('The value "AB" can''t be evaluated into type Integer. | Evaluate:Format');
    end;

    [Test]
    procedure SetFilter_Two_NotNamedText()
    var
        Rec: RecordRef;
        F: FieldRef;
        T: Text;
        U: Text;
        G: Text;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(3);
        T := 'XY';
        U := 'AB';
        G := '5';
        V := T;
        F.SetFilter('%1', G, T);
        Is(F.GetFilter(), '5');
    end;

    [Test]
    procedure SetFilter_Three_NotNamedText()
    var
        Rec: RecordRef;
        F: FieldRef;
        T: Text;
        U: Text;
        G: Text;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(3);
        T := 'XY';
        U := 'AB';
        G := '5';
        V := T;
        F.SetFilter('%3', T, U, G);
        Is(F.GetFilter(), '5');
    end;

    [Test]
    procedure SetFilter_Two_FirstVariantTextIntoGuid()
    var
        Rec: RecordRef;
        F: FieldRef;
        G: Guid;
        V: Variant;
        W: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(12);
        G := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        V := G;
        W := Format(G);
        asserterror F.SetFilter('%1|%2', W, V);
        Raised('The value "{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}" can''t be evaluated into type GUID. | Evaluate:Argument');
    end;

    [Test]
    procedure SetFilter_Two_LastVariantTextIntoGuid()
    var
        Rec: RecordRef;
        F: FieldRef;
        G: Guid;
        V: Variant;
        W: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(12);
        G := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        V := G;
        W := Format(G);
        asserterror F.SetFilter('%1|%2', V, W);
        Raised('The value "{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}" can''t be evaluated into type GUID. | Evaluate:Argument');
    end;

    [Test]
    procedure SetFilter_Three_LastVariantTextIntoGuid()
    var
        Rec: RecordRef;
        F: FieldRef;
        G: Guid;
        V: Variant;
        W: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(12);
        G := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        V := G;
        W := Format(G);
        asserterror F.SetFilter('<>%1&<>%2&<>%3', V, V, W);
        Raised('The value "{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}" can''t be evaluated into type GUID. | Evaluate:Argument');
    end;

    [Test]
    procedure SetFilter_Ten_LastVariantTextIntoGuid()
    var
        Rec: RecordRef;
        F: FieldRef;
        G: Guid;
        V: Variant;
        W: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(12);
        G := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        V := G;
        W := Format(G);
        asserterror F.SetFilter('%1|%2|%3|%4|%5|%6|%7|%8|%9|%10', V, V, V, V, V, V, V, V, V, W);
        Raised('The value "{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}" can''t be evaluated into type GUID. | Evaluate:Argument');
    end;

    [Test]
    procedure SetFilter_Three_VariantTextIntoGuid_NotNamed()
    var
        Rec: RecordRef;
        F: FieldRef;
        G: Guid;
        V: Variant;
        W: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(12);
        G := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        V := G;
        W := Format(G);
        F.SetFilter('%1', V, W, W);
        Is(F.GetFilter(), Format(G));
    end;

    [Test]
    procedure SetRange_SystemCreatedAt()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(2000000001);
        V := 5;
        asserterror F.SetRange(V);
        Raised('The value "5" can''t be evaluated into type DateTime. | Evaluate:Conversion');
    end;

    [Test]
    procedure SetFilter_SystemCreatedAt()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(2000000001);
        V := 5;
        asserterror F.SetFilter('%1', V);
        Raised('The value "5" can''t be evaluated into type DateTime. | Evaluate:Conversion');
    end;

    [Test]
    procedure Value_SystemCreatedAt()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(2000000001);
        V := 5;
        asserterror F.Value := V;
        Raised('The value "5" can''t be evaluated into type DateTime. | Evaluate:Conversion');
    end;

    [Test]
    procedure Validate_SystemCreatedAt()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(2000000001);
        V := 5;
        asserterror F.Validate(V);
        Raised('The value "5" can''t be evaluated into type DateTime. | Evaluate:Conversion');
    end;

    [Test]
    procedure Record_SetFilter_Group6_VariantIntegerIntoDate()
    var
        Row: Record "FC Row";
        V: Variant;
    begin
        Row.FilterGroup(6);
        V := 5;
        Row.SetFilter("Date Field", '%1', V);
    end;

    [Test]
    procedure OtherLanguage_IntegerIntoDate()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(8);
        GlobalLanguage(1031);
        asserterror F.Value := 5;
        GlobalLanguage(1033);
    end;

    [Test]
    procedure RecordId_IntoText()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(6);
        V := Rec.RecordId;
        F.Value := V;
    end;

    [Test]
    procedure Value_Decimal20Digits_IntoDate_1033()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(8);
        asserterror F.Value := 99999999999999999999.0;
    end;

    [Test]
    procedure Value_Integer2_IntoDate_1031()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(8);
        GlobalLanguage(1031);
        asserterror F.Value := 2;
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Validate_Integer1_IntoDate_1031()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(8);
        GlobalLanguage(1031);
        asserterror F.Validate(1);
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Value_Text5_IntoDate_1031()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(8);
        GlobalLanguage(1031);
        asserterror F.Value := '5';
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Value_Integer1_IntoDateTemporary_1031()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row", true);
        F := Rec.Field(8);
        GlobalLanguage(1031);
        asserterror F.Value := 1;
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Value_Integer2_IntoTime_1031()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(9);
        GlobalLanguage(1031);
        asserterror F.Value := 2;
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Validate_Text5_IntoDateTime_1031()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(10);
        GlobalLanguage(1031);
        asserterror F.Validate('5');
        GlobalLanguage(1033);
    end;

    [Test]
    procedure Value_Decimal20Digits_IntoDate_1031()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(8);
        GlobalLanguage(1031);
        asserterror F.Value := 99999999999999999999.0;
        GlobalLanguage(1033);
    end;

    [Test]
    procedure SetRange_SystemId_TypedInteger()
    var
        Rec: RecordRef;
        F: FieldRef;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(2000000000);
        asserterror F.SetRange(5);
    end;

    [Test]
    procedure SetFilter_Two_TypedAndVariantTextIntoGuid()
    var
        Rec: RecordRef;
        F: FieldRef;
        G: Guid;
        V: Variant;
        W: Variant;
        T: Text;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(12);
        G := '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}';
        V := G;
        W := Format(G);
        T := Format(G);
        asserterror F.SetFilter('%1|%2', T, W);
    end;

    [Test]
    procedure SetFilter_Three_TextIntoOption_1031()
    var
        Rec: RecordRef;
        F: FieldRef;
        T: Text;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(14);
        GlobalLanguage(1031);
        T := 'XY';
        F.SetFilter('%3|%2|%1', T, T, T);
        GlobalLanguage(1033);
    end;

    [Test]
    procedure SetFilter_Two_NotNamed_1031()
    var
        Rec: RecordRef;
        F: FieldRef;
        T: Text;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(3);
        GlobalLanguage(1031);
        T := 'XY';
        F.SetFilter('%1', 5, T);
        GlobalLanguage(1033);
    end;

    [Test]
    procedure SetFilter_Two_NotNamed_SystemField()
    var
        Rec: RecordRef;
        F: FieldRef;
        T: Text;
        G: Guid;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(2000000000);
        T := 'XY';
        F.SetFilter('%1', G, T);
    end;

    [Test]
    procedure Record_SetFilter_Three_NotNamed()
    var
        Row: Record "FC Row";
        V: Variant;
    begin
        V := 'XY';
        Row.SetFilter("Integer Field", '%2', V, 5, V);
    end;

    [Test]
    procedure Record_SetFilter_TypedNotNamed()
    var
        Row: Record "FC Row";
        V: Variant;
        T: Text;
    begin
        T := 'XY';
        Row.SetFilter("Integer Field", '%1', 5, T);
    end;

    [Test]
    procedure RecordId_IntoInteger()
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
    begin
        Rec.Open(Database::"FC Row");
        F := Rec.Field(3);
        V := Rec.RecordId;
        asserterror F.Value := V;
    end;

    local procedure Raised(Expected: Text)
    begin
        Is(GetLastErrorText() + ' | ' + GetLastErrorCode(), Expected);
    end;

    local procedure Is(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;
}
