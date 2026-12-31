// Writes one document into an empty Temp Blob and compares what corpus PR 2447 (XmlWriteToDeclaredEncodings.al) compares:
// WriteTo(Text), the length and every byte of the stream, and whether ReadText with TextEncoding::UTF8 reads it to its end.
codeunit 79600 "WDE Cell"
{
    var
        TempBlob: Codeunit "Temp Blob";
        WrittenText: Text;

    /// <summary>A document read from Xml. StreamKind: 0 default, 1 UTF8, 2 UTF16, 3 Windows, 4 MSDos.</summary>
    procedure Parsed(Xml: Text; StreamKind: Integer)
    var
        Doc: XmlDocument;
    begin
        XmlDocument.ReadFrom(Xml, Doc);
        Write(Doc, StreamKind);
    end;

    procedure Built(Encoding: Text; StreamKind: Integer)
    var
        Doc: XmlDocument;
    begin
        Doc := XmlDocument.Create();
        Doc.SetDeclaration(XmlDeclaration.Create('1.0', Encoding, ''));
        Doc.Add(XmlElement.Create('r'));
        Write(Doc, StreamKind);
    end;

    /// <summary>WriteTo(Text) of a document read from Xml (built in code when Xml is empty), then ReadFrom of that text.</summary>
    procedure RoundTrip(Xml: Text; FirstText: Text)
    var
        Doc: XmlDocument;
        Again: XmlDocument;
        Txt: Text;
    begin
        if Xml = '' then begin
            Doc := XmlDocument.Create();
            Doc.Add(XmlElement.Create('r'));
        end else
            XmlDocument.ReadFrom(Xml, Doc);
        Doc.WriteTo(Txt);
        Same('first text', FirstText, Show(Txt));
        XmlDocument.ReadFrom(Txt, Again);
        Write(Again, 1);
    end;

    procedure Write(Doc: XmlDocument; StreamKind: Integer)
    var
        OutS: OutStream;
    begin
        Doc.WriteTo(WrittenText);
        Open(OutS, StreamKind);
        Doc.WriteTo(OutS);
    end;

    procedure Open(var OutS: OutStream; StreamKind: Integer)
    begin
        Clear(TempBlob);
        case StreamKind of
            0:
                TempBlob.CreateOutStream(OutS);
            1:
                TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
            2:
                TempBlob.CreateOutStream(OutS, TextEncoding::UTF16);
            3:
                TempBlob.CreateOutStream(OutS, TextEncoding::Windows);
            4:
                TempBlob.CreateOutStream(OutS, TextEncoding::MSDos);
        end;
    end;

    procedure Check(ExpectedText: Text; ExpectedLength: Integer; ExpectedBytes: Text; ExpectedRead: Text)
    begin
        Same('text', ExpectedText, Show(WrittenText));
        Same('len', Format(ExpectedLength), Format(TempBlob.Length()));
        Same('bytes', ExpectedBytes, Dump());
        if TryReadUtf8() then
            Same('read', ExpectedRead, 'ok')
        else
            Same('read', ExpectedRead, 'error');
    end;

    procedure Same(Name: Text; Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected <%2>, actual <%3>', Name, Expected, Actual);
    end;

    [TryFunction]
    local procedure TryReadUtf8()
    var
        InS: InStream;
        Part: Text;
    begin
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
        while not InS.EOS() do
            InS.ReadText(Part);
    end;

    procedure CreateInStream(var InS: InStream)
    begin
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
    end;

    procedure Dump() Result: Text
    var
        InS: InStream;
        B: Byte;
    begin
        TempBlob.CreateInStream(InS);
        while not InS.EOS() do begin
            InS.Read(B);
            Result += Hex(B div 16) + Hex(B mod 16);
        end;
    end;

    local procedure Hex(Digit: Integer): Text
    begin
        exit(CopyStr('0123456789ABCDEF', Digit + 1, 1));
    end;

    /// <summary>Line breaks as \r and \n, characters above U+007F as U+XXXX in angle brackets.</summary>
    procedure Show(Value: Text) Result: Text
    var
        Code: Integer;
        I: Integer;
    begin
        for I := 1 to StrLen(Value) do begin
            Code := Value[I];
            case true of
                Code = 13:
                    Result += '\r';
                Code = 10:
                    Result += '\n';
                Code > 127:
                    Result += '<U+' + Hex(Code div 4096) + Hex((Code div 256) mod 16) + Hex((Code div 16) mod 16) + Hex(Code mod 16) + '>';
                else
                    Result += CopyStr(Value, I, 1);
            end;
        end;
    end;

    /// <summary>U+00E4 and U+20AC.</summary>
    procedure NonAscii() Result: Text
    begin
        Result := 'ab';
        Result[1] := 228;
        Result[2] := 8364;
    end;

    procedure LF() Result: Text
    begin
        Result := ' ';
        Result[1] := 10;
    end;
}
