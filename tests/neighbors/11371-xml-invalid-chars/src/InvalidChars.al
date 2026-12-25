// Issue 11371: characters XML 1.0 does not allow, in XmlElement.InnerXml and in WriteTo of a document with XmlWriteOptions.
// Pinned by the corpus codeunits "Xml Invalid Chars Paths" and "Xml Invalid Chars Elem Paths". "NB XI Kept" holds the shapes no
// corpus case measures: they keep main's answer, which is not a statement about Business Central.
table 78620 "NB XI Row"
{
    fields { field(1; K; Integer) { } field(2; Body; Blob) { } }
    keys { key(PK; K) { } }
}

codeunit 78621 "NB XI Lib"
{
    procedure Bad(Code: Integer): Text
    var
        C: Text[1];
    begin
        C[1] := Code;
        exit('x' + C + 'y');
    end;

    procedure InDoc(Root: XmlElement) Doc: XmlDocument
    begin
        Doc := XmlDocument.Create();
        Doc.Add(Root);
    end;

    // Every character outside printable ASCII as #<code>;
    procedure Show(Value: Text) Result: Text
    var
        i: Integer;
        Code: Integer;
    begin
        for i := 1 to StrLen(Value) do begin
            Code := Value[i];
            if (Code < 32) or (Code > 126) then
                Result += '#' + Format(Code) + ';'
            else
                Result += CopyStr(Value, i, 1);
        end;
    end;

    procedure Same(Want: Text; Got: Text)
    begin
        if Want <> Got then
            Error('want [%1] got [%2]', Want, Show(Got));
    end;

    [TryFunction]
    procedure TryText(Doc: XmlDocument; Preserve: Boolean; var Result: Text)
    var
        Opt: XmlWriteOptions;
    begin
        Opt.PreserveWhitespace(Preserve);
        Doc.WriteTo(Opt, Result);
    end;

    [TryFunction]
    procedure TryStream(Doc: XmlDocument; var OutS: OutStream)
    var
        Opt: XmlWriteOptions;
    begin
        Opt.PreserveWhitespace(true);
        Doc.WriteTo(Opt, OutS);
    end;

    [TryFunction]
    procedure TryPlainStream(Doc: XmlDocument; var OutS: OutStream)
    begin
        Doc.WriteTo(OutS);
    end;

    // WriteTo(Text) with PreserveWhitespace(true): the error's code and the Text after it, or the text written.
    procedure OptText(Doc: XmlDocument) Result: Text
    begin
        Result := 'before';
        ClearLastError();
        if TryText(Doc, true, Result) then
            exit('ok ' + Show(Result));
        exit(GetLastErrorCode() + ' ' + Show(Result));
    end;

    procedure OptStream(Doc: XmlDocument): Text
    var
        Row: Record "NB XI Row" temporary;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Row.Body.CreateOutStream(OutS);
        ClearLastError();
        Ok := TryStream(Doc, OutS);
        exit(Answer(Ok, Row));
    end;

    procedure Answer(Ok: Boolean; var Row: Record "NB XI Row" temporary): Text
    begin
        if Ok then
            exit('ok ' + Bytes(Row));
        exit(GetLastErrorCode() + ' ' + Bytes(Row));
    end;

    procedure Bytes(var Row: Record "NB XI Row" temporary) Result: Text
    var
        InS: InStream;
        B: Byte;
        Code: Integer;
        C: Text[1];
    begin
        Row.Body.CreateInStream(InS);
        while not InS.EOS() do begin
            InS.Read(B);
            Code := B;
            if (Code < 32) or (Code > 126) then
                Result += '#' + Format(Code) + ';'
            else begin
                C[1] := B;
                Result += C;
            end;
        end;
    end;
}

codeunit 78622 "NB XI Pinned"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "NB XI Lib";
        Head8: Label '#239;#187;#191;<?xml version="1.0" encoding="utf-8"?>', Locked = true;

    // The repro of the issue.
    [Test]
    procedure ControlCharacterInInnerXml()
    var
        Element: XmlElement;
        Control: Char;
    begin
        Control := 1;
        Element := XmlElement.Create('a', '', 'x' + Format(Control) + 'y');
        L.Same('x&#x1;y', Element.InnerXml());
    end;

    [Test]
    procedure InnerXml_TextNodeAdded()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('a');
        E.Add(XmlText.Create(L.Bad(1)));
        L.Same('x&#x1;y', E.InnerXml());
    end;

    [Test]
    procedure InnerXml_CodeFFFF()
    begin
        L.Same('x&#xFFFF;y', XmlElement.Create('a', '', L.Bad(65535)).InnerXml());
    end;

    [Test]
    procedure InnerXml_CommentKeepsIt()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('a');
        E.Add(XmlComment.Create(L.Bad(1)));
        L.Same('<!--x#1;y-->', L.Show(E.InnerXml()));
    end;

    [Test]
    procedure InnerXml_TabStays()
    begin
        L.Same('x#9;y', L.Show(XmlElement.Create('a', '', L.Bad(9)).InnerXml()));
    end;

    [Test]
    procedure Options_Text()
    var
        Doc: XmlDocument;
    begin
        Doc := L.InDoc(XmlElement.Create('a', '', L.Bad(1)));
        L.Same('Argument before', L.OptText(Doc));
        L.Same('Argument ' + Head8 + '<a>', L.OptStream(Doc));
    end;

    [Test]
    procedure Options_Attribute()
    var
        E: XmlElement;
        Doc: XmlDocument;
    begin
        E := XmlElement.Create('a');
        E.SetAttribute('b', L.Bad(1));
        Doc := L.InDoc(E);
        L.Same('Argument before', L.OptText(Doc));
        L.Same('Argument ' + Head8 + '<a b="', L.OptStream(Doc));
    end;

    [Test]
    procedure Options_Comment()
    var
        E: XmlElement;
        Doc: XmlDocument;
    begin
        E := XmlElement.Create('a');
        E.Add(XmlComment.Create(L.Bad(1)));
        Doc := L.InDoc(E);
        L.Same('Argument before', L.OptText(Doc));
        L.Same('Argument ' + Head8 + '<a><!--', L.OptStream(Doc));
    end;

    [Test]
    procedure Options_CData()
    var
        E: XmlElement;
        Doc: XmlDocument;
    begin
        E := XmlElement.Create('a');
        E.Add(XmlCData.Create(L.Bad(1)));
        Doc := L.InDoc(E);
        L.Same('Argument before', L.OptText(Doc));
        L.Same('Argument ' + Head8 + '<a><![CDATA[', L.OptStream(Doc));
    end;

    [Test]
    procedure Options_ProcessingInstruction()
    var
        E: XmlElement;
        Doc: XmlDocument;
    begin
        E := XmlElement.Create('a');
        E.Add(XmlProcessingInstruction.Create('t', L.Bad(1)));
        Doc := L.InDoc(E);
        L.Same('Argument before', L.OptText(Doc));
        L.Same('Argument ' + Head8 + '<a><?t ', L.OptStream(Doc));
    end;

    [Test]
    procedure Options_Namespace()
    var
        Doc: XmlDocument;
    begin
        Doc := L.InDoc(XmlElement.Create('a', L.Bad(1)));
        L.Same('Argument before', L.OptText(Doc));
        L.Same('Argument ' + Head8 + '<a xmlns="', L.OptStream(Doc));
    end;

    [Test]
    procedure Options_TabStays()
    var
        Doc: XmlDocument;
    begin
        Doc := L.InDoc(XmlElement.Create('a', '', L.Bad(9)));
        L.Same('ok <?xml version="1.0" encoding="utf-16"?><a>x#9;y</a>', L.OptText(Doc));
        L.Same('ok ' + Head8 + '<a>x#9;y</a>', L.OptStream(Doc));
    end;

    [Test]
    procedure Namespace_StreamWithoutOptions()
    var
        Row: Record "NB XI Row" temporary;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Row.Body.CreateOutStream(OutS);
        Ok := L.TryPlainStream(L.InDoc(XmlElement.Create('a', L.Bad(1))), OutS);
        L.Same('Argument ' + Head8 + '#13;#10;<a xmlns="', L.Answer(Ok, Row));
    end;
}

