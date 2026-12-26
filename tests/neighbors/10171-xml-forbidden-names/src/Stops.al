// Neighbors of runner issue 10171: a WriteTo into a stream that stops at a character other than U+0001 in the text of a root.
// The shapes the corpus did not measure keep main's result; their length is that of main, not a value of BC.
codeunit 69985 "XFN Stops"
{
    Subtype = Test;

    [Test]
    procedure Stop_Document()
    var
        Doc: XmlDocument;
        El: XmlElement;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
    begin
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', 'x' + C(8) + 'y'));
        Doc.GetRoot(El);
        Blob.CreateOutStream(OutS);
        if TryDocument(Doc, OutS) then
            Error('No error');
        Check(Blob.Size(), 46);
    end;

    [Test]
    procedure Stop_Root()
    var
        Doc: XmlDocument;
        El: XmlElement;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
    begin
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', 'x' + C(31) + 'y'));
        Doc.GetRoot(El);
        Blob.CreateOutStream(OutS);
        if TryElement(El, OutS) then
            Error('No error');
        Check(Blob.Size(), 6);
    end;

    [Test]
    procedure Stop_RootNode()
    var
        Doc: XmlDocument;
        El: XmlElement;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
    begin
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', 'x' + C(65534) + 'y'));
        Doc.GetRoot(El);
        Blob.CreateOutStream(OutS);
        if TryNode(El.AsXmlNode(), OutS) then
            Error('No error');
        Check(Blob.Size(), 6);
    end;

    [Test]
    procedure Stop_ThenWriteText()
    var
        Doc: XmlDocument;
        El: XmlElement;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
    begin
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', 'x' + C(8) + 'y'));
        Doc.GetRoot(El);
        Blob.CreateOutStream(OutS);
        if TryElement(El, OutS) then
            Error('No error');
        OutS.WriteText('abc');
        Check(Blob.Size(), 16);
    end;

    [Test]
    procedure Stop_ThenWriteXml()
    var
        Doc: XmlDocument;
        El: XmlElement;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
    begin
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', 'x' + C(8) + 'y'));
        Doc.GetRoot(El);
        Blob.CreateOutStream(OutS);
        if TryElement(El, OutS) then
            Error('No error');
        XmlElement.Create('q').WriteTo(OutS);
        Check(Blob.Size(), 21);
    end;

    [Test]
    procedure Stop_ThenReopen()
    var
        Doc: XmlDocument;
        El: XmlElement;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
    begin
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', 'x' + C(8) + 'y'));
        Doc.GetRoot(El);
        Blob.CreateOutStream(OutS);
        if TryElement(El, OutS) then
            Error('No error');
        Blob.CreateOutStream(OutS);
        OutS.WriteText('abc');
        Check(Blob.Size(), 6);
    end;

    [Test]
    procedure Stop_OtherCharacter()
    var
        Doc: XmlDocument;
        El: XmlElement;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
    begin
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', 'x' + C(2) + 'y'));
        Doc.GetRoot(El);
        Blob.CreateOutStream(OutS);
        if TryElement(El, OutS) then
            Error('No error');
        Check(Blob.Size(), 13);
    end;

    [Test]
    procedure Stop_NodeOfDocument()
    var
        Doc: XmlDocument;
        El: XmlElement;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
    begin
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', 'x' + C(8) + 'y'));
        Doc.GetRoot(El);
        Blob.CreateOutStream(OutS);
        if TryNode(Doc.AsXmlNode(), OutS) then
            Error('No error');
        Check(Blob.Size(), 53);
    end;

    [Test]
    procedure Stop_WithEncoding()
    var
        Doc: XmlDocument;
        El: XmlElement;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
    begin
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', 'x' + C(8) + 'y'));
        Doc.GetRoot(El);
        Blob.CreateOutStream(OutS, TextEncoding::UTF8);
        if TryElement(El, OutS) then
            Error('No error');
        Check(Blob.Size(), 13);
    end;

    [Test]
    procedure Stop_AfterText()
    var
        Doc: XmlDocument;
        El: XmlElement;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
    begin
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', 'x' + C(8) + 'y'));
        Doc.GetRoot(El);
        Blob.CreateOutStream(OutS);
        OutS.WriteText('abc');
        if TryElement(El, OutS) then
            Error('No error');
        Check(Blob.Size(), 6);
    end;

    [Test]
    procedure Stop_Detached()
    var
        Doc: XmlDocument;
        El: XmlElement;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
    begin
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', 'x' + C(8) + 'y'));
        Doc.GetRoot(El);
        Blob.CreateOutStream(OutS);
        if TryElement(XmlElement.Create('b', '', 'x' + C(8) + 'y'), OutS) then
            Error('No error');
        Check(Blob.Size(), 13);
    end;

    [Test]
    procedure Stop_WithSibling()
    var
        Doc: XmlDocument;
        El: XmlElement;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
    begin
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', 'x' + C(8) + 'y'));
        Doc.GetRoot(El);
        El.Add(XmlComment.Create('c'));
        Blob.CreateOutStream(OutS);
        if TryElement(El, OutS) then
            Error('No error');
        Check(Blob.Size(), 21);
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

    [TryFunction]
    local procedure TryNode(Node: XmlNode; OutS: OutStream)
    begin
        Node.WriteTo(OutS);
    end;

    local procedure Check(Actual: Integer; Expected: Integer)
    begin
        if Actual <> Expected then
            Error('Length %1, expected %2', Actual, Expected);
    end;

    local procedure C(Code: Integer): Text
    var
        T: Text[1];
    begin
        T[1] := Code;
        exit(T);
    end;
}
