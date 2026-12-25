//! `HttpClient` served by `[HttpClientHandler]` mocks, and the HTTP message types around it. Never a network:
//! a request is answered by a handler of the test, or it raises the policy error, or it is refused.
//!
//! Pins: the staging probes corpus:"PZ Http Handler" (BC 29.0.54011.55816, codeunit
//! 61297) and corpus:"PZ Http Block" (61298), and tests/al-language/network/lt-http/*.al (the laptop's HTTP topic, BC
//! 29.0.54011.55816). Each test names its source.

use al_sema::workspace::AppSource;
use al_test_cli::report::Outcome;
use al_test_cli::runtime::run_codeunit;
use al_vm::Engine;

fn compile(src: String) -> (al_sema::workspace::Workspace, al_sema::lower::Lowered) {
    al_sema::lower::compile(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("f.al".into(), src)],
        }],
        &Default::default(),
    )
}

/// Runs the tests of codeunit `T`, which gets `header` as its properties and `body` as its members.
fn run_with(header: &str, body: &str) -> Vec<(String, Outcome)> {
    let (ws, l) = compile(format!("codeunit 69400 T {{ Subtype = Test; {header} {body} }}"));
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    let oi = l.program.objects.iter().position(|o| o.name == "T").unwrap();
    let blocked = l
        .unsupported
        .iter()
        .map(|o| o.iter().map(|r| r.first().map(|r| r.to_string())).collect())
        .collect();
    let engine = Engine::new(l.program.clone(), blocked);
    run_codeunit(&engine, &l, oi)
}

fn all_pass(header: &str, body: &str) {
    for (name, outcome) in run_with(header, body) {
        assert_eq!(outcome, Outcome::Pass, "{name}");
    }
}

fn not_run(header: &str, body: &str) -> String {
    match run_with(header, body).remove(0).1 {
        Outcome::NotRun(w) => w,
        other => panic!("expected a refusal, got {other:?}"),
    }
}

const HANDLER: &str = r#"
    var Seen: Text; Calls: Integer; Answer: Boolean;
    [HttpClientHandler]
    procedure Handler(Request: TestHttpRequestMessage; var Response: TestHttpResponseMessage): Boolean
    var Params: Dictionary of [Text, Text]; ParamName: Text; ParamText: Text;
    begin
        Calls += 1;
        Params := Request.QueryParameters;
        foreach ParamName in Params.Keys() do
            ParamText += ParamName + '=' + Params.Get(ParamName) + '&';
        Seen += Format(Request.RequestType) + ' [' + Request.Path + '] params=[' + ParamText + '] secret=' + Format(Request.HasSecretUri) + ';';
        Response.HttpStatusCode := 201;
        Response.ReasonPhrase := 'Made Up';
        Response.Content.WriteFrom('reply ' + Format(Calls));
        Response.Headers.Add('X-Mock', 'yes');
        exit(Answer);
    end;
    local procedure Describe(Ok: Boolean; var Resp: HttpResponseMessage): Text
    var Body: Text; Values: array[1] of Text; Hdr: Text;
    begin
        Resp.Content.ReadAs(Body);
        if Resp.Headers.GetValues('X-Mock', Values) then Hdr := Values[1];
        exit('ok=' + Format(Ok) + ' status=' + Format(Resp.HttpStatusCode) + ' reason=' + Resp.ReasonPhrase + ' body=[' + Body + '] success=' + Format(Resp.IsSuccessStatusCode) + ' blocked=' + Format(Resp.IsBlockedByEnvironment) + ' header=[' + Hdr + ']');
    end;
"#;

// corpus:"PZ Http Handler"/EveryMethod_ReachesTheHandler_WithItsRequestMembers.
#[test]
fn every_method_reaches_the_handler_with_its_request_members() {
    all_pass(
        "TestHttpRequestPolicy = AllowOutboundFromHandler;",
        &format!(
            r#"{HANDLER}
    [Test] [HandlerFunctions('Handler')] procedure EveryMethod()
    var Client: HttpClient; Resp: HttpResponseMessage; Req: HttpRequestMessage; Content: HttpContent; Ok: Boolean; D: Text;
    begin
        Ok := Client.Get('https://example.invalid/a/b?x=1&y=two', Resp);
        D := Describe(Ok, Resp);
        if D <> 'ok=Yes status=201 reason=Made Up body=[reply 1] success=Yes blocked=No header=[yes]' then Error('get %1', D);
        Content.WriteFrom('payload');
        Ok := Client.Post('https://example.invalid/post', Content, Resp);
        D := Describe(Ok, Resp);
        if D <> 'ok=Yes status=201 reason=Made Up body=[reply 2] success=Yes blocked=No header=[yes]' then Error('post %1', D);
        Ok := Client.Put('https://example.invalid/put', Content, Resp);
        Ok := Client.Delete('https://example.invalid/del', Resp);
        Ok := Client.Patch('https://example.invalid/patch', Content, Resp);
        Req.Method := 'HEAD';
        Req.SetRequestUri('https://example.invalid/head?q=%20a');
        Ok := Client.Send(Req, Resp);
        D := Describe(Ok, Resp);
        if D <> 'ok=Yes status=201 reason=Made Up body=[reply 6] success=Yes blocked=No header=[yes]' then Error('send %1', D);
        if Calls <> 6 then Error('calls %1', Calls);
        if Seen <> 'Get [https://example.invalid/a/b] params=[x=1&y=two&] secret=No;Post [https://example.invalid/post] params=[] secret=No;Put [https://example.invalid/put] params=[] secret=No;Delete [https://example.invalid/del] params=[] secret=No;Patch [https://example.invalid/patch] params=[] secret=No;Head [https://example.invalid/head] params=[q= a&] secret=No;' then Error('seen %1', Seen);
    end;"#
        ),
    );
}

// corpus:"PZ Http Handler"/EmptyHandler_AnswersADefaultResponse.
#[test]
fn a_handler_that_sets_nothing_answers_200_ok() {
    all_pass(
        "TestHttpRequestPolicy = AllowOutboundFromHandler;",
        r#"
    [HttpClientHandler]
    procedure EmptyHandler(Request: TestHttpRequestMessage; var Response: TestHttpResponseMessage): Boolean
    begin
    end;
    [Test] [HandlerFunctions('EmptyHandler')] procedure Empty()
    var Client: HttpClient; Resp: HttpResponseMessage; Body: Text; Ok: Boolean;
    begin
        Ok := Client.Get('https://example.invalid/empty', Resp);
        Resp.Content.ReadAs(Body);
        if not Ok or (Resp.HttpStatusCode <> 200) or (Resp.ReasonPhrase <> 'OK') or (Body <> '') or not Resp.IsSuccessStatusCode or Resp.IsBlockedByEnvironment then
            Error('default response');
    end;"#,
    );
}

// corpus:"PZ Http Handler"/HandlerAnsweringTrue_SendsTheRealRequest (BC 29.0): a handler that answers true lets the real request
// go; the call answers false, the handler ran once, and the response is not the one the handler could have filled (BC asks
// whether to allow the request first: see on_bc_29_a_handler_answering_true_ends_in_the_unhandled_strmenu).
#[test]
fn a_handler_that_answers_true_makes_the_call_answer_false() {
    all_pass(
        "TestHttpRequestPolicy = AllowOutboundFromHandler;",
        r#"
    var Calls: Integer;
    [HttpClientHandler]
    procedure FallThrough(Request: TestHttpRequestMessage; var Response: TestHttpResponseMessage): Boolean
    begin
        Calls += 1;
        Response.HttpStatusCode := 202;
        exit(true);
    end;
    [Test] [HandlerFunctions('FallThrough')] procedure Fall()
    var Client: HttpClient; Resp: HttpResponseMessage; Ok: Boolean;
    begin
        Ok := Client.Get('https://example.invalid/fall-through', Resp);
        if Ok or (Calls <> 1) or (Resp.HttpStatusCode = 202) then
            Error('fall through');
    end;"#,
    );
}

