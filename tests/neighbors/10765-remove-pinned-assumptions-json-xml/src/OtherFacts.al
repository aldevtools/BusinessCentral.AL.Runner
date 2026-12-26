// The same calls, receivers and counts with a fact the gate does not read: what the list holds, how the document was made,
// who catches the error.
codeunit 78651 "XGO Other Facts Tests"
{
    Subtype = Test;

    [Test]
    procedure Select_OneAttribute()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        Root('<r a="1"/>', Doc);
        Doc.SelectNodes('//@a', L);
        NodesOutOfRange(L, 1);
    end;

    [Test]
    procedure Select_OneText()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        Root('<r>t</r>', Doc);
        Doc.SelectNodes('//text()', L);
        NodesOutOfRange(L, 1);
    end;

    [Test]
    procedure Select_OneComment()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        Root('<r><!--c--></r>', Doc);
        Doc.SelectNodes('//comment()', L);
        NodesOutOfRange(L, 1);
    end;

    [Test]
    procedure Select_NodeHoldsDocument()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
        N: XmlNode;
    begin
        Root('<r><c/></r>', Doc);
        N := Doc.AsXmlNode();
        N.SelectNodes('//c', L);
        NodesOutOfRange(L, 1);
    end;

    [Test]
    procedure ChildNodes_OneCData()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        L := Root('<a><![CDATA[x]]></a>', Doc).GetChildNodes();
        NodesOutOfRange(L, 1);
    end;

    [Test]
    procedure Elements_BuiltElement()
    var
        L: XmlNodeList;
        E: XmlElement;
    begin
        E := XmlElement.Create('a');
        E.Add(XmlElement.Create('b'));
        L := E.GetChildElements();
        NodesOutOfRange(L, 1);
    end;

    [Test]
    procedure DocumentChildNodes_Built()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        Doc := XmlDocument.Create();
        Doc.Add(XmlElement.Create('r'));
        L := Doc.GetChildNodes();
        NodesOutOfRange(L, 1);
    end;

    [Test]
    procedure Elements_AfterRemoval()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
        E: XmlElement;
        N: XmlNode;
    begin
        E := Root('<a><b/><c/></a>', Doc);
        E.SelectSingleNode('c', N);
        N.Remove();
        L := E.GetChildElements();
        NodesOutOfRange(L, 1);
    end;

    [Test]
    procedure Elements_RemovedAfterTheList()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
        E: XmlElement;
        N: XmlNode;
    begin
        E := Root('<a><b/></a>', Doc);
        L := E.GetChildElements();
        E.SelectSingleNode('b', N);
        N.Remove();
        NodesOutOfRange(L, 1);
    end;

    [Test]
    procedure Select_InsideElementOfElement()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
        E: XmlElement;
        C: XmlElement;
        N: XmlNode;
    begin
        E := Root('<r><c><d/></c></r>', Doc);
        E.SelectSingleNode('c', N);
        C := N.AsXmlElement();
        C.SelectNodes('d', L);
        NodesOutOfRange(L, 1);
    end;

    [Test]
    procedure Attributes_AfterRemoveAttribute()
    var
        Doc: XmlDocument;
        A: XmlAttributeCollection;
        E: XmlElement;
    begin
        E := Root('<r a="1" b="2"/>', Doc);
        E.RemoveAttribute('a');
        A := E.Attributes();
        AttributesOutOfRange(A, 1);
    end;

    [Test]
    procedure Attributes_AfterRemoveAll()
    var
        Doc: XmlDocument;
        A: XmlAttributeCollection;
        E: XmlElement;
    begin
        E := Root('<r a="1" b="2"/>', Doc);
        E.RemoveAllAttributes();
        A := E.Attributes();
        AttributesOutOfRange(A, 0);
    end;

    [Test]
    procedure Attributes_AddedAfterTheCollection()
    var
        Doc: XmlDocument;
        A: XmlAttributeCollection;
        E: XmlElement;
    begin
        E := Root('<r a="1"/>', Doc);
        A := E.Attributes();
        E.SetAttribute('b', '2');
        AttributesOutOfRange(A, 2);
    end;

    [Test]
    procedure List_UnderAssertError()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
        N: XmlNode;
    begin
        Root('<r><c/></r>', Doc).SelectNodes('c', L);
        asserterror L.Get(2, N);
        Expect('Index out of bounds.');
    end;

    [Test]
    procedure Attributes_UnderAssertError()
    var
        Doc: XmlDocument;
        A: XmlAttributeCollection;
    begin
        A := Root('<r a="1"/>', Doc).Attributes();
        asserterror GetAttribute(A, 2);
        Expect('2');
    end;

    [Test]
    procedure List_UnderCodeunitRun()
    begin
        if Codeunit.Run(Codeunit::"XGO Raises") then
            Error('no error');
        Expect('Index out of bounds.');
    end;

    local procedure Root(Xml: Text; var Doc: XmlDocument) Result: XmlElement
    begin
        XmlDocument.ReadFrom(Xml, Doc);
        Doc.GetRoot(Result);
    end;

    local procedure GetAttribute(A: XmlAttributeCollection; Index: Integer)
    var
        X: XmlAttribute;
    begin
        A.Get(Index, X);
    end;

    [TryFunction]
    local procedure TryNode(L: XmlNodeList; Index: Integer)
    var
        N: XmlNode;
    begin
        L.Get(Index, N);
    end;

    [TryFunction]
    local procedure TryAttribute(A: XmlAttributeCollection; Index: Integer)
    begin
        GetAttribute(A, Index);
    end;

    local procedure Expect(Wanted: Text)
    begin
        if (GetLastErrorText() <> Wanted) or (GetLastErrorCode() <> 'IndexOutOfBounds') then
            Error('wanted %1, got %2 with code %3', Wanted, GetLastErrorText(), GetLastErrorCode());
        ClearLastError();
    end;

    local procedure Indexes(Count: Integer) Result: List of [Integer]
    begin
        Result.AddRange(-1, 0, Count + 1, Count + 2, 2147483647);
    end;

    local procedure NodesOutOfRange(L: XmlNodeList; Count: Integer)
    var
        Index: Integer;
    begin
        if L.Count() <> Count then
            Error('count %1', L.Count());
        foreach Index in Indexes(Count) do begin
            if TryNode(L, Index) then
                Error('no error at %1', Index);
            if Index = 0 then
                Expect('The parameter index must have a value greater than zero.')
            else
                Expect('Index out of bounds.');
        end;
    end;

    local procedure AttributesOutOfRange(A: XmlAttributeCollection; Count: Integer)
    var
        Index: Integer;
    begin
        if A.Count() <> Count then
            Error('count %1', A.Count());
        foreach Index in Indexes(Count) do begin
            if TryAttribute(A, Index) then
                Error('no error at %1', Index);
            Expect(Format(Index, 0, 9));
        end;
    end;
}

codeunit 78652 "XGO Raises"
{
    trigger OnRun()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
        N: XmlNode;
    begin
        XmlDocument.ReadFrom('<r><c/></r>', Doc);
        Doc.SelectNodes('//c', L);
        L.Get(2, N);
    end;
}
