codeunit 50795 "NXE Helpers"
{
    procedure CrLf(): Text
    var
        Value: Text[2];
    begin
        Value[1] := 13;
        Value[2] := 10;
        exit(Value);
    end;

    procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('Expected [%1] but was [%2]', Expected, Actual);
    end;

    procedure Shape(E: XmlElement): Text
    var
        N: XmlNode;
        Types: Text;
        T: Text;
    begin
        foreach N in E.GetChildNodes() do
            if N.IsXmlElement() then
                Types += 'E'
            else
                if N.IsXmlText() then
                    Types += 'T'
                else
                    if N.IsXmlCData() then
                        Types += 'D'
                    else
                        if N.IsXmlComment() then
                            Types += 'C'
                        else
                            if N.IsXmlProcessingInstruction() then
                                Types += 'P'
                            else
                                Types += '?';
        E.WriteTo(T);
        exit(Format(E.GetChildNodes().Count()) + '|' + Types + '|' + Format(E.IsEmpty()) + '|' + T);
    end;
}

codeunit 50790 "NXE Served"
{
    Subtype = Test;

    var
        H: Codeunit "NXE Helpers";

    [Test]
    procedure Repro_ParentCreatedWithEmptyText_ChildIsIndented()
    var
        Doc: XmlDocument;
        Root, Parent : XmlElement;
        Result: Text;
    begin
        XmlDocument.ReadFrom('<R/>', Doc);
        Doc.GetRoot(Root);
        Parent := XmlElement.Create('P', '', '');
        Parent.Add(XmlElement.Create('C', '', '1'));
        Root.Add(Parent);
        Root.WriteTo(Result);
        H.Check(Result, '<R>' + H.CrLf() + '  <P>' + H.CrLf() + '    <C>1</C>' + H.CrLf() + '  </P>' + H.CrLf() + '</R>');
    end;


    [Test]
    procedure Repro_ParentCreatedWithEmptyText_HasOnlyTheChildNode()
    var
        Parent: XmlElement;
        Nodes: XmlNodeList;
        First: XmlNode;
    begin
        Parent := XmlElement.Create('P', '', '');
        Parent.Add(XmlElement.Create('C', '', '1'));
        Nodes := Parent.GetChildNodes();
        H.Check(Format(Nodes.Count()), '1');
        Nodes.Get(1, First);
        if not First.IsXmlElement() then
            Error('The first child node is not the element');
    end;

    // ---- served: every route of an empty string


    [Test]
    procedure Served_Create_EmptyString()
    begin
        H.Check(H.Shape(XmlElement.Create('P', '', '')), '0||No|<P></P>');
    end;


    [Test]
    procedure Served_Create_NamespaceAndEmptyString()
    begin
        H.Check(H.Shape(XmlElement.Create('P', 'urn:x', '')), '0||No|<P xmlns="urn:x"></P>');
    end;


    [Test]
    procedure Served_Create_TwoEmptyStrings()
    begin
        H.Check(H.Shape(XmlElement.Create('P', '', '', '')), '0||No|<P></P>');
    end;


    [Test]
    procedure Served_Create_AttributeThenEmptyString()
    begin
        H.Check(H.Shape(XmlElement.Create('P', '', XmlAttribute.Create('k', 'v'), '')), '0||No|<P k="v"></P>');
    end;


    [Test]
    procedure Served_Create_EmptyStringAfterElement()
    begin
        H.Check(H.Shape(XmlElement.Create('P', '', XmlElement.Create('c'), '')), '1|E|No|<P>' + H.CrLf() + '  <c />' + H.CrLf() + '</P>');
    end;


    [Test]
    procedure Served_Create_StringsJoin()
    begin
        H.Check(H.Shape(XmlElement.Create('P', '', 'a', '', 'b')), '1|T|No|<P>ab</P>');
    end;


    [Test]
    procedure Served_Add_EmptyString()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('P');
        P.Add('');
        H.Check(H.Shape(P), '0||No|<P></P>');
        P.Add(XmlElement.Create('z'));
        H.Check(H.Shape(P), '1|E|No|<P>' + H.CrLf() + '  <z />' + H.CrLf() + '</P>');
    end;


    [Test]
    procedure Served_Add_EmptyStringNextToText()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('P', '', 'a');
        P.Add('');
        H.Check(H.Shape(P), '1|T|No|<P>a</P>');
    end;


    [Test]
    procedure Served_AddFirst_EmptyString()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('P');
        P.AddFirst('');
        P.Add(XmlElement.Create('z'));
        H.Check(H.Shape(P), '1|E|No|<P>' + H.CrLf() + '  <z />' + H.CrLf() + '</P>');
    end;


    [Test]
    procedure Served_AddFirst_EmptyStringBeforeText()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('P', '', 'a');
        P.AddFirst('');
        H.Check(H.Shape(P), '1|T|No|<P>a</P>');
    end;


    [Test]
    procedure Served_ReplaceNodes_EmptyString()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('P', '', 'x');
        P.ReplaceNodes('');
        H.Check(H.Shape(P), '0||No|<P></P>');
    end;


    [Test]
    procedure Served_ReplaceNodes_EmptyStringOverElement()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('P');
        P.Add(XmlElement.Create('c'));
        P.ReplaceNodes('');
        H.Check(H.Shape(P), '0||No|<P></P>');
    end;


    [Test]
    procedure Served_RemoveNodes_ClearsTheEmptyString()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('P', '', '');
        P.RemoveNodes();
        H.Check(H.Shape(P), '0||Yes|<P />');
    end;


    [Test]
    procedure Served_ReadFrom_NestedOpenElement_IsEmpty()
    var
        Doc: XmlDocument;
        Root: XmlElement;
        N: XmlNode;
    begin
        XmlDocument.ReadFrom('<r><a></a></r>', Doc);
        Doc.GetRoot(Root);
        Root.GetChildElements().Get(1, N);
        H.Check(Format(N.AsXmlElement().IsEmpty()), 'No');
    end;


    [Test]
    procedure Served_ReadFrom_NestedOpenElementWithAttribute_IsEmpty()
    var
        Doc: XmlDocument;
        Root: XmlElement;
        N: XmlNode;
    begin
        XmlDocument.ReadFrom('<r><a x="1"></a></r>', Doc);
        Doc.GetRoot(Root);
        Root.GetChildElements().Get(1, N);
        H.Check(Format(N.AsXmlElement().IsEmpty()), 'No');
    end;
}

