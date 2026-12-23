// Neighbors of SelectNodes and SelectSingleNode with an attribute as the context node (al-runner issue 10153).
// Each test asserts what BC answers (corpus PR 1883, LT P97 Attr Query).
codeunit 50230 "NXA Attr Context"
{
    Subtype = Test;

    var
        Doc: XmlDocument;

    local procedure Load()
    begin
        XmlDocument.ReadFrom('<r xmlns:n="urn:n" p="1" x="2" n:q="3"><c k="a"/><c k="b"><d/></c><x/></r>', Doc);
    end;

    local procedure NodeX(var N: XmlNode)
    begin
        Load();
        Doc.SelectSingleNode('/r/@x', N);
    end;

    local procedure AttrX(var A: XmlAttribute)
    var
        Root: XmlElement;
    begin
        Load();
        Doc.GetRoot(Root);
        Root.Attributes().Get('x', A);
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1] want [%2]', Got, Want);
    end;

    [Test]
    procedure Issue_Repro()
    var
        D: XmlDocument;
        N: XmlNode;
        A: XmlAttribute;
        Ok: Boolean;
        S: Text;
    begin
        XmlDocument.ReadFrom('<r><b id=''1''>x</b><b id=''2''>y</b><c>z</c><d><b id=''3''>w</b></d></r>', D);
        D.SelectSingleNode('/r/b[1]/@id', N);
        Ok := N.SelectSingleNode('..', N);
        if N.IsXmlElement() then begin
            S := N.AsXmlElement().Name();
            if N.AsXmlElement().Attributes().Get('id', A) then S += '|' + A.Value();
        end;
        Check(StrSubstNo('%1|%2|%3', Ok, S, N.IsXmlAttribute()), 'No||Yes');
    end;

    [Test]
    procedure Node_Single_Parent()
    var
        N: XmlNode;
        F: XmlNode;
    begin
        NodeX(N);
        Check(Format(N.SelectSingleNode('parent::*', F)), 'No');
    end;

    [Test]
    procedure Node_Nodes_Ancestor()
    var
        N: XmlNode;
        L: XmlNodeList;
    begin
        NodeX(N);
        Check(Format(N.SelectNodes('ancestor::*', L)) + ':' + Format(L.Count()), 'No:0');
    end;

    [Test]
    procedure Node_Single_Self()
    var
        N: XmlNode;
        F: XmlNode;
    begin
        NodeX(N);
        Check(Format(N.SelectSingleNode('self::node()', F)), 'No');
    end;

    [Test]
    procedure Node_FromList_Single_ChildOfParent()
    var
        N: XmlNode;
        F: XmlNode;
        L: XmlNodeList;
    begin
        Load();
        Doc.SelectNodes('/r/@x', L);
        L.Get(1, N);
        Check(Format(N.SelectSingleNode('../x', F)), 'No');
    end;

    [Test]
    procedure Node_AsXmlNode_Nodes_Absolute()
    var
        A: XmlAttribute;
        L: XmlNodeList;
    begin
        AttrX(A);
        Check(Format(A.AsXmlNode().SelectNodes('/r', L)) + ':' + Format(L.Count()), 'No:0');
    end;

    [Test]
    procedure Node_Detached_Nodes_Self()
    var
        N: XmlNode;
        L: XmlNodeList;
    begin
        N := XmlAttribute.Create('x', '2').AsXmlNode();
        Check(Format(N.SelectNodes('.', L)) + ':' + Format(L.Count()), 'No:0');
    end;

    [Test]
    procedure Node_WithManager_Single_Parent()
    var
        N: XmlNode;
        F: XmlNode;
        Mgr: XmlNamespaceManager;
    begin
        NodeX(N);
        Mgr.AddNamespace('m', 'urn:n');
        Check(Format(N.SelectSingleNode('..', Mgr, F)), 'No');
    end;

    [Test]
    procedure Node_WithManager_Nodes_Prefixed()
    var
        N: XmlNode;
        L: XmlNodeList;
        Mgr: XmlNamespaceManager;
    begin
        NodeX(N);
        Mgr.AddNamespace('m', 'urn:n');
        Check(Format(N.SelectNodes('../m:c', Mgr, L)) + ':' + Format(L.Count()), 'No:0');
    end;

    [Test]
    procedure Node_InvalidPath_NoLastError()
    var
        N: XmlNode;
        L: XmlNodeList;
    begin
        NodeX(N);
        ClearLastError();
        Check(Format(N.SelectNodes('[[', L)) + '|' + GetLastErrorText(), 'No|');
    end;

    [TryFunction]
    local procedure Fail()
    begin
        Error('prior');
    end;

    [Test]
    procedure Node_PriorLastErrorKept()
    var
        N: XmlNode;
        F: XmlNode;
    begin
        NodeX(N);
        if Fail() then;
        Check(Format(N.SelectSingleNode('..', F)) + '|' + GetLastErrorText(), 'No|prior');
    end;

    [Test]
    procedure Node_Statement_Single()
    var
        N: XmlNode;
        F: XmlNode;
    begin
        NodeX(N);
        asserterror N.SelectSingleNode('..', F);
        Check(GetLastErrorText() + '|' + GetLastErrorCode(), 'The requested operation is not supported.|NotSupportedOperation');
    end;

    [Test]
    procedure Node_Statement_Nodes_InvalidPath()
    var
        N: XmlNode;
        L: XmlNodeList;
    begin
        NodeX(N);
        asserterror N.SelectNodes('[[', L);
        Check(GetLastErrorText() + '|' + GetLastErrorCode(), 'The requested operation is not supported.|NotSupportedOperation');
    end;

    [Test]
    procedure Node_Statement_Single_WithManager()
    var
        N: XmlNode;
        F: XmlNode;
        Mgr: XmlNamespaceManager;
    begin
        NodeX(N);
        Mgr.AddNamespace('m', 'urn:n');
        asserterror N.SelectSingleNode('..', Mgr, F);
        Check(GetLastErrorText() + '|' + GetLastErrorCode(), 'The requested operation is not supported.|NotSupportedOperation');
    end;

    [Test]
    procedure Node_ElementWithoutDocument()
    var
        E: XmlElement;
        A: XmlAttribute;
        F: XmlNode;
    begin
        E := XmlElement.Create('e');
        E.SetAttribute('x', '2');
        E.Attributes().Get('x', A);
        Check(Format(A.AsXmlNode().SelectSingleNode('..', F)), 'No');
    end;

    [Test]
    procedure Node_NamespaceDeclaration()
    var
        Root: XmlElement;
        A: XmlAttribute;
        F: XmlNode;
    begin
        Load();
        Doc.GetRoot(Root);
        Root.Attributes().Get(1, A);
        Check(Format(A.AsXmlNode().SelectSingleNode('..', F)), 'No');
    end;

    [Test]
    procedure Attr_Single_Parent_Pinned()
    var
        A: XmlAttribute;
        F: XmlNode;
    begin
        AttrX(A);
        Check(Format(A.SelectSingleNode('..', F)), 'No');
    end;

    [Test]
    procedure Attr_Nodes_SelfNode()
    var
        A: XmlAttribute;
        L: XmlNodeList;
    begin
        AttrX(A);
        Check(Format(A.SelectNodes('self::node()', L)) + ':' + Format(L.Count()), 'No:0');
    end;

    [Test]
    procedure Attr_Statement_Single()
    var
        A: XmlAttribute;
        F: XmlNode;
    begin
        AttrX(A);
        asserterror A.SelectSingleNode('/r', F);
        Check(GetLastErrorText() + '|' + GetLastErrorCode(), 'The requested operation is not supported.|NotSupportedOperation');
    end;

    [Test]
    procedure Attr_Uninitialised_Nodes()
    var
        A: XmlAttribute;
        L: XmlNodeList;
    begin
        asserterror A.SelectNodes('.', L);
        Check(GetLastErrorText() + '|' + GetLastErrorCode(), 'Microsoft.Dynamics.Nav.Runtime.NavXmlNode variable not initialized.|NotInitialized');
    end;

    // Main's refusal: the namespace manager form on an unassigned XmlAttribute is not measured.
    [Test]
    procedure Attr_Uninitialised_WithManager()
    var
        A: XmlAttribute;
        L: XmlNodeList;
        Mgr: XmlNamespaceManager;
    begin
        asserterror A.SelectNodes('.', Mgr, L);
    end;

    // Probe cells (standalone app on BC 27.5, 28.5 and 29.0, identical): the output of an attribute context is left alone.
    [Test]
    procedure Attr_List_Holding_Nodes_Kept()
    var
        N: XmlNode;
        A: XmlAttribute;
        L: XmlNodeList;
        Mgr: XmlNamespaceManager;
        S: Text;
    begin
        Mgr.AddNamespace('m', 'urn:n');
        NodeX(N);
        Doc.SelectNodes('//c', L);
        S := Format(N.SelectNodes('..', L)) + ':' + Format(L.Count());
        Doc.SelectNodes('//c', L);
        S += '|' + Format(N.SelectNodes('..', Mgr, L)) + ':' + Format(L.Count());
        AttrX(A);
        Doc.SelectNodes('//c', L);
        S += '|' + Format(A.SelectNodes('..', L)) + ':' + Format(L.Count());
        Doc.SelectNodes('//c', L);
        S += '|' + Format(A.SelectNodes('..', Mgr, L)) + ':' + Format(L.Count());
        Check(S, 'No:2|No:2|No:2|No:2');
    end;

    [Test]
    procedure Attr_List_Holding_Nodes_Kept_Statement()
    var
        A: XmlAttribute;
        L: XmlNodeList;
    begin
        AttrX(A);
        Doc.SelectNodes('//c', L);
        asserterror A.SelectNodes('..', L);
        Check(GetLastErrorText() + '|' + Format(L.Count()), 'The requested operation is not supported.|2');
    end;

    [Test]
    procedure Attr_Single_Output_Kept()
    var
        N: XmlNode;
        A: XmlAttribute;
        F: XmlNode;
        Mgr: XmlNamespaceManager;
        S: Text;
    begin
        Mgr.AddNamespace('m', 'urn:n');
        NodeX(N);
        Doc.SelectSingleNode('//c', F);
        S := Format(N.SelectSingleNode('..', F)) + ':' + F.AsXmlElement().Name();
        AttrX(A);
        Doc.SelectSingleNode('//c', F);
        S += '|' + Format(A.SelectSingleNode('..', F)) + ':' + F.AsXmlElement().Name();
        Doc.SelectSingleNode('//c', F);
        S += '|' + Format(A.SelectSingleNode('..', Mgr, F)) + ':' + F.AsXmlElement().Name();
        Check(S, 'No:c|No:c|No:c');
    end;

    [Test]
    procedure Attr_Single_NeverAssigned_Output_Stays_Unassigned()
    var
        N: XmlNode;
        G: XmlNode;
        P: XmlElement;
        Ok: Boolean;
    begin
        NodeX(N);
        Ok := N.SelectSingleNode('..', G);
        asserterror Ok := G.GetParent(P);
        Check(GetLastErrorText() + '|' + Format(G.IsXmlText()) + '|' + Format(G.IsXmlDocument()), 'Microsoft.Dynamics.Nav.Runtime.NavXmlNode variable not initialized.|No|No');
    end;

    [Test]
    procedure Node_Nodes_OtherAxes_And_Functions()
    var
        N: XmlNode;
        L: XmlNodeList;
        F: XmlNode;
        P: Text;
        S: Text;
    begin
        foreach P in 'child::*~descendant::*~following-sibling::*~attribute::*~@*~text()~../c[@k=''b'']~../c | ../x~count(../c)~string(.)'.Split('~') do begin
            NodeX(N);
            S += Format(N.SelectNodes(P, L)) + ':' + Format(L.Count()) + ',' + Format(N.SelectSingleNode(P, F)) + ';';
        end;
        Check(S, 'No:0,No;No:0,No;No:0,No;No:0,No;No:0,No;No:0,No;No:0,No;No:0,No;No:0,No;No:0,No;');
    end;

    // The unassigned XmlAttribute state the probe measured (same text and code as a never-assigned one): a variable a Get
    // found nothing for. A cleared XmlAttribute stays refused (Clear of an XmlAttribute value).
    [Test]
    procedure Attr_MissedGet_Uninitialised()
    var
        B: XmlAttribute;
        Root: XmlElement;
        L: XmlNodeList;
        Ok: Boolean;
    begin
        Load();
        Doc.GetRoot(Root);
        Ok := Root.Attributes().Get('nope', B);
        asserterror Ok := B.SelectNodes('.', L);
        Check(GetLastErrorCode(), 'NotInitialized');
    end;

    // Cells corpus:"LT P97 Attr Query" does not pin for an XmlAttribute (another method, manager form or detached state of a
    // pinned path): the answer is the same, flagged.
    [Test]
    procedure Attr_Single_TextFunction_Unpinned()
    var
        A: XmlAttribute;
        F: XmlNode;
    begin
        AttrX(A);
        Check(Format(A.SelectSingleNode('text()', F)), 'No');
    end;

    [Test]
    procedure Attr_Nodes_Self_WithManager_Unpinned()
    var
        A: XmlAttribute;
        L: XmlNodeList;
        Mgr: XmlNamespaceManager;
    begin
        AttrX(A);
        Mgr.AddNamespace('m', 'urn:n');
        Check(Format(A.SelectNodes('.', Mgr, L)) + ':' + Format(L.Count()), 'No:0');
    end;

    [Test]
    procedure Attr_Detached_Nodes_ChildOfParent_Unpinned()
    var
        A: XmlAttribute;
        L: XmlNodeList;
    begin
        A := XmlAttribute.Create('x', '2');
        Check(Format(A.SelectNodes('../c', L)) + ':' + Format(L.Count()), 'No:0');
    end;

    [Test]
    procedure Attr_Single_Holding_Node_Unpinned()
    var
        A: XmlAttribute;
        F: XmlNode;
    begin
        AttrX(A);
        Doc.SelectSingleNode('//c', F);
        Check(Format(A.SelectSingleNode('..', F)) + ':' + F.AsXmlElement().Name(), 'No:c');
    end;

    // Controls: an element and a text node evaluate the path as before.
    [Test]
    procedure Element_Parent()
    var
        N: XmlNode;
        F: XmlNode;
    begin
        Load();
        Doc.SelectSingleNode('/r/c[2]/d', N);
        if not N.SelectSingleNode('..', F) then
            Error('no parent');
        Check(F.AsXmlElement().Name(), 'c');
    end;

    [Test]
    procedure Text_Parent()
    var
        D: XmlDocument;
        N: XmlNode;
        F: XmlNode;
    begin
        XmlDocument.ReadFrom('<r><c>z</c></r>', D);
        D.SelectSingleNode('/r/c/text()', N);
        if not N.SelectSingleNode('..', F) then
            Error('no parent');
        Check(F.AsXmlElement().Name(), 'c');
    end;

    [Test]
    procedure Element_Statement_NotFound()
    var
        N: XmlNode;
        F: XmlNode;
    begin
        Load();
        Doc.SelectSingleNode('/r/c[1]', N);
        asserterror N.SelectSingleNode('zzz', F);
        Check(GetLastErrorText(), 'The XPath query ''zzz'' does not match any nodes.');
    end;
}
