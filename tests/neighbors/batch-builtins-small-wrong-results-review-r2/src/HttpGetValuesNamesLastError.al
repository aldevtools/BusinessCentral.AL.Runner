// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/httpheaders/httpheaders-getvalues-method
// Scope: in-scope
// Fixtures used: Probe Observer (69160)
// BC versions: 27.5, 28.5, 29.0

// Area: the last error after HttpHeaders.GetValues into the list of Enum.Names().
codeunit 59974 "LT GetValues Names Error"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Check(Actual: Text; Expected: Text)
    var
        Observer: Codeunit "Probe Observer";
    begin
        Observer.Observe('result', Actual);
        Observer.Expect('result', Expected);
        Observer.Verify();
    end;

    [Test]
    procedure HIT_CLEAR_USED()
    var
        Client: HttpClient;
        Headers: HttpHeaders;
        Names: List of [Text];
        Found: Text;
    begin
        Headers := Client.DefaultRequestHeaders();
        Headers.Add('X-One', 'v1');
        Names := Enum::"LT RO List Color".Names();
        ClearLastError();
        Found := Format(Headers.GetValues('X-One', Names));
        Check(Found + '|' + GetLastErrorText() + '|' + GetLastErrorCode() + '|' + Format(Names.Count()), 'No|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure HIT_CLEAR_STMT()
    var
        Client: HttpClient;
        Headers: HttpHeaders;
        Names: List of [Text];
        Found: Text;
    begin
        Headers := Client.DefaultRequestHeaders();
        Headers.Add('X-One', 'v1');
        Names := Enum::"LT RO List Color".Names();
        ClearLastError();
        if Stmt(Headers, 'X-One', Names) then Found := 'ok' else Found := 'raised';
        Check(Found + '|' + GetLastErrorText() + '|' + GetLastErrorCode() + '|' + Format(Names.Count()), 'raised|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure HIT_PRIOR_USED()
    var
        Client: HttpClient;
        Headers: HttpHeaders;
        Names: List of [Text];
        Found: Text;
    begin
        Headers := Client.DefaultRequestHeaders();
        Headers.Add('X-One', 'v1');
        Names := Enum::"LT RO List Color".Names();
        asserterror Error('prior');
        Found := Format(Headers.GetValues('X-One', Names));
        Check(Found + '|' + GetLastErrorText() + '|' + GetLastErrorCode() + '|' + Format(Names.Count()), 'No|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure HIT_PRIOR_STMT()
    var
        Client: HttpClient;
        Headers: HttpHeaders;
        Names: List of [Text];
        Found: Text;
    begin
        Headers := Client.DefaultRequestHeaders();
        Headers.Add('X-One', 'v1');
        Names := Enum::"LT RO List Color".Names();
        asserterror Error('prior');
        if Stmt(Headers, 'X-One', Names) then Found := 'ok' else Found := 'raised';
        Check(Found + '|' + GetLastErrorText() + '|' + GetLastErrorCode() + '|' + Format(Names.Count()), 'raised|The requested operation is not supported.|NotSupportedOperation|3');
    end;

    [Test]
    procedure MISS_CLEAR_USED()
    var
        Client: HttpClient;
        Headers: HttpHeaders;
        Names: List of [Text];
        Found: Text;
    begin
        Headers := Client.DefaultRequestHeaders();
        Headers.Add('X-One', 'v1');
        Names := Enum::"LT RO List Color".Names();
        ClearLastError();
        Found := Format(Headers.GetValues('X-None', Names));
        Check(Found + '|' + GetLastErrorText() + '|' + GetLastErrorCode() + '|' + Format(Names.Count()), 'No|Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNclInvalidHeaderException'' was thrown.|InvalidHeader|3');
    end;

    [Test]
    procedure MISS_CLEAR_STMT()
    var
        Client: HttpClient;
        Headers: HttpHeaders;
        Names: List of [Text];
        Found: Text;
    begin
        Headers := Client.DefaultRequestHeaders();
        Headers.Add('X-One', 'v1');
        Names := Enum::"LT RO List Color".Names();
        ClearLastError();
        if Stmt(Headers, 'X-None', Names) then Found := 'ok' else Found := 'raised';
        Check(Found + '|' + GetLastErrorText() + '|' + GetLastErrorCode() + '|' + Format(Names.Count()), 'raised|Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNclInvalidHeaderException'' was thrown.|InvalidHeader|3');
    end;

    [Test]
    procedure MISS_PRIOR_USED()
    var
        Client: HttpClient;
        Headers: HttpHeaders;
        Names: List of [Text];
        Found: Text;
    begin
        Headers := Client.DefaultRequestHeaders();
        Headers.Add('X-One', 'v1');
        Names := Enum::"LT RO List Color".Names();
        asserterror Error('prior');
        Found := Format(Headers.GetValues('X-None', Names));
        Check(Found + '|' + GetLastErrorText() + '|' + GetLastErrorCode() + '|' + Format(Names.Count()), 'No|Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNclInvalidHeaderException'' was thrown.|InvalidHeader|3');
    end;

    [Test]
    procedure MISS_PRIOR_STMT()
    var
        Client: HttpClient;
        Headers: HttpHeaders;
        Names: List of [Text];
        Found: Text;
    begin
        Headers := Client.DefaultRequestHeaders();
        Headers.Add('X-One', 'v1');
        Names := Enum::"LT RO List Color".Names();
        asserterror Error('prior');
        if Stmt(Headers, 'X-None', Names) then Found := 'ok' else Found := 'raised';
        Check(Found + '|' + GetLastErrorText() + '|' + GetLastErrorCode() + '|' + Format(Names.Count()), 'raised|Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNclInvalidHeaderException'' was thrown.|InvalidHeader|3');
    end;

    [TryFunction]
    [Test]
    procedure EMPTY_NAME_REQUEST()
    var
        Request: HttpRequestMessage;
        Headers: HttpHeaders;
        Names: List of [Text];
        Used, Stmt2 : Text;
    begin
        Request.GetHeaders(Headers);
        ClearLastError();
        Used := Format(Headers.GetValues('', Names)) + '|' + GetLastErrorText() + '|' + GetLastErrorCode() + '|' + Format(Names.Count());
        ClearLastError();
        asserterror Headers.GetValues('', Names);
        Stmt2 := GetLastErrorText() + '|' + GetLastErrorCode();
        Check(Used + '|' + Stmt2, 'No|Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNclInvalidHeaderException'' was thrown.|InvalidHeader|0|Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNclInvalidHeaderException'' was thrown.|InvalidHeader');
    end;

    [Test]
    procedure EMPTY_NAME_RESPONSE()
    var
        Response: HttpResponseMessage;
        Headers: HttpHeaders;
        Names: List of [Text];
        Used, Stmt2 : Text;
    begin
        Headers := Response.Headers();
        ClearLastError();
        Used := Format(Headers.GetValues('', Names)) + '|' + GetLastErrorText() + '|' + GetLastErrorCode() + '|' + Format(Names.Count());
        ClearLastError();
        asserterror Headers.GetValues('', Names);
        Stmt2 := GetLastErrorText() + '|' + GetLastErrorCode();
        Check(Used + '|' + Stmt2, 'No|Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNclInvalidHeaderException'' was thrown.|InvalidHeader|0|Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNclInvalidHeaderException'' was thrown.|InvalidHeader');
    end;

    [Test]
    procedure EMPTY_NAME_CLIENT()
    var
        Client: HttpClient;
        Headers: HttpHeaders;
        Names: List of [Text];
        Used, Stmt2 : Text;
    begin
        Headers := Client.DefaultRequestHeaders();
        ClearLastError();
        Used := Format(Headers.GetValues('', Names)) + '|' + GetLastErrorText() + '|' + GetLastErrorCode() + '|' + Format(Names.Count());
        ClearLastError();
        asserterror Headers.GetValues('', Names);
        Stmt2 := GetLastErrorText() + '|' + GetLastErrorCode();
        Check(Used + '|' + Stmt2, 'No|Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNclInvalidHeaderException'' was thrown.|InvalidHeader|0|Exception of type ''Microsoft.Dynamics.Nav.Types.Exceptions.NavNclInvalidHeaderException'' was thrown.|InvalidHeader');
    end;

    local procedure Stmt(Headers: HttpHeaders; Name: Text; var Names: List of [Text])
    begin
        Headers.GetValues(Name, Names);
    end;
}
