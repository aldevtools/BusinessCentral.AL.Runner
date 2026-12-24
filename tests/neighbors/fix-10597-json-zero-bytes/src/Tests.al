codeunit 50100 "Zero Byte Json Neighbors"
{
    Subtype = Test;

    [Test]
    procedure NulInsideStringOnly()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        OutStr: OutStream;
        Out: Text;
        B: Byte;
    begin
        TempBlob.CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText('{"a":"x');
        B := 0;
        OutStr.Write(B);
        OutStr.WriteText('y"}');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        J.ReadFrom(InStr);
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure PlainAscii()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        OutStr: OutStream;
        Out: Text;
        B: Byte;
    begin
        Fill(TempBlob, '{"a":true}', TextEncoding::UTF8);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        J.ReadFrom(InStr);
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure ObjectStrings()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '{"a":"b"}', TextEncoding::UTF16);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure ObjectStatement()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '{"a":1}', TextEncoding::UTF16);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        J.ReadFrom(InStr);
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure ArrayNested()
    var
        J: JsonArray;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '[[1],{"b":2}]', TextEncoding::UTF16);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure TokenStringStatement()
    var
        J: JsonToken;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '"b"', TextEncoding::UTF16);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        J.ReadFrom(InStr);
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure ValueStringStatement()
    var
        J: JsonValue;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '"b"', TextEncoding::UTF16);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        J.ReadFrom(InStr);
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure ValueDigit()
    var
        J: JsonValue;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '1', TextEncoding::UTF16);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure LiteralInvalid()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '{"a":true}', TextEncoding::UTF16);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure LiteralStatement()
    var
        J: JsonArray;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '[null]', TextEncoding::UTF16);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        J.ReadFrom(InStr);
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure EscapeInvalid()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '{"a":"\n"}', TextEncoding::UTF16);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure TwoDigitsAtRoot()
    var
        J: JsonValue;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '12', TextEncoding::UTF16);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure TabBetweenTokens()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '{^"a":1}', TextEncoding::UTF16);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure CommentAfterBrace()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '{/**/"a":1}', TextEncoding::UTF16);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure ObjectReadsArray()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '[1]', TextEncoding::UTF16);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure ArrayTrailingText()
    var
        J: JsonArray;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '[1] x', TextEncoding::UTF16);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure TokenTrailing()
    var
        J: JsonToken;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '{"a":1} x', TextEncoding::UTF16);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure TrailingComma()
    var
        J: JsonArray;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '[1,]', TextEncoding::UTF16);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure OneZeroBetweenTokens()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        OutStr: OutStream;
        Out: Text;
        B: Byte;
    begin
        TempBlob.CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText('{');
        B := 0;
        OutStr.Write(B);
        OutStr.WriteText('}');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        J.ReadFrom(InStr);
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure WrittenTextTrailingZero()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        OutStr: OutStream;
        Out: Text;
    begin
        TempBlob.CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.Write('{"a":1}');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure WrittenTextNonAscii()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        OutStr: OutStream;
        Out: Text;
    begin
        TempBlob.CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.Write('{"a":"é"}');
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure ZeroInsideTrue()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '{"a":tr~ue}', TextEncoding::UTF8);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure ZeroInsideNumber()
    var
        J: JsonToken;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '1~2', TextEncoding::UTF8);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure ZeroBeforeRootString()
    var
        J: JsonValue;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '~"b"', TextEncoding::UTF8);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure TokenStringThenZeroStatement()
    var
        J: JsonToken;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '"b"~', TextEncoding::UTF8);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        J.ReadFrom(InStr);
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure CommentAfterZero()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '{~/**/"a":1}', TextEncoding::UTF8);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure TruncatedWithZeroInString()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '{"a":"x~y"', TextEncoding::UTF8);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure TextAfterZeroInString()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '{"a":"x~y"} z', TextEncoding::UTF8);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    local procedure Fill(var TempBlob: Codeunit "Temp Blob"; Document: Text; Encoding: TextEncoding)
    var
        OutStr: OutStream;
        Tab: Text;
        B: Byte;
    begin
        Tab := ' ';
        Tab[1] := 9;
        TempBlob.CreateOutStream(OutStr, Encoding);
        Document := Document.Replace('^', Tab);
        // '~' is a zero byte.
        while Document.IndexOf('~') > 0 do begin
            OutStr.WriteText(CopyStr(Document, 1, Document.IndexOf('~') - 1));
            OutStr.Write(B);
            Document := CopyStr(Document, Document.IndexOf('~') + 1);
        end;
        OutStr.WriteText(Document);
    end;
}

codeunit 50101 "Zero Byte Json Refused"
{
    Subtype = Test;

    [Test]
    procedure SingleQuoteRefused()
    var
        J: JsonArray;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '[''a'']', TextEncoding::UTF16);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure DuplicateKeyRefused()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '{"a":1,"a":2}', TextEncoding::UTF16);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        if not J.ReadFrom(InStr) then
            Error('false %1', GetLastErrorText());
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure Utf16NonAscii()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        OutStr: OutStream;
        Out: Text;
        B: Byte;
    begin
        TempBlob.CreateOutStream(OutStr, TextEncoding::UTF16);
        Out := '{"a":"x"}';
        Out[7] := 233;
        OutStr.WriteText(Out);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        J.ReadFrom(InStr);
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    [Test]
    procedure ObjectStatementOnStringWithZero()
    var
        J: JsonObject;
        TempBlob: Codeunit "Temp Blob";
        InStr: InStream;
        Out: Text;
    begin
        Fill(TempBlob, '~"b"', TextEncoding::UTF8);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        J.ReadFrom(InStr);
        J.WriteTo(Out);
        Error('read %1', Out);
    end;

    local procedure Fill(var TempBlob: Codeunit "Temp Blob"; Document: Text; Encoding: TextEncoding)
    var
        OutStr: OutStream;
        Tab: Text;
        B: Byte;
    begin
        Tab := ' ';
        Tab[1] := 9;
        TempBlob.CreateOutStream(OutStr, Encoding);
        Document := Document.Replace('^', Tab);
        // '~' is a zero byte.
        while Document.IndexOf('~') > 0 do begin
            OutStr.WriteText(CopyStr(Document, 1, Document.IndexOf('~') - 1));
            OutStr.Write(B);
            Document := CopyStr(Document, Document.IndexOf('~') + 1);
        end;
        OutStr.WriteText(Document);
    end;
}
