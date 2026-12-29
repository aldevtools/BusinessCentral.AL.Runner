table 69860 "Line Break Blob"
{
    fields
    {
        field(1; "Key"; Integer) { }
        field(2; Content; Blob) { }
    }
}

// Notation: @ utf-8 declaration, # declaration without encoding, $ utf-16 declaration, = utf-8 declaration as
// XmlDeclaration.Create writes it; | CR LF, ^ LF, % CR, ~ TAB.
// Result: W no options; K PreserveWhitespace(true); F false on a new value; I true then false. SK, SI and S are the same
// written to an OutStream (without the byte order mark).
codeunit 69860 "Line Break Cells"
{
    Subtype = Test;

    [Test]
    procedure Read_NoLineBreak()
    begin
        Check('@<a/>', 'W=@|<a />;K=@<a />;F=@<a />;I=@|<a />;');
    end;

    [Test]
    procedure Read_CrLf()
    begin
        Check('@|<a/>', 'W=@||<a />;K=@|<a />;F=@|<a />;I=@||<a />;');
    end;

    [Test]
    procedure Read_Lf()
    begin
        Check('@^<a/>', 'W=@||<a />;K=@|<a />;F=@|<a />;I=@||<a />;');
    end;

    [Test]
    procedure Read_TwoLf()
    begin
        Check('@^^<a/>', 'W=@|||<a />;K=@||<a />;F=@||<a />;I=@|||<a />;');
    end;

    [Test]
    procedure Read_Space()
    begin
        Check('@ <a/>', 'W=@| <a />;K=@ <a />;F=@ <a />;I=@| <a />;');
    end;

    [Test]
    procedure Read_Tab()
    begin
        Check('@~<a/>', 'W=@|~<a />;K=@~<a />;F=@~<a />;I=@|~<a />;');
    end;

    [Test]
    procedure Read_CommentAfterLineBreak()
    begin
        Check('@|<!--c-->|<a/>', 'W=@||<!--c-->|<a />;K=@|<!--c-->|<a />;F=@|<!--c-->|<a />;I=@||<!--c-->|<a />;');
    end;

    [Test]
    procedure Read_CommentFirst()
    begin
        Check('@<!--c-->|<a/>', 'W=@|<!--c-->|<a />;K=@<!--c-->|<a />;F=@<!--c-->|<a />;I=@|<!--c-->|<a />;');
    end;

    [Test]
    procedure Read_ProcessingInstructionAfterLineBreak()
    begin
        Check('@|<?p q?>|<a/>', 'W=@||<?p q?>|<a />;K=@|<?p q?>|<a />;F=@|<?p q?>|<a />;I=@||<?p q?>|<a />;');
    end;

    [Test]
    procedure Read_IndentedRoot()
    begin
        Check('@|<a>|  <b>x</b>|</a>', 'W=@||<a>|  <b>x</b>|</a>;K=@|<a>|  <b>x</b>|</a>;F=@|<a>|  <b>x</b>|</a>;I=@||<a>|  <b>x</b>|</a>;');
    end;

    [Test]
    procedure Read_Utf16Declaration()
    begin
        Check('$|<a/>', 'W=$||<a />;K=$|<a />;F=$|<a />;I=$||<a />;');
    end;

    [Test]
    procedure Read_DeclarationWithoutEncoding()
    begin
        Check('#|<a/>', 'W=$|<a />;K=$|<a />;F=$|<a />;I=$|<a />;');
    end;

    [Test]
    procedure Read_NoDeclaration()
    begin
        Check('|<a/>', 'W=$|<a />;K=$|<a />;F=$|<a />;I=$|<a />;');
    end;

    [Test]
    procedure ReadStream_CrLf()
    var
        Buf: Record "Line Break Blob";
        Doc: XmlDocument;
        InS: InStream;
        OutS: OutStream;
    begin
        Buf.Content.CreateOutStream(OutS, TextEncoding::UTF8);
        OutS.WriteText(Source('@|<a/>'));
        Buf.Content.CreateInStream(InS, TextEncoding::UTF8);
        XmlDocument.ReadFrom(InS, Doc);
        Eq('W=@||<a />;K=@|<a />;F=@|<a />;I=@||<a />;', TextForms(Doc));
    end;

    [Test]
    procedure OutStream_CrLf()
    var
        Doc: XmlDocument;
    begin
        XmlDocument.ReadFrom(Source('@|<a/>'), Doc);
        Eq('S=@||<a />;SK=@|<a />;SI=@||<a />;', StreamForms(Doc));
    end;

    [Test]
    procedure OutStream_Space()
    var
        Doc: XmlDocument;
    begin
        XmlDocument.ReadFrom(Source('@ <a/>'), Doc);
        Eq('S=@| <a />;SK=@ <a />;SI=@| <a />;', StreamForms(Doc));
    end;

    [Test]
    procedure NodeWriteTo_Space()
    var
        Doc: XmlDocument;
        Node: XmlNode;
        Written: Text;
    begin
        XmlDocument.ReadFrom(Source('@ <a/>'), Doc);
        Node := Doc.AsXmlNode();
        Node.WriteTo(Written);
        Eq('@| <a />', Show(Written));
    end;

    [Test]
    procedure Built_ExplicitDeclaration_Lf()
    var
        Doc: XmlDocument;
    begin
        NewDoc('utf-8', Char(10), Doc);
        Eq('W==||<a />;K==|<a />;F==|<a />;I==||<a />;', TextForms(Doc));
    end;

    [Test]
    procedure Built_ExplicitDeclaration_Cr()
    var
        Doc: XmlDocument;
    begin
        NewDoc('utf-8', Char(13), Doc);
        Eq('W==||<a />;K==|<a />;F==|<a />;I==||<a />;', TextForms(Doc));
    end;

    [Test]
    procedure Built_ExplicitDeclaration_Space()
    var
        Doc: XmlDocument;
    begin
        NewDoc('utf-8', ' ', Doc);
        Eq('W==| <a />;K== <a />;F== <a />;I==| <a />;', TextForms(Doc));
    end;

    [Test]
    procedure Built_ExplicitDeclaration_EmptyText()
    var
        Doc: XmlDocument;
    begin
        NewDoc('utf-8', '', Doc);
        Eq('W==|<a />;K==<a />;F==<a />;I==|<a />;', TextForms(Doc));
    end;

    [Test]
    procedure Built_ExplicitDeclaration_Utf16()
    var
        Doc: XmlDocument;
        Written: Text;
    begin
        NewDoc('utf-16', Char(10), Doc);
        Doc.WriteTo(Written);
        Eq('<?xml version="1.0" encoding="utf-16" standalone=""?>||<a />', Show(Written));
    end;

    [Test]
    procedure Built_ExplicitDeclaration_EmptyEncoding()
    var
        Doc: XmlDocument;
        Written: Text;
    begin
        NewDoc('', Char(10), Doc);
        Doc.WriteTo(Written);
        Eq('<?xml version="1.0" encoding="" standalone=""?>||<a />', Show(Written));
    end;

    [Test]
    procedure Built_NoDeclaration()
    var
        Doc: XmlDocument;
    begin
        Doc := XmlDocument.Create();
        Doc.Add(XmlText.Create(Char(10)));
        Doc.Add(XmlElement.Create('a'));
        Eq('W=$|<a />;K=$|<a />;F=$|<a />;I=$|<a />;', TextForms(Doc));
    end;

    [Test]
    procedure DocumentAsContent_Space()
    var
        Doc: XmlDocument;
        Holder: XmlElement;
        Nodes: XmlNodeList;
    begin
        XmlDocument.ReadFrom(Source('@ <a/>'), Doc);
        Doc.SelectNodes('/', Nodes);
        Holder := XmlElement.Create('p', '', Nodes);
        Eq(Source('@| <a />'), Holder.InnerText());
    end;

    // Neighbors: shapes next to the changed condition that keep main's answer.

    [Test]
    procedure Neighbor_ReadEmptyEncoding()
    var
        Doc: XmlDocument;
    begin
        if not XmlDocument.ReadFrom(Source('<?xml version="1.0" encoding=""?>|<a/>'), Doc) then
            Error('not read');
        Eq('W=$|<a />;K=$|<a />;F=$|<a />;I=$|<a />;', TextForms(Doc));
    end;

    [Test]
    procedure Neighbor_ElementWriteTo()
    var
        Doc: XmlDocument;
        Root: XmlElement;
        Written: Text;
    begin
        XmlDocument.ReadFrom(Source('@ <a/>'), Doc);
        Doc.GetRoot(Root);
        Root.WriteTo(Written);
        Eq('<a />', Show(Written));
    end;

    [Test]
    procedure Neighbor_InnerXmlOfRoot()
    var
        Doc: XmlDocument;
        Root: XmlElement;
    begin
        XmlDocument.ReadFrom(Source('@ <a><b/></a>'), Doc);
        Doc.GetRoot(Root);
        Eq('<b />', Show(Root.InnerXml()));
    end;

    [Test]
    procedure Read_CopiedVariable()
    var
        Doc: XmlDocument;
        Copy: XmlDocument;
    begin
        XmlDocument.ReadFrom(Source('@ <a/>'), Doc);
        Copy := Doc;
        Eq('W=@| <a />;K=@ <a />;F=@ <a />;I=@| <a />;', TextForms(Copy));
    end;

    [Test]
    procedure Moved_Lf()
    begin
        Eq('W=$||<a />;K=$|<a />;', Moved('@^<a/>', '$<b/>'));
    end;

    [Test]
    procedure Moved_Space()
    begin
        Eq('W=$| <a />;K=$ <a />;', Moved('@ <a/>', '$<b/>'));
    end;

    [Test]
    procedure Moved_IntoNoDeclaration_Space()
    begin
        Eq('W=$| <a />;K=$ <a />;', Moved(' <a/>', '$<b/>'));
    end;

    [Test]
    procedure Moved_WithoutEncoding()
    begin
        Eq('W=$|<a />;K=$|<a />;', Moved('@^<a/>', '#<b/>'));
    end;

    [Test]
    procedure Changed_Utf16_Space()
    begin
        Eq('W=$| <a />;K=$ <a />;', Changed('@ <a/>', 'utf-16'));
    end;

    [Test]
    procedure Changed_AddedEncoding_Lf()
    begin
        Eq('W=@||<a />;K=@|<a />;', Changed('#^<a/>', 'utf-8'));
    end;

    // A leading line feed that AL wrote itself.
    [Test]
    procedure AddedLf_TextValueSet()
    var
        Doc: XmlDocument;
    begin
        XmlDocument.ReadFrom(Source('@ <a/>'), Doc);
        SetFirstText(Doc, Char(10));
        Eq('W=@||<a />;K=@|<a />;', TwoForms(Doc));
        XmlDocument.ReadFrom(Source('@|<a/>'), Doc);
        SetFirstText(Doc, Char(10));
        Eq('W=@||<a />;K=@|<a />;', TwoForms(Doc));
    end;

    [Test]
    procedure AddedLf_ThenEncodingChanged()
    var
        Doc: XmlDocument;
        Declaration: XmlDeclaration;
    begin
        XmlDocument.ReadFrom(Source('@ <a/>'), Doc);
        SetFirstText(Doc, Char(10));
        Doc.GetDeclaration(Declaration);
        Declaration.Encoding('utf-16');
        Eq('W=$||<a />;K=$|<a />;', TwoForms(Doc));
    end;

    [Test]
    procedure AddedLf_AfterRootRemoved()
    var
        Doc: XmlDocument;
        Root: XmlElement;
    begin
        LoadRoot('@<a/>', Doc, Root);
        Root.Remove();
        Doc.Add(XmlText.Create(Char(10)));
        Doc.Add(XmlElement.Create('a'));
        Eq('W=@||<a />;K=@|<a />;', TwoForms(Doc));
    end;

    [Test]
    procedure AddedLf_NewDocumentReadDeclaration()
    var
        Doc: XmlDocument;
        Other: XmlDocument;
        Declaration: XmlDeclaration;
    begin
        XmlDocument.ReadFrom(Source('@<b/>'), Other);
        Other.GetDeclaration(Declaration);
        Doc := XmlDocument.Create();
        Doc.SetDeclaration(Declaration);
        Doc.Add(XmlText.Create(Char(10)));
        Doc.Add(XmlElement.Create('a'));
        Eq('W=@||<a />;K=@|<a />;', TwoForms(Doc));
    end;

    [Test]
    procedure AddedLf_CommentBeforeItRemoved()
    var
        Doc: XmlDocument;
        Nodes: XmlNodeList;
        Node: XmlNode;
    begin
        XmlDocument.ReadFrom(Source('@<!--c-->^<a/>'), Doc);
        Nodes := Doc.GetChildNodes();
        Nodes.Get(1, Node);
        Node.Remove();
        Eq('W=@||<a />;K=@|<a />;', TwoForms(Doc));
    end;

    local procedure SetFirstText(var Doc: XmlDocument; NewValue: Text)
    var
        Nodes: XmlNodeList;
        Node: XmlNode;
        First: XmlText;
    begin
        Nodes := Doc.GetChildNodes();
        Nodes.Get(1, Node);
        First := Node.AsXmlText();
        First.Value(NewValue);
    end;

    // BC writes `encoding=""` for an Encoding that AL set to ''; the runner does not, as on main.
    [Test]
    procedure Changed_EmptyEncoding_Lf()
    begin
        Eq('W=<?xml version="1.0" encoding=""?>||<a />;K=<?xml version="1.0" encoding=""?>|<a />;', Changed('@^<a/>', ''));
    end;

    // BC raises for a disallowed character; the runner writes the text, as on main.
    [Test]
    procedure Disallowed_KeptWhitespace_Lf()
    var
        Doc: XmlDocument;
        Root: XmlElement;
        Keep: XmlWriteOptions;
        Written: Text;
    begin
        XmlDocument.ReadFrom(Source('@^<a/>'), Doc);
        Doc.GetRoot(Root);
        Root.Add(XmlText.Create(Char(1)));
        Keep.PreserveWhitespace(true);
        Doc.WriteTo(Keep, Written);
        Eq('@||<a></a>', Show(Written).Replace(Char(1), ''));
    end;

    // The same character in a value an element holds: an attribute, a namespace declaration, the element's namespace.
    // Each write is what main writes.
    [Test]
    procedure Disallowed_Attribute_KeptWhitespace_Lf()
    var
        Doc: XmlDocument;
        Root: XmlElement;
    begin
        LoadRoot('@^<a/>', Doc, Root);
        Root.SetAttribute('x', Char(1));
        Eq('@||<a x="" />', Stripped(Doc, true));
    end;

    [Test]
    procedure Disallowed_Attribute_Indented_Space()
    var
        Doc: XmlDocument;
        Root: XmlElement;
    begin
        LoadRoot('@ <a/>', Doc, Root);
        Root.SetAttribute('x', Char(1));
        Eq('@ <a x="" />', Stripped(Doc, false));
    end;

    [Test]
    procedure Disallowed_NamespaceDeclaration_KeptWhitespace_Lf()
    var
        Doc: XmlDocument;
        Root: XmlElement;
    begin
        LoadRoot('@^<a/>', Doc, Root);
        Root.Add(XmlAttribute.CreateNamespaceDeclaration('p', Char(1)));
        Eq('@||<a xmlns:p="" />', Stripped(Doc, true));
    end;

    [Test]
    procedure Disallowed_ElementNamespace_KeptWhitespace_Lf()
    var
        Doc: XmlDocument;
        Root: XmlElement;
    begin
        LoadRoot('@^<a/>', Doc, Root);
        Root.Add(XmlElement.Create('c', Char(1)));
        Eq('@||<a><c xmlns="" /></a>', Stripped(Doc, true));
    end;

    // A document type's system identifier and a declaration value are texts no element holds.
    [Test]
    procedure Disallowed_DocTypeSystem_KeptWhitespace_Lf()
    var
        Doc: XmlDocument;
        Root: XmlElement;
    begin
        LoadRoot('@^<a/>', Doc, Root);
        Root.AddBeforeSelf(XmlDocumentType.Create('a', '', Char(1), ''));
        Eq('@||<!DOCTYPE a PUBLIC "" ""[]><a />', Stripped(Doc, true));
    end;

    [Test]
    procedure Disallowed_DocTypeSystem_Indented_Space()
    var
        Doc: XmlDocument;
        Root: XmlElement;
    begin
        LoadRoot('@ <a/>', Doc, Root);
        Root.AddBeforeSelf(XmlDocumentType.Create('a', '', Char(1), ''));
        Eq('@ <!DOCTYPE a PUBLIC "" ""[]>|<a />', Stripped(Doc, false));
    end;

    [Test]
    procedure Disallowed_DeclarationVersion_Indented_Space()
    var
        Doc: XmlDocument;
        Root: XmlElement;
    begin
        LoadRoot('@ <a/>', Doc, Root);
        Doc.SetDeclaration(XmlDeclaration.Create('1.0' + Char(1), 'utf-8', ''));
        Eq('<?xml version="1.0" encoding="utf-8" standalone=""?>| <a />', Stripped(Doc, false));
    end;

    [Test]
    procedure Disallowed_DeclarationEncoding_Indented_Space()
    var
        Doc: XmlDocument;
        Root: XmlElement;
    begin
        LoadRoot('@ <a/>', Doc, Root);
        Doc.SetDeclaration(XmlDeclaration.Create('1.0', 'utf-8' + Char(1), ''));
        Eq('<?xml version="1.0" encoding="utf-8" standalone=""?>| <a />', Stripped(Doc, false));
    end;

    [Test]
    procedure Disallowed_DeclarationStandalone_Indented_Space()
    var
        Doc: XmlDocument;
        Root: XmlElement;
    begin
        LoadRoot('@ <a/>', Doc, Root);
        Doc.SetDeclaration(XmlDeclaration.Create('1.0', 'utf-8', Format(Char(1))));
        Eq('<?xml version="1.0" encoding="utf-8" standalone=""?>| <a />', Stripped(Doc, false));
    end;

    [Test]
    procedure Disallowed_DeclarationVersion_KeptWhitespace_Lf()
    var
        Doc: XmlDocument;
        Root: XmlElement;
    begin
        LoadRoot('@^<a/>', Doc, Root);
        Doc.SetDeclaration(XmlDeclaration.Create('1.0' + Char(1), 'utf-8', ''));
        Eq('<?xml version="1.0" encoding="utf-8" standalone=""?>|<a />', Stripped(Doc, true));
    end;

    [Test]
    procedure Disallowed_DeclarationStandalone_Stream_Space()
    var
        Doc: XmlDocument;
        Root: XmlElement;
    begin
        LoadRoot('@ <a/>', Doc, Root);
        Doc.SetDeclaration(XmlDeclaration.Create('1.0', 'utf-8', Char(1)));
        Eq('S=<?xml version="1.0" encoding="utf-8" standalone=""?>| <a />;SK=<?xml version="1.0" encoding="utf-8" standalone=""?> <a />;SI=<?xml version="1.0" encoding="utf-8" standalone=""?>| <a />;', StreamForms(Doc).Replace(Format(Char(1)), ''));
    end;

    [Test]
    procedure Disallowed_ReadVersion_Indented_Space()
    var
        Doc: XmlDocument;
        Declaration: XmlDeclaration;
        Root: XmlElement;
    begin
        LoadRoot('@ <a/>', Doc, Root);
        Doc.GetDeclaration(Declaration);
        Declaration.Version('1.0' + Char(1));
        Eq('<?xml version="1.0" encoding="utf-8"?>| <a />', Stripped(Doc, false));
    end;

    [Test]
    procedure Disallowed_ReadVersion_KeptWhitespace_Lf()
    var
        Doc: XmlDocument;
        Declaration: XmlDeclaration;
        Root: XmlElement;
    begin
        LoadRoot('@^<a/>', Doc, Root);
        Doc.GetDeclaration(Declaration);
        Declaration.Version('1.0' + Char(1));
        Eq('<?xml version="1.0" encoding="utf-8"?>|<a />', Stripped(Doc, true));
    end;

    // BC raises here (a character XML does not allow in an element); the runner keeps the older answer.
    [Test]
    procedure Disallowed_DeclarationVersion_AndText_Indented_Space()
    var
        Doc: XmlDocument;
        Root: XmlElement;
    begin
        LoadRoot('@ <a/>', Doc, Root);
        Root.Add(XmlText.Create(Char(1)));
        Doc.SetDeclaration(XmlDeclaration.Create('1.0' + Char(1), 'utf-8', ''));
        Eq('<?xml version="1.0" encoding="utf-8" standalone=""?> <a></a>', Stripped(Doc, false));
    end;

    local procedure LoadRoot(Code: Text; var Doc: XmlDocument; var Root: XmlElement)
    begin
        XmlDocument.ReadFrom(Source(Code), Doc);
        Doc.GetRoot(Root);
    end;

    // Written with PreserveWhitespace(true), or indented with true and then false, without the disallowed character.
    local procedure Stripped(Doc: XmlDocument; KeepWhitespace: Boolean): Text
    var
        Options: XmlWriteOptions;
        Written: Text;
    begin
        Options.PreserveWhitespace(true);
        if not KeepWhitespace then
            Options.PreserveWhitespace(false);
        Doc.WriteTo(Options, Written);
        exit(Show(Written).Replace(Char(1), ''));
    end;

    local procedure Moved(Target: Text; Origin: Text): Text
    var
        Doc: XmlDocument;
        Other: XmlDocument;
        Declaration: XmlDeclaration;
    begin
        XmlDocument.ReadFrom(Source(Target), Doc);
        XmlDocument.ReadFrom(Source(Origin), Other);
        Other.GetDeclaration(Declaration);
        Doc.SetDeclaration(Declaration);
        exit(TwoForms(Doc));
    end;

    local procedure Changed(Code: Text; Encoding: Text): Text
    var
        Doc: XmlDocument;
        Declaration: XmlDeclaration;
    begin
        XmlDocument.ReadFrom(Source(Code), Doc);
        Doc.GetDeclaration(Declaration);
        Declaration.Encoding(Encoding);
        exit(TwoForms(Doc));
    end;

    local procedure TwoForms(Doc: XmlDocument): Text
    var
        Keep: XmlWriteOptions;
        Written: Text;
        Result: Text;
    begin
        Keep.PreserveWhitespace(true);
        Doc.WriteTo(Written);
        Result := 'W=' + Show(Written) + ';';
        Doc.WriteTo(Keep, Written);
        Result += 'K=' + Show(Written) + ';';
        exit(Result);
    end;

    local procedure Check(Code: Text; Expected: Text)
    var
        Doc: XmlDocument;
    begin
        XmlDocument.ReadFrom(Source(Code), Doc);
        Eq(Expected, TextForms(Doc));
    end;

    local procedure Eq(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('got %1', Actual);
    end;

    local procedure NewDoc(Encoding: Text; First: Text; var Doc: XmlDocument)
    begin
        Doc := XmlDocument.Create();
        Doc.SetDeclaration(XmlDeclaration.Create('1.0', Encoding, ''));
        Doc.Add(XmlText.Create(First));
        Doc.Add(XmlElement.Create('a'));
    end;

    local procedure Char(Code: Integer): Text
    var
        C: Text[1];
    begin
        C[1] := Code;
        exit(C);
    end;

    local procedure Source(Code: Text): Text
    begin
        Code := Code.Replace('@', '<?xml version="1.0" encoding="utf-8"?>');
        Code := Code.Replace('#', '<?xml version="1.0"?>');
        Code := Code.Replace('$', '<?xml version="1.0" encoding="utf-16"?>');
        Code := Code.Replace('|', Char(13) + Char(10));
        Code := Code.Replace('^', Char(10));
        Code := Code.Replace('~', Char(9));
        exit(Code);
    end;

    local procedure Show(Value: Text): Text
    begin
        Value := Value.Replace('<?xml version="1.0" encoding="utf-8"?>', '@');
        Value := Value.Replace('<?xml version="1.0" encoding="utf-16"?>', '$');
        Value := Value.Replace('<?xml version="1.0" encoding="utf-8" standalone=""?>', '=');
        Value := Value.Replace(Char(13) + Char(10), '|');
        Value := Value.Replace(Char(10), '^');
        Value := Value.Replace(Char(13), '%');
        Value := Value.Replace(Char(9), '~');
        exit(Value);
    end;

    local procedure TextForms(Doc: XmlDocument): Text
    var
        Keep: XmlWriteOptions;
        FreshFalse: XmlWriteOptions;
        Again: XmlWriteOptions;
        Written: Text;
        Result: Text;
    begin
        Keep.PreserveWhitespace(true);
        FreshFalse.PreserveWhitespace(false);
        Again.PreserveWhitespace(true);
        Again.PreserveWhitespace(false);
        Doc.WriteTo(Written);
        Result := 'W=' + Show(Written) + ';';
        Doc.WriteTo(Keep, Written);
        Result += 'K=' + Show(Written) + ';';
        Doc.WriteTo(FreshFalse, Written);
        Result += 'F=' + Show(Written) + ';';
        Doc.WriteTo(Again, Written);
        Result += 'I=' + Show(Written) + ';';
        exit(Result);
    end;

    local procedure StreamForms(Doc: XmlDocument): Text
    var
        Keep: XmlWriteOptions;
        Again: XmlWriteOptions;
        Buf: array[3] of Record "Line Break Blob";
        OutS: OutStream;
        Result: Text;
    begin
        Keep.PreserveWhitespace(true);
        Again.PreserveWhitespace(true);
        Again.PreserveWhitespace(false);
        Buf[1].Content.CreateOutStream(OutS);
        Doc.WriteTo(OutS);
        Result := 'S=' + Bytes(Buf[1]) + ';';
        Buf[2].Content.CreateOutStream(OutS);
        Doc.WriteTo(Keep, OutS);
        Result += 'SK=' + Bytes(Buf[2]) + ';';
        Buf[3].Content.CreateOutStream(OutS);
        Doc.WriteTo(Again, OutS);
        Result += 'SI=' + Bytes(Buf[3]) + ';';
        exit(Result);
    end;

    // The ASCII bytes, so that CR and LF are seen as written and the byte order mark is left out.
    local procedure Bytes(var Buf: Record "Line Break Blob"): Text
    var
        InS: InStream;
        B: Byte;
        N: Integer;
        Result: Text;
    begin
        Buf.Content.CreateInStream(InS);
        while not InS.EOS() do begin
            InS.Read(B);
            N := B;
            if N <= 127 then
                Result += Char(N);
        end;
        exit(Show(Result));
    end;
}
