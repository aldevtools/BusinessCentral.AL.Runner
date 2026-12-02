// Neighbors of the XML invalid characters and XmlNodeList.Get / XmlAttributeCollection.Get out of range (al-runner issues 10038, 10044).
// Half of a surrogate pair: main's path exactly (Create refuses it, al-runner issue 10071).
codeunit 50200 "NXI Lone Half"
{
    Subtype = Test;

    local procedure Lone(): Text
    var
        C: Text[1];
    begin
        C[1] := 55296;
        exit('x' + C + 'y');
    end;

    local procedure DocOf(E: XmlElement) D: XmlDocument
    begin
        D := XmlDocument.Create();
        D.Add(E);
    end;

    [Test] procedure LoneHalf_ElementCreate_ReadBack() var E: XmlElement; begin E := XmlElement.Create('r', '', Lone()); if E.InnerText() <> Lone() then Error('x'); end;
    [Test] procedure LoneHalf_TextCreate_ReadBack() var T: XmlText; begin T := XmlText.Create(Lone()); if T.Value() <> Lone() then Error('x'); end;
    [Test] procedure LoneHalf_AttributeCreate_ReadBack() var A: XmlAttribute; begin A := XmlAttribute.Create('a', Lone()); if A.Value() <> Lone() then Error('x'); end;
    [Test] procedure LoneHalf_CDataCreate_ReadBack() var C: XmlCData; begin C := XmlCData.Create(Lone()); if C.Value() <> Lone() then Error('x'); end;
    [Test] procedure LoneHalf_CommentCreate_ReadBack() var C: XmlComment; begin C := XmlComment.Create(Lone()); if C.Value() <> Lone() then Error('x'); end;
    [Test] procedure LoneHalf_PICreate_ReadBack() var P: XmlProcessingInstruction; begin P := XmlProcessingInstruction.Create('t', Lone()); if P.GetData() <> Lone() then Error('x'); end;
    [Test] procedure LoneHalf_SetAttribute() var E: XmlElement; begin E := XmlElement.Create('r'); E.SetAttribute('a', Lone()); end;
    [Test] procedure LoneHalf_DocumentWriteTo() var E: XmlElement; D: XmlDocument; S: Text; begin E := XmlElement.Create('r', '', Lone()); D := DocOf(E); asserterror D.WriteTo(S); end;
    [Test] procedure LoneHalf_ReadFromText() var D: XmlDocument; begin if XmlDocument.ReadFrom('<r>' + Lone() + '</r>', D) then; end;
}

