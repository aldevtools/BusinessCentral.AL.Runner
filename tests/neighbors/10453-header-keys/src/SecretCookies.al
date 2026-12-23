// The shapes review round 2 named. Each test raises what it saw, so the two binaries compare by the text.
codeunit 96904 "HK Secret Cookies"
{
    Subtype = Test;

    local procedure Secret(Value: Text): SecretText
    var
        Result: SecretText;
    begin
        Result := Value;
        exit(Result);
    end;

    local procedure State(var H: HttpHeaders; Name: Text): Text
    var
        Names: List of [Text];
        Values: List of [Text];
        SecretValues: List of [SecretText];
        N: Text;
        Result: Text;
    begin
        Names := H.Keys();
        foreach N in Names do
            Result += N + ',';
        Result += ' contains=' + Format(H.Contains(Name), 0, 9) + ' secret=' + Format(H.ContainsSecret(Name), 0, 9);
        if H.GetValues(Name, Values) then
            foreach N in Values do
                Result += ' v=' + N;
        if H.GetSecretValues(Name, SecretValues) then
            Result += ' secretValues=' + Format(SecretValues.Count());
        exit(Result);
    end;

    local procedure Cookies(var Request: HttpRequestMessage): Text
    var
        H: HttpHeaders;
        Names: List of [Text];
        N: Text;
        Result: Text;
    begin
        Request.GetHeaders(H);
        Result := State(H, 'Cookie') + ' names=';
        Names := Request.GetCookieNames();
        foreach N in Names do
            Result += N + ',';
        exit(Result);
    end;

    local procedure Send(var Request: HttpRequestMessage): Text
    var
        Client: HttpClient;
        Response: HttpResponseMessage;
    begin
        Request.SetRequestUri('http://localhost:8080/x');
        // A Cloud app has no HttpClientHandler: what matters here is that Send runs.
        if Client.Send(Request, Response) then
            exit(' send=true');
        exit(' send=false');
    end;

    local procedure Two(var Request: HttpRequestMessage)
    var
        H: HttpHeaders;
    begin
        Request.GetHeaders(H);
        H.Add('Cookie', Secret('s=9'));
        H.Add('Cookie', Secret('u=8'));
    end;

    [Test]
    procedure RemoveOneSecretCookieThenSend()
    var
        Request: HttpRequestMessage;
        Result: Text;
    begin
        Two(Request);
        Result := 'removed=' + Format(Request.RemoveCookie('s'), 0, 9);
        Result += Send(Request) + ' ' + Cookies(Request);
        Error(Result);
    end;

    [Test]
    procedure RemoveEverySecretCookieThenSend()
    var
        Request: HttpRequestMessage;
        Result: Text;
    begin
        Two(Request);
        Request.RemoveCookie('s');
        Request.RemoveCookie('u');
        Result := Send(Request) + ' ' + Cookies(Request);
        Error(Result);
    end;

    [Test]
    procedure RemoveHeaderAfterRemoveCookie()
    var
        Request: HttpRequestMessage;
        H: HttpHeaders;
        Result: Text;
    begin
        Two(Request);
        Request.RemoveCookie('s');
        Request.GetHeaders(H);
        Result := 'removed=' + Format(H.Remove('Cookie'), 0, 9) + ' ' + Cookies(Request) + Send(Request);
        Error(Result);
    end;

    [Test]
    procedure ClearAfterRemoveCookie()
    var
        Request: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Two(Request);
        Request.RemoveCookie('s');
        Request.GetHeaders(H);
        H.Clear();
        Error(Cookies(Request) + Send(Request));
    end;

    [Test]
    procedure SetCookieOnASecretCookieHeader()
    var
        Request: HttpRequestMessage;
    begin
        Two(Request);
        Request.SetCookie('b', '2');
        Error(Cookies(Request) + Send(Request));
    end;

    [Test]
    procedure SecretCookiePiecesBecomeCookies()
    var
        Request: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Request.GetHeaders(H);
        H.Add('Cookie', Secret('a=1; Path=/,HttpOnly'));
        H.Add('Cookie', Secret('A=2'));
        Error(Cookies(Request));
    end;

    [Test]
    procedure ValueAddedAfterTheLastCookieLeftIsListedLast()
    var
        Request: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Request.GetHeaders(H);
        H.Add('Cookie', Secret('s=9'));
        H.Add('X-A', '1');
        Request.RemoveCookie('s');
        H.Add('Cookie', 'z=1');
        Error(Cookies(Request));
    end;

    local procedure AfterSecretWrite(var Content: HttpContent; var H: HttpHeaders)
    begin
        Content.WriteFrom(Secret('body'));
        Content.GetHeaders(H);
        if H.Contains('Content-Type') then
            H.Remove('Content-Type');
    end;

    [Test]
    procedure TextAddAfterASecretWrite()
    var
        Content: HttpContent;
        H: HttpHeaders;
        Result: Text;
    begin
        AfterSecretWrite(Content, H);
        Result := 'added=' + Format(H.Add('Content-Type', 'application/json'), 0, 9);
        Error(Result + ' ' + State(H, 'Content-Type'));
    end;

    [Test]
    procedure TextTryAddAfterASecretWrite()
    var
        Content: HttpContent;
        H: HttpHeaders;
        Result: Text;
    begin
        AfterSecretWrite(Content, H);
        Result := 'added=' + Format(H.TryAddWithoutValidation('content-type', 'application/json'), 0, 9);
        Error(Result + ' ' + State(H, 'Content-Type'));
    end;

    [Test]
    procedure ResponseHeaderNameInAnotherCase()
    var
        Response: HttpResponseMessage;
        H: HttpHeaders;
    begin
        H := Response.Headers();
        H.Add('retry-after', '5');
        H.Add('etag', '"a"');
        Error(State(H, 'Retry-After'));
    end;

    [Test]
    procedure TextCookieNameInLowerCaseOnEveryKind()
    var
        Request: HttpRequestMessage;
        Content: HttpContent;
        Client: HttpClient;
        H: HttpHeaders;
        Result: Text;
    begin
        Request.GetHeaders(H);
        H.Add('cookie', 'a=1');
        H.Add('SET-COOKIE', 'b=2');
        Result := State(H, 'Cookie');
        H := Client.DefaultRequestHeaders();
        H.Add('cookie', 'a=1');
        Result += ' | ' + State(H, 'Cookie');
        Content.WriteFrom('x');
        Content.GetHeaders(H);
        H.Add('set-cookie', 'b=2');
        Error(Result + ' | ' + State(H, 'Set-Cookie'));
    end;

    [Test]
    procedure OtherRequestNameInLowerCaseKeepsItsCase()
    var
        Request: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Request.GetHeaders(H);
        H.Add('cookie2', 'a=1');
        H.Add('x-cookie', 'b=2');
        Error(State(H, 'Cookie2'));
    end;
}
