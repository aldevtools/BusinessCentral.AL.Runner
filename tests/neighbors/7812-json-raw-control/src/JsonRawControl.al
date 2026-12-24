// The shapes next to the ones corpus:"LT JsT ReadFrom CtlChars" measures (al-runner issue 7812): a raw control character
// deeper than the root's own values is measured for a JsonObject that reads a Text, in double quotes, with every array a
// member value; a NUL byte of an InStream is measured inside a double-quoted value of the root. Every other place, type and
// reader keeps main's result.

table 78620 "Neighbors Json Blob"
{
    fields
    {
        field(1; PK; Integer) { }
        field(2; Data; Blob) { }
    }
    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

codeunit 78621 "Neighbors Json Raw Control"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Ch(CharCode: Integer): Text
    var
        C: Text[1];
    begin
        C[1] := CharCode;
        exit(C);
    end;

    // `#` in the template stands for the character 21.
    local procedure T21(Template: Text): Text
    begin
        exit(Template.Replace('#', Ch(21)));
    end;

    local procedure CheckObject(Src: Text; Path: Text)
    var
        O: JsonObject;
        T: JsonToken;
        V: Text;
    begin
        if not O.ReadFrom(Src) then
            Error('ReadFrom answered false');
        O.SelectToken(Path, T);
        V := T.AsValue().AsText();
        if (StrLen(V) <> 3) or (V[2] <> 21) then
            Error('the character is lost');
    end;

    // Writes the template byte by byte, `#` as the byte CharCode.
    local procedure Stream(var Row: Record "Neighbors Json Blob"; Template: Text; CharCode: Integer; var InS: InStream)
    var
        OutS: OutStream;
        B: Byte;
        I: Integer;
    begin
        Row.Data.CreateOutStream(OutS);
        for I := 1 to StrLen(Template) do begin
            B := Template[I];
            if Template[I] = '#' then
                B := CharCode;
            OutS.Write(B);
        end;
        Row.Data.CreateInStream(InS);
    end;

    // First: after a refused test a pass is flagged `ran-after-refused-step`.
    [Test]
    procedure ObjectStreamNulInValue()
    var
        Row: Record "Neighbors Json Blob";
        O: JsonObject;
        InS: InStream;
        T: JsonToken;
        V: Text;
    begin
        Stream(Row, '{"a":"x#y"}', 0, InS);
        if not O.ReadFrom(InS) then
            Error('ReadFrom answered false');
        O.Get('a', T);
        V := T.AsValue().AsText();
        if (StrLen(V) <> 3) or (V[2] <> 0) then
            Error('the character is lost');
    end;

    [Test]
    procedure ObjectNestedMember()
    begin
        CheckObject(T21('{"o":{"a":"x#y"}}'), '$.o.a');
    end;

    [Test]
    procedure ObjectElementOfMemberArray()
    begin
        CheckObject(T21('{"a":["x#y"]}'), '$.a[0]');
    end;

    [Test]
    procedure ObjectMemberOfElementObject()
    begin
        CheckObject(T21('{"a":[{"b":"x#y"}]}'), '$.a[0].b');
    end;

    [Test]
    procedure ObjectNestedAfterArrayOfArrays()
    begin
        CheckObject(T21('{"n":[[1]],"o":{"a":"x#y"}}'), '$.o.a');
    end;

    [Test]
    procedure ObjectNestedStatementForm()
    var
        O: JsonObject;
        T: JsonToken;
    begin
        O.ReadFrom(T21('{"o":{"a":"x#y"}}'));
        O.SelectToken('$.o.a', T);
        if StrLen(T.AsValue().AsText()) <> 3 then
            Error('the character is lost');
    end;

    [Test]
    procedure ObjectElementOfArrayInArray()
    begin
        CheckObject(T21('{"a":[["x#y"]]}'), '$.a[0][0]');
    end;

    [Test]
    procedure ObjectNestedKey()
    var
        O: JsonObject;
    begin
        if not O.ReadFrom(T21('{"o":{"k#z":1}}')) then
            Error('ReadFrom answered false');
    end;

    [Test]
    procedure ObjectNestedSingleQuotes()
    begin
        CheckObject(T21('{"o":{''a'':''x#y''}}'), '$.o.a');
    end;

    [Test]
    procedure TokenNestedMember()
    var
        T: JsonToken;
    begin
        if not T.ReadFrom(T21('{"o":{"a":"x#y"}}')) then
            Error('ReadFrom answered false');
    end;

    [Test]
    procedure ArrayMemberOfElementObject()
    var
        A: JsonArray;
    begin
        if not A.ReadFrom(T21('[{"a":"x#y"}]')) then
            Error('ReadFrom answered false');
    end;

    [Test]
    procedure ObjectReadsArrayText()
    var
        O: JsonObject;
    begin
        if O.ReadFrom(T21('[{"a":"x#y"}]')) then
            Error('ReadFrom answered true');
    end;

    [Test]
    procedure ObjectStreamNestedMember()
    var
        Row: Record "Neighbors Json Blob";
        O: JsonObject;
        InS: InStream;
    begin
        Stream(Row, '{"o":{"a":"x#y"}}', 21, InS);
        if not O.ReadFrom(InS) then
            Error('ReadFrom answered false');
    end;

    [Test]
    procedure ObjectStreamNulInKey()
    var
        Row: Record "Neighbors Json Blob";
        O: JsonObject;
        InS: InStream;
    begin
        Stream(Row, '{"k#z":1}', 0, InS);
        if not O.ReadFrom(InS) then
            Error('ReadFrom answered false');
    end;

    [Test]
    procedure ObjectStreamNulBetweenTokens()
    var
        Row: Record "Neighbors Json Blob";
        O: JsonObject;
        InS: InStream;
    begin
        Stream(Row, '{"a":#1}', 0, InS);
        if O.ReadFrom(InS) then
            Error('ReadFrom answered true');
    end;

    [Test]
    procedure ObjectStreamNulAfterRoot()
    var
        Row: Record "Neighbors Json Blob";
        O: JsonObject;
        InS: InStream;
    begin
        Stream(Row, '{"a":1}#', 0, InS);
        if not O.ReadFrom(InS) then
            Error('ReadFrom answered false');
    end;

    [Test]
    procedure ArrayStreamUtf16Bytes()
    var
        Row: Record "Neighbors Json Blob";
        A: JsonArray;
        InS: InStream;
    begin
        Stream(Row, '[#1#]#', 0, InS);
        if A.ReadFrom(InS) then
            Error('ReadFrom answered true');
    end;

    [Test]
    procedure TokenStreamWholeStringWithNul()
    var
        Row: Record "Neighbors Json Blob";
        T: JsonToken;
        InS: InStream;
    begin
        Stream(Row, '"x#y"', 0, InS);
        if not T.ReadFrom(InS) then
            Error('ReadFrom answered false');
    end;

    [Test]
    procedure ObjectStatementStreamStringWithNul()
    var
        Row: Record "Neighbors Json Blob";
        O: JsonObject;
        InS: InStream;
    begin
        Stream(Row, '"x#y"', 0, InS);
        asserterror O.ReadFrom(InS);
    end;

    // A measured string in a text that is not one JSON document from end to end: main refuses each of them.
    [Test]
    procedure ObjectStreamNulUnclosed()
    var
        Row: Record "Neighbors Json Blob";
        O: JsonObject;
        InS: InStream;
    begin
        Stream(Row, '{"a":"x#y"', 0, InS);
        if O.ReadFrom(InS) then
            Error('ReadFrom answered true');
    end;

    [Test]
    procedure ObjectStreamNulUnclosedStatementForm()
    var
        Row: Record "Neighbors Json Blob";
        O: JsonObject;
        InS: InStream;
    begin
        Stream(Row, '{"a":"x#y"', 0, InS);
        O.ReadFrom(InS);
    end;

    [Test]
    procedure TokenStreamNulUnclosed()
    var
        Row: Record "Neighbors Json Blob";
        T: JsonToken;
        InS: InStream;
    begin
        Stream(Row, '{"a":"x#y"', 0, InS);
        if T.ReadFrom(InS) then
            Error('ReadFrom answered true');
    end;

    [Test]
    procedure ArrayStreamNulUnclosed()
    var
        Row: Record "Neighbors Json Blob";
        A: JsonArray;
        InS: InStream;
    begin
        Stream(Row, '["x#y"', 0, InS);
        if A.ReadFrom(InS) then
            Error('ReadFrom answered true');
    end;

    [Test]
    procedure ValueStreamNulUnclosed()
    var
        Row: Record "Neighbors Json Blob";
        V: JsonValue;
        InS: InStream;
    begin
        Stream(Row, '"x#y', 0, InS);
        if V.ReadFrom(InS) then
            Error('ReadFrom answered true');
    end;

    [Test]
    procedure ObjectStreamNulThenMoreText()
    var
        Row: Record "Neighbors Json Blob";
        O: JsonObject;
        InS: InStream;
    begin
        Stream(Row, '{"a":"x#y"} more', 0, InS);
        if O.ReadFrom(InS) then
            Error('ReadFrom answered true');
    end;

    [Test]
    procedure ObjectNestedUnclosed()
    var
        O: JsonObject;
    begin
        if O.ReadFrom(T21('{"o":{"a":"x#y"}')) then
            Error('ReadFrom answered true');
    end;

    [Test]
    procedure ObjectNestedUnclosedStatementForm()
    var
        O: JsonObject;
    begin
        O.ReadFrom(T21('{"o":{"a":"x#y"}'));
    end;

    [Test]
    procedure ObjectNestedThenMoreText()
    var
        O: JsonObject;
    begin
        if not O.ReadFrom(T21('{"o":{"a":"x#y"}} more')) then
            Error('ReadFrom answered false');
    end;

    // The codes main reads at any depth keep main's answer for such a text.
    [Test]
    procedure ObjectNestedTabUnclosed()
    var
        O: JsonObject;
    begin
        if O.ReadFrom('{"o":{"a":"x' + Ch(9) + 'y"}') then
            Error('ReadFrom answered true');
    end;
}