// corpus:"PZ Http Handler"/NoHandler_UnderAllowOutboundFromHandler and corpus:"PZ Http Block"/NoHandler_UnderBlockOutboundRequests.
#[test]
fn a_request_without_a_handler_raises_the_policy_error() {
    for policy in ["AllowOutboundFromHandler", "BlockOutboundRequests"] {
        all_pass(
            &format!("TestHttpRequestPolicy = {policy};"),
            &format!(
                r#"
    [TryFunction] local procedure TryGet(Url: Text) var Client: HttpClient; Resp: HttpResponseMessage; begin if not Client.Get(Url, Resp) then Error('get returned false'); end;
    [Test] procedure NoHandler()
    var Ok: Boolean;
    begin
        Ok := TryGet('https://example.invalid/none');
        if Ok then Error('no error');
        if GetLastErrorText() <> 'Unhandled outbound HTTP requests are not permitted when the TestHttpRequestPolicy property is set to ''{policy}''. Please ensure that an HTTP client handler is configured.' then Error('text %1', GetLastErrorText());
        if GetLastErrorCode() <> 'TestCodeunitUnhandledHttpRequest' then Error('code %1', GetLastErrorCode());
    end;"#
            ),
        );
    }
}

// corpus:"PZ Http Block"/Handler_UnderBlockOutboundRequests_StillAnswers (BC 29).
#[test]
fn a_handler_still_answers_under_block_outbound_requests() {
    all_pass(
        "TestHttpRequestPolicy = BlockOutboundRequests;",
        r#"
    [HttpClientHandler]
    procedure Handler(Request: TestHttpRequestMessage; var Response: TestHttpResponseMessage): Boolean
    begin
        Response.HttpStatusCode := 202;
    end;
    [Test] [HandlerFunctions('Handler')] procedure Handled()
    var Client: HttpClient; Resp: HttpResponseMessage;
    begin
        if not Client.Get('https://example.invalid/handled', Resp) then Error('false');
        if Resp.HttpStatusCode <> 202 then Error('status %1', Resp.HttpStatusCode);
    end;"#,
    );
}

// Without TestHttpRequestPolicy a request to a public host goes out for real (corpus:"Test HttpClient"); the runtime refuses.
#[test]
fn a_request_with_no_handler_and_no_policy_is_refused_not_sent() {
    let why = not_run(
        "",
        r#"
    [Test] procedure Real()
    var Client: HttpClient; Resp: HttpResponseMessage;
    begin
        Client.Get('https://example.com', Resp);
    end;"#,
    );
    assert!(why.contains("connection"), "{why}");
}

// An HttpContent passed by reference is the caller's own object: headers handed out before still show it afterwards
// (corpus:"LT P87 Content Headers"/RewriteKeepsHeader reads the body through `Read(var C)` between header changes).
#[test]
fn an_http_content_passed_by_reference_keeps_the_headers_handed_out_before() {
    all_pass(
        "",
        r#"
    local procedure Rd(var C: HttpContent): Text
    var T: Text;
    begin
        C.ReadAs(T);
        exit(T);
    end;
    [Test] procedure Alias()
    var C: HttpContent; H: HttpHeaders; H2: HttpHeaders;
    begin
        C.WriteFrom('x');
        C.GetHeaders(H);
        if Rd(C) <> 'x' then Error('read');
        H.Remove('Content-Type');
        C.GetHeaders(H2);
        if H2.Contains('Content-Type') then Error('the old handle no longer reaches the content');
    end;"#,
    );
}

// Cache-Control directives are written in .NET's order (corpus:"LT Hdr198 Cache Pairs": `public, no-cache`
// reads back `public, no-cache`, `no-cache, public` too), and a known header written in lower case is stored under its canonical
// name (corpus:"LT Hdr198 Name Request").
#[test]
fn cache_control_is_written_in_net_order_and_a_lower_case_known_name_is_canonical() {
    all_pass(
        "",
        r#"
    [Test] procedure Order()
    var Req: HttpRequestMessage; H: HttpHeaders; V: array[3] of Text;
    begin
        Req.GetHeaders(H);
        H.Add('Cache-Control', 'no-cache, public');
        if not H.GetValues('Cache-Control', V) then Error('missing');
        if V[1] <> 'public, no-cache' then Error('order %1', V[1]);
    end;"#,
    );
    all_pass(
        "",
        r#"
    [Test] procedure Case()
    var Req: HttpRequestMessage; H: HttpHeaders; Keys: List of [Text];
    begin
        Req.GetHeaders(H);
        H.Add('user-agent', 'A/1');
        Keys := H.Keys();
        if Keys.Get(1) <> 'User-Agent' then Error('key %1', Keys.Get(1));
    end;"#,
    );
}

/// The tests of codeunit `T` on the target of BC `bc`.
fn run_on(bc: &str, header: &str, body: &str) -> Vec<(String, Outcome)> {
    run_on_with(bc, header, body, "")
}

/// `run_on` with more objects (`extra`) in the file beside the test codeunit.
fn run_on_with(bc: &str, header: &str, body: &str, extra: &str) -> Vec<(String, Outcome)> {
    let target = al_version::Target::for_bc(al_version::BcVersion::parse(bc).unwrap());
    let (ws, l) = al_sema::lower::compile_for(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![(
                "f.al".into(),
                format!("codeunit 69400 T {{ Subtype = Test; {header} {body} }} {extra}"),
            )],
        }],
        &Default::default(),
        &target,
    );
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    let oi = l.program.objects.iter().position(|o| o.name == "T").unwrap();
    let blocked = l
        .unsupported
        .iter()
        .map(|o| o.iter().map(|r| r.first().map(|r| r.to_string())).collect())
        .collect();
    let engine = Engine::with_target(l.program.clone(), blocked, Some(target));
    run_codeunit(&engine, &l, oi)
}

// corpus:"PZ Http Block"/NoHandler_UnderBlockOutboundRequests, corpus:"PZ Http Block"/Handler_UnderBlockOutboundRequests_StillAnswers (Handler_UnderBlockOutboundRequests_StillAnswers): 'Yes |' on BC 29, and on
// Windows BC 27.5 and 28.5 (Windows check 2026-10-22; the Linux images of 27 and 28 never call the handler, a Linux image bug, so
// the corpus asserts nothing there). The handler answers on every major (al-runner issue 5777).
#[test]
fn a_handler_answers_under_block_outbound_requests_on_every_major() {
    let body = r#"
    [TryFunction]
    local procedure TryGet(Url: Text)
    var Client: HttpClient; Resp: HttpResponseMessage;
    begin
        if not Client.Get(Url, Resp) then Error('get returned false');
    end;
    [HttpClientHandler]
    procedure Handler(Request: TestHttpRequestMessage; var Response: TestHttpResponseMessage): Boolean
    begin
        Response.HttpStatusCode := 202;
    end;
    [Test]
    [HandlerFunctions('Handler')]
    procedure Handled()
    var Ok: Boolean; Got: Text;
    begin
        Ok := TryGet('https://example.invalid/handled');
        Got := Format(Ok) + ' ' + GetLastErrorText() + '|' + GetLastErrorCode();
        if Got <> 'Yes |' then Error('got %1', Got);
    end;
"#;
    for bc in ["27.5", "28.5", "29.0"] {
        for (name, outcome) in run_on(bc, BLOCK, body) {
            assert_eq!(outcome, Outcome::Pass, "{bc}: {name}");
        }
    }
}

const BLOCK: &str = "TestHttpRequestPolicy = BlockOutboundRequests;";