// InnerXml beside other nodes and in child elements, measured by corpus PR 2644 (assumption xml-innerxml-char-refs).
codeunit 78625 "NB XI Inside"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "NB XI Lib";

    [Test]
    procedure TextBesideComment()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('a', '', L.Bad(1));
        E.Add(XmlComment.Create('c'));
        L.Same('x&#x1;y<!--c-->', L.Show(E.InnerXml()));
    end;

    [Test]
    procedure TextBesideCommentWithIt()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('a', '', L.Bad(31));
        E.Add(XmlComment.Create(L.Bad(1)));
        L.Same('x&#x1F;y<!--x#1;y-->', L.Show(E.InnerXml()));
    end;

    [Test]
    procedure TextOfChildElement()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('a');
        E.Add(XmlElement.Create('b', '', L.Bad(1)));
        L.Same('<b>x&#x1;y</b>', L.Show(E.InnerXml()));
    end;

    [Test]
    procedure TextOfGrandchildInNamespace()
    var
        E: XmlElement;
        B: XmlElement;
    begin
        E := XmlElement.Create('a');
        B := XmlElement.Create('b', 'urn:n');
        B.Add(XmlElement.Create('c', 'urn:n', L.Bad(65534)));
        E.Add(B);
        L.Same('<b xmlns="urn:n"><c>x&#xFFFE;y</c></b>', L.Show(E.InnerXml()));
    end;

    [Test]
    procedure AttributeOfChildElement()
    var
        E: XmlElement;
        B: XmlElement;
    begin
        E := XmlElement.Create('a');
        B := XmlElement.Create('b');
        B.SetAttribute('c', L.Bad(1));
        E.Add(B);
        L.Same('<b c="x&#x1;y" />', L.Show(E.InnerXml()));
    end;

    [Test]
    procedure TabInAttributeOfChildElement()
    var
        E: XmlElement;
        B: XmlElement;
    begin
        E := XmlElement.Create('a');
        B := XmlElement.Create('b');
        B.SetAttribute('c', L.Bad(9) + '&#x9;');
        E.Add(B);
        L.Same('<b c="x#9;y&amp;#x9;" />', L.Show(E.InnerXml()));
    end;

    [Test]
    procedure AttributeOfGrandchildBelowNamespace()
    var
        E: XmlElement;
        B: XmlElement;
        C: XmlElement;
    begin
        E := XmlElement.Create('a', '', 't');
        B := XmlElement.Create('b', 'urn:n');
        C := XmlElement.Create('c');
        C.SetAttribute('k', L.Bad(1) + L.Bad(9));
        B.Add(C);
        E.Add(B);
        L.Same('t<b xmlns="urn:n"><c k="x&#x1;yx#9;y" xmlns="" /></b>', L.Show(E.InnerXml()));
    end;

    [Test]
    procedure AttributeOfChildInNamespace()
    var
        E: XmlElement;
        B: XmlElement;
    begin
        E := XmlElement.Create('a');
        B := XmlElement.Create('b', 'urn:n');
        B.SetAttribute('k', L.Bad(1));
        E.Add(B);
        L.Same('<b k="x&#x1;y" xmlns="urn:n" />', L.Show(E.InnerXml()));
    end;

    // The attribute of a child element beside another node, the character and a tab in it (corpus PR 2688).
    local procedure AttributeBeside(Node: XmlNode; Before: Boolean): Text
    var
        E: XmlElement;
        B: XmlElement;
    begin
        E := XmlElement.Create('a');
        B := XmlElement.Create('b');
        B.SetAttribute('k', L.Bad(1) + L.Bad(9));
        if Before then
            E.Add(Node);
        E.Add(B);
        if not Before then
            E.Add(Node);
        exit(L.Show(E.InnerXml()));
    end;

    [Test]
    procedure AttributeBesideComment()
    begin
        L.Same('<!--c--><b k="x&#x1;yx#9;y" />', AttributeBeside(XmlComment.Create('c').AsXmlNode(), true));
        L.Same('<b k="x&#x1;yx#9;y" /><!--c-->', AttributeBeside(XmlComment.Create('c').AsXmlNode(), false));
    end;

    [Test]
    procedure AttributeBesideCData()
    begin
        L.Same('<![CDATA[d]]><b k="x&#x1;yx#9;y" />', AttributeBeside(XmlCData.Create('d').AsXmlNode(), true));
        L.Same('<b k="x&#x1;yx#9;y" /><![CDATA[d]]>', AttributeBeside(XmlCData.Create('d').AsXmlNode(), false));
    end;

    [Test]
    procedure AttributeBesideProcessingInstruction()
    begin
        L.Same('<?t p?><b k="x&#x1;yx#9;y" />', AttributeBeside(XmlProcessingInstruction.Create('t', 'p').AsXmlNode(), true));
        L.Same('<b k="x&#x1;yx#9;y" /><?t p?>', AttributeBeside(XmlProcessingInstruction.Create('t', 'p').AsXmlNode(), false));
    end;
}