// Other invalid characters: Create accepts, WriteTo raises.
codeunit 50203 "NXI Invalid Chars"
{
    Subtype = Test;

    local procedure Ctl(): Text
    var
        C: Text[1];
    begin
        C[1] := 2;
        exit('x' + C + 'y');
    end;

    local procedure DocOf(E: XmlElement) D: XmlDocument
    begin
        D := XmlDocument.Create();
        D.Add(E);
    end;

    [Test] procedure Invalid_ElementWriteToText() var E: XmlElement; S: Text; begin E := XmlElement.Create('r', '', Ctl()); asserterror E.WriteTo(S); end;
    [Test] procedure Invalid_DocumentWriteToText() var D: XmlDocument; S: Text; begin D := DocOf(XmlElement.Create('r', '', Ctl())); asserterror D.WriteTo(S); end;
    [Test] procedure Invalid_DocumentWriteToOutStream() var D: XmlDocument; T: Record "NXI Blob"; O: OutStream; begin D := DocOf(XmlElement.Create('r', '', Ctl())); T.B.CreateOutStream(O); asserterror D.WriteTo(O); end;
    [Test] procedure Invalid_TextNodeWriteTo() var T: XmlText; S: Text; begin T := XmlText.Create(Ctl()); asserterror T.WriteTo(S); end;
    [Test] procedure Invalid_AttributeValueInElementWriteTo() var E: XmlElement; S: Text; begin E := XmlElement.Create('r'); E.SetAttribute('a', Ctl()); asserterror E.WriteTo(S); end;
    [Test] procedure Invalid_AttributeAloneWriteTo() var A: XmlAttribute; S: Text; begin A := XmlAttribute.Create('a', Ctl()); asserterror A.WriteTo(S); end;
    [Test] procedure Invalid_CDataAloneWriteTo() var C: XmlCData; S: Text; begin C := XmlCData.Create(Ctl()); asserterror C.WriteTo(S); end;
    [Test] procedure Invalid_CommentAloneWriteTo() var C: XmlComment; S: Text; begin C := XmlComment.Create(Ctl()); asserterror C.WriteTo(S); end;
    [Test] procedure Invalid_PIAloneWriteTo() var P: XmlProcessingInstruction; S: Text; begin P := XmlProcessingInstruction.Create('t', Ctl()); asserterror P.WriteTo(S); end;
    [Test] procedure Invalid_NamespaceUriWriteTo() var E: XmlElement; S: Text; begin E := XmlElement.Create('a', 'urn:' + Ctl(), 'xy'); asserterror E.WriteTo(S); end;
    [Test] procedure Invalid_DocWithDeclWriteTo() var D: XmlDocument; S: Text; begin D := DocOf(XmlElement.Create('r', '', Ctl())); D.SetDeclaration(XmlDeclaration.Create('1.0', 'utf-8', 'yes')); asserterror D.WriteTo(S); end;
    [Test] procedure Invalid_TextNodeWriteToOutStream() var X: XmlText; T: Record "NXI Blob"; O: OutStream; begin X := XmlText.Create(Ctl()); T.B.CreateOutStream(O); asserterror X.WriteTo(O); end;
    [Test] procedure Invalid_NodeWriteToOutStream() var N: XmlNode; T: Record "NXI Blob"; O: OutStream; begin N := XmlElement.Create('r', '', Ctl()).AsXmlNode(); T.B.CreateOutStream(O); asserterror N.WriteTo(O); end;
    [Test] procedure Invalid_ReadFromComment() var D: XmlDocument; begin if XmlDocument.ReadFrom('<r><!--' + Ctl() + '--></r>', D) then Error('read'); end;
    [Test] procedure Invalid_WriteToWithOptions() var E: XmlElement; O: XmlWriteOptions; S: Text; begin E := XmlElement.Create('r', '', Ctl()); O.PreserveWhitespace(true); E.WriteTo(O, S); end;
    [Test] procedure Invalid_InnerXml() var E: XmlElement; S: Text; begin E := XmlElement.Create('r', '', Ctl()); S := E.InnerXml(); end;
    [Test] procedure Invalid_ReadFromText() var D: XmlDocument; begin if XmlDocument.ReadFrom('<r>' + Ctl() + '</r>', D) then Error('read'); end;
    [Test] procedure Invalid_ReadFromTextAttribute() var D: XmlDocument; begin if XmlDocument.ReadFrom('<r a="' + Ctl() + '"/>', D) then Error('read'); end;
    [Test] procedure Invalid_ReadFromInStream() var D: XmlDocument; T: Record "NXI Blob"; O: OutStream; I: InStream; begin T.B.CreateOutStream(O, TextEncoding::UTF8); O.WriteText('<r>' + Ctl() + '</r>'); T.B.CreateInStream(I, TextEncoding::UTF8); if XmlDocument.ReadFrom(I, D) then Error('read'); end;
    [Test] procedure Invalid_ElementName() var E: XmlElement; begin E := XmlElement.Create('a' + Ctl()); end;
    [Test] procedure ValidChars_WriteTo() var E: XmlElement; S: Text; begin E := XmlElement.Create('r', '', 'a b' + '    '); E.WriteTo(S); end;
}

// Out of range Get on the lists and collections the corpus PR 1856 measures.
codeunit 50204 "NXI List Get"
{
    Subtype = Test;

    local procedure DocOf(E: XmlElement) D: XmlDocument
    begin
        D := XmlDocument.Create();
        D.Add(E);
    end;

    local procedure Tree() D: XmlDocument
    var
        R: XmlElement;
    begin
        R := XmlElement.Create('r');
        R.Add(XmlElement.Create('a'));
        R.Add(XmlElement.Create('b'));
        R.Add(XmlElement.Create('c'));
        R.SetAttribute('x', '1');
        R.SetAttribute('y', '2');
        D := DocOf(R);
    end;

    [Test] procedure ListGet_ChildElements_Out_Statement() var D: XmlDocument; R: XmlElement; L: XmlNodeList; N: XmlNode; begin D := Tree(); D.GetRoot(R); L := R.GetChildElements(); asserterror L.Get(4, N); end;
    [Test] procedure ListGet_ChildElements_Zero_Statement() var D: XmlDocument; R: XmlElement; L: XmlNodeList; N: XmlNode; begin D := Tree(); D.GetRoot(R); L := R.GetChildElements(); asserterror L.Get(0, N); end;
    [Test] procedure ListGet_SelectNodes_NoMatch_Statement() var D: XmlDocument; R: XmlElement; L: XmlNodeList; N: XmlNode; begin D := Tree(); D.GetRoot(R); R.SelectNodes('/zzz', L); asserterror L.Get(1, N); end;
    [Test] procedure AttrGet_TwoAttrs_Out_Statement() var D: XmlDocument; R: XmlElement; A: XmlAttributeCollection; X: XmlAttribute; begin D := Tree(); D.GetRoot(R); A := R.Attributes(); asserterror A.Get(3, X); end;
    [Test] procedure AttrGet_OneAttr_Out_Statement() var A: XmlAttributeCollection; X: XmlAttribute; E: XmlElement; begin E := XmlElement.Create('r'); E.SetAttribute('a', '1'); A := E.Attributes(); asserterror A.Get(3, X); end;
    [Test] procedure ListGet_DocChildNodes_Empty_Statement() var D: XmlDocument; L: XmlNodeList; N: XmlNode; begin D := XmlDocument.Create(); L := D.GetChildNodes(); asserterror L.Get(1, N); end;
    [Test] procedure AttrGet_NoAttrs_Out_Statement() var A: XmlAttributeCollection; X: XmlAttribute; E: XmlElement; begin E := XmlElement.Create('r'); A := E.Attributes(); asserterror A.Get(1, X); end;
}

