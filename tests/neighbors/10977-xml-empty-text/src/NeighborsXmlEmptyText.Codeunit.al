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

