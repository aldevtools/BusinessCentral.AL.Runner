//! `GetUrl(ClientType::Current, ...)` under `--no-client` (al-runner issue 9707): the test session is a web-service session
//! whose client type is ODataV4, and GetUrl with ClientType::Current gives that client type's address: the ODataV4 base
//! address alone, `/ODataV4/Company('...')` with a company, and the empty text with an object. Measured by the reporter on
//! BC 28.4 and by the probe app tests/al-language-webservice-geturl (assumption `no-client-current-is-odata-v4`, each pass flagged
//! with `no-client-session` too). Shapes neither measures are not run; without the option Current keeps the Web address.

use al_builtins::assumptions::Assumption;
use al_sema::workspace::AppSource;
use al_testrun::Outcome;
use al_testrun::runtime::{CorpusRuntime, RunOptions, SuiteRun, TestResult};

// The reporter's repro of al-runner issue 9707, unchanged; `Url Probe Card` is any page of the app.
const REPRO: &str = r#"
page 50101 "Url Probe Card" { PageType = Card; }

codeunit 50100 "Url Probe Tests"
{
    Subtype = Test;

    [Test]
    procedure CurrentPlain()
    begin
        Error('GETURL %1', GetUrl(ClientType::Current));
    end;

    [Test]
    procedure CurrentPage()
    begin
        Error('GETURL %1', GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"Url Probe Card"));
    end;
}
"#;

fn run_major(src: &str, no_client: bool, bc: &str) -> CorpusRuntime {
    let target = al_version::Target::for_bc(al_version::BcVersion::parse(bc).unwrap());
    CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "main".into(),
            name: "main".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), src.into())],
        }],
        vec![al_sema::AppKind::Workspace],
        &[],
        &Default::default(),
        Some(&target),
        Default::default(),
        &[SuiteRun::everything()],
        &RunOptions {
            no_client,
            ..Default::default()
        },
    )
}

fn result<'a>(rt: &'a CorpusRuntime, test: &str) -> &'a TestResult {
    rt.results()
        .iter()
        .find(|t| t.test == test)
        .unwrap_or_else(|| panic!("no result for {test}"))
}

fn flagged(rt: &CorpusRuntime, test: &str) -> bool {
    let a = &result(rt, test).assumptions;
    a.contains(&Assumption::NoClientSession) && a.contains(&Assumption::NoClientCurrentIsODataV4)
}

#[test]
fn the_reporters_repro_gives_the_odata_v4_address_and_the_empty_text() {
    let rt = run_major(REPRO, true, "28.4");
    assert_eq!(
        result(&rt, "CurrentPlain").outcome,
        Outcome::Fail("GETURL http://localhost:7048/BC/ODataV4".into())
    );
    assert_eq!(result(&rt, "CurrentPage").outcome, Outcome::Fail("GETURL ".into()));
    assert!(flagged(&rt, "CurrentPlain") && flagged(&rt, "CurrentPage"));
}

// The neighbors of the measured shapes: other argument lists, the test codeunit's OnRun (outside a test method), and the majors
// the web-service session is not measured on.
const SHAPES: &str = r#"
table 50100 "NG Row" { fields { field(1; "No."; Code[20]) { } } keys { key(PK; "No.") { Clustered = true; } } }
page 50101 "NG Card" { PageType = Card; SourceTable = "NG Row"; }
page 1314 "NG Published" { PageType = Card; }
xmlport 50104 "NG Xmlport" { schema { textelement(Root) { } } }

