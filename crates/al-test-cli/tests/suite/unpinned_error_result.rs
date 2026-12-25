//! A test that ends with an error whose text and code no corpus test pins is not run: its result would carry a made-up text.
//! The error is the one HttpHeaders.Add raises as a statement for a User-Agent product that is not `name` or `name/version`
//! (that it raises is pinned by corpus:"LT Y7 User Agent Forms"/Y7_UserAgent_RequestHeaders; its text and code are not).

const SRC: &str = r#"
codeunit 50194 T
{
    Subtype = Test;
    [Test]
    procedure Uncaught()
    var
        R: HttpRequestMessage;
        H: HttpHeaders;
    begin
        R.GetHeaders(H);
        H.Add('User-Agent', 'bad@product');
    end;
}
"#;

#[test]
fn a_test_that_ends_with_an_unpinned_error_is_not_run() {
    let outcomes = al_testkit::outcomes_in(SRC, "T");
    match &outcomes[..] {
        [(_, al_testrun::Outcome::NotRun(why))] => assert!(why.contains("http-user-agent-bad-product-error"), "{why}"),
        other => panic!("expected one test not run, got {other:?}"),
    }
}

/// What `GetValues` leaves for a header that exists and gives no text value, for an `HttpHeaders` variable no call filled,
/// and for the empty name, which runs through `http-get-values-target` outside content headers.
const KEPT_SRC: &str = r#"
codeunit 50193 C
{
    Subtype = Test;

    [Test]
    procedure KeptUsed()
    var
        Request: HttpRequestMessage;
        Response: HttpResponseMessage;
        Headers: HttpHeaders;
        Fresh: HttpHeaders;
        Vals: List of [Text];
        S: SecretText;
    begin
        S := SecretText.SecretStrSubstNo('v');
        Request.GetHeaders(Headers);
        Headers.Add('X-Kept', S);
        asserterror Error('prior');
        if Headers.GetValues('X-Kept', Vals) or (GetLastErrorText() <> 'prior') then Error('request %1', GetLastErrorCode());
        Headers := Response.Headers();
        Headers.Add('X-Kept', S);
        if Headers.GetValues('X-Kept', Vals) or (GetLastErrorText() <> 'prior') then Error('response %1', GetLastErrorCode());
        if Fresh.Keys().Count() <> 0 then Error('keys');
        if Fresh.GetValues('X-None', Vals) or Fresh.GetValues('', Vals) or (GetLastErrorText() <> 'prior') then
            Error('fresh %1', GetLastErrorCode());
    end;

    [Test]
    procedure KeptResponseStatement()
    var
        Response: HttpResponseMessage;
        Headers: HttpHeaders;
        Vals: List of [Text];
        S: SecretText;
    begin
        S := SecretText.SecretStrSubstNo('v');
        Headers := Response.Headers();
        Headers.Add('X-Kept', S);
        asserterror Headers.GetValues('X-Kept', Vals);
        if GetLastErrorCode() <> '' then;
    end;

    [Test]
    procedure EmptyNameUnread()
    var
        Request: HttpRequestMessage;
        Headers: HttpHeaders;
        Vals: List of [Text];
    begin
        Request.GetHeaders(Headers);
        if Headers.GetValues('', Vals) then Error('found');
    end;

    [Test]
    procedure EmptyNameRead()
    var
        Request: HttpRequestMessage;
        Headers: HttpHeaders;
        Vals: List of [Text];
    begin
        Request.GetHeaders(Headers);
        if Headers.GetValues('', Vals) then Error('found');
        if GetLastErrorCode() <> 'InvalidHeader' then Error(GetLastErrorCode());
    end;

    [Test]
    procedure EmptyNameStatement()
    var
        Client: HttpClient;
        Headers: HttpHeaders;
        Vals: List of [Text];
    begin
        Headers := Client.DefaultRequestHeaders();
        asserterror Headers.GetValues('', Vals);
    end;

    [Test]
    procedure EmptyNameResponseStatement()
    var
        Response: HttpResponseMessage;
        Headers: HttpHeaders;
        Vals: List of [Text];
    begin
        Headers := Response.Headers();
        asserterror Headers.GetValues('', Vals);
        if GetLastErrorCode() <> 'InvalidHeader' then Error(GetLastErrorCode());
    end;

    [Test]
    procedure EmptyNameOnContent()
    var
        Content: HttpContent;
        Headers: HttpHeaders;
        Vals: List of [Text];
    begin
        Content.GetHeaders(Headers);
        if Headers.GetValues('', Vals) then Error('found');
        if GetLastErrorCode() <> 'InvalidHeader' then Error(GetLastErrorCode());
    end;
}
"#;

