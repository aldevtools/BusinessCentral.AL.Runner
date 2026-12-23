// Shapes beside the measured cells: each test raises what it saw, so the two binaries compare by the text.
codeunit 96902 "HK Beside Tests"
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

    [Test]
    procedure TextWriteOverASecretContentType()
    var
        Content: HttpContent;
        H: HttpHeaders;
    begin
        Content.GetHeaders(H);
        H.TryAddWithoutValidation('Content-Type', Secret('text/s'));
        Content.WriteFrom('body');
        Content.GetHeaders(H);
        Error(State(H, 'Content-Type'));
    end;

    [Test]
    procedure StreamWriteOverASecretContentType()
    var
        Blob: Record "HK Blob";
        Content: HttpContent;
        H: HttpHeaders;
        Source: InStream;
        Target: OutStream;
    begin
        Blob.Data.CreateOutStream(Target);
        Target.WriteText('abc');
        Blob.Data.CreateInStream(Source);
        Content.GetHeaders(H);
        H.TryAddWithoutValidation('Content-Type', Secret('text/s'));
        Content.WriteFrom(Source);
        Content.GetHeaders(H);
        Error(State(H, 'Content-Type'));
    end;

    [Test]
    procedure RequestOnlyNameOnResponseHeaders()
    var
        Response: HttpResponseMessage;
        H: HttpHeaders;
    begin
        H := Response.Headers();
        H.Add('Accept', Secret('a b'));
        Error(State(H, 'Accept'));
    end;

    [Test]
    procedure SecretValueOfAShapeWithoutRules()
    var
        Request: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Request.GetHeaders(H);
        H.Add('Accept-Language', Secret('a b c'));
        Error(State(H, 'Accept-Language'));
    end;

    [Test]
    procedure SecretListValue()
    var
        Request: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Request.GetHeaders(H);
        H.Add('Accept', Secret('a/b, c/d'));
        Error(State(H, 'Accept'));
    end;

    [Test]
    procedure SecretNameOnAssignedContent()
    var
        Request: HttpRequestMessage;
        Content: HttpContent;
        H: HttpHeaders;
    begin
        Content.WriteFrom('body');
        Content.GetHeaders(H);
        H.Add('X-Key', Secret('s'));
        Request.Content := Content;
        Request.Content.GetHeaders(H);
        Error(State(H, 'X-Key'));
    end;

    [Test]
    procedure SecretCookieBesideSetCookie()
    var
        Request: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Request.GetHeaders(H);
        H.Add('Cookie', Secret('a=1'));
        Request.SetCookie('b', '2');
        Error(State(H, 'Cookie'));
    end;
}
