// Neighbors of runner issue 10171: shapes nobody measured. Main refuses each and head still does.
codeunit 69983 "XFN Kept"
{
    Subtype = Test;

    [Test]
    procedure Name_OtherCharacter()
    var
        El: XmlElement;
    begin
        El := XmlElement.Create('x' + C(2) + 'y');
    end;

    [Test]
    procedure Name_NoBreakSpace()
    var
        El: XmlElement;
    begin
        El := XmlElement.Create('x' + C(160) + 'y');
    end;

    [Test]
    procedure Name_FirstCharacter()
    var
        El: XmlElement;
    begin
        El := XmlElement.Create(C(1) + 'y');
    end;

    [Test]
    procedure Name_AfterDigit()
    var
        El: XmlElement;
    begin
        El := XmlElement.Create('x1' + C(1) + 'y');
    end;

    [Test]
    procedure Name_TwoBad()
    var
        El: XmlElement;
    begin
        El := XmlElement.Create('x' + C(1) + ':y');
    end;

    [Test]
    procedure Name_OtherAtTheEnd()
    var
        El: XmlElement;
    begin
        El := XmlElement.Create('x' + C(8));
    end;

    [Test]
    procedure Name_LineFeedAtTheEnd()
    var
        El: XmlElement;
    begin
        El := XmlElement.Create('x' + C(10));
    end;

    [Test]
    procedure Name_SetAttributeAtTheEnd()
    var
        El: XmlElement;
    begin
        El := XmlElement.Create('a');
        El.SetAttribute('x' + C(9), 'z');
    end;

    [Test]
    procedure Name_SetAttributeAtTheEndText()
    var
        El: XmlElement;
        S: Text;
    begin
        El := XmlElement.Create('a');
        asserterror El.SetAttribute('x' + C(1), 'z');
        S := GetLastErrorText();
    end;

    [Test]
    procedure Name_HighHalfAtTheEnd()
    var
        El: XmlElement;
    begin
        El := XmlElement.Create('x' + C(55296));
    end;

    [Test]
    procedure Name_HighHalfBeforeOther()
    var
        El: XmlElement;
    begin
        El := XmlElement.Create('x' + C(55296) + 'z');
    end;

    [Test]
    procedure Name_OtherHalf()
    var
        El: XmlElement;
    begin
        El := XmlElement.Create('x' + C(56319) + 'y');
    end;

    [Test]
    procedure Name_ElementNamespace()
    var
        El: XmlElement;
    begin
        El := XmlElement.Create('x' + C(1) + 'y', 'urn:x');
    end;

    [Test]
    procedure Name_ElementContent()
    var
        El: XmlElement;
    begin
        El := XmlElement.Create('x' + C(1) + 'y', '', 'c');
    end;

    [Test]
    procedure Name_AttributeNamespace()
    var
        At: XmlAttribute;
    begin
        At := XmlAttribute.Create('x' + C(1) + 'y', 'urn:x', 'z');
    end;

    [Test]
    procedure Name_SetAttributeNamespace()
    var
        El: XmlElement;
    begin
        El := XmlElement.Create('a');
        El.SetAttribute('x' + C(1) + 'y', 'urn:x', 'z');
    end;

    [Test]
    procedure Name_SetAttributeEmptyNamespace()
    var
        El: XmlElement;
    begin
        El := XmlElement.Create('a');
        El.SetAttribute('x' + C(1) + 'y', '', 'z');
    end;

    [Test]
    procedure Name_CollectionSet()
    var
        El: XmlElement;
    begin
        El := XmlElement.Create('a');
        El.Attributes().Set('x' + C(1) + 'y', 'z');
    end;

    [Test]
    procedure Name_SetTarget()
    var
        PI: XmlProcessingInstruction;
    begin
        PI := XmlProcessingInstruction.Create('t', 'd');
        PI.SetTarget('x' + C(1) + 'y');
    end;

    [Test]
    procedure Name_RemoveAttribute()
    var
        El: XmlElement;
    begin
        El := XmlElement.Create('a');
        El.RemoveAttribute('x' + C(1) + 'y');
    end;

    [Test]
    procedure Half_AtTheStart()
    var
        Tx: XmlText;
        H: Text;
    begin
        H := C(55296);
        Tx := XmlText.Create(H + 'y');
    end;

    [Test]
    procedure Half_AtTheEnd()
    var
        Tx: XmlText;
        H: Text;
    begin
        H := C(55296);
        Tx := XmlText.Create('x' + H);
    end;

    [Test]
    procedure Half_Two()
    var
        Tx: XmlText;
        H: Text;
    begin
        H := C(55296);
        Tx := XmlText.Create('x' + H + 'y' + H + 'z');
    end;

    [Test]
    procedure Half_OtherHalf()
    var
        Tx: XmlText;
    begin
        Tx := XmlText.Create('x' + C(55297) + 'y');
    end;

    [Test]
    procedure Half_WithDigit()
    var
        Tx: XmlText;
        H: Text;
    begin
        H := C(55296);
        Tx := XmlText.Create('1' + H + 'y');
    end;

    [Test]
    procedure Half_AddText()
    var
        El: XmlElement;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        El := XmlElement.Create('a');
        El.Add(V);
    end;

    [Test]
    procedure Half_CreateNameAndContent()
    var
        El: XmlElement;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        El := XmlElement.Create('a', '', 'b', V);
    end;

    [Test]
    procedure Half_CreateNamespaceAndContent()
    var
        El: XmlElement;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        El := XmlElement.Create('a', 'urn:x', V);
    end;

    [Test]
    procedure Half_Namespace()
    var
        El: XmlElement;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        El := XmlElement.Create('a', V);
    end;

    [Test]
    procedure Half_AttributeNamespace()
    var
        At: XmlAttribute;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        At := XmlAttribute.Create('b', 'urn:x', V);
    end;

    [Test]
    procedure Half_SetAttributeOtherNamespace()
    var
        El: XmlElement;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        El := XmlElement.Create('a');
        El.SetAttribute('b', 'urn:z', V);
    end;

    [Test]
    procedure Half_SetAttributeAgain()
    var
        El: XmlElement;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        El := XmlElement.Create('a');
        El.SetAttribute('b', '1');
        El.SetAttribute('b', V);
    end;

    [Test]
    procedure Half_CollectionSet()
    var
        El: XmlElement;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        El := XmlElement.Create('a');
        El.Attributes().Set('b', V);
    end;

    [Test]
    procedure Half_ValueSet()
    var
        Tx: XmlText;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        Tx := XmlText.Create('q');
        Tx.Value(V);
    end;

    [Test]
    procedure Half_SetData()
    var
        PI: XmlProcessingInstruction;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        PI := XmlProcessingInstruction.Create('t', 'd');
        PI.SetData(V);
    end;

    [Test]
    procedure Half_Declaration()
    var
        Decl: XmlDeclaration;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        Decl := XmlDeclaration.Create(V, 'utf-8', '');
    end;

    [Test]
    procedure Half_InnerXml()
    var
        El: XmlElement;
        S: Text;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        El := XmlElement.Create('a', '', V);
        S := El.InnerXml();
    end;

    [Test]
    procedure Half_ValueOfAttached()
    var
        El: XmlElement;
        Tx: XmlText;
        S: Text;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        Tx := XmlText.Create(V);
        El := XmlElement.Create('a');
        El.Add(Tx);
        S := Tx.Value();
    end;

    [Test]
    procedure Half_InnerTextOfRoot()
    var
        Doc: XmlDocument;
        El: XmlElement;
        S: Text;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', V));
        Doc.GetRoot(El);
        S := El.InnerText();
    end;

    [Test]
    procedure Half_InnerTextOfTwo()
    var
        El: XmlElement;
        S: Text;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        El := XmlElement.Create('a', '', V);
        El.Add(XmlComment.Create('c'));
        S := El.InnerText();
    end;

    [Test]
    procedure Half_InnerTextOfCData()
    var
        El: XmlElement;
        S: Text;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        El := XmlElement.Create('a');
        El.Add(XmlCData.Create(V));
        S := El.InnerText();
    end;

    [Test]
    procedure Half_InnerTextOfParent()
    var
        El: XmlElement;
        S: Text;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        El := XmlElement.Create('p');
        El.Add(XmlElement.Create('a', '', V));
        S := El.InnerText();
    end;

    [Test]
    procedure Half_TextAddedBehind()
    var
        El: XmlElement;
        S: Text;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        El := XmlElement.Create('a', '', V);
        El.Add('more');
        S := El.InnerText();
    end;

    [Test]
    procedure Half_SelectNodes()
    var
        Doc: XmlDocument;
        El: XmlElement;
        Node: XmlNode;
        Same: Boolean;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', V));
        Doc.GetRoot(El);
        Same := Doc.SelectSingleNode('/a[.="q"]', Node);
    end;

    [Test]
    procedure Half_Moved()
    var
        El: XmlElement;
        Tx: XmlText;
        S: Text;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        Tx := XmlText.Create(V);
        El := XmlElement.Create('a');
        El.Add(Tx);
        Tx.Remove();
        S := Tx.Value();
    end;

    [Test]
    procedure Half_Copied()
    var
        El: XmlElement;
        El2: XmlElement;
        Tx: XmlText;
        S: Text;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        Tx := XmlText.Create(V);
        El := XmlElement.Create('a');
        El.Add(Tx);
        El2 := XmlElement.Create('b');
        El2.Add(Tx);
        El2.WriteTo(S);
    end;

    [Test]
    procedure Half_WriteToUsed()
    var
        El: XmlElement;
        S: Text;
        Same: Boolean;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        El := XmlElement.Create('a', '', V);
        Same := El.WriteTo(S);
    end;

    [Test]
    procedure Half_WriteToWithSibling()
    var
        El: XmlElement;
        S: Text;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        El := XmlElement.Create('a', '', V);
        El.Add(XmlComment.Create('c'));
        El.WriteTo(S);
    end;

    [Test]
    procedure Half_WriteToWithAttribute()
    var
        El: XmlElement;
        S: Text;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        El := XmlElement.Create('a', '', V);
        El.SetAttribute('b', '1');
        El.WriteTo(S);
    end;

    [Test]
    procedure Half_WriteToOfParent()
    var
        El: XmlElement;
        S: Text;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        El := XmlElement.Create('p');
        El.Add(XmlElement.Create('a', '', V));
        El.WriteTo(S);
    end;

    [Test]
    procedure Half_WriteToOfChild()
    var
        El: XmlElement;
        El2: XmlElement;
        S: Text;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        El := XmlElement.Create('p');
        El2 := XmlElement.Create('a', '', V);
        El.Add(El2);
        El2.WriteTo(S);
    end;

    [Test]
    procedure Half_ElementOptions()
    var
        El: XmlElement;
        Opt: XmlWriteOptions;
        S: Text;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        El := XmlElement.Create('a', '', V);
        Opt.PreserveWhitespace(true);
        El.WriteTo(Opt, S);
    end;

    [Test]
    procedure Half_DocumentOptionsFalse()
    var
        Doc: XmlDocument;
        El: XmlElement;
        Opt: XmlWriteOptions;
        S: Text;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', V));
        Doc.GetRoot(El);
        Opt.PreserveWhitespace(false);
        Doc.WriteTo(Opt, S);
    end;

    [Test]
    procedure Half_DocumentNode()
    var
        Doc: XmlDocument;
        El: XmlElement;
        S: Text;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', V));
        Doc.GetRoot(El);
        Doc.AsXmlNode().WriteTo(S);
    end;

    [Test]
    procedure Half_DocumentWithDeclaration()
    var
        Doc: XmlDocument;
        El: XmlElement;
        S: Text;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', V));
        Doc.GetRoot(El);
        Doc.SetDeclaration(XmlDeclaration.Create('1.0', 'utf-8', ''));
        Doc.WriteTo(S);
    end;

    [Test]
    procedure Half_CDataAlone()
    var
        S: Text;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        XmlCData.Create(V).WriteTo(S);
    end;

    [Test]
    procedure Half_CommentAlone()
    var
        S: Text;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        XmlComment.Create(V).WriteTo(S);
    end;

    [Test]
    procedure Half_AttributeAlone()
    var
        S: Text;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        XmlAttribute.Create('b', V).WriteTo(S);
    end;

    [Test]
    procedure Half_AttributeStream()
    var
        At: XmlAttribute;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        At := XmlAttribute.Create('b', V);
        Blob.CreateOutStream(OutS);
        At.WriteTo(OutS);
    end;

    [Test]
    procedure Half_TextStream()
    var
        Tx: XmlText;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        Tx := XmlText.Create(V);
        Blob.CreateOutStream(OutS);
        Tx.WriteTo(OutS);
    end;

    [Test]
    procedure Half_TextNode()
    var
        S: Text;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        XmlText.Create(V).AsXmlNode().WriteTo(S);
    end;

    [Test]
    procedure Half_CommentStream()
    var
        El: XmlElement;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        El := XmlElement.Create('a');
        El.Add(XmlComment.Create(V));
        Blob.CreateOutStream(OutS);
        El.WriteTo(OutS);
    end;

    [Test]
    procedure Half_AttributeNamedXmlns()
    var
        El: XmlElement;
        S: Text;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        El := XmlElement.Create('a');
        El.SetAttribute('xmlns', V);
        El.WriteTo(S);
    end;

    [Test]
    procedure Half_StreamWithEncoding()
    var
        Doc: XmlDocument;
        El: XmlElement;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', V));
        Doc.GetRoot(El);
        Blob.CreateOutStream(OutS, TextEncoding::UTF8);
        Doc.WriteTo(OutS);
    end;

    [Test]
    procedure Half_StreamAfterText()
    var
        Doc: XmlDocument;
        El: XmlElement;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', V));
        Doc.GetRoot(El);
        Blob.CreateOutStream(OutS);
        OutS.WriteText('abc');
        Doc.WriteTo(OutS);
    end;

    [Test]
    procedure Half_StreamOpenedTwice()
    var
        Doc: XmlDocument;
        El: XmlElement;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', V));
        Doc.GetRoot(El);
        Blob.CreateOutStream(OutS);
        Blob.CreateOutStream(OutS);
        Doc.WriteTo(OutS);
    end;

    [Test]
    procedure Half_ThenWriteText()
    var
        Doc: XmlDocument;
        El: XmlElement;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', V));
        Doc.GetRoot(El);
        Blob.CreateOutStream(OutS);
        if TryWrite(Doc, OutS) then;
        OutS.WriteText('abc');
    end;

    [Test]
    procedure Half_ThenSameWrite()
    var
        Doc: XmlDocument;
        El: XmlElement;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', V));
        Doc.GetRoot(El);
        Blob.CreateOutStream(OutS);
        if TryWrite(Doc, OutS) then;
        Doc.WriteTo(OutS);
    end;

    [Test]
    procedure Half_ThenOtherXml()
    var
        Doc: XmlDocument;
        El: XmlElement;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', V));
        Doc.GetRoot(El);
        Blob.CreateOutStream(OutS);
        if TryWrite(Doc, OutS) then;
        XmlElement.Create('q').WriteTo(OutS);
    end;

    [Test]
    procedure Half_ThenOtherAttribute()
    var
        Doc: XmlDocument;
        El: XmlElement;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', V));
        Doc.GetRoot(El);
        Blob.CreateOutStream(OutS);
        if TryWrite(Doc, OutS) then;
        XmlAttribute.Create('q', '1').WriteTo(OutS);
    end;

    [Test]
    procedure Half_ThenReopened()
    var
        Doc: XmlDocument;
        El: XmlElement;
        Blob: Codeunit "XFN Blob";
        OutS: OutStream;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', V));
        Doc.GetRoot(El);
        Blob.CreateOutStream(OutS);
        if TryWrite(Doc, OutS) then;
        Blob.CreateOutStream(OutS);
        OutS.WriteText('abc');
    end;

    [Test]
    procedure Half_ThenCopyStream()
    var
        Doc: XmlDocument;
        El: XmlElement;
        Blob: Codeunit "XFN Blob";
        Blob2: Codeunit "XFN Blob";
        OutS: OutStream;
        OutS2: OutStream;
        InS: InStream;
        V: Text;
    begin
        V := 'x' + C(55296) + 'y';
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('a', '', V));
        Doc.GetRoot(El);
        Blob.CreateOutStream(OutS);
        if TryWrite(Doc, OutS) then;
        Blob2.CreateOutStream(OutS2);
        OutS2.WriteText('abc');
        Blob2.CreateInStream(InS);
        CopyStream(OutS, InS);
    end;

    procedure C(Code: Integer): Text
    var
        T: Text[1];
    begin
        T[1] := Code;
        exit(T);
    end;

    [TryFunction]
    procedure TryWrite(Doc: XmlDocument; OutS: OutStream)
    begin
        Doc.WriteTo(OutS);
    end;
}
