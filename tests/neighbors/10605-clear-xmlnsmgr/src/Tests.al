codeunit 61200 "CXM Tests"
{
    Subtype = Test;

    var
        G1: XmlNamespaceManager;
        G2: XmlNamespaceManager;
        GArr: array[2] of XmlNamespaceManager;

    local procedure B(Value: Boolean): Text
    begin
        if Value then
            exit('1');
        exit('0');
    end;

    local procedure Ns(var M: XmlNamespaceManager; Prefix: Text): Text
    var
        Uri: Text;
        Found: Boolean;
    begin
        Found := M.LookupNamespace(Prefix, Uri);
        exit(B(Found) + '[' + Uri + ']');
    end;

    local procedure Nm(var T: XmlNameTable; Name: Text): Text
    var
        Atomized: Text;
        Found: Boolean;
    begin
        Found := T.Get(Name, Atomized);
        exit(B(Found) + '[' + Atomized + ']');
    end;

    local procedure Sel(var Doc: XmlDocument; var M: XmlNamespaceManager; XPath: Text): Text
    var
        Nodes: XmlNodeList;
        Found: Boolean;
    begin
        Found := Doc.SelectNodes(XPath, M, Nodes);
        exit(B(Found) + Format(Nodes.Count()));
    end;

    local procedure Check(Observed: Text; Predicted: Text)
    begin
        if Observed <> Predicted then
            Error('OBS<%1>', Observed);
    end;

    [Test]
    procedure ArrayElementsAreSeparate()
    var
        A: array[2] of XmlNamespaceManager;
    begin
        A[1].AddNamespace('a', 'urn:a');
        Check(Ns(A[1], 'a') + Ns(A[2], 'a'), '1[urn:a]1[urn:a]');
    end;

    [Test]
    procedure ClearElement()
    var
        A: array[2] of XmlNamespaceManager;
        S: Text;
    begin
        A[1].AddNamespace('a', 'urn:a');
        A[2].AddNamespace('b', 'urn:b');
        Clear(A[1]);
        S := Ns(A[1], 'a') + Ns(A[2], 'b');
        A[1].AddNamespace('c', 'urn:c');
        Check(S + Ns(A[1], 'c') + Ns(A[2], 'c'), '1[urn:a]1[urn:b]1[urn:c]1[urn:c]');
    end;

    [Test]
    procedure ClearWholeArray()
    var
        A: array[2] of XmlNamespaceManager;
        S: Text;
    begin
        A[1].AddNamespace('a', 'urn:a');
        A[2].AddNamespace('b', 'urn:b');
        Clear(A);
        S := Ns(A[1], 'a') + Ns(A[2], 'b');
        A[1].AddNamespace('c', 'urn:c');
        Check(S + Ns(A[1], 'c') + Ns(A[2], 'c'), '1[urn:a]1[urn:b]1[urn:c]1[urn:c]');
    end;

    [Test]
    procedure ClearAllGlobals()
    var
        S: Text;
    begin
        G1.AddNamespace('a', 'urn:a');
        GArr[1].AddNamespace('b', 'urn:b');
        ClearAll();
        S := Ns(G1, 'a') + Ns(GArr[1], 'b');
        G1.AddNamespace('c', 'urn:c');
        Check(S + Ns(G1, 'c'), '0[]1[urn:b]1[urn:c]');
    end;

    [Test]
    procedure ClearAllSharedGlobals()
    var
        S: Text;
    begin
        ClearAll();
        G1.AddNamespace('a', 'urn:a');
        G2 := G1;
        ClearAll();
        S := Ns(G1, 'a') + Ns(G2, 'a');
        G1.AddNamespace('c', 'urn:c');
        Check(S + Ns(G2, 'c'), '0[]0[]0[]');
    end;

    [Test]
    procedure ClearAllKeepsLocalCopy()
    var
        Kept: XmlNamespaceManager;
    begin
        ClearAll();
        G1.AddNamespace('a', 'urn:a');
        Kept := G1;
        ClearAll();
        Check(Ns(G1, 'a') + Ns(Kept, 'a'), '0[]1[urn:a]');
    end;

    [Test]
    procedure ClearHolderCodeunit()
    var
        H: Codeunit "CXM Holder";
        S: Text;
    begin
        H.Fill();
        S := B(H.Has());
        Clear(H);
        Check(S + B(H.Has()), '10');
    end;

    [Test]
    procedure UsedAfterClearWithoutFill()
    var
        M: XmlNamespaceManager;
        T: XmlNameTable;
        Doc: XmlDocument;
        S: Text;
    begin
        Doc := XmlDocument.Create();
        M.NameTable(Doc.NameTable());
        M.AddNamespace('a', 'urn:a');
        Clear(M);
        S := B(M.HasNamespace('xml')) + Ns(M, 'xml') + Ns(M, '');
        T := M.NameTable();
        Check(S + Nm(T, 'xml') + Nm(T, '') + Nm(T, 'a') + Nm(T, 'urn:a'), '01[http://www.w3.org/XML/1998/namespace]1[]1[xml]1[]0[]0[]');
    end;

    [Test]
    procedure RemoveAndPopAfterClear()
    var
        M: XmlNamespaceManager;
    begin
        M.AddNamespace('a', 'urn:a');
        M.PushScope();
        Clear(M);
        M.RemoveNamespace('a', 'urn:a');
        M.PopScope();
        Check(Ns(M, 'a'), '0[]');
    end;

    [Test]
    procedure ScopesWorkAfterClear()
    var
        M: XmlNamespaceManager;
        S: Text;
    begin
        M.AddNamespace('a', 'urn:a');
        Clear(M);
        M.PushScope();
        M.AddNamespace('s', 'urn:s');
        S := Ns(M, 's') + Ns(M, 'a');
        M.PopScope();
        Check(S + Ns(M, 's'), '1[urn:s]0[]0[]');
    end;

    [Test]
    procedure SelectAfterClear()
    var
        M: XmlNamespaceManager;
        Doc: XmlDocument;
        Node: XmlNode;
        S: Text;
    begin
        XmlDocument.ReadFrom('<r xmlns:a="urn:a"><a:x/><y/></r>', Doc);
        M.NameTable(Doc.NameTable());
        M.AddNamespace('a', 'urn:a');
        Clear(M);
        S := Sel(Doc, M, '//y') + Sel(Doc, M, '//a:x') + B(Doc.SelectSingleNode('//y', M, Node));
        M.NameTable(Doc.NameTable());
        M.AddNamespace('a', 'urn:a');
        Check(S + Sel(Doc, M, '//a:x'), '1100111');
    end;

    [Test]
    procedure TableVariableKeepsNames()
    var
        M: XmlNamespaceManager;
        T: XmlNameTable;
        T2: XmlNameTable;
        S: Text;
    begin
        M.AddNamespace('p', 'urn:p');
        T := M.NameTable();
        Clear(M);
        M.AddNamespace('z', 'urn:z');
        T2 := M.NameTable();
        S := Nm(T, 'p') + Nm(T, 'z') + Nm(T2, 'p') + Nm(T2, 'z');
        Check(S, '1[p]0[]0[]1[z]');
    end;

    [Test]
    procedure DocumentTableKeepsNames()
    var
        M: XmlNamespaceManager;
        T: XmlNameTable;
        Doc: XmlDocument;
        S: Text;
    begin
        Doc := XmlDocument.Create();
        T := Doc.NameTable();
        M.NameTable(T);
        M.AddNamespace('p', 'urn:p');
        Clear(M);
        S := Nm(T, 'p');
        M.AddNamespace('z', 'urn:z');
        Check(S + Nm(T, 'z') + Nm(T, 'p'), '1[p]0[]1[p]');
    end;

    [Test]
    procedure CopyBeforeKeepsItsTable()
    var
        M: XmlNamespaceManager;
        Other: XmlNamespaceManager;
        T: XmlNameTable;
        T2: XmlNameTable;
    begin
        M.AddNamespace('p', 'urn:p');
        Other := M;
        Clear(M);
        T := Other.NameTable();
        T2 := M.NameTable();
        Check(Nm(T, 'p') + Nm(T2, 'p') + Ns(Other, 'p'), '1[p]0[]1[urn:p]');
    end;

    [Test]
    procedure CopyAfterClearShares()
    var
        M: XmlNamespaceManager;
        Other: XmlNamespaceManager;
    begin
        M.AddNamespace('a', 'urn:a');
        Clear(M);
        Other := M;
        M.AddNamespace('c', 'urn:c');
        Check(Ns(Other, 'c') + Ns(Other, 'a'), '1[urn:c]0[]');
    end;

    [Test]
    procedure CopyOfNeverUsedShares()
    var
        M: XmlNamespaceManager;
        Other: XmlNamespaceManager;
    begin
        Other := M;
        M.AddNamespace('c', 'urn:c');
        Check(Ns(Other, 'c'), '1[urn:c]');
    end;

    [Test]
    procedure ListKeepsTheOldManager()
    var
        M: XmlNamespaceManager;
        Back: XmlNamespaceManager;
        L: List of [XmlNamespaceManager];
    begin
        M.AddNamespace('a', 'urn:a');
        L.Add(M);
        Clear(M);
        L.Get(1, Back);
        Check(Ns(M, 'a') + Ns(Back, 'a'), '0[]1[urn:a]');
    end;

    [Test]
    procedure VariantKeepsTheOldManager()
    var
        M: XmlNamespaceManager;
        Back: XmlNamespaceManager;
        V: Variant;
    begin
        M.AddNamespace('a', 'urn:a');
        V := M;
        Clear(M);
        Back := V;
        Check(Ns(M, 'a') + Ns(Back, 'a'), '0[]1[urn:a]');
    end;

    // Not measured on BC: an array element that was assigned a manager keeps main's refusal.
    [Test]
    procedure ClearAssignedElement()
    var
        A: array[2] of XmlNamespaceManager;
        M: XmlNamespaceManager;
    begin
        M.AddNamespace('a', 'urn:a');
        A[1] := M;
        Clear(A[1]);
        Check(Ns(M, 'a'), '1[urn:a]');
    end;

    [Test]
    procedure ClearElementThroughVarParameter()
    var
        A: array[2] of XmlNamespaceManager;
    begin
        A[1].AddNamespace('a', 'urn:a');
        ClearAndAdd(A[1]);
        Check(Ns(A[1], 'b'), '1[urn:b]');
    end;

    local procedure ClearAndAdd(var M: XmlNamespaceManager)
    begin
        Clear(M);
        M.AddNamespace('b', 'urn:b');
    end;

    [Test]
    procedure VarParameterClearAndFill()
    var
        M: XmlNamespaceManager;
        Other: XmlNamespaceManager;
    begin
        M.AddNamespace('a', 'urn:a');
        Other := M;
        ClearAndAdd(M);
        Check(Ns(M, 'a') + Ns(M, 'b') + Ns(Other, 'a') + Ns(Other, 'b'), '0[]1[urn:b]1[urn:a]0[]');
    end;

    [Test]
    procedure FreshManagerKnowsXmlns()
    var
        M: XmlNamespaceManager;
    begin
        Check(Ns(M, 'xmlns'), '1[http://www.w3.org/2000/xmlns/]');
    end;

    // Used managers: BC answers as for a never-used one.
    [Test]
    procedure DeclaredManagerXmlns()
    var
        M: XmlNamespaceManager;
    begin
        M.AddNamespace('a', 'urn:a');
        Check(Ns(M, 'xmlns'), '1[http://www.w3.org/2000/xmlns/]');
    end;

    [Test]
    procedure RemovedDeclarationXmlns()
    var
        M: XmlNamespaceManager;
    begin
        M.AddNamespace('a', 'urn:a');
        M.RemoveNamespace('a', 'urn:a');
        Check(Ns(M, 'xmlns'), '1[http://www.w3.org/2000/xmlns/]');
    end;

    [Test]
    procedure PushedScopeXmlns()
    var
        M: XmlNamespaceManager;
    begin
        M.PushScope();
        Check(Ns(M, 'xmlns'), '1[http://www.w3.org/2000/xmlns/]');
    end;

    [Test]
    procedure PoppedScopeXmlns()
    var
        M: XmlNamespaceManager;
    begin
        M.PushScope();
        M.AddNamespace('a', 'urn:a');
        M.PopScope();
        M.PopScope();
        M.RemoveNamespace('q', 'urn:q');
        Check(Ns(M, 'xmlns'), '1[http://www.w3.org/2000/xmlns/]');
    end;

    [Test]
    procedure LostToTableXmlns()
    var
        M: XmlNamespaceManager;
        Doc: XmlDocument;
    begin
        Doc := XmlDocument.Create();
        M.AddNamespace('a', 'urn:a');
        M.NameTable(Doc.NameTable());
        Check(Ns(M, 'xmlns'), '1[http://www.w3.org/2000/xmlns/]');
    end;

    // BC raises a System.ArgumentException AL cannot catch at AddNamespace of xmlns: the head fails the test at the
    // declaring statement with it, where main ran it and answered what these tests assert.
    [Test]
    procedure DeclaredXmlnsPrefix()
    var
        M: XmlNamespaceManager;
    begin
        M.AddNamespace('xmlns', 'urn:own');
        M.RemoveNamespace('xmlns', 'urn:own');
        Check(Ns(M, 'xmlns'), '0[]');
    end;

    [Test]
    procedure PoppedXmlnsPrefix()
    var
        M: XmlNamespaceManager;
    begin
        M.PushScope();
        M.AddNamespace('xmlns', 'urn:own');
        M.PopScope();
        Check(Ns(M, 'xmlns'), '0[]');
    end;

    [Test]
    procedure XmlnsPrefixLostToTable()
    var
        M: XmlNamespaceManager;
        Doc: XmlDocument;
    begin
        Doc := XmlDocument.Create();
        M.AddNamespace('xmlns', 'urn:own');
        M.NameTable(Doc.NameTable());
        Check(Ns(M, 'xmlns'), '0[]');
    end;

    [Test]
    procedure XmlnsPrefixOfAnotherElement()
    var
        A: array[2] of XmlNamespaceManager;
    begin
        A[1].AddNamespace('xmlns', 'urn:own');
        Check(Ns(A[2], 'xmlns'), '0[]');
    end;

    [Test]
    procedure DeclaredThroughAssignedElement()
    var
        A: array[2] of XmlNamespaceManager;
        M: XmlNamespaceManager;
    begin
        A[1] := M;
        A[1].AddNamespace('xmlns', 'urn:own');
        Check(Ns(A[2], 'xmlns'), '0[]');
    end;

    [Test]
    procedure DeclaringManagerAssignedToElement()
    var
        A: array[2] of XmlNamespaceManager;
        M: XmlNamespaceManager;
    begin
        M.AddNamespace('xmlns', 'urn:own');
        A[1] := M;
        Check(Ns(A[2], 'xmlns'), '0[]');
    end;

    [Test]
    procedure DeclaredThenElementAssigned()
    var
        A: array[2] of XmlNamespaceManager;
        M: XmlNamespaceManager;
    begin
        A[2].AddNamespace('xmlns', 'urn:own');
        A[1] := M;
        Check(Ns(A[1], 'xmlns'), '0[]');
    end;

    // No declaration: the assigned manager and the other element know xmlns (corpus PR for the array element).
    [Test]
    procedure AssignedElementKnowsXmlns()
    var
        A: array[2] of XmlNamespaceManager;
        M: XmlNamespaceManager;
    begin
        A[1] := M;
        Check(Ns(A[1], 'xmlns') + Ns(A[2], 'xmlns'), '1[http://www.w3.org/2000/xmlns/]1[http://www.w3.org/2000/xmlns/]');
    end;

    // A global manager one test clears and the next one only reads: the reader carries the assumption of the Clear.
    [Test]
    procedure GlobalClearedByOneTest()
    begin
        G1.AddNamespace('a', 'urn:a');
        Clear(G1);
    end;

    [Test]
    procedure GlobalReadByTheNext()
    begin
        G1.AddNamespace('b', 'urn:b');
        Check(Ns(G1, 'a') + Ns(G1, 'b'), '0[]1[urn:b]');
    end;

    [Test]
    procedure GlobalAssignedByTheNext()
    var
        Other: XmlNamespaceManager;
    begin
        Other := G1;
    end;
}