/// The mock handlers and the GET of al-runner issue 5777, as in corpus:"PZ Http Block"/Handler_UnderBlockOutboundRequests_StillAnswers, corpus:"PZ Http Block"/MockHandler, corpus:"PZ Http Block"/PassOnHandler, corpus:"PZ Http Block"/GetStatusAndBody, corpus:"PZ Http Block"/TryGetStatusAndBody, corpus:"PZ Http Block"/RS_MockHandler_ReturnsFalse_GivesTheMock.
const RS_MOCK: &str = r#"
    var MockCalls: Integer;
    [HttpClientHandler]
    procedure MockHandler(Request: TestHttpRequestMessage; var Response: TestHttpResponseMessage): Boolean
    begin
        MockCalls += 1;
        Response.HttpStatusCode(200);
        Response.Content.WriteFrom('{"ok":true}');
        exit(false);
    end;
    [HttpClientHandler]
    procedure PassOnHandler(Request: TestHttpRequestMessage; var Response: TestHttpResponseMessage): Boolean
    begin
        MockCalls += 1;
        exit(true);
    end;
    local procedure GetStatusAndBody(Url: Text; var Status: Integer; var Body: Text): Boolean
    var Client: HttpClient; Response: HttpResponseMessage;
    begin
        if not Client.Get(Url, Response) then
            exit(false);
        Status := Response.HttpStatusCode();
        Response.Content.ReadAs(Body);
        exit(true);
    end;
    [TryFunction]
    local procedure TryGetStatusAndBody(Url: Text; var Ok: Boolean; var Status: Integer; var Body: Text)
    begin
        Ok := GetStatusAndBody(Url, Status, Body);
    end;
    local procedure Observed(): Text
    var Ok: Boolean; Status: Integer; Body: Text; Tried: Boolean;
    begin
        MockCalls := 0;
        ClearLastError();
        Tried := TryGetStatusAndBody('https://api.example.com/v1/items?id=7', Ok, Status, Body);
        exit(Format(Tried) + ' ' + StrSubstNo('%1|%2|%3|%4', Ok, Status, Body, MockCalls) + ' ' + GetLastErrorText() + '|' + GetLastErrorCode());
    end;
"#;

// corpus:"PZ Http Block"/RS_MockHandler_ReturnsFalse_GivesTheMock, corpus:"PZ Http Block"/RS_PassOnHandler_ReturnsTrue_UnderBlockOutboundRequests (RS_MockHandler_ReturnsFalse_GivesTheMock, BC 29): the mock is the answer and the handler runs once.
// al-runner issue 5777 shows the same value on a real BC 28.1 container; Windows BC 27.5 and 28.5 call the handler under
// BlockOutboundRequests (Handler_UnderBlockOutboundRequests_StillAnswers above).
#[test]
fn issue_5777_a_mock_handler_answering_false_gives_the_mock_on_every_major() {
    let body = format!(
        r#"{RS_MOCK}
    [Test] [HandlerFunctions('MockHandler')] procedure Mock()
    begin
        if Observed() <> 'Yes Yes|200|{{"ok":true}}|1 |' then Error('got %1', Observed());
    end;"#
    );
    for bc in ["27.5", "28.5", "29.0"] {
        for (name, outcome) in run_on(bc, BLOCK, &body) {
            assert_eq!(outcome, Outcome::Pass, "{bc}: {name}");
        }
    }
}

// PZHttpBlock.al:131-155 (RS_PassOnHandler_ReturnsTrue_UnderBlockOutboundRequests, BC 29): a handler answering true raises the
// fallthrough error; the handler ran once. Not measured on BC 27 and 28 (the corpus discards those legs); they raise the same
// error, since a refusal would lose the baseline case.
#[test]
fn under_block_outbound_requests_a_handler_answering_true_raises_the_fallthrough_error() {
    let body = format!(
        r#"{RS_MOCK}
    [Test] [HandlerFunctions('PassOnHandler')] procedure PassOn()
    var Got: Text;
    begin
        Got := Observed();
        if Got <> 'No No|0||1 Explicit HTTP client handler fallthrough is not allowed when the TestHttpRequestPolicy property is set to ''BlockOutboundRequests''.|NotAllowedHttpClientHandlerFallThrough' then
            Error('got %1', Got);
    end;"#
    );
    for bc in ["27.5", "28.5", "29.0"] {
        for (name, outcome) in run_on(bc, BLOCK, &body) {
            assert_eq!(outcome, Outcome::Pass, "{bc}: {name}");
        }
    }
}

/// The handlers and helpers of corpus:"LT AY Http Handler" (codeunit 98550).
const AY: &str = r#"
    var Seen: Text; Calls: Integer;
    [HttpClientHandler]
    procedure PathHandler(Request: TestHttpRequestMessage; var Response: TestHttpResponseMessage): Boolean
    var Params: Dictionary of [Text, Text]; ParamName: Text;
    begin
        Calls += 1;
        Seen += '[' + Request.Path + ']';
        Params := Request.QueryParameters;
        foreach ParamName in Params.Keys() do
            Seen += ParamName + '=' + Params.Get(ParamName) + '&';
        Response.HttpStatusCode := 200;
        exit(false);
    end;
    [HttpClientHandler]
    procedure NotFoundHandler(Request: TestHttpRequestMessage; var Response: TestHttpResponseMessage): Boolean
    begin
        Calls += 1;
        Response.HttpStatusCode := 404;
        exit(false);
    end;
    [HttpClientHandler]
    procedure TeapotHandler(Request: TestHttpRequestMessage; var Response: TestHttpResponseMessage): Boolean
    begin
        Calls += 1;
        Response.HttpStatusCode := 402;
        exit(false);
    end;
    [HttpClientHandler]
    procedure FallThroughHandler(Request: TestHttpRequestMessage; var Response: TestHttpResponseMessage): Boolean
    begin
        Calls += 1;
        Response.HttpStatusCode := 202;
        exit(true);
    end;
    [TryFunction]
    local procedure TryGet(var Client: HttpClient; Url: Text; var Resp: HttpResponseMessage; var Ret: Boolean)
    begin
        Ret := Client.Get(Url, Resp);
    end;
    local procedure Path(var Client: HttpClient; Url: Text): Text
    var Resp: HttpResponseMessage; Ret: Boolean;
    begin
        Seen := '';
        ClearLastError();
        if TryGet(Client, Url, Resp, Ret) then
            exit(Format(Ret) + ' ' + Seen);
        exit('E[' + CopyStr(GetLastErrorText(), 1, 70) + '|' + GetLastErrorCode() + '] ' + Seen);
    end;
    local procedure Outcome(Url: Text): Text
    var Client: HttpClient; Resp: HttpResponseMessage; Ret: Boolean;
    begin
        Calls := 0;
        ClearLastError();
        if TryGet(Client, Url, Resp, Ret) then
            exit('ret=' + Format(Ret) + ' status=' + Format(Resp.HttpStatusCode) + ' reason=[' + Resp.ReasonPhrase + '] success=' + Format(Resp.IsSuccessStatusCode) + ' blocked=' + Format(Resp.IsBlockedByEnvironment) + ' last=' + GetLastErrorText() + '|' + GetLastErrorCode() + ' calls=' + Format(Calls));
        exit('error status=' + Format(Resp.HttpStatusCode) + ' last=' + GetLastErrorText() + '|' + GetLastErrorCode() + ' calls=' + Format(Calls));
    end;
    local procedure Check(Got: Text; Expected: Text)
    begin
        if Got <> Expected then Error('got %1', Got);
    end;
"#;

const ALLOW_FROM_HANDLER: &str = "TestHttpRequestPolicy = AllowOutboundFromHandler;";

fn ay_on(bc: &str, tests: &str) -> Vec<(String, Outcome)> {
    run_on(bc, ALLOW_FROM_HANDLER, &format!("{AY}{tests}"))
}

