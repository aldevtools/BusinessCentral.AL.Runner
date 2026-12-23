// The shapes review round 1 named. Each test raises what it saw, so the two binaries compare by the text.
codeunit 96903 "HK Review Shapes"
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

    local procedure Source(var Blob: Record "HK Blob"; var Data: InStream)
    var
        Target: OutStream;
    begin
        Blob.Data.CreateOutStream(Target);
        Target.WriteText('abc');
        Blob.Data.CreateInStream(Data);
    end;

    local procedure Body(var Content: HttpContent): Text
    var
        Result: Text;
    begin
        Content.ReadAs(Result);
        exit(' body=' + Result);
    end;

    [Test]
    procedure StreamWriteAfterTextWriteOverASecretContentType()
    var
        Blob: Record "HK Blob";
        Content: HttpContent;
        H: HttpHeaders;
        Data: InStream;
    begin
        Source(Blob, Data);
        Content.GetHeaders(H);
        H.Remove('Content-Type');
        H.Add('Content-Type', Secret('text/s'));
        Content.WriteFrom('y');
        Content.WriteFrom(Data);
        Content.GetHeaders(H);
        Error(State(H, 'Content-Type') + Body(Content));
    end;

    [Test]
    procedure StreamWriteOverSecretThenTextContentType()
    var
        Blob: Record "HK Blob";
        Content: HttpContent;
        H: HttpHeaders;
        Data: InStream;
    begin
        Source(Blob, Data);
        Content.GetHeaders(H);
        H.Remove('Content-Type');
        H.TryAddWithoutValidation('Content-Type', Secret('text/s; charset=iso-8859-1'));
        H.TryAddWithoutValidation('Content-Type', 'text/t; charset=utf-8');
        Content.WriteFrom(Data);
        Content.GetHeaders(H);
        Error(State(H, 'Content-Type') + Body(Content));
    end;

    [Test]
    procedure RemoveAndStreamWriteAfterASecretWrite()
    var
        Blob: Record "HK Blob";
        Content: HttpContent;
        H: HttpHeaders;
        Data: InStream;
    begin
        Source(Blob, Data);
        Content.WriteFrom(Secret('s'));
        Content.GetHeaders(H);
        H.Remove('Content-Type');
        Content.WriteFrom(Data);
        Content.GetHeaders(H);
        Error(State(H, 'Content-Type'));
    end;

    [Test]
    procedure EmptyNameAfterARejectedSecretOnRequest()
    var
        Request: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Request.GetHeaders(H);
        if H.Add('Date', Secret('bad')) then;
        Error(Format(H.Contains(''), 0, 9));
    end;

    [Test]
    procedure EmptyNameAfterARejectedSecretOnResponse()
    var
        Response: HttpResponseMessage;
        H: HttpHeaders;
    begin
        H := Response.Headers();
        if H.Add('Date', Secret('bad')) then;
        Error(Format(H.Contains(''), 0, 9));
    end;

    [Test]
    procedure EmptyNameAfterARejectedSecretOnContent()
    var
        Content: HttpContent;
        H: HttpHeaders;
    begin
        Content.GetHeaders(H);
        if H.Add('Content-Type', Secret('text/s')) then;
        Error(Format(H.Contains(''), 0, 9));
    end;

    [Test]
    procedure EmptyNameAfterARejectedSecretOnClient()
    var
        Client: HttpClient;
        H: HttpHeaders;
    begin
        H := Client.DefaultRequestHeaders();
        if H.Add('Date', Secret('bad')) then;
        Error(Format(H.Contains(''), 0, 9));
    end;

    [Test]
    procedure SecretCookieOnly()
    var
        Request: HttpRequestMessage;
        H: HttpHeaders;
        C: Cookie;
        N: Text;
        Result: Text;
    begin
        Request.GetHeaders(H);
        H.Add('Cookie', Secret('s=9'));
        foreach N in Request.GetCookieNames() do
            Result += N + ',';
        if Request.GetCookie('s', C) then
            Result += ' s=' + C.Value();
        Error(Result);
    end;

    [Test]
    procedure SetAndRemoveCookieBesideASecretCookie()
    var
        Request: HttpRequestMessage;
        H: HttpHeaders;
        C: Cookie;
        N: Text;
        Result: Text;
    begin
        Request.SetCookie('b', '2');
        Request.GetHeaders(H);
        H.Add('Cookie', Secret('s=9'));
        Request.SetCookie('b', '3');
        if Request.GetCookie('b', C) then
            Result += 'b=' + C.Value();
        Request.RemoveCookie('b');
        foreach N in Request.GetCookieNames() do
            Result += ' ' + N;
        Error(Result);
    end;

    [Test]
    procedure RemoveTheLastSecretCookie()
    var
        Request: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Request.GetHeaders(H);
        H.Add('Cookie', Secret('s=9'));
        Request.RemoveCookie('s');
        Error(Format(Request.GetCookieNames().Count()));
    end;

    [Test]
    procedure SecretSetCookieOnResponse()
    var
        Response: HttpResponseMessage;
        H: HttpHeaders;
        C: Cookie;
        N: Text;
        Result: Text;
    begin
        H := Response.Headers();
        H.Add('Set-Cookie', 'b=2');
        H.Add('Set-Cookie', Secret('s=9'));
        foreach N in Response.GetCookieNames() do
            Result += N + ',';
        if Response.GetCookie('b', C) then
            Result += ' b=' + C.Value();
        Error(Result);
    end;

    [Test]
    procedure SecondFromWithASecret()
    var
        Request: HttpRequestMessage;
        H: HttpHeaders;
        Added: Boolean;
    begin
        Request.GetHeaders(H);
        H.Add('From', 'a@b.com');
        Added := H.Add('From', Secret('c@d.com'));
        Error(Format(Added, 0, 9) + ' ' + State(H, 'From'));
    end;

    [Test]
    procedure SecretCacheControlTwice()
    var
        Request: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Request.GetHeaders(H);
        H.Add('X-A', 'a');
        H.TryAddWithoutValidation('Cache-Control', Secret('no-store'));
        H.Add('X-B', 'b');
        H.TryAddWithoutValidation('Cache-Control', Secret('no-cache'));
        Error(State(H, 'Cache-Control'));
    end;

    [Test]
    procedure SecretOfAShapeWithoutRulesInLowerCase()
    var
        Request: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Request.GetHeaders(H);
        H.Add('expect', Secret('abc'));
        Error(State(H, 'Expect'));
    end;

    [Test]
    procedure EmptySecretCacheControl()
    var
        Request: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Request.GetHeaders(H);
        H.TryAddWithoutValidation('Cache-Control', Secret(''));
        Error(State(H, 'Cache-Control'));
    end;

    [Test]
    procedure BlankSecretCacheControl()
    var
        Request: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Request.GetHeaders(H);
        H.TryAddWithoutValidation('Cache-Control', Secret(' '));
        Error(State(H, 'Cache-Control'));
    end;

    [Test]
    procedure AddedEmptySecretCacheControl()
    var
        Request: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Request.GetHeaders(H);
        H.Add('Cache-Control', Secret(''));
        Error(State(H, 'Cache-Control'));
    end;

    [Test]
    procedure EmptySecretCacheControlThenEmptyText()
    var
        Request: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Request.GetHeaders(H);
        H.TryAddWithoutValidation('Cache-Control', Secret(''));
        H.Add('Cache-Control', '');
        Error(State(H, 'Cache-Control'));
    end;

    [Test]
    procedure EmptyTextCacheControlKeepsItsPlace()
    var
        Request: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Request.GetHeaders(H);
        H.TryAddWithoutValidation('Cache-Control', '');
        H.Add('X-A', '1');
        H.TryAddWithoutValidation('Cache-Control', 'a b');
        Error(State(H, 'Cache-Control'));
    end;

    [Test]
    procedure EmptyTextCacheControlThenADirective()
    var
        Request: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Request.GetHeaders(H);
        H.TryAddWithoutValidation('Cache-Control', '');
        H.Add('X-A', '1');
        H.Add('Cache-Control', 'no-store');
        Error(State(H, 'Cache-Control'));
    end;

    [Test]
    procedure CacheControlTriedTwiceKeepsItsPlace()
    var
        Request: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Request.GetHeaders(H);
        H.TryAddWithoutValidation('Cache-Control', 'no-cache');
        H.Add('X-A', '1');
        H.TryAddWithoutValidation('Cache-Control', 'no-store');
        Error(State(H, 'Cache-Control'));
    end;

    [Test]
    procedure ValueAfterAnAddedEmptySecretCacheControl()
    var
        Request: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Request.GetHeaders(H);
        H.Add('Cache-Control', Secret(''));
        H.Add('X-A', '1');
        H.Add('Cache-Control', 'no-store');
        Error(State(H, 'Cache-Control'));
    end;

    [Test]
    procedure AddedEmptySecretCacheControlTwice()
    var
        Request: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Request.GetHeaders(H);
        H.Add('Cache-Control', Secret(''));
        H.Add('X-A', '1');
        H.Add('Cache-Control', Secret(''));
        Error(State(H, 'Cache-Control'));
    end;

    [Test]
    procedure BlankCacheControlThenTwoDirectives()
    var
        Request: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Request.GetHeaders(H);
        H.TryAddWithoutValidation('Cache-Control', ' ');
        H.Add('X-A', '1');
        H.Add('Cache-Control', 'no-cache');
        H.Add('Cache-Control', 'no-store');
        Error(State(H, 'Cache-Control'));
    end;
}
