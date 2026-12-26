// Shapes main already answers: the result and the marks stay.
codeunit 79860 "NFJ Stays"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Value_Text_Format1()
    var
        R: Text;
    begin
        Same(Format(TokOf('"x"').AsValue(), 0, 1), '"x"');
    end;

    [Test]
    procedure Array_StandardFormat3String()
    var
        R: Text;
    begin
        Same(Format(ArrOf('[1]'), 0, '<Standard Format,3>'), '[1]');
    end;

    [Test]
    procedure Object_StandardFormat0String_LowerCase()
    begin
        Same(Format(ObjOf('{"a":1}'), 0, '<standard format, 0>'), '{"a":1}');
    end;

    [Test]
    procedure Token_EmptyObject_StandardFormat9String()
    begin
        Same(Format(TokOf('{}'), 0, '<Standard Format,9>'), '{}');
    end;

    [Test]
    procedure Token_WholeNumber()
    var
        R: Text;
    begin
        Same(Format(TokOf('7')), '7');
    end;

    [Test]
    procedure Token_WholeNumber_StandardFormat0String()
    var
        R: Text;
    begin
        Same(Format(TokOf('7'), 0, '<Standard Format,0>'), '7');
    end;

    [Test]
    procedure Token_Fraction()
    var
        R: Text;
    begin
        Same(Format(TokOf('-1.5')), '-1.5');
    end;

    [Test]
    procedure Token_Infinite()
    var
        R: Text;
    begin
        Same(Format(TokOf('-Infinity')), '"-Infinity"');
    end;

    [Test]
    procedure Token_Null_Format1()
    var
        R: Text;
    begin
        Same(Format(TokOf('null'), 0, 1), 'null');
    end;

    [Test]
    procedure Object_Members()
    var
        R: Text;
    begin
        Same(Format(ObjOf('{"a":1}')), '{"a":1}');
    end;

    [Test]
    procedure Object_Members_Format2()
    var
        R: Text;
    begin
        Same(Format(ObjOf('{"a":1}'), 0, 2), '{"a":1}');
    end;

    [Test]
    procedure Array_StandardFormat2String()
    var
        R: Text;
    begin
        Same(Format(ArrOf('[1]'), 0, '<Standard Format,2>'), '[1]');
    end;

    [Test]
    procedure Value_Unused()
    var
        R: Text;
        V: JsonValue;
    begin
        Same(Format(V), 'null');
    end;

    [Test]
    procedure Value_Format9()
    var
        R: Text;
    begin
        asserterror R := Format(TokOf('5').AsValue(), 0, 9);
        Same(GetLastErrorCode() + '|' + GetLastErrorText(), 'InvalidStandardFormat|Standard format number 9 does not exist for the type ''JsonValue''.');
    end;

    [Test]
    procedure Array_Format9()
    var
        R: Text;
    begin
        asserterror R := Format(ArrOf('[1]'), 0, 9);
        Same(GetLastErrorCode() + '|' + GetLastErrorText(), 'InvalidStandardFormat|Standard format number 9 does not exist for the type ''JsonArray''.');
    end;

    [Test]
    procedure Token_Null_Format9()
    var
        R: Text;
    begin
        asserterror R := Format(TokOf('null'), 0, 9);
        Same(GetLastErrorCode() + '|' + GetLastErrorText(), 'InvalidStandardFormat|Standard format number 9 does not exist for the type ''JsonToken''.');
    end;

    [Test]
    procedure Variant_Object_Format3()
    var
        R: Text;
        V: Variant;
    begin
        V := ObjOf('{"a":1}');
        asserterror R := Format(V, 0, 3);
        Same(GetLastErrorCode() + '|' + GetLastErrorText(), 'InvalidStandardFormat|Standard format number 3 does not exist for the type ''Variant''.');
    end;

    [Test]
    procedure WriteToText_Undefined()
    var
        R: Text;
        Txt: Text;
    begin
        Undefined().WriteTo(Txt);
        Same(Txt, 'undefined');
    end;

    [Test]
    procedure TextBuilder_Length()
    var
        R: Text;
        B: TextBuilder;
    begin
        B.Append('ab');
        Same(Format(B, 4), 'ab  ');
    end;

    [Test]
    procedure Object_InReportWithRegion()
    var
        R: Text;
        P: Report "NFJ Region";
    begin
        P.UseRequestPage(false);
        P.Run();
        Same(P.Shown(), '{"a":1.5}');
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
