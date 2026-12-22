// Review round 2 of al-runner issue 10038: the streams around the two shapes corpus PR 1856 measured.
// ReadFrom(InStream) raises for a character XML does not allow only for UTF-8 bytes without a byte order mark or a
// declaration, through a UTF-8 InStream read from position 0 (XmlReadFromErrors.al:117-:170). WriteTo(OutStream) leaves the
// measured stream state only after one WriteText of 3 bytes through a stream of the default encoding
// (XmlWriteToErrors.al:645-:705). Every other stream: main's read and main's bytes. Each test fails with what it saw (the
// error text by its length: the raw character does not fit the JUnit file).
codeunit 50230 "NXI Streams"
{
    Subtype = Test;

    local procedure Ch(Code: Integer): Text
    var
        C: Text[1];
    begin
        C[1] := Code;
        exit(C);
    end;

    local procedure Ctl(): Text
    begin
        exit('x' + Ch(2) + 'y');
    end;

    local procedure ReadUtf8(Source: Text; InEnc: TextEncoding; Skip: Integer): Text
    var
        T: Record "NXI R2 Blob";
        D: XmlDocument;
        O: OutStream;
        I: InStream;
        P: Text;
    begin
        T.B.CreateOutStream(O, TextEncoding::UTF8);
        O.WriteText(Source);
        T.B.CreateInStream(I, InEnc);
        if Skip > 0 then
            I.ReadText(P, Skip);
        ClearLastError();
        if XmlDocument.ReadFrom(I, D) then
            exit('ok');
        exit('false code=' + GetLastErrorCode() + ' textlen=' + Format(StrLen(GetLastErrorText())));
    end;

    [TryFunction]
    local procedure TryText(X: XmlText; var O: OutStream)
    begin
        X.WriteTo(O);
    end;

    [TryFunction]
    local procedure TryElement(E: XmlElement; var O: OutStream)
    begin
        E.WriteTo(O);
    end;

    local procedure Len(var T: Record "NXI R2 Blob"; Ok: Boolean)
    begin
        Error('ok=%1 len=%2', Ok, T.B.Length());
    end;

    local procedure Bad(): XmlElement
    begin
        exit(XmlElement.Create('r', '', Ctl()));
    end;

    [Test] procedure ReadFrom_Utf8BomInStream_KeepsMain() begin Error(ReadUtf8(Ch(65279) + '<r>' + Ctl() + '</r>', TextEncoding::UTF8, 0)); end;
    [Test] procedure ReadFrom_DeclUtf8InStream_KeepsMain() begin Error(ReadUtf8('<?xml version="1.0" encoding="utf-8"?><r>' + Ctl() + '</r>', TextEncoding::UTF8, 0)); end;
    [Test] procedure ReadFrom_DeclLatin1InStream_FFFE_KeepsMain() begin Error(ReadUtf8('<?xml version="1.0" encoding="iso-8859-1"?><r>' + Ch(65534) + '</r>', TextEncoding::UTF8, 0)); end;
    [Test] procedure ReadFrom_WindowsEncInStream_KeepsMain() begin Error(ReadUtf8('<r>' + Ctl() + '</r>', TextEncoding::Windows, 0)); end;
    [Test] procedure ReadFrom_MsDosEncInStream_KeepsMain() begin Error(ReadUtf8('<r>' + Ctl() + '</r>', TextEncoding::MSDos, 0)); end;
    [Test] procedure ReadFrom_PartlyReadInStream_KeepsMain() begin Error(ReadUtf8('abc<r>' + Ctl() + '</r>', TextEncoding::UTF8, 3)); end;
    [Test] procedure ReadFrom_MeasuredStream() begin Error(ReadUtf8('<r>' + Ctl() + '</r>', TextEncoding::UTF8, 0)); end;

    [Test] procedure Invalid_TextNodeWriteToFreshStream_Length_KeepsMain() var T: Record "NXI R2 Blob"; O: OutStream; Ok: Boolean; begin T.B.CreateOutStream(O); Ok := TryText(XmlText.Create(Ctl()), O); Len(T, Ok); end;
    [Test] procedure Invalid_ElementWriteToFreshStream_Length_KeepsMain() var T: Record "NXI R2 Blob"; O: OutStream; Ok: Boolean; begin T.B.CreateOutStream(O); Ok := TryElement(Bad(), O); Len(T, Ok); end;
    [Test] procedure Valid_DocAfterDocWriteTo_Length_KeepsMain() var T: Record "NXI R2 Blob"; O: OutStream; D: XmlDocument; begin XmlDocument.ReadFrom('<r>ok</r>', D); T.B.CreateOutStream(O); D.WriteTo(O); D.WriteTo(O); Len(T, true); end;
    [Test] procedure Valid_ElementIntoUtf8EncodedWrittenStream_Length_KeepsMain() var T: Record "NXI R2 Blob"; O: OutStream; begin T.B.CreateOutStream(O, TextEncoding::UTF8); O.WriteText('abc'); XmlElement.Create('r', '', 'ok').WriteTo(O); Len(T, true); end;
    [Test] procedure Invalid_ElementIntoUtf8EncodedWrittenStream_Length_KeepsMain() var T: Record "NXI R2 Blob"; O: OutStream; Ok: Boolean; begin T.B.CreateOutStream(O, TextEncoding::UTF8); O.WriteText('abc'); Ok := TryElement(Bad(), O); Len(T, Ok); end;
    [Test] procedure Valid_ElementIntoSixByteWrittenStream_Length_KeepsMain() var T: Record "NXI R2 Blob"; O: OutStream; begin T.B.CreateOutStream(O); O.WriteText('abcdef'); XmlElement.Create('r', '', 'ok').WriteTo(O); Len(T, true); end;
    [Test] procedure Valid_ElementAfterTwoWriteTexts_Length_KeepsMain() var T: Record "NXI R2 Blob"; O: OutStream; begin T.B.CreateOutStream(O); O.WriteText('a'); O.WriteText('bc'); XmlElement.Create('r', '', 'ok').WriteTo(O); Len(T, true); end;
    [Test] procedure Valid_ElementIntoWrittenStream_Length() var T: Record "NXI R2 Blob"; O: OutStream; begin T.B.CreateOutStream(O); O.WriteText('abc'); XmlElement.Create('r', '', 'ok').WriteTo(O); Len(T, true); end;
    [Test] procedure Invalid_ElementIntoWrittenStream_Length() var T: Record "NXI R2 Blob"; O: OutStream; Ok: Boolean; begin T.B.CreateOutStream(O); O.WriteText('abc'); Ok := TryElement(Bad(), O); Len(T, Ok); end;
    [Test] procedure Valid_ReadOk() var D: XmlDocument; begin XmlDocument.ReadFrom('<r/>', D); end;
}