codeunit 50791 "NXE Served Refused"
{
    Subtype = Test;

    var
        H: Codeunit "NXE Helpers";

    [Test]
    procedure Served_Sibling_AddAfterSelf_EmptyString()
    var
        R, X : XmlElement;
    begin
        R := XmlElement.Create('R');
        X := XmlElement.Create('x');
        R.Add(X);
        X.AddAfterSelf('');
        H.Check(H.Shape(R), '1|E|No|<R>' + H.CrLf() + '  <x />' + H.CrLf() + '</R>');
    end;


    [Test]
    procedure Served_Sibling_ReplaceWith_EmptyStringOfOnlyChild()
    var
        R, X : XmlElement;
    begin
        R := XmlElement.Create('R');
        X := XmlElement.Create('x');
        R.Add(X);
        X.ReplaceWith('');
        H.Check(H.Shape(R), '0||No|<R></R>');
    end;


    [Test]
    procedure Served_Sibling_ReplaceWith_EmptyStringOfOneChildOfTwo()
    var
        R, X : XmlElement;
    begin
        R := XmlElement.Create('R');
        X := XmlElement.Create('x');
        R.Add(X, XmlElement.Create('y'));
        X.ReplaceWith('');
        H.Check(H.Shape(R), '1|E|No|<R>' + H.CrLf() + '  <y />' + H.CrLf() + '</R>');
    end;


    [Test]
    procedure Served_Document_AddFirst_EmptyString()
    var
        D: XmlDocument;
    begin
        D := XmlDocument.Create();
        D.Add(XmlElement.Create('c'));
        D.AddFirst('');
        H.Check(Format(D.GetChildNodes().Count()), '1');
    end;

    // ---- neighbors that keep main's answer
}