// corpus:"LT AY Http Handler"/BaseAddress_RelativePaths_1, corpus:"LT AY Http Handler"/BaseAddress_RelativePaths_2 (BC 29): the path a handler sees for a relative path joined to the base
// address: a plain word joins the base directory, a rooted path replaces the base path, `../x` drops the last directory,
// and a query alone keeps the base path.
#[test]
fn on_every_major_a_handler_sees_the_relative_path_joined_to_the_base_address() {
    let tests = r#"
    [Test] [HandlerFunctions('PathHandler')] procedure Joined()
    var Client: HttpClient;
    begin
        Client.SetBaseAddress('https://example.invalid/api/v1/');
        Check(Path(Client, 'orders'), 'Yes [https://example.invalid/api/v1/orders]');
        Check(Path(Client, '/orders'), 'Yes [https://example.invalid/orders]');
        Check(Path(Client, '../x'), 'Yes [https://example.invalid/api/x]');
        Check(Path(Client, '?q=1'), 'Yes [https://example.invalid/api/v1/]q=1&');
    end;"#;
    for bc in ["27.5", "28.5", "29.0"] {
        for (name, outcome) in ay_on(bc, tests) {
            assert_eq!(outcome, Outcome::Pass, "{bc}: {name}");
        }
    }
}

// corpus:"LT AY Http Handler"/NoBaseAddress_RelativePaths_1, corpus:"LT AY Http Handler"/NoBaseAddress_RelativePaths_2 (BC 29): with no base address, `a/b`, `a.b` and `?q=1` raise
// "Invalid URI: The URI is empty." (AL:UriFormat) before the handler runs.
#[test]
fn on_every_major_a_relative_path_without_a_base_address_raises_the_empty_uri_error() {
    let tests = r#"
    [Test] [HandlerFunctions('PathHandler')] procedure NoBase()
    var Client: HttpClient;
    begin
        Check(Path(Client, 'a/b'), 'E[Invalid URI: The URI is empty.|AL:UriFormat] ');
        Check(Path(Client, 'a.b'), 'E[Invalid URI: The URI is empty.|AL:UriFormat] ');
        Check(Path(Client, '?q=1'), 'E[Invalid URI: The URI is empty.|AL:UriFormat] ');
        if Calls <> 0 then Error('calls %1', Calls);
    end;"#;
    for bc in ["27.5", "28.5", "29.0"] {
        for (name, outcome) in ay_on(bc, tests) {
            assert_eq!(outcome, Outcome::Pass, "{bc}: {name}");
        }
    }
}

// corpus:"LT AY Http Handler"/Handler_OnlyStatus404 (BC 29): a handler that sets only status 404 answers true with reason "Not Found".
#[test]
fn on_every_major_a_handler_that_sets_only_404_gives_the_reason_not_found() {
    let tests = r#"
    [Test] [HandlerFunctions('NotFoundHandler')] procedure NotFound()
    begin
        Check(Outcome('https://example.invalid/missing'), 'ret=Yes status=404 reason=[Not Found] success=No blocked=No last=| calls=1');
    end;"#;
    for bc in ["27.5", "28.5", "29.0"] {
        for (name, outcome) in ay_on(bc, tests) {
            assert_eq!(outcome, Outcome::Pass, "{bc}: {name}");
        }
    }
}

// The reason phrase BC gives a status the handler set without a reason is pinned for the statuses of corpus:"LT AY Http Handler"/PY_ReasonPhrase_1
// to _3 only: another (402) is refused.
#[test]
fn a_handler_status_whose_reason_phrase_is_not_pinned_is_refused() {
    let tests = r#"
    [Test] [HandlerFunctions('TeapotHandler')] procedure Teapot()
    begin
        Check(Outcome('https://example.invalid/tea'), 'x');
    end;
    [Test] [HandlerFunctions('TeapotHandler')] procedure TeapotStatusOnly()
    var Client: HttpClient; Resp: HttpResponseMessage;
    begin
        if not Client.Get('https://example.invalid/tea', Resp) then Error('false');
        Check(Format(Resp.HttpStatusCode), '402');
    end;"#;
    let got = ay_on("29.0", tests);
    assert!(
        matches!(&got[0].1, Outcome::NotRun(w) if w.contains("ReasonPhrase")),
        "{got:?}"
    );
    // The status alone, with the phrase never read, runs.
    assert_eq!(got[1].1, Outcome::Pass, "{got:?}");
}

// AyHttpHandler.al:PY_ReasonPhrase_1 to _3 (:486-583, BC 29; Windows BC 27.5 and 28.5 give the BC 29 values): a handler that sets
// only a status gives the status's reason phrase.
#[test]
fn a_handler_that_sets_only_a_pinned_status_gives_its_reason_phrase_on_every_major() {
    let tests = r#"
    var NextStatus: Integer;
    [HttpClientHandler]
    procedure StatusHandler(Request: TestHttpRequestMessage; var Response: TestHttpResponseMessage): Boolean
    begin
        Response.HttpStatusCode := NextStatus;
        exit(false);
    end;
    local procedure Phrase(Status: Integer): Text
    var Client: HttpClient; Resp: HttpResponseMessage;
    begin
        NextStatus := Status;
        if not Client.Get('https://example.invalid/s', Resp) then Error('false');
        exit(Format(Resp.HttpStatusCode) + ' ' + Resp.ReasonPhrase);
    end;
    [Test] [HandlerFunctions('StatusHandler')] procedure Phrases()
    var Got: Text;
    begin
        Got := Phrase(100) + ';' + Phrase(201) + ';' + Phrase(202) + ';' + Phrase(204) + ';' + Phrase(400) + ';' + Phrase(401) + ';' +
            Phrase(403) + ';' + Phrase(405) + ';' + Phrase(409) + ';' + Phrase(422) + ';' + Phrase(429) + ';' + Phrase(451) + ';' +
            Phrase(500) + ';' + Phrase(503);
        Check(Got, '100 Continue;201 Created;202 Accepted;204 No Content;400 Bad Request;401 Unauthorized;403 Forbidden;' +
            '405 Method Not Allowed;409 Conflict;422 Unprocessable Entity;429 Too Many Requests;451 Unavailable For Legal Reasons;' +
            '500 Internal Server Error;503 Service Unavailable');
    end;"#;
    for bc in ["27.5", "28.5", "29.0"] {
        for (name, outcome) in ay_on(bc, tests) {
            assert_eq!(outcome, Outcome::Pass, "{bc}: {name}");
        }
    }
}

// AyHttpHandler.al:PY_ReasonPhrase_2 and _3 (:515-583, BC 29; Windows BC 27.5 and 28.5 give the same values): a handler that sets
// one of these statuses raises "The value 'n' is not a valid HTTP status code." (InvalidValue). The codes from 300 to 399 raise the
// redirect text, every other code that is not accepted the first text, both through the entry `http-mocked-status-refused` (al-runner
// issue 11355). In a language without a measured text the code is readable and the text is refused.
#[test]
fn a_handler_setting_an_invalid_status_raises_invalid_value() {
    let tests = r#"
    var NextStatus: Integer;
    [HttpClientHandler]
    procedure StatusHandler(Request: TestHttpRequestMessage; var Response: TestHttpResponseMessage): Boolean
    begin
        Response.HttpStatusCode := NextStatus;
        exit(false);
    end;
    [TryFunction]
    local procedure TryStatus(Status: Integer)
    var Client: HttpClient; Resp: HttpResponseMessage;
    begin
        NextStatus := Status;
        Client.Get('https://example.invalid/s', Resp);
    end;
    local procedure Invalid(Status: Integer): Text
    begin
        if TryStatus(Status) then exit('no error');
        exit(GetLastErrorText() + '|' + GetLastErrorCode());
    end;
    [Test] [HandlerFunctions('StatusHandler')] procedure NotValid()
    begin
        Check(Invalid(418), 'The value ''418'' is not a valid HTTP status code.|InvalidValue');
        Check(Invalid(299), 'The value ''299'' is not a valid HTTP status code.|InvalidValue');
        Check(Invalid(599), 'The value ''599'' is not a valid HTTP status code.|InvalidValue');
        Check(Invalid(0), 'The value ''0'' is not a valid HTTP status code.|InvalidValue');
        Check(Invalid(999), 'The value ''999'' is not a valid HTTP status code.|InvalidValue');
        Check(Invalid(1000), 'The value ''1000'' is not a valid HTTP status code.|InvalidValue');
        Check(Invalid(-1), 'The value ''-1'' is not a valid HTTP status code.|InvalidValue');
    end;
    [Test] [HandlerFunctions('StatusHandler')] procedure RedirectCode()
    begin
        if TryStatus(301) then Error('no error');
        Check(GetLastErrorCode(), 'InvalidValue');
    end;
    [Test] [HandlerFunctions('StatusHandler')] procedure RedirectText()
    begin
        if TryStatus(302) then Error('no error');
        Check(GetLastErrorText(), 'The value ''302'' is outside the allowed range for mocked HTTP status codes. Redirect (3**) status codes are not permitted.');
    end;
    [Test] [HandlerFunctions('StatusHandler')] procedure CodeNobodyDefines()
    begin
        Check(Invalid(399), 'The value ''399'' is outside the allowed range for mocked HTTP status codes. Redirect (3**) status codes are not permitted.|InvalidValue');
        Check(Invalid(425), 'The value ''425'' is not a valid HTTP status code.|InvalidValue');
    end;
    [Test] [HandlerFunctions('StatusHandler')] procedure SpanishText()
    begin
        GlobalLanguage(1034);
        if TryStatus(418) then Error('no error');
        Check(GetLastErrorCode(), 'InvalidValue');
        Check(GetLastErrorText(), 'x');
    end;"#;
    for bc in ["27.5", "28.5", "29.0"] {
        let got = ay_on(bc, tests);
        for (name, outcome) in &got[..4] {
            assert_eq!(*outcome, Outcome::Pass, "{bc}: {name}");
        }
        assert!(
            matches!(&got[4].1, Outcome::NotRun(w) if w.contains("not pinned")),
            "{bc}: {got:?}"
        );
    }
}

