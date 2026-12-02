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
    [Test] procedure Invalid_AttributeAloneWriteTo() var A: XmlAttribute; S: Text; begin A := XmlAttribute.Create('a', Ctl()); A.WriteTo(S); end;
    [Test] procedure Invalid_CDataAloneWriteTo() var C: XmlCData; S: Text; begin C := XmlCData.Create(Ctl()); C.WriteTo(S); end;
    [Test] procedure Invalid_CommentAloneWriteTo() var C: XmlComment; S: Text; begin C := XmlComment.Create(Ctl()); C.WriteTo(S); end;
    [Test] procedure Invalid_PIAloneWriteTo() var P: XmlProcessingInstruction; S: Text; begin P := XmlProcessingInstruction.Create('t', Ctl()); P.WriteTo(S); end;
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
    [Test] procedure AttrGet_OneAttr_Out_Statement() var A: XmlAttributeCollection; X: XmlAttribute; E: XmlElement; begin E := XmlElement.Create('r'); E.SetAttribute('a', '1'); A := E.Attributes(); asserterror A.Get(3, X); end;
}

table 50202 "NXI Blob" { fields { field(1; Id; Integer) { } field(2; B; Blob) { } } keys { key(PK; Id) { Clustered = true; } } }
