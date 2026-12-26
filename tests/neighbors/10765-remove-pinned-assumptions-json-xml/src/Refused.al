// A call, receiver, count or index the corpus does not measure stays refused. Last, as a refused test flags the tests after it.
codeunit 78653 "XGO Refused Tests"
{
    Subtype = Test;

    [Test]
    procedure ElementsNamed_1()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
        N: XmlNode;
    begin
        L := Root('<a><b/></a>', Doc).GetChildElements('b');
        asserterror L.Get(2, N);
    end;

    [Test]
    procedure ElementsNamed_WithNamespace()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
        N: XmlNode;
    begin
        L := Root('<a><b/><b/><b/></a>', Doc).GetChildElements('b', '');
        asserterror L.Get(4, N);
    end;

    [Test]
    procedure Elements_2()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
        N: XmlNode;
    begin
        L := Root('<a><b/><b/></a>', Doc).GetChildElements();
        asserterror L.Get(3, N);
    end;

    [Test]
    procedure Elements_IndexMinusTwo()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
        N: XmlNode;
    begin
        L := Root('<a><b/></a>', Doc).GetChildElements();
        asserterror L.Get(-2, N);
    end;

    [Test]
    procedure Elements_IndexCountPlusThree()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
        N: XmlNode;
    begin
        L := Root('<a><b/></a>', Doc).GetChildElements();
        asserterror L.Get(4, N);
    end;

    [Test]
    procedure ElementChildNodes_2()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
        N: XmlNode;
    begin
        L := Root('<a>t<b/></a>', Doc).GetChildNodes();
        asserterror L.Get(3, N);
    end;

    [Test]
    procedure DocumentChildNodes_3()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
        N: XmlNode;
    begin
        Root('<!--c--><!--d--><r/>', Doc);
        L := Doc.GetChildNodes();
        asserterror L.Get(4, N);
    end;

    [Test]
    procedure DocumentSelect_2()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
        N: XmlNode;
    begin
        Root('<r><c/><c/></r>', Doc);
        Doc.SelectNodes('//c', L);
        asserterror L.Get(3, N);
    end;

    [Test]
    procedure ElementSelectManager_1()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
        E: XmlElement;
        N: XmlNode;
        M: XmlNamespaceManager;
    begin
        E := Root('<r xmlns:p="urn:p"><p:c/></r>', Doc);
        M.NameTable(Doc.NameTable());
        M.AddNamespace('p', 'urn:p');
        E.SelectNodes('p:c', M, L);
        asserterror L.Get(2, N);
    end;

    [Test]
    procedure ElementDescendants_1()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
        N: XmlNode;
    begin
        L := Root('<a><b/></a>', Doc).GetDescendantElements();
        asserterror L.Get(2, N);
    end;

    [Test]
    procedure ElementDescendantNodes_1()
    var
        Doc: XmlDocument;
        L: XmlNodeList;
        N: XmlNode;
    begin
        L := Root('<a><b/></a>', Doc).GetDescendantNodes();
        asserterror L.Get(2, N);
    end;

    [Test]
    procedure Attributes_4()
    var
        Doc: XmlDocument;
        A: XmlAttributeCollection;
    begin
        A := Root('<r a="1" b="2" c="3" d="4"/>', Doc).Attributes();
        asserterror GetAttribute(A, 5);
    end;

    [Test]
    procedure Attributes_IndexMinusTwo()
    var
        Doc: XmlDocument;
        A: XmlAttributeCollection;
    begin
        A := Root('<r a="1"/>', Doc).Attributes();
        asserterror GetAttribute(A, -2);
    end;

    [Test]
    procedure Attributes_IndexCountPlusThree()
    var
        Doc: XmlDocument;
        A: XmlAttributeCollection;
    begin
        A := Root('<r a="1"/>', Doc).Attributes();
        asserterror GetAttribute(A, 4);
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
}
