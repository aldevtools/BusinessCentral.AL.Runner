// Reads main answers too: they stay clean.
codeunit 50105 "Zero Byte Json Clean"
{
    Subtype = Test;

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
