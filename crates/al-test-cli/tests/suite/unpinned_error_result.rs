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
