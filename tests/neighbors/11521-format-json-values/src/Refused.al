// Shapes nobody measured, or that another change owns.
codeunit 79862 "NFJ Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Token_Format9_InGerman_Text()
    var
        R: Text;
        L: Integer;
        C: Text;
    begin
        L := GlobalLanguage();
        GlobalLanguage(1031);
        asserterror R := Format(TokOf('"x"'), 0, 9);
        C := GetLastErrorText();
        GlobalLanguage(L);
        Same(C, 'Die Standardformatnummer 9 ist für den Typ ''JsonToken'' nicht vorhanden.');
    end;

    [Test]
    procedure Object_InReportWithRegion_Length()
    var
        R: Text;
        P: Report "NFJ Region Length";
    begin
        P.Run();
        Same(P.Shown(), '');
    end;

    [Test]
    procedure Object_InReportWithRegion_String()
    var
        R: Text;
        P: Report "NFJ Region String";
    begin
        P.Run();
        Same(P.Shown(), '');
    end;

    [Test]
    procedure Object_InReportWithRegion_Number()
    var
        R: Text;
        P: Report "NFJ Region Number";
    begin
        P.Run();
        Same(P.Shown(), '');
    end;

    // Standard format numbers no case measures: the text of an object stays, a scalar refuses.
    [Test]
    procedure Object_UnmeasuredNumbers()
    begin
        Same(Format(ObjOf('{"a":1}'), 0, 11), '{"a":1}');
        Same(Format(ObjOf('{"a":1}'), 0, 100), '{"a":1}');
        Same(Format(ObjOf('{"a":1}'), 0, -2), '{"a":1}');
        Same(Format(ObjOf('{"a":1}'), 0, 2147483647), '{"a":1}');
    end;

    [Test]
    procedure Untouched_UnmeasuredNumber()
    var
        V: JsonValue;
        T: JsonToken;
        O: JsonObject;
    begin
        Same(Format(V, 0, 11) + Format(T, 0, 11) + Format(O, 0, 11), 'nullnull{}');
    end;

    [Test]
    procedure Token_UnmeasuredNumber()
    begin
        Same(Format(TokOf('7'), 0, 11), '7');
    end;

    [Test]
    procedure Object_UndefinedInside_UnmeasuredNumber()
    begin
        Same(Format(ObjOf('{"a":undefined}'), 0, 11), '');
    end;

    [Test]
    procedure Object_UnmeasuredNumber_Length()
    begin
        Same(Format(ObjOf('{"a":1}'), 3, 11), '{"a');
    end;

    // A character of two UTF-16 units: what a length counts and cuts there is not measured.
    [Test]
    procedure Object_Emoji_CutAfterIt()
    begin
        Same(Format(ObjOf('{"a":"😀b"}'), 8), '{"a":"😀');
    end;

    [Test]
    procedure Object_Emoji_NegativeLength()
    begin
        Same(Format(ObjOf('{"a":"😀b"}'), -8), '{"a":"😀');
    end;

    [Test]
    procedure Object_Emoji_Padded()
    begin
        Same(Format(ObjOf('{"a":"😀b"}'), 12), '{"a":"😀b"} ');
    end;

    [Test]
    procedure Object_Emoji_CutInHalf()
    begin
        if Format(ObjOf('{"a":"😀b"}'), 7) = '' then
            Error('empty');
    end;

    [Test]
    procedure WriteToStream_Undefined()
    var
        R: Text;
        B: Record "NFJ Blob";
        S: OutStream;
    begin
        B.Content.CreateOutStream(S);
        Undefined().WriteTo(S);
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
