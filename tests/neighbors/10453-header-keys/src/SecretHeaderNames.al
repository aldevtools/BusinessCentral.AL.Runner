// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/httpheaders/httpheaders-keys-method
// Scope: in-scope. HttpHeaders with values added from a SecretText, on request, client and content headers, through Add and
//   TryAddWithoutValidation: Keys, the name's state after mixed adds, Remove, Clear, and the value checks. No network call is made and no
//   SecretText is read back.
// Fixtures used: Probe Observer (69160)
// Probe: al-runtime-rs issue 10453. Every literal asserted below is what a standalone extension measured on BC 28.5; 27.5 and 29.0 by corpus CI.

codeunit 96900 "LT Hdr Secret Names"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "HK Observer";

    [Test]
    procedure Request_Add_KeysListSecretNamesInFirstAddOrder()
    var
        Req: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Req.GetHeaders(H);
        Observer.Observe('a', Format(H.Add('X-C', 'p1'), 0, 9));
        Observer.Observe('b', Format(H.Add('X-A', Secret('s1')), 0, 9));
        Observer.Observe('c', Format(H.Add('X-D', 'p2'), 0, 9));
        Observer.Observe('d', Format(H.Add('X-B', Secret('s2')), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-A', State(H, 'X-A'));
        Observer.Observe('X-C', State(H, 'X-C'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('c', 'true');
        Observer.Expect('d', 'true');
        Observer.Expect('keys', '4:X-C,X-A,X-D,X-B,');
        Observer.Expect('X-A', 'contains=false secret=true values=false secretValues=1');
        Observer.Expect('X-C', 'contains=true secret=false values=true:1 secretValues=no');
        Observer.Verify();
    end;

    [Test]
    procedure Request_Add_SecretThenTextMakesTheNameSecret()
    var
        Req: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Req.GetHeaders(H);
        Observer.Observe('a', Format(H.Add('X-Zeta', Secret('s1')), 0, 9));
        Observer.Observe('b', Format(H.Add('X-Zeta', 'p1'), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-Zeta', State(H, 'X-Zeta'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('keys', '1:X-Zeta,');
        Observer.Expect('X-Zeta', 'contains=false secret=true values=false secretValues=2');
        Observer.Verify();
    end;

    [Test]
    procedure Request_Add_TextThenSecretMakesTheNameSecret()
    var
        Req: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Req.GetHeaders(H);
        Observer.Observe('a', Format(H.Add('X-Zeta', 'p1'), 0, 9));
        Observer.Observe('b', Format(H.Add('X-Zeta', Secret('s1')), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-Zeta', State(H, 'X-Zeta'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('keys', '1:X-Zeta,');
        Observer.Expect('X-Zeta', 'contains=false secret=true values=false secretValues=2');
        Observer.Verify();
    end;

    [Test]
    procedure Request_Add_CasingOfTheFirstAdd()
    var
        Req: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Req.GetHeaders(H);
        Observer.Observe('a', Format(H.Add('x-zeta', 'p1'), 0, 9));
        Observer.Observe('b', Format(H.Add('X-ZETA', Secret('s1')), 0, 9));
        Observer.Observe('c', Format(H.Add('x-other', Secret('s2')), 0, 9));
        Observer.Observe('d', Format(H.Add('X-OTHER', 'p2'), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('c', 'true');
        Observer.Expect('d', 'true');
        Observer.Expect('keys', '2:x-zeta,x-other,');
        Observer.Verify();
    end;

    [Test]
    procedure Request_Add_RemoveDropsTheWholeName()
    var
        Req: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Req.GetHeaders(H);
        Observer.Observe('a', Format(H.Add('X-Zeta', 'p1'), 0, 9));
        Observer.Observe('b', Format(H.Add('X-Zeta', Secret('s1')), 0, 9));
        Observer.Observe('c', Format(H.Add('X-Alpha', 'p2'), 0, 9));
        Observer.Observe('removed', Format(H.Remove('x-zeta'), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-Zeta', State(H, 'X-Zeta'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('c', 'true');
        Observer.Expect('removed', 'true');
        Observer.Expect('keys', '1:X-Alpha,');
        Observer.Expect('X-Zeta', 'contains=false secret=false values=false secretValues=no');
        Observer.Verify();
    end;

    [Test]
    procedure Request_Add_ReaddMovesTheNameToTheEnd()
    var
        Req: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Req.GetHeaders(H);
        Observer.Observe('a', Format(H.Add('X-Zeta', Secret('s1')), 0, 9));
        Observer.Observe('b', Format(H.Add('X-Alpha', 'p1'), 0, 9));
        Observer.Observe('removed', Format(H.Remove('X-Zeta'), 0, 9));
        Observer.Observe('c', Format(H.Add('X-Zeta', Secret('s2')), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-Zeta', State(H, 'X-Zeta'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('removed', 'true');
        Observer.Expect('c', 'true');
        Observer.Expect('keys', '2:X-Alpha,X-Zeta,');
        Observer.Expect('X-Zeta', 'contains=false secret=true values=false secretValues=1');
        Observer.Verify();
    end;

    [Test]
    procedure Request_Add_ClearDropsSecretNames()
    var
        Req: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Req.GetHeaders(H);
        Observer.Observe('a', Format(H.Add('X-Zeta', Secret('s1')), 0, 9));
        H.Clear();
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-Zeta', State(H, 'X-Zeta'));
        Observer.Expect('a', 'true');
        Observer.Expect('keys', '0:');
        Observer.Expect('X-Zeta', 'contains=false secret=false values=false secretValues=no');
        Observer.Verify();
    end;

    [Test]
    procedure Request_TryAdd_KeysListSecretNamesInFirstAddOrder()
    var
        Req: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Req.GetHeaders(H);
        Observer.Observe('a', Format(H.Add('X-C', 'p1'), 0, 9));
        Observer.Observe('b', Format(H.TryAddWithoutValidation('X-A', Secret('s1')), 0, 9));
        Observer.Observe('c', Format(H.Add('X-D', 'p2'), 0, 9));
        Observer.Observe('d', Format(H.TryAddWithoutValidation('X-B', Secret('s2')), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-A', State(H, 'X-A'));
        Observer.Observe('X-C', State(H, 'X-C'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('c', 'true');
        Observer.Expect('d', 'true');
        Observer.Expect('keys', '4:X-C,X-A,X-D,X-B,');
        Observer.Expect('X-A', 'contains=false secret=true values=false secretValues=1');
        Observer.Expect('X-C', 'contains=true secret=false values=true:1 secretValues=no');
        Observer.Verify();
    end;

    [Test]
    procedure Request_TryAdd_SecretThenTextMakesTheNameSecret()
    var
        Req: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Req.GetHeaders(H);
        Observer.Observe('a', Format(H.TryAddWithoutValidation('X-Zeta', Secret('s1')), 0, 9));
        Observer.Observe('b', Format(H.Add('X-Zeta', 'p1'), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-Zeta', State(H, 'X-Zeta'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('keys', '1:X-Zeta,');
        Observer.Expect('X-Zeta', 'contains=false secret=true values=false secretValues=2');
        Observer.Verify();
    end;

    [Test]
    procedure Request_TryAdd_TextThenSecretMakesTheNameSecret()
    var
        Req: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Req.GetHeaders(H);
        Observer.Observe('a', Format(H.Add('X-Zeta', 'p1'), 0, 9));
        Observer.Observe('b', Format(H.TryAddWithoutValidation('X-Zeta', Secret('s1')), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-Zeta', State(H, 'X-Zeta'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('keys', '1:X-Zeta,');
        Observer.Expect('X-Zeta', 'contains=false secret=true values=false secretValues=2');
        Observer.Verify();
    end;

    [Test]
    procedure Request_TryAdd_CasingOfTheFirstAdd()
    var
        Req: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Req.GetHeaders(H);
        Observer.Observe('a', Format(H.Add('x-zeta', 'p1'), 0, 9));
        Observer.Observe('b', Format(H.TryAddWithoutValidation('X-ZETA', Secret('s1')), 0, 9));
        Observer.Observe('c', Format(H.TryAddWithoutValidation('x-other', Secret('s2')), 0, 9));
        Observer.Observe('d', Format(H.Add('X-OTHER', 'p2'), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('c', 'true');
        Observer.Expect('d', 'true');
        Observer.Expect('keys', '2:x-zeta,x-other,');
        Observer.Verify();
    end;

    [Test]
    procedure Request_TryAdd_RemoveDropsTheWholeName()
    var
        Req: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Req.GetHeaders(H);
        Observer.Observe('a', Format(H.Add('X-Zeta', 'p1'), 0, 9));
        Observer.Observe('b', Format(H.TryAddWithoutValidation('X-Zeta', Secret('s1')), 0, 9));
        Observer.Observe('c', Format(H.Add('X-Alpha', 'p2'), 0, 9));
        Observer.Observe('removed', Format(H.Remove('x-zeta'), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-Zeta', State(H, 'X-Zeta'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('c', 'true');
        Observer.Expect('removed', 'true');
        Observer.Expect('keys', '1:X-Alpha,');
        Observer.Expect('X-Zeta', 'contains=false secret=false values=false secretValues=no');
        Observer.Verify();
    end;

    [Test]
    procedure Request_TryAdd_ReaddMovesTheNameToTheEnd()
    var
        Req: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Req.GetHeaders(H);
        Observer.Observe('a', Format(H.TryAddWithoutValidation('X-Zeta', Secret('s1')), 0, 9));
        Observer.Observe('b', Format(H.Add('X-Alpha', 'p1'), 0, 9));
        Observer.Observe('removed', Format(H.Remove('X-Zeta'), 0, 9));
        Observer.Observe('c', Format(H.TryAddWithoutValidation('X-Zeta', Secret('s2')), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-Zeta', State(H, 'X-Zeta'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('removed', 'true');
        Observer.Expect('c', 'true');
        Observer.Expect('keys', '2:X-Alpha,X-Zeta,');
        Observer.Expect('X-Zeta', 'contains=false secret=true values=false secretValues=1');
        Observer.Verify();
    end;

    [Test]
    procedure Request_TryAdd_ClearDropsSecretNames()
    var
        Req: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Req.GetHeaders(H);
        Observer.Observe('a', Format(H.TryAddWithoutValidation('X-Zeta', Secret('s1')), 0, 9));
        H.Clear();
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-Zeta', State(H, 'X-Zeta'));
        Observer.Expect('a', 'true');
        Observer.Expect('keys', '0:');
        Observer.Expect('X-Zeta', 'contains=false secret=false values=false secretValues=no');
        Observer.Verify();
    end;

    [Test]
    procedure Client_Add_KeysListSecretNamesInFirstAddOrder()
    var
        Client: HttpClient;
        H: HttpHeaders;
    begin
        H := Client.DefaultRequestHeaders();
        Observer.Observe('a', Format(H.Add('X-C', 'p1'), 0, 9));
        Observer.Observe('b', Format(H.Add('X-A', Secret('s1')), 0, 9));
        Observer.Observe('c', Format(H.Add('X-D', 'p2'), 0, 9));
        Observer.Observe('d', Format(H.Add('X-B', Secret('s2')), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-A', State(H, 'X-A'));
        Observer.Observe('X-C', State(H, 'X-C'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('c', 'true');
        Observer.Expect('d', 'true');
        Observer.Expect('keys', '4:X-C,X-A,X-D,X-B,');
        Observer.Expect('X-A', 'contains=false secret=true values=false secretValues=1');
        Observer.Expect('X-C', 'contains=true secret=false values=true:1 secretValues=no');
        Observer.Verify();
    end;

    [Test]
    procedure Client_Add_SecretThenTextMakesTheNameSecret()
    var
        Client: HttpClient;
        H: HttpHeaders;
    begin
        H := Client.DefaultRequestHeaders();
        Observer.Observe('a', Format(H.Add('X-Zeta', Secret('s1')), 0, 9));
        Observer.Observe('b', Format(H.Add('X-Zeta', 'p1'), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-Zeta', State(H, 'X-Zeta'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('keys', '1:X-Zeta,');
        Observer.Expect('X-Zeta', 'contains=false secret=true values=false secretValues=2');
        Observer.Verify();
    end;

    [Test]
    procedure Client_Add_TextThenSecretMakesTheNameSecret()
    var
        Client: HttpClient;
        H: HttpHeaders;
    begin
        H := Client.DefaultRequestHeaders();
        Observer.Observe('a', Format(H.Add('X-Zeta', 'p1'), 0, 9));
        Observer.Observe('b', Format(H.Add('X-Zeta', Secret('s1')), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-Zeta', State(H, 'X-Zeta'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('keys', '1:X-Zeta,');
        Observer.Expect('X-Zeta', 'contains=false secret=true values=false secretValues=2');
        Observer.Verify();
    end;

    [Test]
    procedure Client_Add_CasingOfTheFirstAdd()
    var
        Client: HttpClient;
        H: HttpHeaders;
    begin
        H := Client.DefaultRequestHeaders();
        Observer.Observe('a', Format(H.Add('x-zeta', 'p1'), 0, 9));
        Observer.Observe('b', Format(H.Add('X-ZETA', Secret('s1')), 0, 9));
        Observer.Observe('c', Format(H.Add('x-other', Secret('s2')), 0, 9));
        Observer.Observe('d', Format(H.Add('X-OTHER', 'p2'), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('c', 'true');
        Observer.Expect('d', 'true');
        Observer.Expect('keys', '2:x-zeta,x-other,');
        Observer.Verify();
    end;

    [Test]
    procedure Client_Add_RemoveDropsTheWholeName()
    var
        Client: HttpClient;
        H: HttpHeaders;
    begin
        H := Client.DefaultRequestHeaders();
        Observer.Observe('a', Format(H.Add('X-Zeta', 'p1'), 0, 9));
        Observer.Observe('b', Format(H.Add('X-Zeta', Secret('s1')), 0, 9));
        Observer.Observe('c', Format(H.Add('X-Alpha', 'p2'), 0, 9));
        Observer.Observe('removed', Format(H.Remove('x-zeta'), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-Zeta', State(H, 'X-Zeta'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('c', 'true');
        Observer.Expect('removed', 'true');
        Observer.Expect('keys', '1:X-Alpha,');
        Observer.Expect('X-Zeta', 'contains=false secret=false values=false secretValues=no');
        Observer.Verify();
    end;

    [Test]
    procedure Client_Add_ReaddMovesTheNameToTheEnd()
    var
        Client: HttpClient;
        H: HttpHeaders;
    begin
        H := Client.DefaultRequestHeaders();
        Observer.Observe('a', Format(H.Add('X-Zeta', Secret('s1')), 0, 9));
        Observer.Observe('b', Format(H.Add('X-Alpha', 'p1'), 0, 9));
        Observer.Observe('removed', Format(H.Remove('X-Zeta'), 0, 9));
        Observer.Observe('c', Format(H.Add('X-Zeta', Secret('s2')), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-Zeta', State(H, 'X-Zeta'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('removed', 'true');
        Observer.Expect('c', 'true');
        Observer.Expect('keys', '2:X-Alpha,X-Zeta,');
        Observer.Expect('X-Zeta', 'contains=false secret=true values=false secretValues=1');
        Observer.Verify();
    end;

    [Test]
    procedure Client_Add_ClearDropsSecretNames()
    var
        Client: HttpClient;
        H: HttpHeaders;
    begin
        H := Client.DefaultRequestHeaders();
        Observer.Observe('a', Format(H.Add('X-Zeta', Secret('s1')), 0, 9));
        H.Clear();
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-Zeta', State(H, 'X-Zeta'));
        Observer.Expect('a', 'true');
        Observer.Expect('keys', '0:');
        Observer.Expect('X-Zeta', 'contains=false secret=false values=false secretValues=no');
        Observer.Verify();
    end;

    [Test]
    procedure Client_TryAdd_KeysListSecretNamesInFirstAddOrder()
    var
        Client: HttpClient;
        H: HttpHeaders;
    begin
        H := Client.DefaultRequestHeaders();
        Observer.Observe('a', Format(H.Add('X-C', 'p1'), 0, 9));
        Observer.Observe('b', Format(H.TryAddWithoutValidation('X-A', Secret('s1')), 0, 9));
        Observer.Observe('c', Format(H.Add('X-D', 'p2'), 0, 9));
        Observer.Observe('d', Format(H.TryAddWithoutValidation('X-B', Secret('s2')), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-A', State(H, 'X-A'));
        Observer.Observe('X-C', State(H, 'X-C'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('c', 'true');
        Observer.Expect('d', 'true');
        Observer.Expect('keys', '4:X-C,X-A,X-D,X-B,');
        Observer.Expect('X-A', 'contains=false secret=true values=false secretValues=1');
        Observer.Expect('X-C', 'contains=true secret=false values=true:1 secretValues=no');
        Observer.Verify();
    end;

    [Test]
    procedure Client_TryAdd_SecretThenTextMakesTheNameSecret()
    var
        Client: HttpClient;
        H: HttpHeaders;
    begin
        H := Client.DefaultRequestHeaders();
        Observer.Observe('a', Format(H.TryAddWithoutValidation('X-Zeta', Secret('s1')), 0, 9));
        Observer.Observe('b', Format(H.Add('X-Zeta', 'p1'), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-Zeta', State(H, 'X-Zeta'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('keys', '1:X-Zeta,');
        Observer.Expect('X-Zeta', 'contains=false secret=true values=false secretValues=2');
        Observer.Verify();
    end;

    [Test]
    procedure Client_TryAdd_TextThenSecretMakesTheNameSecret()
    var
        Client: HttpClient;
        H: HttpHeaders;
    begin
        H := Client.DefaultRequestHeaders();
        Observer.Observe('a', Format(H.Add('X-Zeta', 'p1'), 0, 9));
        Observer.Observe('b', Format(H.TryAddWithoutValidation('X-Zeta', Secret('s1')), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-Zeta', State(H, 'X-Zeta'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('keys', '1:X-Zeta,');
        Observer.Expect('X-Zeta', 'contains=false secret=true values=false secretValues=2');
        Observer.Verify();
    end;

    [Test]
    procedure Client_TryAdd_CasingOfTheFirstAdd()
    var
        Client: HttpClient;
        H: HttpHeaders;
    begin
        H := Client.DefaultRequestHeaders();
        Observer.Observe('a', Format(H.Add('x-zeta', 'p1'), 0, 9));
        Observer.Observe('b', Format(H.TryAddWithoutValidation('X-ZETA', Secret('s1')), 0, 9));
        Observer.Observe('c', Format(H.TryAddWithoutValidation('x-other', Secret('s2')), 0, 9));
        Observer.Observe('d', Format(H.Add('X-OTHER', 'p2'), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('c', 'true');
        Observer.Expect('d', 'true');
        Observer.Expect('keys', '2:x-zeta,x-other,');
        Observer.Verify();
    end;

    [Test]
    procedure Client_TryAdd_RemoveDropsTheWholeName()
    var
        Client: HttpClient;
        H: HttpHeaders;
    begin
        H := Client.DefaultRequestHeaders();
        Observer.Observe('a', Format(H.Add('X-Zeta', 'p1'), 0, 9));
        Observer.Observe('b', Format(H.TryAddWithoutValidation('X-Zeta', Secret('s1')), 0, 9));
        Observer.Observe('c', Format(H.Add('X-Alpha', 'p2'), 0, 9));
        Observer.Observe('removed', Format(H.Remove('x-zeta'), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-Zeta', State(H, 'X-Zeta'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('c', 'true');
        Observer.Expect('removed', 'true');
        Observer.Expect('keys', '1:X-Alpha,');
        Observer.Expect('X-Zeta', 'contains=false secret=false values=false secretValues=no');
        Observer.Verify();
    end;

    [Test]
    procedure Client_TryAdd_ReaddMovesTheNameToTheEnd()
    var
        Client: HttpClient;
        H: HttpHeaders;
    begin
        H := Client.DefaultRequestHeaders();
        Observer.Observe('a', Format(H.TryAddWithoutValidation('X-Zeta', Secret('s1')), 0, 9));
        Observer.Observe('b', Format(H.Add('X-Alpha', 'p1'), 0, 9));
        Observer.Observe('removed', Format(H.Remove('X-Zeta'), 0, 9));
        Observer.Observe('c', Format(H.TryAddWithoutValidation('X-Zeta', Secret('s2')), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-Zeta', State(H, 'X-Zeta'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('removed', 'true');
        Observer.Expect('c', 'true');
        Observer.Expect('keys', '2:X-Alpha,X-Zeta,');
        Observer.Expect('X-Zeta', 'contains=false secret=true values=false secretValues=1');
        Observer.Verify();
    end;

    [Test]
    procedure Client_TryAdd_ClearDropsSecretNames()
    var
        Client: HttpClient;
        H: HttpHeaders;
    begin
        H := Client.DefaultRequestHeaders();
        Observer.Observe('a', Format(H.TryAddWithoutValidation('X-Zeta', Secret('s1')), 0, 9));
        H.Clear();
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-Zeta', State(H, 'X-Zeta'));
        Observer.Expect('a', 'true');
        Observer.Expect('keys', '0:');
        Observer.Expect('X-Zeta', 'contains=false secret=false values=false secretValues=no');
        Observer.Verify();
    end;

    [Test]
    procedure Content_Add_KeysListSecretNamesInFirstAddOrder()
    var
        Content: HttpContent;
        H: HttpHeaders;
    begin
        Content.GetHeaders(H);
        Observer.Observe('a', Format(H.Add('X-C', 'p1'), 0, 9));
        Observer.Observe('b', Format(H.Add('X-A', Secret('s1')), 0, 9));
        Observer.Observe('c', Format(H.Add('X-D', 'p2'), 0, 9));
        Observer.Observe('d', Format(H.Add('X-B', Secret('s2')), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-A', State(H, 'X-A'));
        Observer.Observe('X-C', State(H, 'X-C'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('c', 'true');
        Observer.Expect('d', 'true');
        Observer.Expect('keys', '5:Content-Type,X-C,X-A,X-D,X-B,');
        Observer.Expect('X-A', 'contains=false secret=true values=false secretValues=1');
        Observer.Expect('X-C', 'contains=true secret=false values=true:1 secretValues=no');
        Observer.Verify();
    end;

    [Test]
    procedure Content_Add_SecretThenTextMakesTheNameSecret()
    var
        Content: HttpContent;
        H: HttpHeaders;
    begin
        Content.GetHeaders(H);
        Observer.Observe('a', Format(H.Add('X-Zeta', Secret('s1')), 0, 9));
        Observer.Observe('b', Format(H.Add('X-Zeta', 'p1'), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-Zeta', State(H, 'X-Zeta'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('keys', '2:Content-Type,X-Zeta,');
        Observer.Expect('X-Zeta', 'contains=false secret=true values=false secretValues=2');
        Observer.Verify();
    end;

    [Test]
    procedure Content_Add_TextThenSecretMakesTheNameSecret()
    var
        Content: HttpContent;
        H: HttpHeaders;
    begin
        Content.GetHeaders(H);
        Observer.Observe('a', Format(H.Add('X-Zeta', 'p1'), 0, 9));
        Observer.Observe('b', Format(H.Add('X-Zeta', Secret('s1')), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-Zeta', State(H, 'X-Zeta'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('keys', '2:Content-Type,X-Zeta,');
        Observer.Expect('X-Zeta', 'contains=false secret=true values=false secretValues=2');
        Observer.Verify();
    end;

    [Test]
    procedure Content_Add_CasingOfTheFirstAdd()
    var
        Content: HttpContent;
        H: HttpHeaders;
    begin
        Content.GetHeaders(H);
        Observer.Observe('a', Format(H.Add('x-zeta', 'p1'), 0, 9));
        Observer.Observe('b', Format(H.Add('X-ZETA', Secret('s1')), 0, 9));
        Observer.Observe('c', Format(H.Add('x-other', Secret('s2')), 0, 9));
        Observer.Observe('d', Format(H.Add('X-OTHER', 'p2'), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('c', 'true');
        Observer.Expect('d', 'true');
        Observer.Expect('keys', '3:Content-Type,x-zeta,x-other,');
        Observer.Verify();
    end;

    [Test]
    procedure Content_Add_RemoveDropsTheWholeName()
    var
        Content: HttpContent;
        H: HttpHeaders;
    begin
        Content.GetHeaders(H);
        Observer.Observe('a', Format(H.Add('X-Zeta', 'p1'), 0, 9));
        Observer.Observe('b', Format(H.Add('X-Zeta', Secret('s1')), 0, 9));
        Observer.Observe('c', Format(H.Add('X-Alpha', 'p2'), 0, 9));
        Observer.Observe('removed', Format(H.Remove('x-zeta'), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-Zeta', State(H, 'X-Zeta'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('c', 'true');
        Observer.Expect('removed', 'true');
        Observer.Expect('keys', '2:Content-Type,X-Alpha,');
        Observer.Expect('X-Zeta', 'contains=false secret=false values=false secretValues=no');
        Observer.Verify();
    end;

    [Test]
    procedure Content_Add_ReaddMovesTheNameToTheEnd()
    var
        Content: HttpContent;
        H: HttpHeaders;
    begin
        Content.GetHeaders(H);
        Observer.Observe('a', Format(H.Add('X-Zeta', Secret('s1')), 0, 9));
        Observer.Observe('b', Format(H.Add('X-Alpha', 'p1'), 0, 9));
        Observer.Observe('removed', Format(H.Remove('X-Zeta'), 0, 9));
        Observer.Observe('c', Format(H.Add('X-Zeta', Secret('s2')), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-Zeta', State(H, 'X-Zeta'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('removed', 'true');
        Observer.Expect('c', 'true');
        Observer.Expect('keys', '3:Content-Type,X-Alpha,X-Zeta,');
        Observer.Expect('X-Zeta', 'contains=false secret=true values=false secretValues=1');
        Observer.Verify();
    end;

    [Test]
    procedure Content_Add_ClearDropsSecretNames()
    var
        Content: HttpContent;
        H: HttpHeaders;
    begin
        Content.GetHeaders(H);
        Observer.Observe('a', Format(H.Add('X-Zeta', Secret('s1')), 0, 9));
        H.Clear();
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-Zeta', State(H, 'X-Zeta'));
        Observer.Expect('a', 'true');
        Observer.Expect('keys', '0:');
        Observer.Expect('X-Zeta', 'contains=false secret=false values=false secretValues=no');
        Observer.Verify();
    end;

    [Test]
    procedure Content_TryAdd_KeysListSecretNamesInFirstAddOrder()
    var
        Content: HttpContent;
        H: HttpHeaders;
    begin
        Content.GetHeaders(H);
        Observer.Observe('a', Format(H.Add('X-C', 'p1'), 0, 9));
        Observer.Observe('b', Format(H.TryAddWithoutValidation('X-A', Secret('s1')), 0, 9));
        Observer.Observe('c', Format(H.Add('X-D', 'p2'), 0, 9));
        Observer.Observe('d', Format(H.TryAddWithoutValidation('X-B', Secret('s2')), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-A', State(H, 'X-A'));
        Observer.Observe('X-C', State(H, 'X-C'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('c', 'true');
        Observer.Expect('d', 'true');
        Observer.Expect('keys', '5:Content-Type,X-C,X-A,X-D,X-B,');
        Observer.Expect('X-A', 'contains=false secret=true values=false secretValues=1');
        Observer.Expect('X-C', 'contains=true secret=false values=true:1 secretValues=no');
        Observer.Verify();
    end;

    [Test]
    procedure Content_TryAdd_SecretThenTextMakesTheNameSecret()
    var
        Content: HttpContent;
        H: HttpHeaders;
    begin
        Content.GetHeaders(H);
        Observer.Observe('a', Format(H.TryAddWithoutValidation('X-Zeta', Secret('s1')), 0, 9));
        Observer.Observe('b', Format(H.Add('X-Zeta', 'p1'), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-Zeta', State(H, 'X-Zeta'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('keys', '2:Content-Type,X-Zeta,');
        Observer.Expect('X-Zeta', 'contains=false secret=true values=false secretValues=2');
        Observer.Verify();
    end;

    [Test]
    procedure Content_TryAdd_TextThenSecretMakesTheNameSecret()
    var
        Content: HttpContent;
        H: HttpHeaders;
    begin
        Content.GetHeaders(H);
        Observer.Observe('a', Format(H.Add('X-Zeta', 'p1'), 0, 9));
        Observer.Observe('b', Format(H.TryAddWithoutValidation('X-Zeta', Secret('s1')), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-Zeta', State(H, 'X-Zeta'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('keys', '2:Content-Type,X-Zeta,');
        Observer.Expect('X-Zeta', 'contains=false secret=true values=false secretValues=2');
        Observer.Verify();
    end;

    [Test]
    procedure Content_TryAdd_CasingOfTheFirstAdd()
    var
        Content: HttpContent;
        H: HttpHeaders;
    begin
        Content.GetHeaders(H);
        Observer.Observe('a', Format(H.Add('x-zeta', 'p1'), 0, 9));
        Observer.Observe('b', Format(H.TryAddWithoutValidation('X-ZETA', Secret('s1')), 0, 9));
        Observer.Observe('c', Format(H.TryAddWithoutValidation('x-other', Secret('s2')), 0, 9));
        Observer.Observe('d', Format(H.Add('X-OTHER', 'p2'), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('c', 'true');
        Observer.Expect('d', 'true');
        Observer.Expect('keys', '3:Content-Type,x-zeta,x-other,');
        Observer.Verify();
    end;

    [Test]
    procedure Content_TryAdd_RemoveDropsTheWholeName()
    var
        Content: HttpContent;
        H: HttpHeaders;
    begin
        Content.GetHeaders(H);
        Observer.Observe('a', Format(H.Add('X-Zeta', 'p1'), 0, 9));
        Observer.Observe('b', Format(H.TryAddWithoutValidation('X-Zeta', Secret('s1')), 0, 9));
        Observer.Observe('c', Format(H.Add('X-Alpha', 'p2'), 0, 9));
        Observer.Observe('removed', Format(H.Remove('x-zeta'), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-Zeta', State(H, 'X-Zeta'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('c', 'true');
        Observer.Expect('removed', 'true');
        Observer.Expect('keys', '2:Content-Type,X-Alpha,');
        Observer.Expect('X-Zeta', 'contains=false secret=false values=false secretValues=no');
        Observer.Verify();
    end;

    [Test]
    procedure Content_TryAdd_ReaddMovesTheNameToTheEnd()
    var
        Content: HttpContent;
        H: HttpHeaders;
    begin
        Content.GetHeaders(H);
        Observer.Observe('a', Format(H.TryAddWithoutValidation('X-Zeta', Secret('s1')), 0, 9));
        Observer.Observe('b', Format(H.Add('X-Alpha', 'p1'), 0, 9));
        Observer.Observe('removed', Format(H.Remove('X-Zeta'), 0, 9));
        Observer.Observe('c', Format(H.TryAddWithoutValidation('X-Zeta', Secret('s2')), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-Zeta', State(H, 'X-Zeta'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('removed', 'true');
        Observer.Expect('c', 'true');
        Observer.Expect('keys', '3:Content-Type,X-Alpha,X-Zeta,');
        Observer.Expect('X-Zeta', 'contains=false secret=true values=false secretValues=1');
        Observer.Verify();
    end;

    [Test]
    procedure Content_TryAdd_ClearDropsSecretNames()
    var
        Content: HttpContent;
        H: HttpHeaders;
    begin
        Content.GetHeaders(H);
        Observer.Observe('a', Format(H.TryAddWithoutValidation('X-Zeta', Secret('s1')), 0, 9));
        H.Clear();
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('X-Zeta', State(H, 'X-Zeta'));
        Observer.Expect('a', 'true');
        Observer.Expect('keys', '0:');
        Observer.Expect('X-Zeta', 'contains=false secret=false values=false secretValues=no');
        Observer.Verify();
    end;

    [Test]
    procedure Request_SecondAuthorizationRefused_SecretSecret()
    var
        Req: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Req.GetHeaders(H);
        Observer.Observe('a', Format(H.Add('Authorization', Secret('Bearer s')), 0, 9));
        Observer.Observe('b', Format(H.Add('Authorization', Secret('Bearer t')), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('Authorization', State(H, 'Authorization'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'false');
        Observer.Expect('keys', '1:Authorization,');
        Observer.Expect('Authorization', 'contains=false secret=true values=false secretValues=1');
        Observer.Verify();
    end;

    [Test]
    procedure Request_SecondAuthorizationRefused_SecretText()
    var
        Req: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Req.GetHeaders(H);
        Observer.Observe('a', Format(H.Add('Authorization', Secret('Bearer s')), 0, 9));
        Observer.Observe('b', Format(H.Add('Authorization', 'Bearer p'), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('Authorization', State(H, 'Authorization'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'false');
        Observer.Expect('keys', '1:Authorization,');
        Observer.Expect('Authorization', 'contains=false secret=true values=false secretValues=1');
        Observer.Verify();
    end;

    [Test]
    procedure Request_SecondAuthorizationRefused_TextSecret()
    var
        Req: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Req.GetHeaders(H);
        Observer.Observe('a', Format(H.Add('Authorization', 'Bearer p'), 0, 9));
        Observer.Observe('b', Format(H.Add('Authorization', Secret('Bearer s')), 0, 9));
        Observer.Observe('Authorization', State(H, 'Authorization'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'false');
        Observer.Expect('Authorization', 'contains=true secret=false values=true:1 secretValues=no');
        Observer.Verify();
    end;

    [Test]
    procedure Request_TryAddAppendsAuthorization()
    var
        Req: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Req.GetHeaders(H);
        Observer.Observe('a', Format(H.Add('Authorization', 'Bearer p'), 0, 9));
        Observer.Observe('b', Format(H.TryAddWithoutValidation('Authorization', Secret('Bearer s')), 0, 9));
        Observer.Observe('c', Format(H.TryAddWithoutValidation('Authorization', 'Bearer q'), 0, 9));
        Observer.Observe('Authorization', State(H, 'Authorization'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('c', 'true');
        Observer.Expect('Authorization', 'contains=false secret=true values=false secretValues=3');
        Observer.Verify();
    end;

    [Test]
    procedure Request_UserAgentTextAndSecretAppend()
    var
        Req: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Req.GetHeaders(H);
        Observer.Observe('a', Format(H.Add('user-agent', Secret('a/1')), 0, 9));
        Observer.Observe('b', Format(H.Add('user-agent', 'b/2'), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('User-Agent', State(H, 'User-Agent'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('keys', '1:User-Agent,');
        Observer.Expect('User-Agent', 'contains=false secret=true values=false secretValues=2');
        Observer.Verify();
    end;

    [Test]
    procedure Request_SecondAuthorizationStatementRaises()
    var
        Req: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Req.GetHeaders(H);
        H.Add('Authorization', Secret('Bearer s'));
        asserterror H.Add('Authorization', Secret('Bearer t'));
        Observer.Observe('error', GetLastErrorText());
        Observer.Expect('error', 'Invalid HTTP header. Please, make sure the format of the header is correct.');
        Observer.Verify();
    end;

    [Test]
    procedure Client_SecondAuthorizationRefused_SecretSecret()
    var
        Client: HttpClient;
        H: HttpHeaders;
    begin
        H := Client.DefaultRequestHeaders();
        Observer.Observe('a', Format(H.Add('Authorization', Secret('Bearer s')), 0, 9));
        Observer.Observe('b', Format(H.Add('Authorization', Secret('Bearer t')), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('Authorization', State(H, 'Authorization'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'false');
        Observer.Expect('keys', '1:Authorization,');
        Observer.Expect('Authorization', 'contains=false secret=true values=false secretValues=1');
        Observer.Verify();
    end;

    [Test]
    procedure Client_SecondAuthorizationRefused_SecretText()
    var
        Client: HttpClient;
        H: HttpHeaders;
    begin
        H := Client.DefaultRequestHeaders();
        Observer.Observe('a', Format(H.Add('Authorization', Secret('Bearer s')), 0, 9));
        Observer.Observe('b', Format(H.Add('Authorization', 'Bearer p'), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('Authorization', State(H, 'Authorization'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'false');
        Observer.Expect('keys', '1:Authorization,');
        Observer.Expect('Authorization', 'contains=false secret=true values=false secretValues=1');
        Observer.Verify();
    end;

    [Test]
    procedure Client_SecondAuthorizationRefused_TextSecret()
    var
        Client: HttpClient;
        H: HttpHeaders;
    begin
        H := Client.DefaultRequestHeaders();
        Observer.Observe('a', Format(H.Add('Authorization', 'Bearer p'), 0, 9));
        Observer.Observe('b', Format(H.Add('Authorization', Secret('Bearer s')), 0, 9));
        Observer.Observe('Authorization', State(H, 'Authorization'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'false');
        Observer.Expect('Authorization', 'contains=true secret=false values=true:1 secretValues=no');
        Observer.Verify();
    end;

    [Test]
    procedure Client_TryAddAppendsAuthorization()
    var
        Client: HttpClient;
        H: HttpHeaders;
    begin
        H := Client.DefaultRequestHeaders();
        Observer.Observe('a', Format(H.Add('Authorization', 'Bearer p'), 0, 9));
        Observer.Observe('b', Format(H.TryAddWithoutValidation('Authorization', Secret('Bearer s')), 0, 9));
        Observer.Observe('c', Format(H.TryAddWithoutValidation('Authorization', 'Bearer q'), 0, 9));
        Observer.Observe('Authorization', State(H, 'Authorization'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('c', 'true');
        Observer.Expect('Authorization', 'contains=false secret=true values=false secretValues=3');
        Observer.Verify();
    end;

    [Test]
    procedure Client_UserAgentTextAndSecretAppend()
    var
        Client: HttpClient;
        H: HttpHeaders;
    begin
        H := Client.DefaultRequestHeaders();
        Observer.Observe('a', Format(H.Add('user-agent', Secret('a/1')), 0, 9));
        Observer.Observe('b', Format(H.Add('user-agent', 'b/2'), 0, 9));
        Observer.Observe('keys', KeyList(H));
        Observer.Observe('User-Agent', State(H, 'User-Agent'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'true');
        Observer.Expect('keys', '1:User-Agent,');
        Observer.Expect('User-Agent', 'contains=false secret=true values=false secretValues=2');
        Observer.Verify();
    end;

    [Test]
    procedure Client_SecondAuthorizationStatementRaises()
    var
        Client: HttpClient;
        H: HttpHeaders;
    begin
        H := Client.DefaultRequestHeaders();
        H.Add('Authorization', Secret('Bearer s'));
        asserterror H.Add('Authorization', Secret('Bearer t'));
        Observer.Observe('error', GetLastErrorText());
        Observer.Expect('error', 'Invalid HTTP header. Please, make sure the format of the header is correct.');
        Observer.Verify();
    end;

    [Test]
    procedure Request_SecretValueCheckedLikeText_Date()
    var
        Req: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Req.GetHeaders(H);
        Observer.Observe('text', Format(H.Add('date', 'x'), 0, 9));
        H.Clear();
        Observer.Observe('secret', Format(H.Add('date', Secret('x')), 0, 9));
        Observer.Expect('text', 'false');
        Observer.Expect('secret', 'false');
        Observer.Verify();
    end;

    [Test]
    procedure Request_SecretValueCheckedLikeText_MaxForwards()
    var
        Req: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Req.GetHeaders(H);
        Observer.Observe('text', Format(H.Add('max-forwards', 'x'), 0, 9));
        H.Clear();
        Observer.Observe('secret', Format(H.Add('max-forwards', Secret('x')), 0, 9));
        Observer.Expect('text', 'false');
        Observer.Expect('secret', 'false');
        Observer.Verify();
    end;

    [Test]
    procedure Request_SecretValueCheckedLikeText_MaxForwardsList()
    var
        Req: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Req.GetHeaders(H);
        Observer.Observe('text', Format(H.Add('max-forwards', '5, 6'), 0, 9));
        H.Clear();
        Observer.Observe('secret', Format(H.Add('max-forwards', Secret('5, 6')), 0, 9));
        Observer.Expect('text', 'false');
        Observer.Expect('secret', 'false');
        Observer.Verify();
    end;

    [Test]
    procedure Request_SecretValueCheckedLikeText_From()
    var
        Req: HttpRequestMessage;
        H: HttpHeaders;
    begin
        Req.GetHeaders(H);
        Observer.Observe('text', Format(H.Add('from', 'x y'), 0, 9));
        H.Clear();
        Observer.Observe('secret', Format(H.Add('from', Secret('x y')), 0, 9));
        Observer.Expect('text', 'true');
        Observer.Expect('secret', 'true');
        Observer.Verify();
    end;

    [Test]
    procedure Content_SecretContentTypeBesideTheDefaultRefused()
    var
        Content: HttpContent;
        H: HttpHeaders;
    begin
        Content.GetHeaders(H);
        Observer.Observe('a', Format(H.Add('Content-Type', Secret('text/s')), 0, 9));
        Observer.Observe('Content-Type', State(H, 'Content-Type'));
        Observer.Expect('a', 'false');
        Observer.Expect('Content-Type', 'contains=true secret=false values=true:1 secretValues=no');
        Observer.Verify();
    end;

    [Test]
    procedure Content_SecretContentTypeAfterRemove()
    var
        Content: HttpContent;
        H: HttpHeaders;
    begin
        Content.GetHeaders(H);
        H.Remove('Content-Type');
        Observer.Observe('a', Format(H.Add('Content-Type', Secret('text/s')), 0, 9));
        Observer.Observe('b', Format(H.Add('Content-Type', 'text/p'), 0, 9));
        Observer.Observe('Content-Type', State(H, 'Content-Type'));
        Observer.Expect('a', 'true');
        Observer.Expect('b', 'false');
        Observer.Expect('Content-Type', 'contains=false secret=true values=false secretValues=1');
        Observer.Verify();
    end;

    local procedure Secret(Value: Text): SecretText
    var
        Result: SecretText;
    begin
        Result := Value;
        exit(Result);
    end;

    local procedure KeyList(var H: HttpHeaders): Text
    var
        Names: List of [Text];
        Name: Text;
        Result: Text;
    begin
        Names := H.Keys();
        Result := Format(Names.Count()) + ':';
        foreach Name in Names do
            Result += Name + ',';
        exit(Result);
    end;

    local procedure State(var H: HttpHeaders; Name: Text): Text
    var
        Values: List of [Text];
        SecretValues: List of [SecretText];
        Result: Text;
    begin
        Result := 'contains=' + Format(H.Contains(Name), 0, 9) + ' secret=' + Format(H.ContainsSecret(Name), 0, 9);
        if H.GetValues(Name, Values) then
            Result += ' values=true:' + Format(Values.Count())
        else
            Result += ' values=false';
        if H.GetSecretValues(Name, SecretValues) then
            exit(Result + ' secretValues=' + Format(SecretValues.Count()));
        exit(Result + ' secretValues=no');
    end;
}