#[test]
fn get_values_keeps_the_earlier_answer_or_marks_the_empty_name() {
    use al_builtins::assumptions::Assumption::HttpGetValuesTarget as Target;
    let runs = al_testkit::outcomes_and_marks_alone_in(KEPT_SRC, "C");
    let got: Vec<_> = runs
        .iter()
        .map(|(name, outcome, marks)| {
            let ran = match outcome {
                al_testrun::Outcome::Pass => "pass".to_string(),
                al_testrun::Outcome::NotRun(why) => {
                    assert!(why.contains("http-get-values-missing-error"), "{why}");
                    "not run".to_string()
                }
                other => format!("{other:?}"),
            };
            (name.as_str(), ran, marks.contains(&Target))
        })
        .collect();
    let want = [
        ("KeptUsed", "pass", false),
        ("KeptResponseStatement", "not run", false),
        ("EmptyNameUnread", "pass", false),
        ("EmptyNameRead", "pass", true),
        ("EmptyNameStatement", "pass", false),
        ("EmptyNameResponseStatement", "pass", true),
        ("EmptyNameOnContent", "pass", false),
    ];
    assert_eq!(got, want.map(|(n, o, m)| (n, o.to_string(), m)).to_vec());
}

/// A `foreach` goes on after a call that changed nothing. It is marked only where the loop would have ended without that:
/// an index below 1, a negative count and a read-only list never ended it.
const FOREACH_SRC: &str = r#"
enum 50194 E { value(0; Red) { } value(1; Green) { } }

codeunit 50195 F
{
    Subtype = Test;

    [Test]
    procedure InsertPastEnd()
    var L: List of [Integer]; I: Integer;
    begin
        L.Add(1); L.Add(2);
        foreach I in L do
            asserterror L.Insert(9, 1);
    end;

    [Test]
    procedure InsertAtZero()
    var L: List of [Integer]; I: Integer;
    begin
        L.Add(1); L.Add(2);
        foreach I in L do
            asserterror L.Insert(0, 1);
    end;

    [Test]
    procedure RemoveRangeNegativeCount()
    var L: List of [Integer]; I: Integer;
    begin
        L.Add(1); L.Add(2);
        foreach I in L do
            if L.RemoveRange(1, -1) then Error('removed');
    end;

    [Test]
    procedure ReadOnlyAdd()
    var L: List of [Text]; T: Text;
    begin
        L := Enum::E.Names();
        foreach T in L do
            asserterror L.Add('x');
    end;
}
"#;

#[test]
fn a_foreach_marks_only_a_call_that_ended_the_loop_before() {
    use al_builtins::assumptions::Assumption::ListCallThatChangedNothing as Unchanged;
    let runs = al_testkit::outcomes_and_marks_alone_in(FOREACH_SRC, "F");
    let got: Vec<_> = runs
        .iter()
        .map(|(name, outcome, marks)| {
            assert!(matches!(outcome, al_testrun::Outcome::Pass), "{name}: {outcome:?}");
            (name.as_str(), marks.contains(&Unchanged))
        })
        .collect();
    assert_eq!(
        got,
        [
            ("InsertPastEnd", true),
            ("InsertAtZero", false),
            ("RemoveRangeNegativeCount", false),
            ("ReadOnlyAdd", false)
        ]
    );
}

/// A read-only list with arguments outside it is marked only where the error differs from the earlier one: an index
/// below 1 raised ArgumentOutOfRange before, an index past the end NotSupportedOperation.
const READ_ONLY_SRC: &str = r#"
enum 50196 E { value(0; Red) { } value(1; Green) { } }

codeunit 50197 R
{
    Subtype = Test;

    [Test]
    procedure InsertPastEnd()
    var L: List of [Text];
    begin
        L := Enum::E.Names();
        asserterror L.Insert(10, 'x');
    end;

    [Test]
    procedure InsertAtZero()
    var L: List of [Text];
    begin
        L := Enum::E.Names();
        asserterror L.Insert(0, 'x');
    end;

    [Test]
    procedure SetOldPastEnd()
    var L: List of [Text]; Old: Text;
    begin
        L := Enum::E.Names();
        asserterror L.Set(9, 'x', Old);
    end;

    [Test]
    procedure SetOldAtZero()
    var L: List of [Text]; Old: Text;
    begin
        L := Enum::E.Names();
        asserterror L.Set(0, 'x', Old);
    end;
}
"#;

#[test]
fn a_read_only_list_marks_only_an_error_that_changed() {
    use al_builtins::assumptions::Assumption::ListReadOnlyChange as ReadOnly;
    let runs = al_testkit::outcomes_and_marks_alone_in(READ_ONLY_SRC, "R");
    let got: Vec<_> = runs
        .iter()
        .map(|(name, outcome, marks)| {
            assert!(matches!(outcome, al_testrun::Outcome::Pass), "{name}: {outcome:?}");
            (name.as_str(), marks.contains(&ReadOnly))
        })
        .collect();
    assert_eq!(
        got,
        [
            ("InsertPastEnd", false),
            ("InsertAtZero", true),
            ("SetOldPastEnd", true),
            ("SetOldAtZero", false)
        ]
    );
}