// XmlText and XmlComment into a stream WriteText wrote to: main refuses the write (the place it writes at is not pinned), so
// each runs in its own codeunit, where the refusal does not flag the tests after it.
codeunit 50232 "NXI Streams Text Node"
{
    Subtype = Test;

    local procedure Ctl(): Text
    var
        C: Text[1];
    begin
        C[1] := 2;
        exit('x' + C + 'y');
    end;

    [TryFunction]
    local procedure TryText(X: XmlText; var O: OutStream)
    begin
        X.WriteTo(O);
    end;

    local procedure Len(var T: Record "NXI R2 Blob"; Ok: Boolean)
    begin
        Error('ok=%1 len=%2', Ok, T.B.Length());
    end;

    [Test] procedure Invalid_TextNodeIntoWrittenStream_Length() var T: Record "NXI R2 Blob"; O: OutStream; Ok: Boolean; begin T.B.CreateOutStream(O); O.WriteText('abc'); Ok := TryText(XmlText.Create(Ctl()), O); Len(T, Ok); end;
}

codeunit 50233 "NXI Streams Comment"
{
    Subtype = Test;

    local procedure Ctl(): Text
    var
        C: Text[1];
    begin
        C[1] := 2;
        exit('x' + C + 'y');
    end;

    [TryFunction]
    local procedure TryComment(C: XmlComment; var O: OutStream)
    begin
        C.WriteTo(O);
    end;

    local procedure Len(var T: Record "NXI R2 Blob"; Ok: Boolean)
    begin
        Error('ok=%1 len=%2', Ok, T.B.Length());
    end;

    [Test] procedure Invalid_CommentIntoWrittenStream_Length_KeepsMain() var T: Record "NXI R2 Blob"; O: OutStream; Ok: Boolean; begin T.B.CreateOutStream(O); O.WriteText('abc'); Ok := TryComment(XmlComment.Create(Ctl()), O); Len(T, Ok); end;
}

table 50231 "NXI R2 Blob" { fields { field(1; Id; Integer) { } field(2; B; Blob) { } } keys { key(PK; Id) { Clustered = true; } } }