const SECURITY: &str = "There was an error while executing the HTTP request, the connecting endpoint violates security requirements. Make sure you are connecting to a valid endpoint.";
const SOCKET: &str =
    "There was an error while executing the HTTP request. Make sure you are connecting to a valid endpoint.";

// corpus:"LT AY Http Handler"/Handler_FallThrough_ConnectionRefused (BC 29, corpus bump 43): a handler that answers true lets the real
// request go, with no approval prompt. A request to localhost is refused before any connection: the call answers false,
// the response reads status 0 and `NavHttpClient Request Failed`, and the last error is HttpRequest:Security.
#[test]
fn on_every_major_a_handler_answering_true_sends_the_request_and_localhost_is_refused() {
    let tests = format!(
        r#"
    [Test] [HandlerFunctions('FallThroughHandler')] procedure FallThrough()
    begin
        Check(Outcome('http://localhost:1/x'), 'ret=No status=0 reason=[NavHttpClient Request Failed] success=No blocked=No last={SECURITY}|HttpRequest:Security calls=1');
    end;"#
    );
    for bc in ["27.5", "28.5", "29.0"] {
        for (name, outcome) in ay_on(bc, &tests) {
            assert_eq!(outcome, Outcome::Pass, "{bc}: {name}");
        }
    }
}

// corpus:"LT AY Http Handler"/PY_FailedCall_IntoFilledResponse (BC 29): a failed request overwrites a response that a handler filled
// before (status 0); PY_UnusedResult_AllowOnceRefused: with the result not used the call raises the error.
#[test]
fn on_every_major_a_failed_request_overwrites_a_filled_response_and_raises_as_a_statement() {
    let tests = format!(
        r#"
    var Mode: Text;
    [HttpClientHandler]
    procedure ModeHandler(Request: TestHttpRequestMessage; var Response: TestHttpResponseMessage): Boolean
    begin
        Calls += 1;
        if Mode = 'true' then exit(true);
        Response.HttpStatusCode := 201;
        exit(false);
    end;
    [TryFunction]
    local procedure TryStatement(var Client: HttpClient; Url: Text; var Resp: HttpResponseMessage)
    begin
        Client.Get(Url, Resp);
    end;
    [Test] [HandlerFunctions('ModeHandler')] procedure Filled()
    var Client: HttpClient; Resp: HttpResponseMessage; Ret: Boolean;
    begin
        Mode := 'status';
        Check(Format(TryGet(Client, 'https://example.invalid/one', Resp, Ret)) + Format(Ret) + Format(Resp.HttpStatusCode), 'YesYes201');
        Mode := 'true';
        Check(Format(TryGet(Client, 'http://localhost:1/two', Resp, Ret)) + Format(Ret) + Format(Resp.HttpStatusCode) + Resp.ReasonPhrase, 'YesNo0NavHttpClient Request Failed');
        ClearLastError();
        Check(Format(TryStatement(Client, 'http://localhost:1/three', Resp)) + ' ' + GetLastErrorText() + '|' + GetLastErrorCode() + ' ' + Format(Resp.HttpStatusCode), 'No {SECURITY}|HttpRequest:Security 0');
    end;"#
    );
    for bc in ["27.5", "28.5", "29.0"] {
        for (name, outcome) in ay_on(bc, &tests) {
            assert_eq!(outcome, Outcome::Pass, "{bc}: {name}");
        }
    }
}

const DEFAULT_POLICY_TESTS: &str = r#"
    var Calls: Integer; Mode: Text;
    [HttpClientHandler]
    procedure ModeHandler(Request: TestHttpRequestMessage; var Response: TestHttpResponseMessage): Boolean
    begin
        Calls += 1;
        if Mode = 'true' then exit(true);
        Response.HttpStatusCode := 201;
        Response.ReasonPhrase := 'Mocked';
        exit(false);
    end;
    [TryFunction]
    local procedure TryGet(Url: Text; var Resp: HttpResponseMessage; var Ret: Boolean)
    var Client: HttpClient;
    begin
        Ret := Client.Get(Url, Resp);
    end;
    local procedure Outcome(NewMode: Text; Url: Text): Text
    var Resp: HttpResponseMessage; Ret: Boolean;
    begin
        Mode := NewMode;
        Calls := 0;
        ClearLastError();
        if not TryGet(Url, Resp, Ret) then exit('error');
        exit('ret=' + Format(Ret) + ' status=' + Format(Resp.HttpStatusCode) + ' reason=[' + Resp.ReasonPhrase + '] success=' + Format(Resp.IsSuccessStatusCode) + ' blocked=' + Format(Resp.IsBlockedByEnvironment) + ' last=' + GetLastErrorText() + '|' + GetLastErrorCode() + ' calls=' + Format(Calls));
    end;
    local procedure Check(Got: Text; Expected: Text)
    begin
        if Got <> Expected then Error('got %1', Got);
    end;
"#;

// al-language-onprem/http/client/PyHttpPolicy.al (codeunits 98700 default policy and 98701 AllowAllOutboundRequests,
// the same values): a handler answers (Handler_AnswersFalse_Mocked: 201 Mocked, calls 1), BC 29 asserted; Windows BC 28.5 gives the
// same values (Windows check 2026-10-22; the Linux images of 27 and 28 never call the handler, so the corpus asserts nothing there).
#[test]
fn under_the_default_policy_a_handler_answers_on_every_major() {
    let fail = "status=0 reason=[NavHttpClient Request Failed] success=No blocked=No";
    for header in ["", "TestHttpRequestPolicy = AllowAllOutboundRequests;"] {
        for bc in ["27.5", "28.5", "29.0"] {
            let (mocked, through) = (
                "ret=Yes status=201 reason=[Mocked] success=Yes blocked=No last=| calls=1",
                1,
            );
            let body = format!(
                r#"{DEFAULT_POLICY_TESTS}
    [Test] [HandlerFunctions('ModeHandler')] procedure Mocked()
    begin
        Check(Outcome('false', 'https://example.invalid/mocked'), '{mocked}');
    end;
    [Test] [HandlerFunctions('ModeHandler')] procedure TrueToLocalhost()
    begin
        Check(Outcome('true', 'http://localhost:1/x'), 'ret=No {fail} last={SECURITY}|HttpRequest:Security calls={through}');
    end;
    [Test] procedure NoHandler()
    begin
        Check(Outcome('', 'http://localhost:1/x'), 'ret=No {fail} last={SECURITY}|HttpRequest:Security calls=0');
    end;"#
            );
            for (name, outcome) in run_on(bc, header, &body) {
                assert_eq!(outcome, Outcome::Pass, "{bc} [{header}] {name}");
            }
        }
    }
}