// Shapes that keep main's answer: no pinned corpus case measures them. Corpus PR 2688 measured a second attribute and an
// attribute beside text content; they are not served yet.
codeunit 78623 "NB XI Kept"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "NB XI Lib";
        Head: Label '<?xml version="1.0" encoding="utf-16"?>', Locked = true;
        Head8: Label '#239;#187;#191;<?xml version="1.0" encoding="utf-8"?>', Locked = true;

    [Test]
    procedure InnerXml_Code1AndCode2()
    begin
        L.Same('x#1;yx#2;y', L.Show(XmlElement.Create('a', '', L.Bad(1) + L.Bad(2)).InnerXml()));
    end;

    [Test]
    procedure Options_Text_ResultUsed()
    var
        Opt: XmlWriteOptions;
        Result: Text;
        Ok: Boolean;
    begin
        Opt.PreserveWhitespace(true);
        Ok := L.InDoc(XmlElement.Create('a', '', L.Bad(1))).WriteTo(Opt, Result);
        L.Same('true ' + Head + '<a>x#1;y</a>', Format(Ok, 0, 9) + ' ' + L.Show(Result));
    end;

    [Test]
    procedure Options_Stream_ResultUsed()
    var
        Row: Record "NB XI Row" temporary;
        Opt: XmlWriteOptions;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Opt.PreserveWhitespace(true);
        Row.Body.CreateOutStream(OutS);
        Ok := L.InDoc(XmlElement.Create('a', '', L.Bad(1))).WriteTo(Opt, OutS);
        L.Same('ok ' + Head8 + '<a>x#1;y</a>', L.Answer(Ok, Row));
    end;

    [Test]
    procedure Namespace_StreamWithoutOptions_ResultUsed()
    var
        Row: Record "NB XI Row" temporary;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Row.Body.CreateOutStream(OutS);
        Ok := L.InDoc(XmlElement.Create('a', L.Bad(1))).WriteTo(OutS);
        L.Same('ok ' + Head8 + '#13;#10;<a xmlns="x#1;y" />', L.Answer(Ok, Row));
    end;

    // Beside other nodes and in child elements only U+0001, U+001F and U+FFFE are measured.
    [Test]
    procedure InnerXml_Code8BesideComment()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('a', '', L.Bad(8));
        E.Add(XmlComment.Create('c'));
        L.Same('x#8;y<!--c-->', L.Show(E.InnerXml()));
    end;

    [Test]
    procedure InnerXml_TextBelowElementWithAttribute()
    var
        E: XmlElement;
        B: XmlElement;
    begin
        E := XmlElement.Create('a');
        B := XmlElement.Create('b', '', L.Bad(1));
        B.SetAttribute('c', '1');
        E.Add(B);
        L.Same('<b c="1">x#1;y</b>', L.Show(E.InnerXml()));
    end;

    [Test]
    procedure InnerXml_SecondAttributeOfChildElement()
    var
        E: XmlElement;
        B: XmlElement;
    begin
        E := XmlElement.Create('a');
        B := XmlElement.Create('b');
        B.SetAttribute('c', L.Bad(9));
        B.SetAttribute('d', L.Bad(1));
        E.Add(B);
        L.Same('<b c="x&#x9;y" d="x#1;y" />', L.Show(E.InnerXml()));
    end;

    [Test]
    procedure InnerXml_AttributeOfChildElementWithText()
    var
        E: XmlElement;
        B: XmlElement;
    begin
        E := XmlElement.Create('a');
        B := XmlElement.Create('b', '', 't');
        B.SetAttribute('c', L.Bad(1));
        E.Add(B);
        L.Same('<b c="x#1;y">t</b>', L.Show(E.InnerXml()));
    end;

    [Test]
    procedure InnerXml_AttributeOfChildElement_TabAndCode2()
    var
        E: XmlElement;
        B: XmlElement;
    begin
        E := XmlElement.Create('a');
        B := XmlElement.Create('b');
        B.SetAttribute('c', L.Bad(9) + L.Bad(2));
        E.Add(B);
        L.Same('<b c="x&#x9;yx#2;y" />', L.Show(E.InnerXml()));
    end;

    // WriteTo writes the tab of an attribute as a reference (corpus:"LT PnA Xml WriteTo"), InnerXml does not.
    [Test]
    procedure WriteTo_TabInAttributeOfChildElement()
    var
        E: XmlElement;
        B: XmlElement;
        Result: Text;
    begin
        E := XmlElement.Create('a');
        B := XmlElement.Create('b');
        B.SetAttribute('c', L.Bad(9));
        E.Add(B);
        E.WriteTo(Result);
        L.Same('<b c="x&#x9;y" />', L.Show(Result).Replace('#13;#10;', '').Replace('<a>  ', '').Replace('</a>', ''));
    end;

    [Test]
    procedure InnerXml_TextOfElementWithAttribute()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('a', '', L.Bad(1));
        E.SetAttribute('b', '1');
        L.Same('x#1;y', L.Show(E.InnerXml()));
    end;

    [Test]
    procedure Options_CommentAfterElement()
    var
        E: XmlElement;
        Doc: XmlDocument;
    begin
        E := XmlElement.Create('a');
        E.Add(XmlElement.Create('b'));
        E.Add(XmlComment.Create(L.Bad(1)));
        Doc := L.InDoc(E);
        L.Same('ok ' + Head + '<a><b /><!--x#1;y--></a>', L.OptText(Doc));
        L.Same('ok ' + Head8 + '<a><b /><!--x#1;y--></a>', L.OptStream(Doc));
    end;

    [Test]
    procedure Options_AttributeOfElementWithText()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('a', '', 't');
        E.SetAttribute('b', L.Bad(1));
        L.Same('ok ' + Head + '<a b="x#1;y">t</a>', L.OptText(L.InDoc(E)));
    end;

    [Test]
    procedure Namespace_WithText_StreamWithoutOptions()
    var
        Row: Record "NB XI Row" temporary;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Row.Body.CreateOutStream(OutS);
        Ok := L.TryPlainStream(L.InDoc(XmlElement.Create('a', L.Bad(1), 't')), OutS);
        L.Same('ok ' + Head8 + '#13;#10;<a xmlns="x#1;y">t</a>', L.Answer(Ok, Row));
    end;

    [Test]
    procedure InnerXml_Code2()
    begin
        L.Same('x#2;y', L.Show(XmlElement.Create('a', '', L.Bad(2)).InnerXml()));
    end;

    [Test]
    procedure InnerText()
    begin
        L.Same('x#1;y', L.Show(XmlElement.Create('a', '', L.Bad(1)).InnerText()));
    end;

    [Test]
    procedure Options_Code2()
    begin
        L.Same('ok ' + Head + '<a>x#2;y</a>', L.OptText(L.InDoc(XmlElement.Create('a', '', L.Bad(2)))));
    end;

    [Test]
    procedure Options_CommentCodeB()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('a');
        E.Add(XmlComment.Create(L.Bad(11)));
        L.Same('ok ' + Head + '<a><!--x#11;y--></a>', L.OptText(L.InDoc(E)));
    end;

    [Test]
    procedure Options_TextOfChildElement()
    var
        E: XmlElement;
        Doc: XmlDocument;
    begin
        E := XmlElement.Create('a');
        E.Add(XmlElement.Create('b', '', L.Bad(1)));
        Doc := L.InDoc(E);
        L.Same('ok ' + Head + '<a><b>x#1;y</b></a>', L.OptText(Doc));
        L.Same('ok ' + Head8 + '<a><b>x#1;y</b></a>', L.OptStream(Doc));
    end;

    [Test]
    procedure Options_SecondAttribute()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('a');
        E.SetAttribute('b', '1');
        E.SetAttribute('c', L.Bad(1));
        L.Same('ok ' + Head + '<a b="1" c="x#1;y" />', L.OptText(L.InDoc(E)));
    end;

    [Test]
    procedure Options_PreserveWhitespaceFalse()
    var
        Result: Text;
    begin
        if not L.TryText(L.InDoc(XmlElement.Create('a', '', L.Bad(1))), false, Result) then
            Error('raised');
        L.Same(Head + '<a>x#1;y</a>', L.Show(Result).Replace('#13;#10;', ''));
    end;

    [Test]
    procedure Options_DocumentWithDeclaration()
    var
        Doc: XmlDocument;
    begin
        Doc := L.InDoc(XmlElement.Create('a', '', L.Bad(1)));
        Doc.SetDeclaration(XmlDeclaration.Create('1.0', 'UTF-8', 'yes'));
        L.Same('ok <?xml version="1.0" encoding="UTF-8" standalone="yes"?><a>x#1;y</a>', L.OptText(Doc));
    end;

    [Test]
    procedure Options_Element()
    var
        Opt: XmlWriteOptions;
        Result: Text;
    begin
        Opt.PreserveWhitespace(true);
        XmlElement.Create('a', '', L.Bad(1)).WriteTo(Opt, Result);
        L.Same('<a>x#1;y</a>', L.Show(Result));
    end;

    [Test]
    procedure Options_DocumentAsNode()
    var
        Opt: XmlWriteOptions;
        Node: XmlNode;
        Result: Text;
    begin
        Opt.PreserveWhitespace(true);
        Node := L.InDoc(XmlElement.Create('a', '', L.Bad(1))).AsXmlNode();
        Node.WriteTo(Opt, Result);
        L.Same(Head + '<a>x#1;y</a>', L.Show(Result));
    end;

    [Test]
    procedure Options_Utf8Stream()
    var
        Row: Record "NB XI Row" temporary;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Row.Body.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := L.TryStream(L.InDoc(XmlElement.Create('a', '', L.Bad(1))), OutS);
        L.Same('ok ' + Head8 + '<a>x#1;y</a>', L.Answer(Ok, Row));
    end;

    [Test]
    procedure Options_StreamThatHoldsText()
    var
        Row: Record "NB XI Row" temporary;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Row.Body.CreateOutStream(OutS);
        OutS.WriteText('abc');
        Ok := L.TryStream(L.InDoc(XmlElement.Create('a', '', L.Bad(1))), OutS);
        L.Same('ok abc' + Head8 + '<a>x#1;y</a>', L.Answer(Ok, Row));
    end;

    [Test]
    procedure Options_TwoValidDocuments()
    var
        Row: Record "NB XI Row" temporary;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Row.Body.CreateOutStream(OutS);
        Ok := L.TryStream(L.InDoc(XmlElement.Create('a')), OutS);
        Ok := L.TryStream(L.InDoc(XmlElement.Create('b')), OutS) and Ok;
        L.Same('ok ' + Head8 + '<a />' + Head8 + '<b />', L.Answer(Ok, Row));
    end;

    [Test]
    procedure Namespace_WithAttribute_StreamWithoutOptions()
    var
        Row: Record "NB XI Row" temporary;
        E: XmlElement;
        OutS: OutStream;
        Ok: Boolean;
    begin
        E := XmlElement.Create('a', L.Bad(1));
        E.SetAttribute('b', '1');
        Row.Body.CreateOutStream(OutS);
        Ok := L.TryPlainStream(L.InDoc(E), OutS);
        L.Same('ok ' + Head8 + '#13;#10;<a b="1" xmlns="x#1;y" />', L.Answer(Ok, Row));
    end;
}