// Get in range and the Boolean form: no error on main or head.
codeunit 50206 "NXI List Get Main"
{
    Subtype = Test;

    local procedure DocOf(E: XmlElement) D: XmlDocument
    begin
        D := XmlDocument.Create();
        D.Add(E);
    end;

    local procedure Tree() D: XmlDocument
    var
        R: XmlElement;
    begin
        R := XmlElement.Create('r');
        R.Add(XmlElement.Create('a'));
        R.Add(XmlElement.Create('b'));
        R.Add(XmlElement.Create('c'));
        R.SetAttribute('x', '1');
        R.SetAttribute('y', '2');
        D := DocOf(R);
    end;

    [Test] procedure ListGet_Boolean_Out() var D: XmlDocument; R: XmlElement; L: XmlNodeList; N: XmlNode; begin D := Tree(); D.GetRoot(R); L := R.GetChildElements(); if L.Get(9, N) then Error('got'); end;
    [Test] procedure ListGet_InRange() var D: XmlDocument; R: XmlElement; L: XmlNodeList; N: XmlNode; begin D := Tree(); D.GetRoot(R); L := R.GetChildElements(); L.Get(2, N); end;
    [Test] procedure AttrGet_Boolean_Out() var A: XmlAttributeCollection; X: XmlAttribute; E: XmlElement; begin E := XmlElement.Create('r'); E.SetAttribute('a', '1'); E.SetAttribute('b', '2'); A := E.Attributes(); if A.Get(3, X) then Error('got'); end;
}

// Out of range Get on shapes no cell measures: refused.
codeunit 50205 "NXI List Get Refused"
{
    Subtype = Test;

    local procedure DocOf(E: XmlElement) D: XmlDocument
    begin
        D := XmlDocument.Create();
        D.Add(E);
    end;

    local procedure Tree() D: XmlDocument
    var
        R: XmlElement;
    begin
        R := XmlElement.Create('r');
        R.Add(XmlElement.Create('a'));
        R.Add(XmlElement.Create('b'));
        R.Add(XmlElement.Create('c'));
        R.SetAttribute('x', '1');
        R.SetAttribute('y', '2');
        D := DocOf(R);
    end;

    [Test] procedure ListGet_ChildElementsNamed_Out_Statement() var D: XmlDocument; R: XmlElement; L: XmlNodeList; N: XmlNode; begin D := Tree(); D.GetRoot(R); L := R.GetChildElements('a'); asserterror L.Get(5, N); end;
    [Test] procedure ListGet_ChildNodes_Out_Statement() var D: XmlDocument; R: XmlElement; L: XmlNodeList; N: XmlNode; begin D := Tree(); D.GetRoot(R); L := R.GetChildNodes(); asserterror L.Get(9, N); end;
    [Test] procedure ListGet_Descendants_Out_Statement() var D: XmlDocument; R: XmlElement; L: XmlNodeList; N: XmlNode; begin D := Tree(); D.GetRoot(R); L := R.GetDescendantElements(); asserterror L.Get(9, N); end;
}