// corpus:"LT DA Send Failure" and corpus:"LT CZ Http Outbound"/InternalAddresses: with no handler a
// request goes out for real. A host under `.invalid` never resolves (HttpRequest:Socket) and an internal address is refused
// before any connection (HttpRequest:Security); as a statement the call raises that error and the response reads status 0.
// 0.0.0.0 (HttpRequest:Argument, text not pinned) and a public host stay refused: the runtime never opens a connection.
#[test]
fn a_request_to_an_unresolvable_or_internal_host_fails_without_a_connection() {
    let body = format!(
        r#"
    local procedure Brief(Url: Text): Text
    var Client: HttpClient; Resp: HttpResponseMessage; Ok: Boolean;
    begin
        ClearLastError();
        Ok := Client.Get(Url, Resp);
        exit(Format(Ok) + ' ' + Format(Resp.HttpStatusCode) + ' ' + Format(Resp.IsBlockedByEnvironment) + ' ' + GetLastErrorCode());
    end;
    [Test] procedure Hosts()
    begin
        if Brief('https://lt-da.invalid/get') <> 'No 0 No HttpRequest:Socket' then Error('invalid');
        if Brief('http://127.0.0.1:1/') <> 'No 0 No HttpRequest:Security' then Error('loopback');
        if Brief('http://127.10.20.30/') <> 'No 0 No HttpRequest:Security' then Error('loopback_other');
        if Brief('http://[::1]:1/') <> 'No 0 No HttpRequest:Security' then Error('ipv6');
        if Brief('http://10.255.255.1/') <> 'No 0 No HttpRequest:Security' then Error('ten');
        if Brief('http://192.168.255.1/') <> 'No 0 No HttpRequest:Security' then Error('lan');
        if Brief('http://172.16.255.1/') <> 'No 0 No HttpRequest:Security' then Error('lan172');
        if Brief('http://169.254.169.254/metadata/instance') <> 'No 0 No HttpRequest:Security' then Error('imds');
    end;
    [Test] procedure Statement()
    var Client: HttpClient; Resp: HttpResponseMessage; Body: Text;
    begin
        asserterror Client.Get('https://lt-da.invalid/statement', Resp);
        if GetLastErrorText() + '|' + GetLastErrorCode() <> '{SOCKET}|HttpRequest:Socket' then Error('got %1', GetLastErrorText());
        Resp.Content.ReadAs(Body);
        if (Resp.HttpStatusCode <> 0) or (Resp.ReasonPhrase <> 'NavHttpClient Request Failed') or Resp.IsSuccessStatusCode or (Body <> '') then
            Error('after');
    end;"#
    );
    for header in ["", "TestHttpRequestPolicy = AllowAllOutboundRequests;"] {
        for (name, outcome) in run_with(header, &body) {
            assert_eq!(outcome, Outcome::Pass, "[{header}] {name}");
        }
    }
    for url in ["http://0.0.0.0:1/", "https://example.com/"] {
        let why = not_run(
            "",
            &format!(
                r#"
    [Test] procedure Real()
    var Client: HttpClient; Resp: HttpResponseMessage;
    begin
        if Client.Get('{url}', Resp) then;
    end;"#
            ),
        );
        assert!(why.contains("connection"), "{url}: {why}");
    }
}

