// Searches of Lists of XML values, next to the shapes corpus codeunit 76810 "COL List Search Xml" pins. Every expected value is one
// that corpus pull request 2744 measures on BC.
table 50100 "NB XL Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    procedure Find(L: List of [XmlElement]; V: XmlElement): Integer
    begin
        exit(L.IndexOf(V));
    end;
}

codeunit 50101 "NB XL Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB XL Tests", 'OnFind', '', false, false)]
    local procedure FindOnFind(L: List of [XmlElement]; V: XmlElement; var At: Integer)
    begin
        At := L.IndexOf(V);
    end;
}

codeunit 50100 "NB XL Tests"
{
    Subtype = Test;

    [IntegrationEvent(false, false)]
    local procedure OnFind(L: List of [XmlElement]; V: XmlElement; var At: Integer)
    begin
    end;

    [TryFunction]
    local procedure TryFind(var L: List of [XmlElement]; V: XmlElement)
    begin
        if not L.Contains(V) then
            Error('not found');
    end;

    local procedure FindByValue(L: List of [XmlElement]; V: XmlElement): Integer
    begin
        exit(L.IndexOf(V));
    end;

    local procedure AreEqual(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('Expected %1, got %2', Expected, Actual);
    end;

    [Test]
    procedure Pinned_NodeOfElement()
    var
        L: List of [XmlNode];
        V: XmlNode;
    begin
        V := XmlElement.Create('a').AsXmlNode();
        L.Add(V);
        AreEqual('Yes', Format(L.Contains(V)));
    end;

    [Test]
    procedure Pinned_RootElementReadAgain()
    var
        L: List of [XmlElement];
        D: XmlDocument;
        V: XmlElement;
        S: XmlElement;
    begin
        V := XmlElement.Create('a', '', 'x');
        D := XmlDocument.Create();
        D.Add(V);
        L.Add(V);
        D.GetRoot(S);
        AreEqual('1', Format(L.IndexOf(S)));
    end;

    [Test]
    procedure Pinned_OtherAttributeSameContent()
    var
        L: List of [XmlAttribute];
        E: XmlElement;
        V: XmlAttribute;
    begin
        E := XmlElement.Create('a');
        E.Add(XmlAttribute.Create('x', '1'));
        E.Attributes().Get('x', V);
        L.Add(V);
        AreEqual('0', Format(L.LastIndexOf(XmlAttribute.Create('x', '1'))));
    end;

    [Test]
    procedure Element_AddIfMissing()
    var
        L: List of [XmlElement];
        V: XmlElement;
        I: Integer;
    begin
        V := XmlElement.Create('a', '', 'x');
        for I := 1 to 3 do
            if not L.Contains(V) then
                L.Add(V);
        AreEqual('1', Format(L.Count()));
    end;

    [Test]
    procedure Element_ReadBySelect()
    var
        L: List of [XmlElement];
        D: XmlDocument;
        N: XmlNode;
        M: XmlNode;
    begin
        XmlDocument.ReadFrom('<r><a/><a/></r>', D);
        D.SelectSingleNode('/r/a[2]', N);
        L.Add(N.AsXmlElement());
        D.SelectSingleNode('/r/a[2]', M);
        AreEqual('1', Format(L.IndexOf(M.AsXmlElement())));
        D.SelectSingleNode('/r/a[1]', M);
        AreEqual('0', Format(L.IndexOf(M.AsXmlElement())));
    end;

    [Test]
    procedure Element_ChangedAfterAdd()
    var
        L: List of [XmlElement];
        V: XmlElement;
    begin
        V := XmlElement.Create('a', '', 'x');
        L.Add(V);
        V.SetAttribute('k', '1');
        AreEqual('Yes', Format(L.Contains(V)));
    end;

    [Test]
    procedure Element_AddedToTwoParents()
    var
        L: List of [XmlElement];
        P: XmlElement;
        Q: XmlElement;
        V: XmlElement;
        N: XmlNode;
    begin
        V := XmlElement.Create('a', '', 'x');
        P := XmlElement.Create('p');
        Q := XmlElement.Create('q');
        P.Add(V);
        Q.Add(V);
        L.Add(V);
        Q.GetChildElements().Get(1, N);
        AreEqual('0', Format(L.IndexOf(N.AsXmlElement())));
    end;

    [Test]
    procedure Element_UnassignedAgainstAssigned()
    var
        L: List of [XmlElement];
        U: XmlElement;
        V: XmlElement;
        Found: Boolean;
    begin
        V := XmlElement.Create('a', '', 'x');
        L.Add(V);
        asserterror Found := L.Contains(U);
        AreEqual('NotInitialized', GetLastErrorCode());
        AreEqual('Microsoft.Dynamics.Nav.Runtime.NavXmlElement variable not initialized.', GetLastErrorText());
    end;

    [Test]
    procedure Node_UnassignedAgainstAssigned()
    var
        L: List of [XmlNode];
        U: XmlNode;
    begin
        L.Add(XmlElement.Create('a').AsXmlNode());
        AreEqual('No', Format(L.Contains(U)));
    end;

    [Test]
    procedure Node_Text()
    var
        L: List of [XmlNode];
        V: XmlText;
    begin
        V := XmlText.Create('a');
        L.Add(V.AsXmlNode());
        AreEqual('1', Format(L.IndexOf(V.AsXmlNode())));
        AreEqual('0', Format(L.IndexOf(XmlText.Create('a').AsXmlNode())));
    end;

    [Test]
    procedure Comment_Copy()
    var
        L: List of [XmlComment];
        V: XmlComment;
        S: XmlComment;
    begin
        V := XmlComment.Create('a');
        S := V;
        L.Add(V);
        AreEqual('Yes', Format(L.Remove(S)));
    end;

    [Test]
    procedure Declaration_ReadBack()
    var
        L: List of [XmlDeclaration];
        D: XmlDocument;
        V: XmlDeclaration;
        S: XmlDeclaration;
    begin
        D := XmlDocument.Create();
        V := XmlDeclaration.Create('1.0', 'utf-8', 'yes');
        D.SetDeclaration(V);
        D.GetDeclaration(S);
        L.Add(V);
        AreEqual('1', Format(L.IndexOf(S)));
    end;

    [Test]
    procedure Document_WithoutRoot()
    var
        L: List of [XmlDocument];
        V: XmlDocument;
    begin
        V := XmlDocument.Create();
        L.Add(V);
        AreEqual('1', Format(L.IndexOf(V)));
    end;

    [Test]
    procedure Document_ReadIntoAgain()
    var
        L: List of [XmlDocument];
        V: XmlDocument;
    begin
        XmlDocument.ReadFrom('<a/>', V);
        L.Add(V);
        XmlDocument.ReadFrom('<a/>', V);
        AreEqual('0', Format(L.IndexOf(V)));
    end;

    [Test]
    procedure Attribute_WrittenAfterAdd()
    var
        L: List of [XmlAttribute];
        E: XmlElement;
        V: XmlAttribute;
        S: XmlAttribute;
    begin
        E := XmlElement.Create('a');
        E.SetAttribute('k', '1');
        E.Attributes().Get('k', V);
        L.Add(V);
        E.SetAttribute('k', '2');
        E.Attributes().Get('k', S);
        AreEqual('1', Format(L.IndexOf(S)));
    end;

    [Test]
    procedure Attribute_WithNamespace()
    var
        L: List of [XmlAttribute];
        E: XmlElement;
        V: XmlAttribute;
        S: XmlAttribute;
    begin
        E := XmlElement.Create('e');
        V := XmlAttribute.Create('a', 'urn:p', '1');
        E.Add(V);
        E.Attributes().Get('a', 'urn:p', S);
        L.Add(V);
        AreEqual('1', Format(L.IndexOf(S)));
    end;

    [Test]
    procedure Remove_Statement()
    var
        L: List of [XmlElement];
        V: XmlElement;
    begin
        V := XmlElement.Create('a', '', 'x');
        L.Add(V);
        L.Add(V);
        L.Remove(V);
        AreEqual('1', Format(L.Count()));
        L.Remove(XmlElement.Create('a', '', 'x'));
        AreEqual('1', Format(L.Count()));
    end;

    [Test]
    procedure Caller_TryFunction()
    var
        L: List of [XmlElement];
        V: XmlElement;
    begin
        V := XmlElement.Create('a', '', 'x');
        L.Add(V);
        AreEqual('Yes', Format(TryFind(L, V)));
    end;

    [Test]
    procedure Caller_TableProcedure()
    var
        Row: Record "NB XL Row";
        L: List of [XmlElement];
        V: XmlElement;
    begin
        V := XmlElement.Create('a', '', 'x');
        L.Add(V);
        AreEqual('1', Format(Row.Find(L, V)));
    end;

    [Test]
    procedure Caller_Subscriber()
    var
        L: List of [XmlElement];
        V: XmlElement;
        At: Integer;
    begin
        V := XmlElement.Create('a', '', 'x');
        L.Add(V);
        OnFind(L, V, At);
        AreEqual('1', Format(At));
    end;

    [Test]
    procedure Carrier_ByValueList()
    var
        L: List of [XmlElement];
        V: XmlElement;
    begin
        V := XmlElement.Create('a', '', 'x');
        L.Add(V);
        AreEqual('1', Format(FindByValue(L, V)));
    end;

    [Test]
    procedure Carrier_ListInDictionary()
    var
        D: Dictionary of [Text, List of [XmlElement]];
        L: List of [XmlElement];
        V: XmlElement;
    begin
        V := XmlElement.Create('a', '', 'x');
        L.Add(V);
        D.Add('k', L);
        AreEqual('1', Format(D.Get('k').IndexOf(V)));
    end;

    [Test]
    procedure Carrier_GetRange()
    var
        L: List of [XmlElement];
        V: XmlElement;
    begin
        V := XmlElement.Create('a', '', 'x');
        L.Add(XmlElement.Create('b'));
        L.Add(V);
        AreEqual('1', Format(L.GetRange(2, 1).IndexOf(V)));
    end;

    [Test]
    procedure Carrier_Variant()
    var
        L: List of [XmlElement];
        V: XmlElement;
        S: XmlElement;
        X: Variant;
    begin
        V := XmlElement.Create('a', '', 'x');
        L.Add(V);
        X := V;
        S := X;
        AreEqual('1', Format(L.IndexOf(S)));
    end;

    [Test]
    procedure Refused_TwoUnassigned()
    var
        L: List of [XmlNode];
        U: XmlNode;
        U2: XmlNode;
        Found: Boolean;
    begin
        L.Add(U);
        asserterror Found := L.Contains(U2);
        AreEqual('InvalidComparison', GetLastErrorCode());
    end;

    [Test]
    procedure Refused_ArrayDocuments()
    var
        L: List of [XmlDocument];
        B: array[2] of XmlDocument;
    begin
        B[1].Add(XmlElement.Create('a'));
        L.Add(B[1]);
        AreEqual('Yes', Format(L.Contains(B[2])));
    end;

    [Test]
    procedure Refused_DeclarationOfSecondDocument()
    var
        L: List of [XmlDeclaration];
        D: XmlDocument;
        D2: XmlDocument;
        V: XmlDeclaration;
        S: XmlDeclaration;
    begin
        D := XmlDocument.Create();
        D2 := XmlDocument.Create();
        V := XmlDeclaration.Create('1.0', 'utf-8', 'yes');
        D.SetDeclaration(V);
        D2.SetDeclaration(V);
        D2.GetDeclaration(S);
        L.Add(V);
        AreEqual('1', Format(L.IndexOf(S)));
    end;

    [Test]
    procedure Refused_NodeListValue()
    var
        L: List of [XmlNodeList];
        V: XmlNodeList;
    begin
        V := XmlElement.Create('a', '', 'x').GetChildNodes();
        L.Add(V);
        AreEqual('Yes', Format(L.Contains(V)));
    end;

    [Test]
    procedure Refused_DictionaryKey()
    var
        D: Dictionary of [XmlNode, Integer];
        V: XmlNode;
    begin
        V := XmlElement.Create('a').AsXmlNode();
        D.Add(V, 1);
        AreEqual('Yes', Format(D.ContainsKey(V)));
    end;

    [Test]
    procedure Unchanged_Json()
    var
        L: List of [JsonObject];
        V: JsonObject;
    begin
        V.Add('a', 1);
        L.Add(V);
        AreEqual('1', Format(L.IndexOf(V)));
    end;

    [Test]
    procedure Unchanged_TextRemoveStatement()
    var
        L: List of [Text];
    begin
        L.Add('a');
        L.Remove('a');
        L.Remove('b');
        AreEqual('0', Format(L.Count()));
    end;
}