// The stream after a WriteTo that raised, with options at a text and without options at a namespace: the Blob keeps the bytes up
// to the value and the next write starts at byte 0 (corpus PR 2704, assumption xml-write-to-after-stop). The last tests hold
// writers it did not measure: they go on from the whole document main wrote, which is not a statement about Business Central.
codeunit 78624 "NB XI AfterStop"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "NB XI Lib";
        Row: Record "NB XI Row" temporary;
        SourceRow: Record "NB XI Row" temporary;
        OutS: OutStream;
        Head8: Label '#239;#187;#191;<?xml version="1.0" encoding="utf-8"?>', Locked = true;
        AfterMark: Label '<?xml version="1.0" encoding="utf-8"?>', Locked = true;
        Line: Label '#13;#10;', Locked = true;

    // OptionsStop: a document with options and U+0001 in the text; otherwise without options and U+0001 in the namespace.
    local procedure Stop(OptionsStop: Boolean)
    begin
        Clear(Row);
        Row.Body.CreateOutStream(OutS);
        StopAgain(OptionsStop);
        L.Same(Held(OptionsStop), L.Bytes(Row));
    end;

    local procedure StopAgain(OptionsStop: Boolean)
    var
        Ok: Boolean;
    begin
        if OptionsStop then
            Ok := L.TryStream(L.InDoc(XmlElement.Create('a', '', L.Bad(1))), OutS)
        else
            Ok := L.TryPlainStream(L.InDoc(XmlElement.Create('a', L.Bad(1))), OutS);
        if Ok then
            Error('raised nothing');
        L.Same('Argument', GetLastErrorCode());
    end;

    local procedure Tail(OptionsStop: Boolean): Text
    begin
        if OptionsStop then
            exit(AfterMark + '<a>');
        exit(AfterMark + Line + '<a xmlns="');
    end;

    local procedure Held(OptionsStop: Boolean): Text
    begin
        exit('#239;#187;#191;' + Tail(OptionsStop));
    end;

    local procedure Source(Value: Text; var InS: InStream)
    var
        SourceOut: OutStream;
    begin
        Clear(SourceRow);
        SourceRow.Body.CreateOutStream(SourceOut);
        if Value <> '' then
            SourceOut.WriteText(Value);
        SourceRow.Body.CreateInStream(InS);
    end;

    [TryFunction]
    local procedure TryUnassigned()
    var
        Node: XmlNode;
    begin
        Node.WriteTo(OutS);
    end;

    // Nothing is written: the Blob keeps its bytes, and the write after it still starts at byte 0.
    [Test]
    procedure CallsThatWriteNothing()
    var
        InS: InStream;
        OptionsStop: Boolean;
    begin
        foreach OptionsStop in Both() do begin
            Stop(OptionsStop);
            Source('copy', InS);
            if not CopyStream(OutS, InS, 0) then
                Error('CopyStream answered false');
            L.Same(Held(OptionsStop), L.Bytes(Row));
            if TryUnassigned() then
                Error('raised nothing');
            L.Same(Held(OptionsStop), L.Bytes(Row));
            OutS.WriteText('');
            L.Same(Held(OptionsStop), L.Bytes(Row));
            OutS.WriteText('t');
            L.Same('t#187;#191;' + Tail(OptionsStop), L.Bytes(Row));
        end;
    end;

    local procedure Both() Result: List of [Boolean]
    begin
        Result.Add(true);
        Result.Add(false);
    end;

    [Test]
    procedure TextWriters()
    var
        J: JsonObject;
        OptionsStop: Boolean;
    begin
        foreach OptionsStop in Both() do begin
            Stop(OptionsStop);
            OutS.WriteText('t');
            OutS.WriteText('u');
            L.Same('tu#191;' + Tail(OptionsStop), L.Bytes(Row));
            Stop(OptionsStop);
            OutS.WriteText();
            L.Same('#13;#10;#191;' + Tail(OptionsStop), L.Bytes(Row));
            Stop(OptionsStop);
            OutS.Write('t');
            L.Same('t#0;#191;' + Tail(OptionsStop), L.Bytes(Row));
            Stop(OptionsStop);
            J.WriteTo(OutS);
            L.Same('{}#191;' + Tail(OptionsStop), L.Bytes(Row));
        end;
    end;

    [Test]
    procedure SecondOutStream()
    var
        Again: OutStream;
        OptionsStop: Boolean;
    begin
        foreach OptionsStop in Both() do begin
            Stop(OptionsStop);
            Row.Body.CreateOutStream(Again);
            L.Same(Held(OptionsStop), L.Bytes(Row));
            Again.WriteText('t');
            L.Same('t#187;#191;' + Tail(OptionsStop), L.Bytes(Row));
        end;
    end;

    [Test]
    procedure ValidDocument()
    begin
        Stop(true);
        L.TryStream(L.InDoc(XmlElement.Create('b')), OutS);
        L.Same(Head8 + '<b />', L.Bytes(Row));
        Stop(false);
        L.TryStream(L.InDoc(XmlElement.Create('b')), OutS);
        L.Same(Head8 + '<b />xmlns="', L.Bytes(Row));
    end;

    [Test]
    procedure ValidDocumentWithoutOptions()
    begin
        Stop(true);
        L.TryPlainStream(L.InDoc(XmlElement.Create('b')), OutS);
        L.Same(Head8 + Line + '<b />', L.Bytes(Row));
        Stop(false);
        L.TryPlainStream(L.InDoc(XmlElement.Create('b')), OutS);
        L.Same(Head8 + Line + '<b />lns="', L.Bytes(Row));
    end;

    [Test]
    procedure ValidElement()
    begin
        Stop(true);
        XmlElement.Create('b').WriteTo(OutS);
        L.Same('#239;#187;#191;<b /> version="1.0" encoding="utf-8"?><a>', L.Bytes(Row));
    end;

    [Test]
    procedure TextThenValidDocument()
    begin
        Stop(true);
        OutS.WriteText('t');
        L.TryStream(L.InDoc(XmlElement.Create('b')), OutS);
        L.Same('t' + AfterMark + '<b />', L.Bytes(Row));
        Stop(false);
        OutS.WriteText('t');
        L.TryStream(L.InDoc(XmlElement.Create('b')), OutS);
        L.Same('t' + AfterMark + '<b />a xmlns="', L.Bytes(Row));
    end;

    [Test]
    procedure SameStopAgain()
    var
        OptionsStop: Boolean;
    begin
        foreach OptionsStop in Both() do begin
            Stop(OptionsStop);
            StopAgain(OptionsStop);
            L.Same(Held(OptionsStop), L.Bytes(Row));
        end;
    end;

    [Test]
    procedure CopyOfAnotherBlob()
    var
        InS: InStream;
        OptionsStop: Boolean;
    begin
        foreach OptionsStop in Both() do begin
            Stop(OptionsStop);
            Source('copy', InS);
            CopyStream(OutS, InS);
            L.Same('copy', L.Bytes(Row));
            Stop(OptionsStop);
            Source('', InS);
            CopyStream(OutS, InS);
            L.Same('', L.Bytes(Row));
        end;
    end;

    [Test]
    procedure CopyOfTheSameBlob()
    var
        InS: InStream;
        Start: Text;
        OptionsStop: Boolean;
    begin
        foreach OptionsStop in Both() do begin
            Stop(OptionsStop);
            Row.Body.CreateInStream(InS);
            InS.ReadText(Start, 5);
            CopyStream(OutS, InS);
            L.Same(Held(OptionsStop) + Held(OptionsStop), L.Bytes(Row));
        end;
    end;

    local procedure Whole(OptionsStop: Boolean): Text
    begin
        if OptionsStop then
            exit(Head8 + '<a>x#1;y</a>');
        exit(Head8 + Line + '<a xmlns="x#1;y" />');
    end;

    local procedure CopyDrained(var Target: OutStream)
    var
        InS: InStream;
        Part: Text;
    begin
        Source('copy', InS);
        InS.ReadText(Part);
        CopyStream(Target, InS);
    end;

    // Not measured, main's result: another binary value, a copy with a count, an OutStream of another encoding, an XmlNode.
    [Test]
    procedure Kept_WriteOfByte()
    var
        B: Byte;
    begin
        B := 116;
        Stop(true);
        OutS.Write(B);
        L.Same(Head8 + '<a>x#1;y</a>t', L.Bytes(Row));
        Stop(false);
        OutS.Write(B);
        L.Same(Head8 + Line + '<a xmlns="x#1;y" />t', L.Bytes(Row));
    end;

    [Test]
    procedure Kept_CopyWithCount()
    var
        InS: InStream;
    begin
        Stop(true);
        Source('copy', InS);
        CopyStream(OutS, InS, 2);
        L.Same(Head8 + '<a>x#1;y</a>co', L.Bytes(Row));
    end;

    [Test]
    procedure Kept_Utf8OutStream()
    var
        Again: OutStream;
    begin
        Stop(true);
        Row.Body.CreateOutStream(Again, TextEncoding::UTF8);
        L.Same(Held(true), L.Bytes(Row));
        Again.WriteText('t');
        L.Same('t#187;#191;' + AfterMark + '<a>x#1;y</a>', L.Bytes(Row));
    end;

    [Test]
    procedure Kept_ElementAsNode()
    begin
        Stop(true);
        XmlElement.Create('b').AsXmlNode().WriteTo(OutS);
        L.Same(Head8 + '<a>x#1;y</a>#239;#187;#191;<b />', L.Bytes(Row));
    end;

    // After a measured writer main's result is the whole document and what that writer added.
    [Test]
    procedure Kept_AfterWriteText()
    var
        B: Byte;
    begin
        B := 117;
        Stop(true);
        OutS.WriteText('t');
        OutS.Write(B);
        L.Same(Head8 + '<a>x#1;y</a>tu', L.Bytes(Row));
        Stop(true);
        OutS.WriteText('t');
        XmlElement.Create('b').AsXmlNode().WriteTo(OutS);
        L.Same(Head8 + '<a>x#1;y</a>t#239;#187;#191;<b />', L.Bytes(Row));
        Stop(true);
        OutS.WriteText('t');
        if not L.TryStream(L.InDoc(XmlElement.Create('a', '', L.Bad(1))), OutS) then
            Error(GetLastErrorText());
        L.Same(Head8 + '<a>x#1;y</a>t' + Head8 + '<a>x#1;y</a>', L.Bytes(Row));
    end;

    // Main's result: its whole document is back, also when the copy has nothing left to write, right after the stop and after a
    // measured writer. A copy with nothing left through a new OutStream cuts at that stream's position, byte 0 (assumption
    // copystream-cuts-blob). The last copy starts in the middle of its source.
    [Test]
    procedure Kept_CopyFromReadStream()
    var
        Again: OutStream;
        InS: InStream;
        Part: Text;
        OptionsStop: Boolean;
    begin
        foreach OptionsStop in Both() do begin
            Stop(OptionsStop);
            CopyDrained(OutS);
            L.Same(Whole(OptionsStop), L.Bytes(Row));
            OutS.WriteText('u');
            L.Same(Whole(OptionsStop) + 'u', L.Bytes(Row));
            Stop(OptionsStop);
            OutS.WriteText('t');
            CopyDrained(OutS);
            L.Same(Whole(OptionsStop) + 't', L.Bytes(Row));
            OutS.WriteText('u');
            L.Same(Whole(OptionsStop) + 'tu', L.Bytes(Row));
            Stop(OptionsStop);
            Row.Body.CreateOutStream(Again);
            CopyDrained(Again);
            L.Same('', L.Bytes(Row));
            Again.WriteText('u');
            L.Same('u', L.Bytes(Row));
            Stop(OptionsStop);
            Row.Body.CreateOutStream(Again, TextEncoding::UTF8);
            CopyDrained(Again);
            L.Same('', L.Bytes(Row));
        end;
        Stop(true);
        Source('copy', InS);
        InS.Read(Part, 2);
        CopyStream(OutS, InS);
        L.Same(Head8 + '<a>x#1;y</a>py', L.Bytes(Row));
    end;

    // An XML write and a new OutStream leave the position at 0 too, but the copy is measured only right after the stop. Main cuts
    // the Blob behind a copy through its newest OutStream (assumption copystream-cuts-blob).
    [Test]
    procedure Kept_CopyAfterMeasuredWriter()
    var
        Again: OutStream;
        InS: InStream;
    begin
        Stop(true);
        XmlElement.Create('b').WriteTo(OutS);
        Source('copy', InS);
        CopyStream(OutS, InS);
        L.Same(Head8 + '<a>x#1;y</a>#239;#187;#191;<b />copy', L.Bytes(Row));
        Stop(true);
        OutS.WriteText('t');
        Row.Body.CreateOutStream(Again);
        Source('copy', InS);
        CopyStream(Again, InS);
        L.Same('copy', L.Bytes(Row));
    end;
}

