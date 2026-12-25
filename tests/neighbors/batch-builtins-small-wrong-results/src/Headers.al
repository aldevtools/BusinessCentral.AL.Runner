// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/httpheaders/httpheaders-getvalues-method
// Scope: in-scope
// Fixtures used: Probe Observer (69160)
// BC versions: 27.5, 28.5, 29.0

// Area: what GetValues leaves in a target that already holds something.
codeunit 59964 "LT Headers GetValues Target"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure J(var L: List of [Text]) R: Text
    var
        v: Text;
    begin
        foreach v in L do
            R += v + ';';
    end;

    local procedure Check(Actual: Text; Expected: Text)
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('result', Actual);
        Observer.Expect('result', Expected);
        Observer.Verify();
    end;

    local procedure Cell(var Headers: HttpHeaders)
    var
        L: List of [Text];
        Found, Found2 : Boolean;
        First: Text;
    begin
        Headers.Add('X-One', 'a');
        Headers.Add('X-One', 'b');
        L.Add('pre');
        Found := Headers.GetValues('X-One', L);
        First := J(L);
        Found2 := Headers.GetValues('X-One', L);
        Check(StrSubstNo('%1|%2|%3|%4', Found, First, Found2, J(L)), 'Yes|pre;a;b;|Yes|pre;a;b;a;b;');
    end;

    [Test]
    procedure RequestHeaders_ListKeepsItsItems()
    var
        Request: HttpRequestMessage;
        Headers: HttpHeaders;
    begin
        Request.GetHeaders(Headers);
        Cell(Headers);
    end;

    [Test]
    procedure ContentHeaders_ListKeepsItsItems()
    var
        Content: HttpContent;
        Headers: HttpHeaders;
    begin
        Content.WriteFrom('x');
        Content.GetHeaders(Headers);
        Cell(Headers);
    end;

    [Test]
    procedure ResponseHeaders_ListKeepsItsItems()
    var
        Response: HttpResponseMessage;
        Headers: HttpHeaders;
    begin
        Headers := Response.Headers();
        Cell(Headers);
    end;

    [Test]
    procedure ClientHeaders_ListKeepsItsItems()
    var
        Client: HttpClient;
        Headers: HttpHeaders;
    begin
        Headers := Client.DefaultRequestHeaders();
        Cell(Headers);
    end;

    [Test]
    procedure MissingHeader_AnswersFalseAndLeavesList()
    var
        Request: HttpRequestMessage;
        Headers: HttpHeaders;
        L: List of [Text];
        Found: Boolean;
    begin
        Request.GetHeaders(Headers);
        L.Add('pre');
        Found := Headers.GetValues('X-None', L);
        Check(StrSubstNo('%1|%2', Found, J(L)), 'No|pre;');
    end;

    [Test]
    procedure MissingRequestHeader_StatementRaisesAndLeavesList()
    var
        Request: HttpRequestMessage;
        Headers: HttpHeaders;
        L: List of [Text];
    begin
        Request.GetHeaders(Headers);
        L.Add('pre');
        asserterror Headers.GetValues('X-None', L);
        Check(StrSubstNo('%1|%2|%3', J(L), GetLastErrorText(), GetLastErrorCode()), 'pre;|Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNclInvalidHeaderException'' was thrown.|InvalidHeader');
    end;

    [Test]
    procedure MissingContentHeader_StatementRaisesAndLeavesList()
    var
        Content: HttpContent;
        Headers: HttpHeaders;
        L: List of [Text];
    begin
        Content.WriteFrom('x');
        Content.GetHeaders(Headers);
        L.Add('pre');
        asserterror Headers.GetValues('X-None', L);
        Check(StrSubstNo('%1|%2|%3', J(L), GetLastErrorText(), GetLastErrorCode()), 'pre;|Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNclInvalidHeaderException'' was thrown.|InvalidHeader');
    end;

    [Test]
    procedure Statement_AddsToList()
    var
        Request: HttpRequestMessage;
        Headers: HttpHeaders;
        L: List of [Text];
    begin
        Request.GetHeaders(Headers);
        Headers.Add('X-One', 'a');
        L.Add('pre');
        Headers.GetValues('X-One', L);
        Check(J(L), 'pre;a;');
    end;

    local procedure ArrayCell(Count: Integer; Size: Integer; Stmt: Boolean; Expected: Text)
    var
        Request: HttpRequestMessage;
        Headers: HttpHeaders;
        Small: array[1] of Text;
        Big: array[4] of Text;
        Found: Boolean;
        i: Integer;
        Out: Text;
    begin
        Request.GetHeaders(Headers);
        for i := 1 to Count do
            Headers.Add('X-One', 'v' + Format(i));
        ClearLastError();
        if Size = 1 then begin
            Small[1] := 'p1';
            if Stmt then begin
                if TryGet(Headers, Small) then
                    Out := 'ok'
                else
                    Out := 'raised ' + GetLastErrorText() + ' ' + GetLastErrorCode();
            end else begin
                Found := Headers.GetValues('X-One', Small);
                Out := Format(Found);
            end;
            Check(StrSubstNo('%1|%2', Out, Small[1]), Expected);
            exit;
        end;
        for i := 1 to 4 do
            Big[i] := 'p' + Format(i);
        Found := Headers.GetValues('X-One', Big);
        Check(StrSubstNo('%1|%2,%3,%4,%5', Found, Big[1], Big[2], Big[3], Big[4]), Expected);
    end;

    [TryFunction]
    local procedure TryGet(var Headers: HttpHeaders; var Small: array[1] of Text)
    begin
        Headers.GetValues('X-One', Small);
    end;

    [Test]
    procedure ArrayLongerThanValues_RestIsBlank()
    begin
        ArrayCell(2, 4, false, 'Yes|v1,v2,,');
    end;

    [Test]
    procedure ArrayShorterThanValues_AnswersFalse()
    begin
        ArrayCell(2, 1, false, 'No|p1');
    end;

    [Test]
    procedure ArrayShorterThanValues_StatementRaises()
    begin
        ArrayCell(2, 1, true, 'raised CopyArray: The length parameter 2 does not match the length of the destination array 1. ArrayLengthMismatch|p1');
    end;

    [Test]
    procedure SecretHeader_AnswersFalse()
    var
        Request: HttpRequestMessage;
        Headers: HttpHeaders;
        L: List of [Text];
        Secret: SecretText;
        Found: Boolean;
    begin
        Request.GetHeaders(Headers);
        Secret := SecretStrSubstNo('s');
        Headers.Add('X-S', Secret);
        L.Add('pre');
        Found := Headers.GetValues('X-S', L);
        Check(StrSubstNo('%1|%2', Found, J(L)), 'No|pre;');
    end;
}
