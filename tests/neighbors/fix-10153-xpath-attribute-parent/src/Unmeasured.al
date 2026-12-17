// Manager states no cell measured (al-runner issue 10153, round 3 of PR 10165). The runner keeps main's result for them, so
// the answer is not asserted: the tests only run each state, both methods, both forms, in fresh locals. They sit in a
// codeunit of their own so that no refused test of another codeunit marks them.
codeunit 50232 "NXA Attr Unmeasured"
{
    Subtype = Test;

    var
        Doc: XmlDocument;

    local procedure AttrX(var A: XmlAttribute)
    var
        Root: XmlElement;
    begin
        XmlDocument.ReadFrom('<r xmlns:n="urn:n" p="1" x="2" n:q="3"><c k="a"/><c k="b"><d/></c><x/></r>', Doc);
        Doc.GetRoot(Root);
        Root.Attributes().Get('x', A);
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
}
