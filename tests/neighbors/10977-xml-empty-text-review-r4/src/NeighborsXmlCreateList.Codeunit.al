codeunit 50810 "NXE R4 Lists"
{
    // Round 4: XmlElement.Create with a node list whose members include a document type, a comment, a processing instruction and the
    // document itself, and the forms with a namespace text before the list. Expected values are the ones BC gave on 27.5, 28.5 and 29.0
    // (corpus branch p1220-review-cells, tests/al-language/xml/XmlElementCreateNodeList.al, "LT Xml CreateList Cells").
    Subtype = Test;

    var
        Doc: XmlDocument;
        Root: XmlElement;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('Expected [%1] but was [%2]', Expected, Actual);
    end;

    local procedure Written(El: XmlElement) T: Text
    begin
        El.WriteTo(T);
    end;

    local procedure Children(El: XmlElement): Integer
    begin
        exit(El.GetChildNodes().Count());
    end;

    // The document: document type, comment, processing instruction, root.
    local procedure BuildDoc(WithDocType: Boolean)
    begin
        Doc := XmlDocument.Create();
        Root := XmlElement.Create('r');
        Root.SetAttribute('a', '1');
        if WithDocType then
            Doc.Add(XmlDocumentType.Create('r', '', '', '<!ELEMENT r ANY>'));
        Doc.Add(XmlComment.Create('cmC'));
        Doc.Add(XmlProcessingInstruction.Create('piP', 'data'));
        Doc.Add(Root);
    end;

    [Test]
    procedure DocList_DocTypeCommentPiRoot_OneTextNode()
    var
        El: XmlElement;
    begin
        BuildDoc(true);
        El := XmlElement.Create('n', Doc.GetChildNodes());
        Check(Format(Children(El)) + '|' + Written(El),
            '1|<n>&lt;!DOCTYPE r PUBLIC "" ""[&lt;!ELEMENT r ANY&gt;]&gt;&lt;!--cmC--&gt;&lt;?piP data?&gt;&lt;r a="1" /&gt;</n>');
    end;

    [Test]
    procedure DocList_NoDocType_OneTextNode()
    var
        El: XmlElement;
    begin
        BuildDoc(false);
        El := XmlElement.Create('n', Doc.GetChildNodes());
        Check(Format(Children(El)) + '|' + Written(El), '1|<n>&lt;!--cmC--&gt;&lt;?piP data?&gt;&lt;r a="1" /&gt;</n>');
    end;

    [Test]
    procedure DocList_NamespaceTextThenList_NamespaceKept()
    var
        El: XmlElement;
    begin
        BuildDoc(false);
        El := XmlElement.Create('n', 'x', Doc.GetChildNodes());
        Check(Format(Children(El)) + '|' + Written(El), '1|<n xmlns="x">&lt;!--cmC--&gt;&lt;?piP data?&gt;&lt;r a="1" /&gt;</n>');
    end;

    [Test]
    procedure DocList_EmptyNamespaceThenList_NoNamespace()
    var
        El: XmlElement;
    begin
        BuildDoc(false);
        El := XmlElement.Create('n', '', Doc.GetChildNodes());
        Check(Format(Children(El)) + '|' + Written(El), '1|<n>&lt;!--cmC--&gt;&lt;?piP data?&gt;&lt;r a="1" /&gt;</n>');
    end;

    [Test]
    procedure XPath_Slash_DocumentIsTheMember()
    var
        L: XmlNodeList;
        El: XmlElement;
    begin
        BuildDoc(false);
        Check(Format(Doc.SelectNodes('/', L)), 'Yes');
        Check(Format(L.Count()), '1');
        El := XmlElement.Create('n', L);
        Check(Format(Children(El)), '1');
    end;
}

