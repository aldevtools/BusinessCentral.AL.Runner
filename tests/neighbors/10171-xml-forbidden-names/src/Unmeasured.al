// Review of runner pull request 12013: shapes with half of a surrogate pair that no cell measured, which main refuses too.
// `Bytes_*`: a look into the Blob after a WriteTo that stopped at a half; `Plain_*`: a plain value set over a half.
codeunit 69987 "XFN Unmeasured"
{
    Subtype = Test;

    [Test]
    procedure Bytes_ElementD800()
    var
        El: XmlElement;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
    begin
        El := XmlElement.Create('a', '', 'x' + C(55296) + 'y');
        Blob.CreateOutStream(OutS);
        if TryElement(El, OutS) then
            Error('No error');
        if Blob.Size() = 0 then
            Error('Empty');
    end;

    [Test]
    procedure Bytes_ElementDC00()
    var
        El: XmlElement;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
    begin
        El := XmlElement.Create('a', '', 'x' + C(56320) + 'y');
        Blob.CreateOutStream(OutS);
        if TryElement(El, OutS) then
            Error('No error');
        if Blob.Size() = 0 then
            Error('Empty');
    end;

    [Test]
    procedure Bytes_ElementDBFF()
    var
        El: XmlElement;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
    begin
        El := XmlElement.Create('a', '', 'x' + C(56319) + 'y');
        Blob.CreateOutStream(OutS);
        if TryElement(El, OutS) then
            Error('No error');
        if Blob.Size() = 0 then
            Error('Empty');
    end;

    [Test]
    procedure Bytes_ElementDFFF()
    var
        El: XmlElement;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
    begin
        El := XmlElement.Create('a', '', 'x' + C(57343) + 'y');
        Blob.CreateOutStream(OutS);
        if TryElement(El, OutS) then
            Error('No error');
        if Blob.Size() = 0 then
            Error('Empty');
    end;

    [Test]
    procedure Bytes_ElementReversed()
    var
        El: XmlElement;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
    begin
        El := XmlElement.Create('a', '', 'x' + C(56832) + C(55357) + 'y');
        Blob.CreateOutStream(OutS);
        if TryElement(El, OutS) then
            Error('No error');
        if Blob.Size() = 0 then
            Error('Empty');
    end;

    [Test]
    procedure Bytes_DocumentDBFF()
    var
        Doc: XmlDocument;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
    begin
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', 'x' + C(56319) + 'y'));
        Blob.CreateOutStream(OutS);
        if TryDocument(Doc, OutS) then
            Error('No error');
        if Blob.Size() = 0 then
            Error('Empty');
    end;

    [Test]
    procedure Bytes_DocumentDFFF()
    var
        Doc: XmlDocument;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
    begin
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', 'x' + C(57343) + 'y'));
        Blob.CreateOutStream(OutS);
        if TryDocument(Doc, OutS) then
            Error('No error');
        if Blob.Size() = 0 then
            Error('Empty');
    end;

    [Test]
    procedure Bytes_DocumentReversed()
    var
        Doc: XmlDocument;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
    begin
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', 'x' + C(56832) + C(55357) + 'y'));
        Blob.CreateOutStream(OutS);
        if TryDocument(Doc, OutS) then
            Error('No error');
        if Blob.Size() = 0 then
            Error('Empty');
    end;

    [Test]
    procedure Plain_SetAttribute()
    var
        El: XmlElement;
        Result: Text;
    begin
        El := XmlElement.Create('a');
        El.SetAttribute('b', 'x' + C(55296) + 'y');
        El.SetAttribute('b', 'plain');
        El.WriteTo(Result);
        if StrPos(Result, 'plain') = 0 then
            Error('Got %1', Result);
    end;

    [Test]
    procedure Plain_CollectionSet()
    var
        El: XmlElement;
        Result: Text;
    begin
        El := XmlElement.Create('a');
        El.SetAttribute('b', 'x' + C(55296) + 'y');
        El.Attributes().Set('b', 'plain');
        El.WriteTo(Result);
        if StrPos(Result, 'plain') = 0 then
            Error('Got %1', Result);
    end;

    [Test]
    procedure Plain_TextValue()
    var
        Node: XmlText;
        Result: Text;
    begin
        Node := XmlText.Create('x' + C(55296) + 'y');
        Node.Value('plain');
        Result := Node.Value();
        if StrPos(Result, 'plain') = 0 then
            Error('Got %1', Result);
    end;

    [Test]
    procedure Plain_CDataValue()
    var
        Node: XmlCData;
        Result: Text;
    begin
        Node := XmlCData.Create('x' + C(55296) + 'y');
        Node.Value('plain');
        Result := Node.Value();
        if StrPos(Result, 'plain') = 0 then
            Error('Got %1', Result);
    end;

    [Test]
    procedure Plain_CommentValue()
    var
        Node: XmlComment;
        Result: Text;
    begin
        Node := XmlComment.Create('x' + C(55296) + 'y');
        Node.Value('plain');
        Result := Node.Value();
        if StrPos(Result, 'plain') = 0 then
            Error('Got %1', Result);
    end;

    [Test]
    procedure Plain_AttributeValue()
    var
        Attr: XmlAttribute;
        Result: Text;
    begin
        Attr := XmlAttribute.Create('b', 'x' + C(55296) + 'y');
        Attr.Value('plain');
        Result := Attr.Value();
        if StrPos(Result, 'plain') = 0 then
            Error('Got %1', Result);
    end;

    [Test]
    procedure Plain_SetData()
    var
        PI: XmlProcessingInstruction;
        Result: Text;
    begin
        PI := XmlProcessingInstruction.Create('t', 'x' + C(55296) + 'y');
        PI.SetData('plain');
        PI.GetData(Result);
        if StrPos(Result, 'plain') = 0 then
            Error('Got %1', Result);
    end;

    [TryFunction]
    local procedure TryDocument(Doc: XmlDocument; OutS: OutStream)
    begin
        Doc.WriteTo(OutS);
    end;

    [TryFunction]
    local procedure TryElement(El: XmlElement; OutS: OutStream)
    begin
        El.WriteTo(OutS);
    end;

    local procedure C(Code: Integer): Text
    var
        T: Text[1];
    begin
        T[1] := Code;
        exit(T);
    end;
}