// corpus:"LT AY Cookie Setter Expression"/CookieSetter_EmptyName: Name('') raises and keeps the old name.
#[test]
fn a_cookie_name_of_empty_text_raises_and_keeps_the_old_name() {
    all_pass(
        "",
        r#"
    [Test] procedure EmptyName()
    var C: Cookie; Ignored: Text;
    begin
        Ignored := C.Name('old-name');
        asserterror Ignored := C.Name('');
        if GetLastErrorText() <> 'The ''Name''='''' part of the cookie is invalid.' then Error('text %1', GetLastErrorText());
        if GetLastErrorCode() <> 'AL:Cookie' then Error('code %1', GetLastErrorCode());
        if C.Name() <> 'old-name' then Error('name %1', C.Name());
    end;"#,
    );
}

// corpus:"LT AY Content Length"/ContentLength_SecondWriteFrom: the Content-Length a read put in the headers stays when
// a later WriteFrom('') empties the body.
#[test]
fn a_content_length_from_a_read_stays_after_writing_empty_text() {
    all_pass(
        "",
        r#"
    [Test] procedure SecondWrite()
    var C: HttpContent; H: HttpHeaders; Vals: List of [Text]; T: Text;
    begin
        C.WriteFrom('hello');
        C.WriteFrom('a longer text');
        C.ReadAs(T);
        C.WriteFrom('');
        C.GetHeaders(H);
        if not H.GetValues('Content-Length', Vals) then Error('no length');
        if Vals.Get(1) <> '13' then Error('length %1', Vals.Get(1));
    end;"#,
    );
}

// corpus:"LT AY Content Length"/PY_ContentLength_HandleTakenAfterReadThenRewrite: a Content-Length that a read put in
// stays with its value (5) after a WriteFrom of a longer text, on the handle taken before and on a new one.
#[test]
fn a_content_length_from_a_read_keeps_its_value_after_a_rewrite_of_another_length() {
    all_pass(
        "",
        r#"
    [Test] procedure Other()
    var C: HttpContent; H: HttpHeaders; Vals: List of [Text]; T: Text;
    begin
        C.WriteFrom('hello');
        C.ReadAs(T);
        C.WriteFrom('a longer text');
        C.GetHeaders(H);
        if not H.Contains('Content-Length') then Error('gone');
        if not H.GetValues('Content-Length', Vals) then Error('no length');
        if Vals.Get(1) <> '5' then Error('length %1', Vals.Get(1));
    end;"#,
    );
}

// Only the pinned no-base-address forms `a/b`, `a.b` and `?q=1` raise the empty-uri error (corpus:"LT AY Http Handler":
// NoBaseAddress_RelativePaths_1 and _2); another form reaching a handler on BC 29 is refused.
#[test]
fn an_unpinned_no_base_address_form_reaching_a_handler_is_refused() {
    for url in ["x/y", "a/b/c", "ab.cd"] {
        let tests = format!(
            r#"
    [Test] [HandlerFunctions('PathHandler')] procedure Other()
    var Client: HttpClient;
    begin
        Check(Path(Client, '{url}'), 'x');
    end;"#
        );
        let got = ay_on("29.0", &tests);
        assert!(matches!(&got[0].1, Outcome::NotRun(_)), "{url}: {got:?}");
    }
}

// GetDotNetType of an AL Enum is pinned for Enum "Sales Document Type" only (dotnet/dotnet/BbGetDotNetType.al:341): another
// enum is refused when lowered.
#[test]
fn get_dotnet_type_of_an_unpinned_enum_is_refused() {
    let (ws, l) = compile(
        r#"codeunit 69400 T { Subtype = Test;
    [Test] procedure OtherEnum()
    var T: DotNet LtT; E: Enum "LT Other";
    begin
        T := GetDotNetType(E);
    end;
}
enum 69401 "LT Other" { value(0; A) { } }
dotnet { assembly("mscorlib") { type("System.Type"; LtT) { } } }"#
            .to_string(),
    );
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    let reasons = format!("{:?}", l.unsupported);
    assert!(reasons.contains("GetDotNetType of an Enum"), "{reasons}");
}

// corpus:"LT DA Http Handler Odd"/Handler_UnsuccessfulRequest, corpus:"LT DA Http Handler Odd"/Handler_BlockedAndUnsuccessful: a handler that sets IsSuccessfulRequest to false makes
// the call answer false; the response is the one the handler filled, and as a statement the call raises nothing.
#[test]
fn a_handler_that_marks_the_request_unsuccessful_makes_the_call_answer_false() {
    all_pass(
        "TestHttpRequestPolicy = AllowOutboundFromHandler;",
        &format!(
            r#"{HANDLER}
    [HttpClientHandler]
    procedure Unsuccessful(Request: TestHttpRequestMessage; var Response: TestHttpResponseMessage): Boolean
    begin
        Response.IsSuccessfulRequest := false;
        Response.Content.WriteFrom('unsuccessful body');
        exit(false);
    end;
    [Test] [HandlerFunctions('Unsuccessful')] procedure Answer()
    var Client: HttpClient; Resp: HttpResponseMessage; Resp2: HttpResponseMessage; Ok: Boolean; D: Text;
    begin
        Ok := Client.Get('https://example.invalid/u', Resp);
        D := Describe(Ok, Resp);
        if D <> 'ok=No status=200 reason=OK body=[unsuccessful body] success=Yes blocked=No header=[]' then Error('get %1', D);
        Client.Get('https://example.invalid/u', Resp2);
        D := Describe(true, Resp2);
        if D <> 'ok=Yes status=200 reason=OK body=[unsuccessful body] success=Yes blocked=No header=[]' then Error('statement %1', D);
    end;"#
        ),
    );
}

// The Set-Cookie forms of corpus:"LT Http Cookie Forms" (codeunit 90820): a helper reads the names a response has
// after one Set-Cookie header, or the parse error, and the cookie of a name.
const COOKIE_HELPERS: &str = r#"
    local procedure Names(Header: Text): Text
    var Resp: HttpResponseMessage; H: HttpHeaders; L: List of [Text]; N: Text; R: Text;
    begin
        H := Resp.Headers;
        H.Add('Set-Cookie', Header);
        L := Resp.GetCookieNames();
        R := Format(L.Count()) + ':';
        foreach N in L do R += N + ';';
        exit(R);
    end;

    local procedure NamesErr(Header: Text): Text
    begin
        asserterror Names(Header);
        exit(GetLastErrorText() + '|' + GetLastErrorCode());
    end;

    local procedure Cookie(Header: Text; Name: Text): Text
    var Resp: HttpResponseMessage; H: HttpHeaders; C: Cookie;
    begin
        H := Resp.Headers;
        H.Add('Set-Cookie', Header);
        if not Resp.GetCookie(Name, C) then exit('none');
        exit(C.Value() + '|' + C.Path() + '|' + Format(C.Secure()) + '|' + Format(C.HttpOnly()) + '|' + Format(C.Expires(), 0, 9));
    end;

    local procedure Check(Got: Text; Want: Text; What: Text)
    begin
        if Got <> Want then Error('%1: got [%2], want [%3]', What, Got, Want);
    end;
"#;

const COOKIE_PARSE_ERROR: &str =
    "An error occurred when parsing the Cookie header for Uri ''https://bccookie.microsoft.com/''.|AL:Cookie";

// corpus:"LT Http Cookie Forms"/Response_ExpiresForms Response_ExpiresForms.
#[test]
fn set_cookie_expires_forms() {
    all_pass(
        "",
        &format!(
            r#"{COOKIE_HELPERS}
    [Test] procedure Expires()
    begin
        Check(Cookie('sid=a; Expires=Wednesday, 21-Oct-37 07:28:00 GMT', 'sid'), 'a|/|No|No|2037-10-21T07:28:00Z', 'rfc850');
        Check(Cookie('sid=a; Expires=Wed, 21-Oct-2037 07:28:00 GMT', 'sid'), 'a|/|No|No|2037-10-21T07:28:00Z', 'dashes4');
        Check(Cookie('sid=a; Expires=Wed, 21 Oct 2037 07:28:00 +0200', 'sid'), 'a|/|No|No|2037-10-21T05:28:00Z', 'offset');
        Check(Cookie('sid=a; Expires=Wed, 21 Oct 2037 07:28:00', 'sid'), 'a|/|No|No|2037-10-21T07:28:00Z', 'noZone');
        Check(Cookie('sid=a; Expires=Mon, 21 Oct 2037 07:28:00 GMT', 'sid'), 'a|/|No|No|2037-10-21T07:28:00Z', 'wrongWeekday');
        Check(Cookie('sid=a; Expires=Wed, 21 oct 2037 07:28:00 GMT', 'sid'), 'a|/|No|No|2037-10-21T07:28:00Z', 'lowerMonth');
        Check(Cookie('sid=a; Expires=2037-10-21T07:28:00Z', 'sid'), 'a|/|No|No|2037-10-21T07:28:00Z', 'iso');
        Check(Cookie('sid=a; Expires', 'sid'), 'a|/|No|No|', 'noValue');
        Check(NamesErr('sid=a; Expires=Wed Oct 21 07:28:00 2037'), '{COOKIE_PARSE_ERROR}', 'asctime');
        Check(NamesErr('sid=a; Expires=Wed, 21 Oct 2037 07:28:00 UTC'), '{COOKIE_PARSE_ERROR}', 'utc');
        Check(NamesErr('sid=a; Expires=garbage'), '{COOKIE_PARSE_ERROR}', 'garbage');
        Check(NamesErr('sid=a; Expires='), '{COOKIE_PARSE_ERROR}', 'empty');
    end;"#
        ),
    );
}

// corpus:"LT Http Cookie Forms"/Response_MaxAgeForms Response_MaxAgeForms.
#[test]
fn set_cookie_max_age_forms() {
    all_pass(
        "",
        &format!(
            r#"{COOKIE_HELPERS}
    [Test] procedure MaxAge()
    begin
        Check(Names('sid=a; Max-Age=0'), '0:', 'zero');
        Check(Names('sid=a; Max-Age=-1'), '0:', 'minus');
        Check(NamesErr('sid=a; Max-Age=abc'), '{COOKIE_PARSE_ERROR}', 'text');
        Check(NamesErr('sid=a; Max-Age=1.5'), '{COOKIE_PARSE_ERROR}', 'decimal');
        Check(NamesErr('sid=a; Max-Age='), '{COOKIE_PARSE_ERROR}', 'empty');
        Check(NamesErr('sid=a; Max-Age=99999999999'), '{COOKIE_PARSE_ERROR}', 'huge');
        Check(Names('sid=a; Max-Age=+3600'), '1:sid;', 'plus');
        Check(Names('sid=a; max-age=3600'), '1:sid;', 'lowerName');
        Check(Names('sid=a; Max-Age=3600; Expires=Thu, 01 Jan 1970 00:00:01 GMT'), '1:sid;', 'futureThenPast');
        Check(Names('sid=a; Expires=Thu, 01 Jan 1970 00:00:01 GMT; Max-Age=3600'), '0:', 'pastThenFuture');
        Check(Names('sid=a; Max-Age=0; Expires=Wed, 21 Oct 2037 07:28:00 GMT'), '0:', 'zeroWithFuture');
    end;"#
        ),
    );
}

// HttpCookieForms.al:149 Response_TwoCookiesInOneValue, :168 Response_NamesThatAreNotTokens, :222 Response_NamesDifferInCase.
#[test]
fn set_cookie_lists_names_and_case() {
    all_pass(
        "",
        &format!(
            r#"{COOKIE_HELPERS}
    [Test] procedure Lists()
    var Resp: HttpResponseMessage; H: HttpHeaders; C: Cookie;
    begin
        Check(Names('a=1, b=2'), '2:a;b;', 'comma');
        Check(Names('a=1,b=2'), '2:a;b;', 'comma no space');
        Check(Names('a=1; Expires=Wed, 21 Oct 2037 07:28:00 GMT, b=2'), '2:a;b;', 'comma after expires');
        Check(Names('a=x,y'), '2:a;y;', 'comma in value');
        Check(Cookie('a=x,y', 'a'), 'x|/|No|No|', 'comma in value a');
        Check(Names('a=1; b=2'), '1:a;', 'semicolon pair');
        Check(NamesErr('$x=1'), '{COOKIE_PARSE_ERROR}', 'dollar');
        Check(NamesErr('=abc'), '{COOKIE_PARSE_ERROR}', 'empty name');
        Check(Names('a b=1'), '1:a b;', 'space inside');
        Check(Cookie('sid=a b', 'sid'), 'a b|/|No|No|', 'value space');
        Check(Cookie('sid=a"b', 'sid'), 'a"b|/|No|No|', 'value quote inside');
        H := Resp.Headers;
        H.Add('Set-Cookie', 'SID=upper');
        H.Add('Set-Cookie', 'sid=lower');
        Check(Format(Resp.GetCookieNames().Count()), '1', 'case count');
        Check(Format(Resp.GetCookie('SID', C)), 'No', 'get SID');
        Check(Format(Resp.GetCookie('sid', C)) + C.Value(), 'Yeslower', 'get sid');
    end;"#
        ),
    );
}

// corpus:"LT Http Cookie Forms"/Response_OtherAttributes Response_OtherAttributes.
#[test]
fn set_cookie_other_attributes() {
    all_pass(
        "",
        &format!(
            r#"{COOKIE_HELPERS}
    [Test] procedure Attributes()
    begin
        Check(Cookie('sid=a; Version=1', 'sid'), 'a||No|No|', 'version');
        Check(Cookie('sid=a; Comment=hello', 'sid'), 'a|/|No|No|', 'comment');
        Check(Cookie('sid=a; Port="443"', 'sid'), 'a||No|No|', 'port');
        Check(Cookie('sid=a; Discard', 'sid'), 'a|/|No|No|', 'discard');
        Check(Cookie('sid=a; Priority=High', 'sid'), 'a|/|No|No|', 'priority');
        Check(Cookie('sid=a; Partitioned', 'sid'), 'a|/|No|No|', 'partitioned');
        Check(Names('sid=a; Path=/x; Path=/'), '0:', 'path twice');
        Check(Cookie('sid=a; Path=', 'sid'), 'a||No|No|', 'path empty');
        Check(Cookie('sid=a; Secure=false', 'sid'), 'a|/|No|No|', 'secure false');
        Check(Cookie('sid=a; HttpOnly=0', 'sid'), 'a|/|No|No|', 'httponly value');
        Check(Cookie('sid=a;', 'sid'), 'a|/|No|No|', 'trailing semicolon');
    end;"#
        ),
    );
}

// HttpCookieForms.al:286 CookieSetter_InvalidCharacters.
#[test]
fn cookie_name_setter_rejects_separators_dollar_and_blanks() {
    all_pass(
        "",
        r#"
    local procedure SetName(N: Text): Text
    var C: Cookie; Ignored: Text;
    begin
        asserterror Ignored := C.Name(N);
        exit(GetLastErrorText() + '|' + GetLastErrorCode());
    end;

    [Test] procedure Names()
    var C: Cookie; Ignored: Text;
    begin
        Ignored := C.Name('a b');
        if C.Name() <> 'a b' then Error('space');
        Ignored := C.Value(' a ');
        if C.Value() <> ' a ' then Error('value');
        if SetName('a;b') <> 'The ''Name''=''a;b'' part of the cookie is invalid.|AL:Cookie' then Error('semicolon %1', SetName('a;b'));
        if SetName('a,b') <> 'The ''Name''=''a,b'' part of the cookie is invalid.|AL:Cookie' then Error('comma');
        if SetName('a=b') <> 'The ''Name''=''a=b'' part of the cookie is invalid.|AL:Cookie' then Error('equals');
        if SetName('$a') <> 'The ''Name''=''$a'' part of the cookie is invalid.|AL:Cookie' then Error('dollar');
        if SetName(' ') <> 'The ''Name''='' '' part of the cookie is invalid.|AL:Cookie' then Error('blank');
        if SetName(' a ') <> 'The ''Name''='' a '' part of the cookie is invalid.|AL:Cookie' then Error('padded');
    end;"#,
    );
}

// corpus:"LT Http Cookie Forms"/Response_MaxAgeForms Response_MaxAgeForms pins `99999999999` (the parse error) and small values only: a number past the
// Integer range other than that one is refused.
#[test]
fn set_cookie_max_age_past_the_integer_range_is_refused() {
    for v in ["2147483648", "9999999999", "999999999999", "-2147483649"] {
        let why = not_run(
            "",
            &format!(
                r#"
    [Test] procedure T()
    var Resp: HttpResponseMessage; H: HttpHeaders; L: List of [Text];
    begin
        H := Resp.Headers;
        H.Add('Set-Cookie', 'sid=a; Max-Age={v}');
        L := Resp.GetCookieNames();
    end;"#
            ),
        );
        assert!(why.contains("Max-Age"), "{v}: {why}");
    }
}

// The content of a response a handler filled takes a stream like one the test made: its Content-Type stays what the handler
// left (corpus:"LT HtT Handler Response Shapes"/CellD_HandlerSetNothing, corpus:"LT HtT Handler Response Shapes"/Cell9_HandlerWrote_Content),
// and after a Clear it is the default (corpus:"LT P87 Content Headers"/ClearAfterAdd).
// BC 27 and 28 do not assert what a handler leaves: there an untouched content keeps the default type and the write refuses.
#[test]
fn a_stream_write_on_a_handler_filled_response_content_leaves_its_content_type() {
    let tests = r#"
        var
            Body: Text;

        [HttpClientHandler]
        procedure Plain(Request: TestHttpRequestMessage; var Response: TestHttpResponseMessage): Boolean
        begin
            if Body <> '' then
                Response.Content.WriteFrom(Body);
            exit(false);
        end;

        local procedure Check(HandlerBody: Text; ClearFirst: Boolean; Expected: Text)
        var
            Client: HttpClient;
            Resp: HttpResponseMessage;
            H: HttpHeaders;
            Data: Record B temporary;
            Values: List of [Text];
            OutS: OutStream;
            InS: InStream;
            T: Text;
        begin
            Body := HandlerBody;
            Client.Get('http://localhost/a', Resp);
            if ClearFirst then
                Resp.Content.Clear();
            Data.Data.CreateOutStream(OutS);
            OutS.WriteText('stream');
            Data.Data.CreateInStream(InS);
            Resp.Content.WriteFrom(InS);
            Resp.Content.GetHeaders(H);
            if H.GetValues('Content-Type', Values) then
                T := Values.Get(1);
            if T <> Expected then
                Error('type <%1>', T);
            Resp.Content.ReadAs(T);
            if T <> 'stream' then
                Error('body <%1>', T);
        end;

        [Test]
        [HandlerFunctions('Plain')]
        procedure Untouched()
        begin
            Check('', false, '');
        end;

        [Test]
        [HandlerFunctions('Plain')]
        procedure TypeOfAnUntouchedContent()
        var
            Client: HttpClient;
            Resp: HttpResponseMessage;
            H: HttpHeaders;
        begin
            Client.Get('http://localhost/a', Resp);
            Resp.Content.GetHeaders(H);
            if H.Contains('Content-Type') then
                Error('a type');
        end;

        [Test]
        [HandlerFunctions('Plain')]
        procedure WrittenByTheHandler()
        begin
            Check('body', false, 'text/plain; charset=utf-8');
        end;

        [Test]
        [HandlerFunctions('Plain')]
        procedure Cleared()
        begin
            Check('body', true, 'text/plain; charset=utf-8');
        end;
    "#;
    let table = "table 69401 B { fields { field(1; Id; Integer) { } field(2; Data; Blob) { } } }";
    for bc in ["27.5", "28.5", "29.0"] {
        for (name, outcome) in run_on_with(bc, "TestHttpRequestPolicy = AllowOutboundFromHandler;", tests, table) {
            let expected = match (bc, name.as_str()) {
                ("29.0", _) => matches!(outcome, Outcome::Pass),
                (_, "TypeOfAnUntouchedContent") => !matches!(outcome, Outcome::Pass | Outcome::NotRun(_)),
                _ => matches!(&outcome, Outcome::NotRun(why)
                    if why.contains("HttpContent.WriteFrom(InStream) with a changed Content-Type")),
            };
            assert!(expected, "{bc} {name}: {outcome:?}");
        }
    }
}
