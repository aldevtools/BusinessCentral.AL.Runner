// Round 4 of PR 10165 (al-runner issue 10153): the namespace manager states, attribute kinds and places beyond the ones
// corpus:"LT P97 Attr Query" passes. BC answers every cell the same: false and the output as it was when the result is
// used, NotSupportedOperation as a statement, the last error otherwise untouched (measured on a local BC 28 service tier,
// corpus PR 2536).
codeunit 50232 "NXA Attr Managers"
{
    Subtype = Test;

    var
        Doc: XmlDocument;

    // Kind: 1 xmlns:n, 3 x, 4 n:q, 5 xml:space. Place: 0 in a document, 1 element in no document, 2 detached.
    local procedure Attr(Kind: Integer; Place: Integer; var A: XmlAttribute)
    var
        Root: XmlElement;
        E: XmlElement;
        New: XmlAttribute;
    begin
        if Place = 0 then begin
            XmlDocument.ReadFrom('<r xmlns:n="urn:n" p="1" x="2" n:q="3" xml:space="preserve"><c k="a"/><n:c/></r>', Doc);
            Doc.GetRoot(Root);
            Root.Attributes().Get(Kind, A);
            exit;
        end;
        case Kind of
            1:
                New := XmlAttribute.CreateNamespaceDeclaration('n', 'urn:n');
            3:
                New := XmlAttribute.Create('x', '2');
            4:
                New := XmlAttribute.Create('q', 'urn:n', '3');
            5:
                New := XmlAttribute.Create('space', 'http://www.w3.org/XML/1998/namespace', 'preserve');
        end;
        if Place = 2 then begin
            A := New;
            exit;
        end;
        E := XmlElement.Create('r');
        E.Add(XmlElement.Create('c'));
        E.Add(New);
        E.Attributes().Get(1, A);
    end;

    // St 1 = initialized, no binding; 2 = binding declared in an inner scope; 3 = base binding and an empty inner scope;
    // 4 = base binding and another in an inner scope; 5 = base binding removed. 0 = no manager argument.
    local procedure Setup(St: Integer; var M: XmlNamespaceManager)
    begin
        case St of
            1:
                begin
                    M.PushScope();
                    M.PopScope();
                end;
            2:
                begin
                    M.PushScope();
                    M.AddNamespace('m', 'urn:n');
                end;
            3:
                begin
                    M.AddNamespace('m', 'urn:n');
                    M.PushScope();
                end;
            4:
                begin
                    M.AddNamespace('m', 'urn:n');
                    M.PushScope();
                    M.AddNamespace('k', 'urn:k');
                end;
            5:
                begin
                    M.AddNamespace('m', 'urn:n');
                    M.RemoveNamespace('m', 'urn:n');
                end;
        end;
    end;

    local procedure Invoke(Recv: Integer; Meth: Integer; St: Integer; Used: Boolean; P: Text; var A: XmlAttribute; var N: XmlNode; var M: XmlNamespaceManager; var L: XmlNodeList; var F: XmlNode): Boolean
    var
        Ok: Boolean;
    begin
        if Used then begin
            if Recv = 0 then begin
                if Meth = 0 then begin
                    if St = 0 then Ok := N.SelectNodes(P, L) else Ok := N.SelectNodes(P, M, L);
                end else
                    if St = 0 then Ok := N.SelectSingleNode(P, F) else Ok := N.SelectSingleNode(P, M, F);
            end else begin
                if Meth = 0 then begin
                    if St = 0 then Ok := A.SelectNodes(P, L) else Ok := A.SelectNodes(P, M, L);
                end else
                    if St = 0 then Ok := A.SelectSingleNode(P, F) else Ok := A.SelectSingleNode(P, M, F);
            end;
            exit(Ok);
        end;
        if Recv = 0 then begin
            if Meth = 0 then begin
                if St = 0 then N.SelectNodes(P, L) else N.SelectNodes(P, M, L);
            end else
                if St = 0 then N.SelectSingleNode(P, F) else N.SelectSingleNode(P, M, F);
        end else begin
            if Meth = 0 then begin
                if St = 0 then A.SelectNodes(P, L) else A.SelectNodes(P, M, L);
            end else
                if St = 0 then A.SelectSingleNode(P, F) else A.SelectSingleNode(P, M, F);
        end;
    end;

    local procedure Cell(Kind: Integer; Place: Integer; Recv: Integer; Meth: Integer; St: Integer; Used: Boolean; P: Text)
    var
        A: XmlAttribute;
        N: XmlNode;
        M: XmlNamespaceManager;
        L: XmlNodeList;
        F: XmlNode;
        P2: XmlElement;
        Id: Text;
        Last: Text;
    begin
        Id := StrSubstNo('kind %1 place %2 recv %3 meth %4 state %5 %6', Kind, Place, Recv, Meth, St, P);
        Attr(Kind, Place, A);
        N := A.AsXmlNode();
        Setup(St, M);
        asserterror Error('prior');
        if Used then begin
            if Invoke(Recv, Meth, St, true, P, A, N, M, L, F) then
                Error('%1: true', Id);
            Last := GetLastErrorText();
            if Last <> 'prior' then
                Error('%1: last error %2', Id, Last);
        end else begin
            asserterror begin
                Invoke(Recv, Meth, St, false, P, A, N, M, L, F);
                Error('done');
            end;
            Last := GetLastErrorText() + '|' + GetLastErrorCode();
            if Last <> 'The requested operation is not supported.|NotSupportedOperation' then
                Error('%1: statement %2', Id, Last);
        end;
        if Meth = 0 then begin
            if L.Count() <> 0 then
                Error('%1: list holds nodes', Id);
        end else begin
            // The output node is still never assigned: a member of it raises.
            asserterror if F.GetParent(P2) then;
            if GetLastErrorCode() <> 'NotInitialized' then
                Error('%1: node output %2', Id, GetLastErrorText());
        end;
    end;

    local procedure ManagerStates(Used: Boolean)
    var
        St: Integer;
        Recv: Integer;
        Meth: Integer;
        I: Integer;
        Paths: array[4] of Text;
    begin
        Paths[1] := '../m:c';
        Paths[2] := '..';
        Paths[3] := '/r';
        Paths[4] := '[[';
        for St := 1 to 5 do
            for Recv := 0 to 1 do
                for Meth := 0 to 1 do
                    for I := 1 to 4 do
                        Cell(3, 0, Recv, Meth, St, Used, Paths[I]);
    end;

    local procedure KindsAndPlaces(Used: Boolean)
    var
        Kind: Integer;
        Place: Integer;
        Recv: Integer;
        Meth: Integer;
    begin
        for Kind := 1 to 5 do
            if Kind <> 2 then
                for Place := 0 to 2 do
                    for Recv := 0 to 1 do
                        for Meth := 0 to 1 do
                            Cell(Kind, Place, Recv, Meth, 0, Used, '..');
    end;

    [Test]
    procedure Manager_States_Used()
    begin
        ManagerStates(true);
    end;

    [Test]
    procedure Manager_States_Statement()
    begin
        ManagerStates(false);
    end;

    [Test]
    procedure Kinds_And_Places_Used()
    begin
        KindsAndPlaces(true);
    end;

    [Test]
    procedure Kinds_And_Places_Statement()
    begin
        KindsAndPlaces(false);
    end;
}