codeunit 50811 "NXE R4 Lists Refused"
{
    // Shapes with no cell: main's answer stays (a refusal of the list as content).
    Subtype = Test;

    var
        Doc: XmlDocument;

    local procedure Build()
    begin
        Doc := XmlDocument.Create();
        Doc.Add(XmlComment.Create('cmC'));
        Doc.Add(XmlElement.Create('r'));
    end;

    [Test]
    procedure NamespaceThenEmptyList()
    var
        L: XmlNodeList;
        El: XmlElement;
    begin
        El := XmlElement.Create('n', 'x', L);
    end;

    [Test]
    procedure NamespaceThenListThenText()
    var
        El: XmlElement;
    begin
        Build();
        El := XmlElement.Create('n', 'x', Doc.GetChildNodes(), 'y');
    end;

    [Test]
    procedure NamespaceThenTwoLists()
    var
        El: XmlElement;
    begin
        Build();
        El := XmlElement.Create('n', 'x', Doc.GetChildNodes(), Doc.GetChildNodes());
    end;

    [Test]
    procedure NamespaceThenTextThenList()
    var
        El: XmlElement;
    begin
        Build();
        El := XmlElement.Create('n', 'x', 'y', Doc.GetChildNodes());
    end;

    [Test]
    procedure AddOfList_Unchanged()
    var
        El: XmlElement;
    begin
        Build();
        El := XmlElement.Create('n');
        El.Add(Doc.GetChildNodes());
    end;
}

codeunit 50812 "NXE R4 XPath"
{
    // The XPath test node() with a document type (main lists the document type, BC does not), and the neighbors that keep main's answer.
    // A codeunit of its own: the tests of a codeunit run in one session and one refusal marks the ones after it.
    Subtype = Test;

    var
        Doc: XmlDocument;
        Root: XmlElement;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('Expected [%1] but was [%2]', Expected, Actual);
    end;

    local procedure BuildDoc(WithDocType: Boolean)
    begin
        Doc := XmlDocument.Create();
        Root := XmlElement.Create('r');
        Root.SetAttribute('a', '1');
        if WithDocType then
            Doc.Add(XmlDocumentType.Create('r', '', '', '<!ELEMENT r ANY>'));
        Doc.Add(XmlComment.Create('cmC'));
        Doc.Add(XmlProcessingInstruction.Create('piP', 'data'));
        Doc.Add(Root);
    end;

    [Test]
    procedure XPath_NodeTest_SkipsDocType()
    var
        L: XmlNodeList;
    begin
        BuildDoc(true);
        Check(Format(Doc.GetChildNodes().Count()), '4');
        Check(Format(Doc.SelectNodes('/node()', L)), 'Yes');
        Check(Format(L.Count()), '3');
        Check(Format(Doc.SelectNodes('//node()', L)), 'Yes');
        Check(Format(L.Count()), '3');
    end;

    [Test]
    procedure XPath_PrecedingSibling_SkipsDocType()
    var
        L: XmlNodeList;
    begin
        BuildDoc(true);
        Check(Format(Root.SelectNodes('preceding-sibling::node()', L)), 'Yes');
        Check(Format(L.Count()), '2');
    end;

    [Test]
    procedure XPath_NodeTest_NoDocType_Unchanged()
    var
        L: XmlNodeList;
    begin
        BuildDoc(false);
        Check(Format(Doc.SelectNodes('/node()', L)), 'Yes');
        Check(Format(L.Count()), '3');
    end;

    [Test]
    procedure XPath_SlashSlashName_WithDocType_CleanPass()
    var
        L: XmlNodeList;
        N: XmlNode;
    begin
        // Round 5: the node() the parser adds for `//` matches the document type too and changes nothing, so no assumption is recorded.
        BuildDoc(true);
        Check(Format(Doc.SelectNodes('//r', L)), 'Yes');
        Check(Format(L.Count()), '1');
        Check(Format(Doc.SelectSingleNode('//r', N)), 'Yes');
        Check(Format(Root.SelectNodes('//r/@a', L)), 'Yes');
        Check(Format(L.Count()), '1');
    end;

    [Test]
    procedure XPath_SlashSlashDot_WithDocType_CleanPass()
    var
        L: XmlNodeList;
    begin
        // Round 6: the `.` step is added by the parser, not written as node(): same count as on main, no assumption.
        BuildDoc(true);
        Check(Format(Doc.SelectNodes('//.', L)), 'Yes');
        Check(Format(L.Count()), '5');
        Check(Format(Doc.SelectNodes('/.', L)), 'Yes');
        Check(Format(L.Count()), '1');
        Check(Format(Root.SelectNodes('..', L)), 'Yes');
        Check(Format(L.Count()), '1');
    end;

    [Test]
    procedure XPath_ElementTest_WithDocType_Unchanged()
    var
        L: XmlNodeList;
    begin
        BuildDoc(true);
        Check(Format(Doc.SelectNodes('/*', L)), 'Yes');
        Check(Format(L.Count()), '1');
    end;
}