codeunit 50792 "NXE Neighbors"
{
    Subtype = Test;

    var
        H: Codeunit "NXE Helpers";

    [Test]
    procedure Neighbor_Create_NamespaceOnly_IsEmpty()
    begin
        H.Check(H.Shape(XmlElement.Create('P', 'urn:x')), '0||Yes|<P xmlns="urn:x" />');
    end;


    [Test]
    procedure Neighbor_Create_OneSpace_IsTextNode()
    begin
        H.Check(H.Shape(XmlElement.Create('P', '', ' ')), '1|T|No|<P> </P>');
    end;


    [Test]
    procedure Neighbor_Create_EmptyXmlText_IsTextNode()
    begin
        H.Check(H.Shape(XmlElement.Create('P', '', XmlText.Create(''))), '1|T|No|<P></P>');
    end;


    [Test]
    procedure Neighbor_Create_EmptyXmlCData_IsCDataNode()
    var
        N: XmlNode;
        P: XmlElement;
    begin
        P := XmlElement.Create('P', '', XmlCData.Create(''));
        P.GetChildNodes().Get(1, N);
        H.Check(Format(N.IsXmlCData()), 'Yes');
    end;


    [Test]
    procedure Neighbor_Create_NonEmptyText()
    begin
        H.Check(H.Shape(XmlElement.Create('P', '', 'a')), '1|T|No|<P>a</P>');
    end;


    [Test]
    procedure Neighbor_Remove_OnlyChild_IsEmpty()
    var
        R, X : XmlElement;
    begin
        R := XmlElement.Create('R');
        X := XmlElement.Create('x');
        R.Add(X);
        X.Remove();
        H.Check(H.Shape(R), '0||Yes|<R />');
    end;


    [Test]
    procedure Neighbor_Sibling_AddAfterSelf_EmptyString_TextReceiver()
    var
        R: XmlElement;
        N: XmlNode;
    begin
        R := XmlElement.Create('R', '', 'a');
        R.GetChildNodes().Get(1, N);
        N.AsXmlText().AddAfterSelf('');
        H.Check(H.Shape(R), '1|T|No|<R>a</R>');
    end;


    [Test]
    procedure Neighbor_ReadFrom_SelfClosing_IsEmpty()
    var
        Doc: XmlDocument;
        Root: XmlElement;
    begin
        XmlDocument.ReadFrom('<r/>', Doc);
        Doc.GetRoot(Root);
        H.Check(Format(Root.IsEmpty()), 'Yes');
    end;


    [Test]
    procedure Neighbor_ReadFrom_RootOpenElement_IsEmpty()
    var
        Doc: XmlDocument;
        Root: XmlElement;
    begin
        XmlDocument.ReadFrom('<a></a>', Doc);
        Doc.GetRoot(Root);
        H.Check(Format(Root.IsEmpty()), 'No');
    end;
}

codeunit 50793 "NXE Neighbors Refused"
{
    Subtype = Test;

    var
        H: Codeunit "NXE Helpers";

    [Test]
    procedure Neighbor_Sibling_ReplaceWith_EmptyString_RootOfDocument()
    var
        D: XmlDocument;
        X: XmlElement;
    begin
        D := XmlDocument.Create();
        X := XmlElement.Create('x');
        D.Add(X);
        X.ReplaceWith('');
        H.Check(Format(D.GetChildNodes().Count()), '0');
    end;


    [Test]
    procedure Neighbor_Create_XmlTextBeforeNamespace()
    begin
        H.Check(H.Shape(XmlElement.Create('P', XmlText.Create('a'), '')), '1|T|No|<P>a</P>');
    end;
}