// The next write after a stop through a new OutStream of the same Blob, for every WriteTo of this app that raises, and through the
// same OutStream after XmlElement.WriteTo stopped at its namespace (corpus codeunit "Xml Stop Next Write Cells"). Every write
// starts at byte 0 and replaces only what it writes.
codeunit 78626 "NB XI NextWrite"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "NB XI Lib";
        Row: Record "NB XI Row" temporary;
        SourceRow: Record "NB XI Row" temporary;
        OutS: OutStream;
        Mark: Label '#239;#187;#191;', Locked = true;
        Head: Label '<?xml version="1.0" encoding="utf-8"?>', Locked = true;
        Line: Label '#13;#10;', Locked = true;

    // 1 and 2: a document with options, U+0001 in the text and in the namespace; 3: a document without options, 4 and 5: the root
    // element of a document, without and with options; 6: an element in no document, 7 and 8: a child of the root of a document
    // and of an element in no document, with options; 9 and 10: an element in no document and a child element, without options;
    // 11: the root through an XmlNode. 2 to 11: in the namespace (4 to 11: corpus codeunit "Xml Stop Element Position").
    [TryFunction]
    local procedure TryStop(Kind: Integer; var Target: OutStream)
    var
        Root: XmlElement;
        Opt: XmlWriteOptions;
    begin
        Opt.PreserveWhitespace(true);
        L.InDoc(XmlElement.Create('a', L.Bad(1))).GetRoot(Root);
        case Kind of
            1:
                L.InDoc(XmlElement.Create('a', '', L.Bad(1))).WriteTo(Opt, Target);
            2:
                L.InDoc(XmlElement.Create('a', L.Bad(1))).WriteTo(Opt, Target);
            3:
                L.InDoc(XmlElement.Create('a', L.Bad(1))).WriteTo(Target);
            4:
                Root.WriteTo(Target);
            5:
                Root.WriteTo(Opt, Target);
            6:
                XmlElement.Create('a', L.Bad(1)).WriteTo(Opt, Target);
            7:
                Child(true).WriteTo(Opt, Target);
            8:
                Child(false).WriteTo(Opt, Target);
            9:
                XmlElement.Create('a', L.Bad(1)).WriteTo(Target);
            10:
                Child(true).WriteTo(Target);
            11:
                Root.AsXmlNode().WriteTo(Target);
        end;
    end;

    local procedure Child(InDocument: Boolean): XmlElement
    var
        Parent: XmlElement;
        Node: XmlNode;
    begin
        Parent := XmlElement.Create('p');
        Parent.Add(XmlElement.Create('a', L.Bad(1)));
        if InDocument then
            L.InDoc(Parent).GetRoot(Parent);
        Parent.GetChildNodes().Get(1, Node);
        exit(Node.AsXmlElement());
    end;

    local procedure Stop(Kind: Integer; var Target: OutStream)
    begin
        if TryStop(Kind, Target) then
            Error('stop %1 raised nothing', Kind);
        L.Same('Argument', GetLastErrorCode());
        L.Same(Held(Kind), L.Bytes(Row));
    end;

    // The stop, and the OutStream of the next write: the same one, or a new one.
    local procedure After(Kind: Integer; New: Boolean)
    begin
        Clear(Row);
        Row.Body.CreateOutStream(OutS);
        Stop(Kind, OutS);
        if New then
            Row.Body.CreateOutStream(OutS);
        L.Same(Held(Kind), L.Bytes(Row));
    end;

    local procedure Held(Kind: Integer): Text
    begin
        case Kind of
            1:
                exit(Mark + Head + '<a>');
            2:
                exit(Mark + Head + '<a xmlns="');
            3:
                exit(Mark + Head + Line + '<a xmlns="');
            4 .. 11:
                exit(Mark + '<a xmlns="');
        end;
    end;

    // The Blob holds Written and behind it what it held there before.
    local procedure Over(Kind: Integer; Written: Text)
    var
        Rest: Text;
        i: Integer;
    begin
        Rest := Held(Kind);
        for i := 1 to ByteCount(Written) do
            Rest := WithoutFirstByte(Rest);
        L.Same(Written + Rest, L.Bytes(Row));
    end;

    local procedure ByteCount(Shown: Text) Result: Integer
    begin
        while Shown <> '' do begin
            Shown := WithoutFirstByte(Shown);
            Result += 1;
        end;
    end;

    local procedure WithoutFirstByte(Shown: Text): Text
    begin
        if CopyStr(Shown, 1, 1) = '#' then
            exit(CopyStr(Shown, StrPos(Shown, ';') + 1));
        exit(CopyStr(Shown, 2));
    end;

    local procedure Source(Value: Text; var InS: InStream)
    var
        SourceOut: OutStream;
    begin
        Clear(SourceRow);
        SourceRow.Body.CreateOutStream(SourceOut);
        if Value <> '' then
            SourceOut.WriteText(Value);
        SourceRow.Body.CreateInStream(InS);
    end;

    local procedure ValidDocument(Options: Boolean)
    begin
        if Options then
            L.TryStream(L.InDoc(XmlElement.Create('b')), OutS)
        else
            L.TryPlainStream(L.InDoc(XmlElement.Create('b')), OutS);
    end;

    local procedure XmlWrites(Kind: Integer; New: Boolean)
    begin
        After(Kind, New);
        Stop(Kind, OutS);
        After(Kind, New);
        ValidDocument(true);
        Over(Kind, Mark + Head + '<b />');
        After(Kind, New);
        ValidDocument(false);
        Over(Kind, Mark + Head + Line + '<b />');
        After(Kind, New);
        XmlElement.Create('b').WriteTo(OutS);
        Over(Kind, Mark + '<b />');
    end;

    local procedure Copies(Kind: Integer; New: Boolean)
    var
        InS: InStream;
        Part: Text;
    begin
        After(Kind, New);
        Source('copy', InS);
        CopyStream(OutS, InS);
        L.Same('copy', L.Bytes(Row));
        After(Kind, New);
        Row.Body.CreateInStream(InS);
        CopyStream(OutS, InS);
        L.Same(Held(Kind) + Held(Kind), L.Bytes(Row));
        After(Kind, New);
        Row.Body.CreateInStream(InS);
        InS.ReadText(Part, 5);
        CopyStream(OutS, InS);
        L.Same(Held(Kind) + Held(Kind), L.Bytes(Row));
    end;

    local procedure OtherWrites(Kind: Integer; New: Boolean)
    var
        J: JsonObject;
    begin
        After(Kind, New);
        J.WriteTo(OutS);
        Over(Kind, '{}');
        After(Kind, New);
        OutS.Write('t');
        Over(Kind, 't#0;');
        After(Kind, New);
        OutS.WriteText();
        Over(Kind, Line);
        After(Kind, New);
        OutS.WriteText('t');
        Over(Kind, 't');
    end;

    [Test]
    procedure NewOutStream_XmlWrites()
    var
        Kind: Integer;
    begin
        for Kind := 1 to 11 do
            XmlWrites(Kind, true);
    end;

    [Test]
    procedure NewOutStream_Copies()
    var
        Kind: Integer;
    begin
        for Kind := 1 to 11 do
            Copies(Kind, true);
    end;

    [Test]
    procedure NewOutStream_OtherWrites()
    var
        Kind: Integer;
    begin
        for Kind := 1 to 11 do
            OtherWrites(Kind, true);
    end;

    [Test]
    procedure ElementNamespace_XmlWrites()
    var
        Kind: Integer;
    begin
        for Kind := 4 to 11 do begin
            XmlWrites(Kind, false);
            After(Kind, false);
            OutS.WriteText('t');
            ValidDocument(true);
            Over(Kind, 't' + Head + '<b />');
        end;
    end;

    [Test]
    procedure ElementNamespace_Copies()
    var
        InS: InStream;
        Kind: Integer;
    begin
        for Kind := 4 to 11 do begin
            Copies(Kind, false);
            After(Kind, false);
            Source('', InS);
            CopyStream(OutS, InS);
            L.Same('', L.Bytes(Row));
            After(Kind, false);
            Source('copy', InS);
            CopyStream(OutS, InS, 0);
            Over(Kind, '');
        end;
    end;

    [Test]
    procedure ElementNamespace_OtherWrites()
    var
        Kind: Integer;
    begin
        for Kind := 4 to 11 do begin
            OtherWrites(Kind, false);
            After(Kind, false);
            OutS.WriteText('t');
            OutS.WriteText('u');
            Over(Kind, 'tu');
            After(Kind, false);
            OutS.WriteText('');
            Over(Kind, '');
        end;
    end;

    // A document in an XmlNode has no cell for the namespace: main's result.
    [Test]
    procedure Kept_DocumentAsNode()
    begin
        Fresh();
        L.InDoc(XmlElement.Create('a', L.Bad(1))).AsXmlNode().WriteTo(OutS);
        L.Same(Mark + Head + Line + '<a xmlns="x#1;y" />', L.Bytes(Row));
    end;

    // Two OutStreams used in turn: no cell measures it. Main's result: the whole element, and one position for both streams.
    [Test]
    procedure Kept_OlderOutStream()
    var
        Newer: OutStream;
        InS: InStream;
        Kind: Integer;
    begin
        for Kind := 4 to 5 do begin
            After(Kind, false);
            Row.Body.CreateOutStream(Newer);
            Newer.WriteText('t');
            OutS.WriteText('u');
            L.Same('tu#191;<a xmlns="x#1;y" />', L.Bytes(Row));
            After(Kind, false);
            Row.Body.CreateOutStream(Newer);
            OutS.WriteText('u');
            L.Same('u#187;#191;<a xmlns="x#1;y" />', L.Bytes(Row));
            After(Kind, false);
            Row.Body.CreateOutStream(Newer);
            Source('copy', InS);
            CopyStream(OutS, InS);
            L.Same('copya xmlns="x#1;y" />', L.Bytes(Row));
        end;
    end;

    // XmlElement.WriteTo with options raises only in the measured shape: a statement into an OutStream, PreserveWhitespace(true),
    // the character in the namespace of an element that holds nothing else. Every other shape keeps main's result.
    [Test]
    procedure Kept_ElementWithOptions()
    var
        Element: XmlElement;
        Opt: XmlWriteOptions;
        Result: Text;
        Ok: Boolean;
    begin
        Opt.PreserveWhitespace(true);
        Element := XmlElement.Create('a', L.Bad(1));
        Element.WriteTo(Opt, Result);
        L.Same('<a xmlns="x#1;y" />', L.Show(Result));
        Fresh();
        Ok := Element.WriteTo(Opt, OutS);
        L.Same('Yes ' + Mark + '<a xmlns="x#1;y" />', Format(Ok) + ' ' + L.Bytes(Row));
        Fresh();
        Element.AsXmlNode().WriteTo(Opt, OutS);
        L.Same(Mark + '<a xmlns="x#1;y" />', L.Bytes(Row));
        Fresh();
        XmlElement.Create('a', L.Bad(2)).WriteTo(Opt, OutS);
        L.Same(Mark + '<a xmlns="x#2;y" />', L.Bytes(Row));
        Fresh();
        XmlElement.Create('a', L.Bad(1), 't').WriteTo(Opt, OutS);
        L.Same(Mark + '<a xmlns="x#1;y">t</a>', L.Bytes(Row));
        Fresh();
        XmlElement.Create('a', '', L.Bad(1)).WriteTo(Opt, OutS);
        L.Same(Mark + '<a>x#1;y</a>', L.Bytes(Row));
        Fresh();
        Opt.PreserveWhitespace(false);
        Element.WriteTo(Opt, OutS);
        L.Same(Mark + '<a xmlns="x#1;y" />', L.Bytes(Row));
    end;

    local procedure Fresh()
    begin
        Clear(Row);
        Row.Body.CreateOutStream(OutS);
    end;
}
