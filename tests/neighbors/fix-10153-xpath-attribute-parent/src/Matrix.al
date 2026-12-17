// Neighbors of the round-2 review of PR 10165: more paths, every manager state, the Clear states of an empty
// XmlAttribute and the output states a query or Clear leaves (al-runner issue 10153). Each test asserts what BC answers
// (corpus PR 1883 LT P97 Attr Query, corpus PR 2102 LT Xml Attr XPath Outputs).
codeunit 50231 "NXA Attr Matrix"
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

    local procedure ErrorOf(): Text
    begin
        exit(GetLastErrorText() + '|' + GetLastErrorCode());
    end;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1] want [%2]', Got, Want);
    end;


    local procedure MorePaths(var P: List of [Text])
    begin
        P.Add('namespace::*');
        P.Add('ancestor-or-self::*');
        P.Add('following::*');
        P.Add('preceding::*');
        P.Add('name()');
        P.Add('local-name()');
        P.Add('position()');
        P.Add('last()');
        P.Add('not(.)');
        P.Add('''lit''');
        P.Add('$v');
    end;

    // Kind 0 = XmlNode holding an attribute, 1 = XmlAttribute. Meth 0 = SelectNodes, 1 = SelectSingleNode.
    // Mgr 0 = none, 1 = never-assigned manager, 2 = manager with the prefix m. Result: the answer, then the output as it was.
    local procedure Select(Kind: Integer; Meth: Integer; Mgr: Integer; Used: Boolean; P: Text): Text
    var
        N: XmlNode;
        A: XmlAttribute;
        L: XmlNodeList;
        F: XmlNode;
        UM: XmlNamespaceManager;
        BM: XmlNamespaceManager;
        Ok: Boolean;
    begin
        BM.AddNamespace('m', 'urn:n');
        if Kind = 0 then
            NodeX(N)
        else
            AttrX(A);
        Doc.SelectNodes('//c', L);
        Doc.SelectSingleNode('//c', F);
        if Used then begin
            if (Kind = 0) and (Meth = 0) and (Mgr = 0) then Ok := N.SelectNodes(P, L);
            if (Kind = 0) and (Meth = 0) and (Mgr = 1) then Ok := N.SelectNodes(P, UM, L);
            if (Kind = 0) and (Meth = 0) and (Mgr = 2) then Ok := N.SelectNodes(P, BM, L);
            if (Kind = 0) and (Meth = 1) and (Mgr = 0) then Ok := N.SelectSingleNode(P, F);
            if (Kind = 0) and (Meth = 1) and (Mgr = 1) then Ok := N.SelectSingleNode(P, UM, F);
            if (Kind = 0) and (Meth = 1) and (Mgr = 2) then Ok := N.SelectSingleNode(P, BM, F);
            if (Kind = 1) and (Meth = 0) and (Mgr = 0) then Ok := A.SelectNodes(P, L);
            if (Kind = 1) and (Meth = 0) and (Mgr = 1) then Ok := A.SelectNodes(P, UM, L);
            if (Kind = 1) and (Meth = 0) and (Mgr = 2) then Ok := A.SelectNodes(P, BM, L);
            if (Kind = 1) and (Meth = 1) and (Mgr = 0) then Ok := A.SelectSingleNode(P, F);
            if (Kind = 1) and (Meth = 1) and (Mgr = 1) then Ok := A.SelectSingleNode(P, UM, F);
            if (Kind = 1) and (Meth = 1) and (Mgr = 2) then Ok := A.SelectSingleNode(P, BM, F);
            exit(Format(Ok) + ':' + Format(L.Count()) + ':' + Format(F.IsXmlElement()));
        end;
        if (Kind = 0) and (Meth = 0) and (Mgr = 0) then asserterror N.SelectNodes(P, L);
        if (Kind = 0) and (Meth = 0) and (Mgr = 1) then asserterror N.SelectNodes(P, UM, L);
        if (Kind = 0) and (Meth = 0) and (Mgr = 2) then asserterror N.SelectNodes(P, BM, L);
        if (Kind = 0) and (Meth = 1) and (Mgr = 0) then asserterror N.SelectSingleNode(P, F);
        if (Kind = 0) and (Meth = 1) and (Mgr = 1) then asserterror N.SelectSingleNode(P, UM, F);
        if (Kind = 0) and (Meth = 1) and (Mgr = 2) then asserterror N.SelectSingleNode(P, BM, F);
        if (Kind = 1) and (Meth = 0) and (Mgr = 0) then asserterror A.SelectNodes(P, L);
        if (Kind = 1) and (Meth = 0) and (Mgr = 1) then asserterror A.SelectNodes(P, UM, L);
        if (Kind = 1) and (Meth = 0) and (Mgr = 2) then asserterror A.SelectNodes(P, BM, L);
        if (Kind = 1) and (Meth = 1) and (Mgr = 0) then asserterror A.SelectSingleNode(P, F);
        if (Kind = 1) and (Meth = 1) and (Mgr = 1) then asserterror A.SelectSingleNode(P, UM, F);
        if (Kind = 1) and (Meth = 1) and (Mgr = 2) then asserterror A.SelectSingleNode(P, BM, F);
        exit(ErrorOf() + ':' + Format(L.Count()) + ':' + Format(F.IsXmlElement()));
    end;

    // Every path, receiver, method, manager and form of the matrix gives the same answer: false (the statement form
    // raises NotSupportedOperation) and the list (2 nodes) and the node (an element) as they were.
    local procedure AllSame(Used: Boolean): Text
    var
        Paths: List of [Text];
        P: Text;
        Kind: Integer;
        Meth: Integer;
        Mgr: Integer;
        Seen: Text;
        R: Text;
    begin
        MorePaths(Paths);
        foreach P in Paths do
            for Kind := 0 to 1 do
                for Meth := 0 to 1 do
                    for Mgr := 0 to 2 do begin
                        R := Select(Kind, Meth, Mgr, Used, P);
                        if StrPos(Seen, '[' + R + ']') = 0 then
                            Seen += '[' + R + ']';
                    end;
        exit(Seen);
    end;

    [Test]
    procedure More_Paths_Every_Receiver_Method_Manager()
    begin
        Check(AllSame(true), '[No:2:Yes]');
        Check(AllSame(false), '[The requested operation is not supported.|NotSupportedOperation:2:Yes]');
    end;

    // One state of an empty XmlAttribute in its own fresh local, so no earlier Clear touches the control.
    // St 0 = never assigned, 1 = after a Get that found nothing, 2 = Clear of never assigned, 3 = Clear after the miss.
    local procedure ClearState(St: Integer; Meth: Integer; Used: Boolean): Text
    var
        A: XmlAttribute;
        Root: XmlElement;
        L: XmlNodeList;
        F: XmlNode;
        Ok: Boolean;
    begin
        Load();
        Doc.GetRoot(Root);
        if St in [1, 3] then
            Ok := Root.Attributes().Get('nope', A);
        if St in [2, 3] then
            Clear(A);
        if Used then begin
            if Meth = 0 then
                asserterror Ok := A.SelectNodes('.', L)
            else
                asserterror Ok := A.SelectSingleNode('.', F);
        end else
            if Meth = 0 then
                asserterror A.SelectNodes('..', L)
            else
                asserterror A.SelectSingleNode('..', F);
        exit(ErrorOf());
    end;

    [Test]
    procedure Unassigned_Attribute_Clear_States()
    var
        Meth: Integer;
        St: Integer;
        Used: Integer;
        Seen: Text;
        R: Text;
    begin
        for St := 0 to 3 do
            for Meth := 0 to 1 do
                for Used := 0 to 1 do begin
                    R := ClearState(St, Meth, Used = 1);
                    if StrPos(Seen, '[' + R + ']') = 0 then
                        Seen += '[' + R + ']';
                end;
        Check(Seen, '[Microsoft.Dynamics.Nav.Runtime.NavXmlNode variable not initialized.|NotInitialized]');
    end;

    // Manager states no cell measured. The answer is not asserted (BC's is unmeasured, the runner keeps main's); the
    // test only runs each state, both methods, both forms, in its own fresh locals.
    // St 0 = initialized, no binding; 1 = binding declared in an inner scope; 2 = base binding and an empty inner scope;
    // 3 = base binding and another in an inner scope; 4 = base binding removed.
    local procedure UnmeasuredManager(St: Integer; Meth: Integer; Used: Boolean)
    var
        A: XmlAttribute;
        L: XmlNodeList;
        F: XmlNode;
        M: XmlNamespaceManager;
        Ok: Boolean;
    begin
        AttrX(A);
        case St of
            0:
                begin
                    M.PushScope();
                    M.PopScope();
                end;
            1:
                begin
                    M.PushScope();
                    M.AddNamespace('m', 'urn:n');
                end;
            2:
                begin
                    M.AddNamespace('m', 'urn:n');
                    M.PushScope();
                end;
            3:
                begin
                    M.AddNamespace('m', 'urn:n');
                    M.PushScope();
                    M.AddNamespace('n', 'urn:n');
                end;
            4:
                begin
                    M.AddNamespace('m', 'urn:n');
                    M.RemoveNamespace('m', 'urn:n');
                end;
        end;
        if Used then begin
            if Meth = 0 then
                Ok := A.SelectNodes('../m:c', M, L)
            else
                Ok := A.SelectSingleNode('../m:c', M, F);
        end else
            if Meth = 0 then
                A.SelectNodes('../m:c', M, L)
            else
                A.SelectSingleNode('../m:c', M, F);
    end;

    [Test]
    procedure Manager_Unmeasured_States_Used()
    var
        St: Integer;
        Meth: Integer;
    begin
        for St := 0 to 4 do
            for Meth := 0 to 1 do begin
                asserterror begin
                    UnmeasuredManager(St, Meth, true);
                    Error('done');
                end;
            end;
    end;

    [Test]
    procedure Manager_Unmeasured_States_Statement()
    var
        St: Integer;
        Meth: Integer;
    begin
        for St := 0 to 4 do
            for Meth := 0 to 1 do begin
                asserterror begin
                    UnmeasuredManager(St, Meth, false);
                    Error('done');
                end;
            end;
    end;

    [Test]
    procedure Output_Left_Empty_Stays_Empty()
    var
        A: XmlAttribute;
        L: XmlNodeList;
        F: XmlNode;
        R: Text;
    begin
        // A list a query left empty, a cleared list, a node a query did not find and a cleared node: all four stay as they were.
        AttrX(A);
        if Doc.SelectNodes('//zzz', L) then;
        R := Format(A.SelectNodes('..', L)) + ':' + Format(L.Count());
        Doc.SelectNodes('//c', L);
        Clear(L);
        R += ' ' + Format(A.SelectNodes('..', L)) + ':' + Format(L.Count());
        if Doc.SelectSingleNode('//zzz', F) then;
        R += ' ' + Format(A.SelectSingleNode('..', F)) + ':' + Format(F.IsXmlElement());
        Doc.SelectSingleNode('//c', F);
        Clear(F);
        R += ' ' + Format(A.SelectSingleNode('..', F)) + ':' + Format(F.IsXmlElement());
        Check(R, 'No:0 No:0 No:No No:No');
    end;

    // The P97 cell: a fresh list, an attached XmlAttribute, the manager with the prefix m (pinned, clean).
    [Test]
    procedure Manager_Pinned_Binding_Fresh_List()
    var
        A: XmlAttribute;
        L: XmlNodeList;
        M: XmlNamespaceManager;
    begin
        AttrX(A);
        M.AddNamespace('m', 'urn:n');
        Check(Format(A.SelectNodes('../m:c', M, L)) + ':' + Format(L.Count()), 'No:0');
    end;

    // The same path with a manager that binds another prefix: not a pinned state, flagged.
    [Test]
    procedure Manager_Other_Binding_Fresh_List()
    var
        A: XmlAttribute;
        L: XmlNodeList;
        M: XmlNamespaceManager;
    begin
        AttrX(A);
        M.AddNamespace('q', 'urn:z');
        Check(Format(A.SelectNodes('../m:c', M, L)) + ':' + Format(L.Count()), 'No:0');
    end;

    // A manager with two bindings: not a pinned state, flagged.
    [Test]
    procedure Manager_Two_Bindings_Fresh_Node()
    var
        A: XmlAttribute;
        F: XmlNode;
        M: XmlNamespaceManager;
    begin
        AttrX(A);
        M.AddNamespace('m', 'urn:n');
        M.AddNamespace('n', 'urn:n');
        Check(Format(A.SelectSingleNode('../m:c', M, F)) + ':' + Format(F.IsXmlElement()), 'No:No');
    end;

    // The never-assigned manager (pinned for `../m:c`) with a path it does not pin.
    [Test]
    procedure Manager_Unassigned_Unpinned_Path()
    var
        A: XmlAttribute;
        L: XmlNodeList;
        M: XmlNamespaceManager;
    begin
        AttrX(A);
        Check(Format(A.SelectNodes('../n:c', M, L)) + ':' + Format(L.Count()), 'No:0');
    end;

    // A list a query left empty: the pinned cell passes a fresh list, this is another state, flagged.
    [Test]
    procedure List_QueriedEmpty_PinnedPath()
    var
        A: XmlAttribute;
        L: XmlNodeList;
    begin
        AttrX(A);
        if Doc.SelectNodes('//zzz', L) then;
        Check(Format(A.SelectNodes('..', L)) + ':' + Format(L.Count()), 'No:0');
    end;

    // The same path with a fresh list (pinned, clean).
    [Test]
    procedure List_Fresh_PinnedPath()
    var
        A: XmlAttribute;
        L: XmlNodeList;
    begin
        AttrX(A);
        Check(Format(A.SelectNodes('..', L)) + ':' + Format(L.Count()), 'No:0');
    end;

    [Test]
    procedure List_Cleared_PinnedPath()
    var
        A: XmlAttribute;
        L: XmlNodeList;
    begin
        AttrX(A);
        Doc.SelectNodes('//c', L);
        Clear(L);
        Check(Format(A.SelectNodes('..', L)) + ':' + Format(L.Count()), 'No:0');
    end;

    [Test]
    procedure Node_NotFound_PinnedPath()
    var
        A: XmlAttribute;
        F: XmlNode;
    begin
        AttrX(A);
        if Doc.SelectSingleNode('//zzz', F) then;
        Check(Format(A.SelectSingleNode('..', F)) + ':' + Format(F.IsXmlElement()), 'No:No');
    end;

    [Test]
    procedure Node_Cleared_PinnedPath()
    var
        A: XmlAttribute;
        F: XmlNode;
    begin
        AttrX(A);
        Doc.SelectSingleNode('//c', F);
        Clear(F);
        Check(Format(A.SelectSingleNode('..', F)) + ':' + Format(F.IsXmlElement()), 'No:No');
    end;

    // Clear of an empty XmlAttribute (never assigned) and then a SelectNodes with the pinned path `.`.
    [Test]
    procedure Attr_Cleared_NeverAssigned_Pinned_Path()
    var
        A: XmlAttribute;
        L: XmlNodeList;
        Ok: Boolean;
    begin
        Clear(A);
        asserterror Ok := A.SelectNodes('.', L);
        Check(GetLastErrorCode(), 'NotInitialized');
    end;

    // The never-assigned XmlAttribute, the P97 cell (pinned, clean).
    [Test]
    procedure Attr_NeverAssigned_Pinned_Path()
    var
        A: XmlAttribute;
        L: XmlNodeList;
        Ok: Boolean;
    begin
        asserterror Ok := A.SelectNodes('.', L);
        Check(GetLastErrorCode(), 'NotInitialized');
    end;

    [Test]
    procedure Attr_Cleared_AfterMissedGet_Pinned_Path()
    var
        A: XmlAttribute;
        Root: XmlElement;
        F: XmlNode;
        Ok: Boolean;
    begin
        Load();
        Doc.GetRoot(Root);
        Ok := Root.Attributes().Get('nope', A);
        Clear(A);
        asserterror Ok := A.SelectSingleNode('.', F);
        Check(GetLastErrorCode(), 'NotInitialized');
    end;
}