codeunit 50796 "NXE Rules"
{
    // The rules of the end-tag mark, one test per state (corpus branch p1219-probe-train, tests/al-language/xml/XmlEmptyStringStates.al).
    Subtype = Test;

    var
        H: Codeunit "NXE Helpers";

    [Test]
    procedure Rule3_Remove_OnlyChild_OfElementGivenEmptyString()
    var
        P: XmlElement;
        C: XmlElement;
    begin
        P := XmlElement.Create('P', '', '');
        C := XmlElement.Create('c');
        P.Add(C);
        C.Remove();
        H.Check(H.Shape(P), '0||Yes|<P />');
    end;

    [Test]
    procedure Rule3_Remove_OneOfTwoChildren_KeepsTheOther()
    var
        P: XmlElement;
        C1: XmlElement;
    begin
        P := XmlElement.Create('P', '', '');
        C1 := XmlElement.Create('c1');
        P.Add(C1);
        P.Add(XmlElement.Create('c2'));
        C1.Remove();
        H.Check(H.Shape(P), '1|E|No|<P>' + H.CrLf() + '  <c2 />' + H.CrLf() + '</P>');
    end;

    [Test]
    procedure Rule3_Remove_OnlyChild_OfElementGivenEmptyString_ByAddFirst()
    var
        P: XmlElement;
        C: XmlElement;
    begin
        P := XmlElement.Create('P');
        P.AddFirst('');
        C := XmlElement.Create('c');
        P.Add(C);
        C.Remove();
        H.Check(H.Shape(P), '0||Yes|<P />');
    end;

    [Test]
    procedure Rule4_ReplaceNodes_Attribute_OnParsedEndTag()
    var
        D: XmlDocument;
        P: XmlElement;
    begin
        XmlDocument.ReadFrom('<a></a>', D);
        D.GetRoot(P);
        P.ReplaceNodes(XmlAttribute.Create('k', 'v'));
        H.Check(H.Shape(P), '0||Yes|<a k="v" />');
    end;

    [Test]
    procedure Rule4_ReplaceNodes_Element_OnParsedEndTag_ThenRemoved()
    var
        D: XmlDocument;
        P: XmlElement;
        C: XmlElement;
    begin
        XmlDocument.ReadFrom('<a></a>', D);
        D.GetRoot(P);
        C := XmlElement.Create('b');
        P.ReplaceNodes(C);
        C.Remove();
        H.Check(H.Shape(P), '0||Yes|<a />');
    end;

    [Test]
    procedure Rule2_ReplaceNodes_EmptyString_OnParsedSelfClosing()
    var
        D: XmlDocument;
        P: XmlElement;
    begin
        XmlDocument.ReadFrom('<a/>', D);
        D.GetRoot(P);
        P.ReplaceNodes('');
        H.Check(H.Shape(P), '0||No|<a></a>');
    end;

    [Test]
    procedure Rule2_ReplaceWith_EmptyString_OnlyTextChild()
    var
        P: XmlElement;
        N: XmlNode;
    begin
        P := XmlElement.Create('P', '', 'x');
        foreach N in P.GetChildNodes() do
            N.ReplaceWith('');
        H.Check(H.Shape(P), '0||No|<P></P>');
    end;

    [Test]
    procedure Rule5_ReplaceWith_EmptyString_TextChildOfTwo_KeepsTheOther()
    var
        P: XmlElement;
        T: XmlText;
    begin
        P := XmlElement.Create('P');
        T := XmlText.Create('x');
        P.Add(T);
        P.Add(XmlElement.Create('c1'));
        T.ReplaceWith('');
        H.Check(H.Shape(P), '1|E|No|<P>' + H.CrLf() + '  <c1 />' + H.CrLf() + '</P>');
    end;

    [Test]
    procedure Rule7_Add_Attribute_KeepsTheEndTag()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a', '', XmlAttribute.Create('k', 'v'), '');
        P.Add(XmlAttribute.Create('k2', 'v2'));
        H.Check(H.Shape(P), '0||No|<a k="v" k2="v2"></a>');
    end;

    [Test]
    procedure Rule8_AddFirst_Attribute_NoChild_Raises()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a');
        asserterror P.AddFirst(XmlAttribute.Create('k2', 'v2'));
        H.Check(GetLastErrorText(), 'Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLArgumentException'' was thrown.');
        H.Check(H.Shape(P), '0||Yes|<a />');
    end;

    [Test]
    procedure Rule8_AddFirst_Attribute_OfElementGivenEmptyString_Raises()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a', '', XmlAttribute.Create('k', 'v'), '');
        asserterror P.AddFirst(XmlAttribute.Create('k2', 'v2'));
        H.Check(GetLastErrorText(), 'Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLArgumentException'' was thrown.');
        H.Check(H.Shape(P), '0||No|<a k="v"></a>');
    end;

    [Test]
    procedure Rule8_AddFirst_Attribute_ResultUsed_AnswersNo()
    var
        P: XmlElement;
        Ok: Boolean;
    begin
        P := XmlElement.Create('a', '', XmlAttribute.Create('k', 'v'), 'x');
        Ok := P.AddFirst(XmlAttribute.Create('k2', 'v2'));
        H.Check(Format(Ok), 'No');
        H.Check(H.Shape(P), '1|T|No|<a k="v">x</a>');
    end;

    [Test]
    procedure Rule8_AddAfterSelf_Attribute_ResultUsed_AnswersNo()
    var
        R: XmlElement;
        P: XmlElement;
        Ok: Boolean;
    begin
        R := XmlElement.Create('R');
        P := XmlElement.Create('a');
        R.Add(P);
        Ok := P.AddAfterSelf(XmlAttribute.Create('k2', 'v2'));
        H.Check(Format(Ok), 'No');
        H.Check(H.Shape(P), '0||Yes|<a />');
    end;

    [Test]
    procedure Rule9_Remove_Lone_ElementGivenEmptyString_Raises()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a', '', '');
        asserterror P.Remove();
        H.Check(GetLastErrorText(), 'The requested operation cannot be performed in this context.');
        H.Check(H.Shape(P), '0||No|<a></a>');
    end;

    [Test]
    procedure Rule9_Remove_Lone_ElementWithText_Raises()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a', '', 'x');
        asserterror P.Remove();
        H.Check(GetLastErrorText(), 'The requested operation cannot be performed in this context.');
        H.Check(H.Shape(P), '1|T|No|<a>x</a>');
    end;

    [Test]
    procedure Rule10_Add_Self_Lone_ElementGivenEmptyString_ResultUsed()
    var
        P: XmlElement;
        Ok: Boolean;
    begin
        P := XmlElement.Create('a', '', '');
        Ok := P.Add(P);
        H.Check(Format(Ok), 'Yes');
        H.Check(H.Shape(P), '1|E|No|<a>' + H.CrLf() + '  <a></a>' + H.CrLf() + '</a>');
    end;

    [Test]
    procedure Rule10_AddFirst_Self_Lone_ElementWithText()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a', '', 'x');
        P.AddFirst(P);
        H.Check(H.Shape(P), '2|ET|No|<a>' + H.CrLf() + '  <a>x</a>x</a>');
    end;

    [Test]
    procedure Create_ElementNamespaceCreate_XmlTextAsSecondArgument()
    begin
        H.Check(H.Shape(XmlElement.Create('P', XmlText.Create('a'), '')), '1|T|No|<P>a</P>');
    end;
}