// Invalid characters where corpus PR 1856 did not measure the result or the stream after it: main's result.
codeunit 50207 "NXI Invalid Chars Main"
{
    Subtype = Test;

    local procedure Ctl(): Text
    var
        C: Text[1];
    begin
        C[1] := 2;
        exit('x' + C + 'y');
    end;

    local procedure DocOf(E: XmlElement) D: XmlDocument
    begin
        D := XmlDocument.Create();
        D.Add(E);
    end;

    [Test] procedure OutStream_CDataAlone() var C: XmlCData; T: Record "NXI Blob"; O: OutStream; begin C := XmlCData.Create(Ctl()); T.B.CreateOutStream(O); C.WriteTo(O); end;
    [Test] procedure OutStream_PIAlone() var P: XmlProcessingInstruction; T: Record "NXI Blob"; O: OutStream; begin P := XmlProcessingInstruction.Create('t', Ctl()); T.B.CreateOutStream(O); P.WriteTo(O); end;
    [Test] procedure OutStream_AttributeAlone() var A: XmlAttribute; T: Record "NXI Blob"; O: OutStream; begin A := XmlAttribute.Create('a', Ctl()); T.B.CreateOutStream(O); A.WriteTo(O); end;
    [Test] procedure OutStream_DocCharInAttributeValue() var E: XmlElement; T: Record "NXI Blob"; O: OutStream; begin E := XmlElement.Create('r'); E.SetAttribute('a', Ctl()); T.B.CreateOutStream(O); DocOf(E).WriteTo(O); end;
    [Test] procedure OutStream_DocCharInComment() var E: XmlElement; T: Record "NXI Blob"; O: OutStream; begin E := XmlElement.Create('r'); E.Add(XmlComment.Create(Ctl())); T.B.CreateOutStream(O); DocOf(E).WriteTo(O); end;
    [Test] procedure OutStream_TextIntoWrittenStream() var X: XmlText; T: Record "NXI Blob"; O: OutStream; begin X := XmlText.Create('ok'); T.B.CreateOutStream(O); O.WriteText('abc'); X.WriteTo(O); end;
    [Test] procedure ReadFrom_Utf16InStream() var D: XmlDocument; T: Record "NXI Blob"; O: OutStream; I: InStream; begin T.B.CreateOutStream(O, TextEncoding::UTF16); O.WriteText('<r>' + Ctl() + '</r>'); T.B.CreateInStream(I, TextEncoding::UTF16); if not XmlDocument.ReadFrom(I, D) then Error('not read'); end;
    [Test] procedure OutStream_WithOptions() var E: XmlElement; W: XmlWriteOptions; T: Record "NXI Blob"; O: OutStream; begin E := XmlElement.Create('r', '', Ctl()); W.PreserveWhitespace(true); T.B.CreateOutStream(O); E.WriteTo(W, O); end;
}

// Out of range Get on more shapes no cell measures: refused.
codeunit 50208 "NXI List Get Refused 2"
{
    Subtype = Test;

    [Test] procedure ListGet_DocChildElements_Out_Statement() var D: XmlDocument; L: XmlNodeList; N: XmlNode; begin XmlDocument.ReadFrom('<r/>', D); L := D.GetChildElements(); asserterror L.Get(2, N); end;
    [Test] procedure ListGet_DocDescendants_Out_Statement() var D: XmlDocument; L: XmlNodeList; N: XmlNode; begin XmlDocument.ReadFrom('<r><a/></r>', D); L := D.GetDescendantElements(); asserterror L.Get(3, N); end;
    [Test] procedure ListGet_ChildNodesFour_Out_Statement() var D: XmlDocument; R: XmlElement; L: XmlNodeList; N: XmlNode; begin XmlDocument.ReadFrom('<r><a/><b/><c/><d/></r>', D); D.GetRoot(R); L := R.GetChildNodes(); asserterror L.Get(5, N); end;
    [Test] procedure ListGet_ElementSelectNodesNs_Out_Statement() var D: XmlDocument; R: XmlElement; M: XmlNamespaceManager; L: XmlNodeList; N: XmlNode; begin XmlDocument.ReadFrom('<r><a/></r>', D); D.GetRoot(R); M.NameTable(D.NameTable()); R.SelectNodes('a', M, L); asserterror L.Get(2, N); end;
    [Test] procedure AttrGet_FourAttrs_Out_Statement() var A: XmlAttributeCollection; X: XmlAttribute; E: XmlElement; begin E := XmlElement.Create('r'); E.SetAttribute('a', '1'); E.SetAttribute('b', '2'); E.SetAttribute('c', '3'); E.SetAttribute('d', '4'); A := E.Attributes(); asserterror A.Get(5, X); end;
}

// Names with a character XML does not allow: main's result (corpus PR 1856 measured the error, not yet served).
codeunit 50209 "NXI Names Main"
{
    Subtype = Test;

    local procedure Ctl(): Text
    var
        C: Text[1];
    begin
        C[1] := 2;
        exit('x' + C + 'y');
    end;

    [Test] procedure Name_AttributeName() var E: XmlElement; begin E := XmlElement.Create('r'); E.SetAttribute('a' + Ctl(), 'v'); end;
    [Test] procedure Name_PITarget() var P: XmlProcessingInstruction; begin P := XmlProcessingInstruction.Create('t' + Ctl(), 'd'); end;
    [Test] procedure Name_ReadFromElementName() var D: XmlDocument; begin if XmlDocument.ReadFrom('<a' + Ctl() + '/>', D) then Error('read'); end;
    [Test] procedure Name_ReadFromAttributeName() var D: XmlDocument; begin if XmlDocument.ReadFrom('<a b' + Ctl() + '="1"/>', D) then Error('read'); end;
}

table 50202 "NXI Blob" { fields { field(1; Id; Integer) { } field(2; B; Blob) { } } keys { key(PK; Id) { Clustered = true; } } }
