codeunit 50104 "Zero Byte Json Forms"
{
    Subtype = Test;

    [Test]
    procedure FlagLeadingDot()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '{"a":"x~y","b":.5}');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        ClearLastError();
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure FlagTrailingDot()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '{"a":"x~y","b":5.}');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        ClearLastError();
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure FlagSignedDot()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '{"a":"x~y","b":-.5}');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        ClearLastError();
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure FlagHex()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '{"a":"x~y","b":0x10}');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        ClearLastError();
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure FlagInfinity()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '{"a":"x~y","b":Infinity}');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        ClearLastError();
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure FlagMinusInfinity()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '{"a":"x~y","b":-Infinity}');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        ClearLastError();
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure FlagUndefined()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '{"a":"x~y","b":undefined}');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        ClearLastError();
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure FlagHoleInMember()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '{"a":"x~y","b":[,1]}');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        ClearLastError();
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure FlagHoleInArray()
    var
        J: JsonArray;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '["x~y",,1]');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        ClearLastError();
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure FlagDotInArray()
    var
        J: JsonArray;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '["x~y",.5]');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        ClearLastError();
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure FlagTabDeep()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '{"a":"x~y","o":{"b":"u^v"}}');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        ClearLastError();
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure FlagTabSingleQuoted()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '{"a":"x~y","b":''u^v''}');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        ClearLastError();
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure FlagSohInKey()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '{"a":"x~y","k!z":1}');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        ClearLastError();
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure FlagTabInNestedKey()
    var
        J: JsonToken;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '{"a":"x~y","o":{"k^z":1}}');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        ClearLastError();
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure FlagSohInElement()
    var
        J: JsonArray;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '["x~y",["u!v"]]');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        ClearLastError();
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure TabInPinnedPlace()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '{"a":"x~y","b":"u^v"}');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        ClearLastError();
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure CommaObjectUsed()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, ',1~');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        ClearLastError();
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure CommaObjectStatement()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '~,1');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        ClearLastError();
        J.ReadFrom(InStr);
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure CommaArrayUsed()
    var
        J: JsonArray;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, ',1~');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        ClearLastError();
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure CommaArrayStatement()
    var
        J: JsonArray;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '~,1');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        ClearLastError();
        J.ReadFrom(InStr);
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure CommaTokenUsed()
    var
        J: JsonToken;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, ',1~');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        ClearLastError();
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure CommaTokenStatement()
    var
        J: JsonToken;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '~,1');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        ClearLastError();
        J.ReadFrom(InStr);
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure CommaValueUsed()
    var
        J: JsonValue;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, ',1~');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        ClearLastError();
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure CommaValueStatement()
    var
        J: JsonValue;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '~,1');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        ClearLastError();
        J.ReadFrom(InStr);
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure UndefinedIntoObject()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, 'undefined~');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        ClearLastError();
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure UndefinedIntoArray()
    var
        J: JsonArray;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '~undefined');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        ClearLastError();
        J.ReadFrom(InStr);
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure InfinityIntoObject()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '~-Infinity');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        ClearLastError();
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure TokenStatementObjectWithZeroInString()
    var
        J: JsonToken;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '{"a":"x~y"}');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        ClearLastError();
        J.ReadFrom(InStr);
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    local procedure Fill(var TempBlob: Codeunit "Temp Blob"; Document: Text)
    var
        OutStr: OutStream;
        Tab: Text;
        Soh: Text;
        B: Byte;
    begin
        Tab := ' ';
        Tab[1] := 9;
        Soh := ' ';
        Soh[1] := 1;
        TempBlob.CreateOutStream(OutStr, TextEncoding::UTF8);
        Document := Document.Replace('^', Tab);
        Document := Document.Replace('!', Soh);
        // '~' is a zero byte.
        while Document.IndexOf('~') > 0 do begin
            OutStr.WriteText(CopyStr(Document, 1, Document.IndexOf('~') - 1));
            OutStr.Write(B);
            Document := CopyStr(Document, Document.IndexOf('~') + 1);
        end;
        OutStr.WriteText(Document);
    end;
}