codeunit 50797 "NXE Rules Unchanged"
{
    // Shapes next to the rules that the head answers as main does (no entry).
    Subtype = Test;

    var
        H: Codeunit "NXE Helpers";

    [Test]
    procedure Neighbor_Remove_Lone_ElementWithAttribute_StaysRefused()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a', '', XmlAttribute.Create('k', 'v'));
        asserterror P.Remove();
        H.Check(Format(GetLastErrorText() <> ''), 'Yes');
    end;

    [Test]
    procedure Neighbor_AddFirst_Attribute_SameNameAsExisting_KeepsMain()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a', '', XmlAttribute.Create('k', 'v'));
        asserterror P.AddFirst(XmlAttribute.Create('k', 'w'));
        H.Check(Format(GetLastErrorText() <> ''), 'Yes');
    end;

    [Test]
    procedure Neighbor_ReplaceWith_EmptyString_OnlyCDataChild_KeepsMain()
    var
        P: XmlElement;
        N: XmlNode;
    begin
        P := XmlElement.Create('P', '', XmlCData.Create('x'));
        foreach N in P.GetChildNodes() do
            N.ReplaceWith('');
        H.Check(Format(P.GetChildNodes().Count()), '0');
    end;

    [Test]
    procedure Neighbor_Add_Self_ElementWithElementChild_StaysRefused()
    var
        P: XmlElement;
    begin
        P := XmlElement.Create('a');
        P.Add(XmlElement.Create('b'));
        asserterror P.Add(P);
        H.Check(Format(GetLastErrorText() <> ''), 'Yes');
    end;
}
