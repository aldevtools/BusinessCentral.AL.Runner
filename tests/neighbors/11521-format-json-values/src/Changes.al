// Shapes main refuses or answers wrongly (corpus codeunit 97457).
codeunit 79861 "NFJ Changes"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Value_Undefined()
    var
        R: Text;
    begin
        Same(Format(Undefined()), 'undefined');
    end;

    [Test]
    procedure Value_Undefined_Format1()
    var
        R: Text;
    begin
        Same(Format(Undefined(), 0, 1), 'undefined');
    end;

    [Test]
    procedure Value_Undefined_FromVariant()
    var
        R: Text;
        V: Variant;
    begin
        V := Undefined();
        Same(Format(V, 0, 2), 'undefined');
    end;

    [Test]
    procedure Value_Undefined_StrSubstNo()
    var
        R: Text;
    begin
        Same(StrSubstNo('%1', Undefined()), 'undefined');
    end;

    [Test]
    procedure Value_Undefined_InGerman()
    var
        R: Text;
        L: Integer;
    begin
        L := GlobalLanguage();
        GlobalLanguage(1031);
        R := Format(Undefined());
        GlobalLanguage(L);
        Same(R, 'undefined');
    end;

    [Test]
    procedure Value_Infinite()
    var
        R: Text;
    begin
        Same(Format(TokOf('Infinity').AsValue()), '"Infinity"');
    end;

    [Test]
    procedure Token_Undefined()
    var
        R: Text;
    begin
        Same(Format(TokOf('undefined')), 'undefined');
    end;

    [Test]
    procedure Token_Text()
    var
        R: Text;
    begin
        Same(Format(TokOf('"x"')), '"x"');
    end;

    [Test]
    procedure Token_Boolean()
    var
        R: Text;
    begin
        Same(Format(TokOf('true')), 'true');
    end;

    [Test]
    procedure Token_Date()
    var
        R: Text;
        V: JsonValue;
    begin
        V.SetValue(20240315D);
        Same(Format(V.AsToken()), '"2024-03-15"');
    end;

    [Test]
    procedure Token_WholeDouble()
    var
        R: Text;
    begin
        Same(Format(TokOf('1.0')), '1.0');
    end;

    [Test]
    procedure Token_Exponent()
    var
        R: Text;
    begin
        Same(Format(TokOf('1e-7')), '1E-07');
    end;

    [Test]
    procedure Token_Fraction_Format2()
    var
        R: Text;
    begin
        Same(Format(TokOf('-1.5'), 0, 2), '-1.5');
    end;

    [Test]
    procedure Object_UndefinedInside()
    var
        R: Text;
    begin
        Same(Format(ObjOf('{"a":[,1]}')), '{"a":[undefined,1]}');
    end;

    [Test]
    procedure Array_InfiniteInside()
    var
        R: Text;
    begin
        Same(Format(ArrOf('[Infinity]')), '["Infinity"]');
    end;

    [Test]
    procedure Value_Format3()
    var
        R: Text;
    begin
        asserterror R := Format(TokOf('5').AsValue(), 0, 3);
        Same(GetLastErrorCode() + '|' + GetLastErrorText(), 'InvalidStandardFormat|Standard format number 3 does not exist for the type ''JsonValue''.');
    end;

    [Test]
    procedure Value_Unused_Format4()
    var
        R: Text;
        V: JsonValue;
    begin
        asserterror R := Format(V, 0, 4);
        Same(GetLastErrorCode() + '|' + GetLastErrorText(), 'InvalidStandardFormat|Standard format number 4 does not exist for the type ''JsonValue''.');
    end;

    [Test]
    procedure Token_Text_Format9()
    var
        R: Text;
    begin
        asserterror R := Format(TokOf('"x"'), 0, 9);
        Same(GetLastErrorCode() + '|' + GetLastErrorText(), 'InvalidStandardFormat|Standard format number 9 does not exist for the type ''JsonToken''.');
    end;

    [Test]
    procedure Token_EmptyObject_Format9()
    var
        R: Text;
    begin
        asserterror R := Format(TokOf('{}'), 0, 9);
        Same(GetLastErrorCode() + '|' + GetLastErrorText(), 'InvalidStandardFormat|Standard format number 9 does not exist for the type ''JsonToken''.');
    end;

    [Test]
    procedure Object_Format3()
    var
        R: Text;
    begin
        asserterror R := Format(ObjOf('{"a":1}'), 0, 3);
        Same(GetLastErrorCode() + '|' + GetLastErrorText(), 'InvalidStandardFormat|Standard format number 3 does not exist for the type ''JsonObject''.');
    end;

    [Test]
    procedure Object_Empty_Format8()
    var
        R: Text;
        J: JsonObject;
    begin
        asserterror R := Format(J, 0, 8);
        Same(GetLastErrorCode() + '|' + GetLastErrorText(), 'InvalidStandardFormat|Standard format number 8 does not exist for the type ''JsonObject''.');
    end;

    [Test]
    procedure Array_Format10()
    var
        R: Text;
    begin
        asserterror R := Format(ArrOf('[1]'), 0, 10);
        Same(GetLastErrorCode() + '|' + GetLastErrorText(), 'InvalidStandardFormat|Standard format number 10 does not exist for the type ''JsonArray''.');
    end;

    [Test]
    procedure Value_Length()
    var
        R: Text;
    begin
        Same('[' + Format(TokOf('5').AsValue(), 3) + ']', '[5  ]');
    end;

    [Test]
    procedure Object_ShortLength()
    var
        R: Text;
    begin
        Same(Format(ObjOf('{"a":1}'), 3), '{"a');
    end;

    [Test]
    procedure Array_NegativeLength()
    var
        R: Text;
    begin
        Same('[' + Format(ArrOf('[1]'), -9) + ']', '[[1]]');
    end;

    [Test]
    procedure Object_EmptyString()
    var
        R: Text;
    begin
        Same(Format(ObjOf('{"a":1}'), 0, ''), '{"a":1}');
    end;

    [Test]
    procedure Object_TextString_Length()
    var
        R: Text;
    begin
        Same(Format(ObjOf('{"a":1}'), 3, '<Text>'), '{"a":1}');
    end;

    [Test]
    procedure Object_FromVariant_ShortLength()
    var
        R: Text;
        V: Variant;
    begin
        V := ObjOf('{"a":1}');
        Same(Format(V, 3), '{"a');
    end;

    [Test]
    procedure Value_FromVariant_StandardFormat9String()
    var
        R: Text;
        V: Variant;
    begin
        V := TokOf('5').AsValue();
        Same(Format(V, 12, '<Standard Format,9>'), '5');
    end;

    [Test]
    procedure Value_Undefined_Format9()
    begin
        asserterror Error(Format(Undefined(), 0, 9));
        Same(GetLastErrorText(), 'Standard format number 9 does not exist for the type ''JsonValue''.');
    end;

    [Test]
    procedure Value_Infinite_Format9()
    begin
        asserterror Error(Format(TokOf('Infinity').AsValue(), 0, 9));
        Same(GetLastErrorText(), 'Standard format number 9 does not exist for the type ''JsonValue''.');
    end;

    [Test]
    procedure Value_StandardFormat9String()
    var
        R: Text;
    begin
        Same(Format(TokOf('5').AsValue(), 0, '<Standard Format,9>'), '5');
    end;

    [Test]
    procedure Token_InvalidString()
    var
        R: Text;
    begin
        Same(Format(TokOf('7'), 0, '<Foo>'), '7');
    end;

    [Test]
    procedure Object_Format3_InGerman_CodeOnly()
    var
        R: Text;
        L: Integer;
        C: Text;
    begin
        L := GlobalLanguage();
        GlobalLanguage(1031);
        asserterror R := Format(ObjOf('{"a":1}'), 0, 3);
        C := GetLastErrorCode();
        GlobalLanguage(L);
        Same(C, 'InvalidStandardFormat');
    end;

    local procedure Same(Shown: Text; Expected: Text)
    begin
        if Shown <> Expected then
            Error('shown <%1>, expected <%2>', Shown, Expected);
    end;

    local procedure Undefined() J: JsonValue
    begin
        J.SetValueToUndefined();
    end;

    local procedure TokOf(Txt: Text) T: JsonToken
    begin
        T.ReadFrom(Txt);
    end;

    local procedure ObjOf(Txt: Text) J: JsonObject
    begin
        J.ReadFrom(Txt);
    end;

    local procedure ArrOf(Txt: Text) J: JsonArray
    begin
        J.ReadFrom(Txt);
    end;
}