codeunit 50110 "NG Tests"
{
    Subtype = Test;

    [Test] procedure Plain() begin Error('URL %1', GetUrl(ClientType::Current)); end;
    [Test] procedure ObjXmlport() begin Error('URL %1', GetUrl(ClientType::Current, CompanyName(), ObjectType::XmlPort, Xmlport::"NG Xmlport")); end;
    [Test] procedure ObjPageNoId() begin Error('URL %1', GetUrl(ClientType::Current, CompanyName(), ObjectType::Page)); end;
    [Test] procedure PageRecord() var R: Record "NG Row"; begin Error('URL %1', GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card", R)); end;
    [Test] procedure PageRecordFilters() var R: Record "NG Row"; begin Error('URL %1', GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card", R, false)); end;
    [Test] procedure CompanyChars() begin Error('URL %1', GetUrl(ClientType::Current, 'A&B/C''D é')); end;
    [Test] procedure CompanyPercent() begin Error('URL %1', GetUrl(ClientType::Current, 'A%B')); end;
    [Test] procedure OtherCompanyPage() begin Error('URL %1', GetUrl(ClientType::Current, 'My Company', ObjectType::Page, Page::"NG Card")); end;
    [Test] procedure UndeclaredPage() begin Error('URL %1', GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, 50199)); end;
    // A page id that a seeded Web Service row names (al-vm platform/seed.rs, AccountantPortalActivityCues).
    [Test] procedure PublishedPage() begin Error('URL %1', GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, 1314)); end;
}

codeunit 50111 "NG OnRun Tests"
{
    Subtype = Test;
    trigger OnRun() begin InOnRunUrl := GetUrl(ClientType::Current); end;
    var InOnRunUrl: Text;
    [Test] procedure InOnRun() begin Error('URL %1', InOnRunUrl); end;
}
"#;

fn not_run(rt: &CorpusRuntime, test: &str, text: &str) {
    match &result(rt, test).outcome {
        Outcome::NotRun(why) => assert!(why.contains(text), "{test}: {why}"),
        other => panic!("{test}: {other:?}"),
    }
}

// The probe's cells (tests/al-language-webservice-geturl/src/WsGetUrlCurrent.al, BC 27.5, 28.5 and 29.0): an xmlport, a page without an id,
// and a company with & / ' and a non-ASCII letter, its quote doubled.
#[test]
fn the_probes_other_cells_are_served_and_flagged() {
    let rt = run_major(SHAPES, true, "28.4");
    for (test, url) in [
        ("ObjXmlport", "URL "),
        ("ObjPageNoId", "URL "),
        (
            "CompanyChars",
            "URL http://localhost:7048/BC/ODataV4/Company('A%26B%2FC%27%27D%20%C3%A9')",
        ),
    ] {
        assert_eq!(result(&rt, test).outcome, Outcome::Fail(url.into()), "{test}");
        assert!(flagged(&rt, test), "{test} is not flagged");
    }
}

#[test]
fn an_argument_list_neither_measurement_covers_is_not_run() {
    let rt = run_major(SHAPES, true, "28.4");
    for (test, why) in [
        ("PageRecord", "this argument list"),
        ("PageRecordFilters", "this argument list"),
        ("CompanyPercent", "a company of other characters"),
        ("OtherCompanyPage", "a company other than CompanyName()"),
        ("UndeclaredPage", "this object type or id"),
        ("PublishedPage", "an object published as a web service"),
    ] {
        not_run(&rt, test, why);
    }
}

#[test]
fn outside_a_test_method_it_is_not_run() {
    let rt = run_major(SHAPES, true, "28.4");
    not_run(&rt, "InOnRun", "GetUrl(ClientType::Current) outside a test method");
}

#[test]
fn on_the_majors_not_measured_it_is_not_run() {
    for bc in ["27.5", "29.1"] {
        let rt = run_major(SHAPES, true, bc);
        not_run(
            &rt,
            "Plain",
            "GetUrl(ClientType::Current) in a session without a client (--no-client) on this BC major",
        );
    }
}

#[test]
fn without_the_option_current_keeps_the_web_address() {
    let rt = run_major(SHAPES, false, "28.4");
    assert_eq!(
        result(&rt, "Plain").outcome,
        Outcome::Fail("URL http://localhost:8080/BC".into())
    );
    assert!(
        !result(&rt, "Plain")
            .assumptions
            .contains(&Assumption::NoClientCurrentIsODataV4)
    );
}
