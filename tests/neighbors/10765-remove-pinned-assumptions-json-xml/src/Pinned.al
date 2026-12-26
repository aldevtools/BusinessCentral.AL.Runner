// The lists and collections the corpus calls Get out of range on (corpus:"LT Xml List Get Bounds", corpus:"LT Xml List Get Receivers").
codeunit 78650 "XGO Pinned Tests"
{
    Subtype = Test;

    [Test]
    procedure ElementsNamed_3()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        L := Root('<a><b/><b/><b/></a>', Doc).GetChildElements('b');
        NodesOutOfRange(L, 3);
    end;

    [Test]
    procedure Elements_0()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        L := Root('<a/>', Doc).GetChildElements();
        NodesOutOfRange(L, 0);
    end;

    [Test]
    procedure Elements_1()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        L := Root('<a>t<b/></a>', Doc).GetChildElements();
        NodesOutOfRange(L, 1);
    end;

    [Test]
    procedure Elements_3()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        L := Root('<a><b/><c/><b/></a>', Doc).GetChildElements();
        NodesOutOfRange(L, 3);
    end;

    [Test]
    procedure ElementChildNodes_0()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        L := Root('<a/>', Doc).GetChildNodes();
        NodesOutOfRange(L, 0);
    end;

    [Test]
    procedure ElementChildNodes_1()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        L := Root('<a><b/></a>', Doc).GetChildNodes();
        NodesOutOfRange(L, 1);
    end;

    [Test]
    procedure ElementChildNodes_3()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        L := Root('<a>t<b/>u</a>', Doc).GetChildNodes();
        NodesOutOfRange(L, 3);
    end;

    [Test]
    procedure DocumentChildNodes_0()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        Doc := XmlDocument.Create();
        L := Doc.GetChildNodes();
        NodesOutOfRange(L, 0);
    end;

    [Test]
    procedure DocumentChildNodes_1()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        Root('<r/>', Doc);
        L := Doc.GetChildNodes();
        NodesOutOfRange(L, 1);
    end;

    [Test]
    procedure DocumentChildNodes_2()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        Root('<!--c--><r/>', Doc);
        L := Doc.GetChildNodes();
        NodesOutOfRange(L, 2);
    end;

    [Test]
    procedure DocumentSelect_0()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        Root('<r><c/></r>', Doc);
        Doc.SelectNodes('//x', L);
        NodesOutOfRange(L, 0);
    end;

    [Test]
    procedure DocumentSelect_1()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        Root('<r><c/></r>', Doc);
        Doc.SelectNodes('//c', L);
        NodesOutOfRange(L, 1);
    end;

    [Test]
    procedure ElementSelect_0()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        Root('<r><c/></r>', Doc).SelectNodes('x', L);
        NodesOutOfRange(L, 0);
    end;

    [Test]
    procedure ElementSelect_1()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        Root('<r><c/></r>', Doc).SelectNodes('c', L);
        NodesOutOfRange(L, 1);
    end;

    [Test]
    procedure DocumentSelectManager_2()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
        M: XmlNamespaceManager;
    begin
        Root('<r xmlns:p="urn:p"><p:c/><p:c/></r>', Doc);
        M.NameTable(Doc.NameTable());
        M.AddNamespace('p', 'urn:p');
        Doc.SelectNodes('//p:c', M, L);
        NodesOutOfRange(L, 2);
    end;

    [Test]
    procedure ElementDescendants_3()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
    begin
        L := Root('<a><b><c/></b><b/></a>', Doc).GetDescendantElements();
        NodesOutOfRange(L, 3);
    end;

    [Test]
    procedure Attributes_0()
    var
        Doc: XmlDocument;
        A: XmlAttributeCollection;
    begin
        A := Root('<r/>', Doc).Attributes();
        AttributesOutOfRange(A, 0);
    end;

    [Test]
    procedure Attributes_1()
    var
        Doc: XmlDocument;
        A: XmlAttributeCollection;
    begin
        A := Root('<r xmlns:p="urn:p"/>', Doc).Attributes();
        AttributesOutOfRange(A, 1);
    end;

    [Test]
    procedure Attributes_2()
    var
        Doc: XmlDocument;
        A: XmlAttributeCollection;
    begin
        A := Root('<r a="1" b="2"/>', Doc).Attributes();
        AttributesOutOfRange(A, 2);
    end;

    [Test]
    procedure Attributes_3()
    var
        Doc: XmlDocument;
        A: XmlAttributeCollection;
    begin
        A := Root('<r xmlns:p="urn:p" p:a="1" b="2"/>', Doc).Attributes();
        AttributesOutOfRange(A, 3);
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
