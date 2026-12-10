//! `GetUrl(ClientType::Current, ...)` under `--no-client` (al-runner issue 9707): the test session is a web-service session
//! whose client type is ODataV4, and GetUrl with ClientType::Current gives that client type's address: the ODataV4 base
//! address alone, `/ODataV4/Company('...')` with a company, and the empty text with an object. Measured by the reporter and by
//! the probe app tests/al-language-webservice-geturl on BC 27.5, 28.5 and 29.0 (assumption `no-client-current-is-odata`),
//! with a filtered record on a Card page the empty text too. Shapes neither measures are not run; without the option Current
//! keeps the Web address.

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

/// A served GetUrl(Current) cell: marked with the probe's assumption.
fn flagged(rt: &CorpusRuntime, test: &str) -> bool {
    result(rt, test)
        .assumptions
        .contains(&Assumption::NoClientCurrentIsOData)
}

// The reporter's repro on the three majors the probe measured (tests/al-language-webservice-geturl/src/WsGetUrlCurrent.al,
// the same cells on each).
#[test]
fn the_reporters_repro_gives_the_odata_v4_address_and_the_empty_text() {
    for bc in ["27.5", "28.4", "29.1"] {
        let rt = run_major(REPRO, true, bc);
        assert_eq!(
            result(&rt, "CurrentPlain").outcome,
            Outcome::Fail("GETURL http://localhost:7048/BC/ODataV4".into()),
            "{bc}"
        );
        assert_eq!(
            result(&rt, "CurrentPage").outcome,
            Outcome::Fail("GETURL ".into()),
            "{bc}"
        );
        assert!(flagged(&rt, "CurrentPlain") && flagged(&rt, "CurrentPage"), "{bc}");
    }
}

// The neighbors of the measured shapes: other argument lists, records, published objects and the test codeunit's OnRun.
const SHAPES: &str = r#"
table 50100 "NG Row"
{
    fields { field(1; "No."; Code[20]) { } field(2; Name; Text[50]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
page 50101 "NG Card" { PageType = Card; SourceTable = "NG Row"; }
page 50102 "NG List" { PageType = List; SourceTable = "NG Row"; }
page 1314 "NG Published" { PageType = Card; SourceTable = "NG Row"; }
report 50103 "NG Report" { ProcessingOnly = true; dataset { dataitem(Row; "NG Row") { } } }
xmlport 50104 "NG Xmlport" { schema { textelement(Root) { } } }
// Codeunit ids that a seeded row names (al-vm platform/seed.rs): 1544 a Tenant Web Service row, 1801 a Web Service row.
codeunit 1544 "NG Tenant Published" { }
codeunit 1801 "NG System Published" { }

codeunit 50110 "NG Tests"
{
    Subtype = Test;

    local procedure Show(Url: Text) begin Error('URL %1', Url); end;
    local procedure Row(var R: Record "NG Row") begin R."No." := 'A'; R.Insert(); R.SetRange("No.", 'A'); end;

    [Test] procedure Plain() begin Show(GetUrl(ClientType::Current)); end;
    [Test] procedure ObjXmlport() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::XmlPort, Xmlport::"NG Xmlport")); end;
    [Test] procedure ObjPageNoId() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page)); end;
    [Test] procedure ObjPageZero() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, 0)); end;
    [Test] procedure CompanyChars() begin Show(GetUrl(ClientType::Current, 'A&B/C''D é')); end;
    [Test] procedure EmptyCompanyPage() begin Show(GetUrl(ClientType::Current, '', ObjectType::Page, Page::"NG Card")); end;
    [Test] procedure TenantPublishedCodeunit() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Codeunit, 1544)); end;
    [Test] procedure PageRecordFiltered() var R: Record "NG Row"; begin Row(R); Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card", R)); end;
    [Test] procedure PageRecordFilteredFalse() var R: Record "NG Row"; begin Row(R); Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card", R, false)); end;
    [Test] procedure PageRecordFilteredTrue() var R: Record "NG Row"; begin Row(R); Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card", R, true)); end;
    [Test] procedure PageRecordRefFiltered() var R: Record "NG Row"; Ref: RecordRef; begin Row(R); Ref.GetTable(R); Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card", Ref)); end;

    [Test] procedure PageRecordUnfiltered() var R: Record "NG Row"; begin Row(R); R.Reset(); Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card", R)); end;
    [Test] procedure PageRecordNotInserted() var R: Record "NG Row"; begin R."No." := 'A'; R.SetRange("No.", 'A'); Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card", R)); end;
    [Test] procedure PageRecordOtherField() var R: Record "NG Row"; begin Row(R); R.SetRange(Name, ''); Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card", R)); end;
    [Test] procedure PageRecordRange() var R: Record "NG Row"; begin Row(R); R.SetRange("No.", 'A', 'B'); Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card", R)); end;
    [Test] procedure PageRecordOtherValue() var R: Record "NG Row"; begin Row(R); R.SetRange("No.", 'B'); Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card", R)); end;
    [Test] procedure PageRecordTemporary() var R: Record "NG Row" temporary; begin Row(R); Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card", R)); end;
    [Test] procedure ListPageRecord() var R: Record "NG Row"; begin Row(R); Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG List", R)); end;
    [Test] procedure PageRecordRefUseFilters() var R: Record "NG Row"; Ref: RecordRef; begin Row(R); Ref.GetTable(R); Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, Page::"NG Card", Ref, true)); end;
    [Test] procedure CompanyDigits() begin Show(GetUrl(ClientType::Current, 'Company 2')); end;
    [Test] procedure CompanyPercent() begin Show(GetUrl(ClientType::Current, 'A%B')); end;
    [Test] procedure EmptyCompanyReport() begin Show(GetUrl(ClientType::Current, '', ObjectType::Report, Report::"NG Report")); end;
    [Test] procedure EmptyCompanyXmlport() begin Show(GetUrl(ClientType::Current, '', ObjectType::XmlPort, Xmlport::"NG Xmlport")); end;
    [Test] procedure EmptyCompanyPageZero() begin Show(GetUrl(ClientType::Current, '', ObjectType::Page, 0)); end;
    [Test] procedure EmptyCompanyPageNoId() begin Show(GetUrl(ClientType::Current, '', ObjectType::Page)); end;
    [Test] procedure OtherCompanyPage() begin Show(GetUrl(ClientType::Current, 'My Company', ObjectType::Page, Page::"NG Card")); end;
    [Test] procedure UndeclaredPage() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, 50199)); end;
    [Test] procedure ObjPageNegative() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, -1)); end;
    // A page id that a seeded Web Service row names (al-vm platform/seed.rs, AccountantPortalActivityCues).
    [Test] procedure PublishedPage() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, 1314)); end;
    [Test] procedure SystemPublishedCodeunit() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Codeunit, 1801)); end;
    // The same rows with the empty company and `My Company` (cells service_row_page_1314_*, service_row_codeunit_1801_*).
    [Test] procedure PublishedPageEmptyCompany() begin Show(GetUrl(ClientType::Current, '', ObjectType::Page, 1314)); end;
    [Test] procedure PublishedPageMyCompany() begin Show(GetUrl(ClientType::Current, 'My Company', ObjectType::Page, 1314)); end;
    [Test] procedure SystemPublishedCodeunitMyCompany() begin Show(GetUrl(ClientType::Current, 'My Company', ObjectType::Codeunit, 1801)); end;
}

codeunit 50112 "NG PageRecEmptyCo"
{
    Subtype = Test;
    [Test] procedure PageRecordEmptyCompany() var R: Record "NG Row"; begin R."No." := 'A'; R.Insert(); R.SetRange("No.", 'A'); Error('URL %1', GetUrl(ClientType::Current, '', ObjectType::Page, Page::"NG Card", R)); end;
}
codeunit 50113 "NG PublishedPageRec"
{
    Subtype = Test;
    [Test] procedure PublishedPageRecord() var R: Record "NG Row"; begin R."No." := 'A'; R.Insert(); R.SetRange("No.", 'A'); Error('URL %1', GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, 1314, R)); end;
}

codeunit 50114 "NG R CompanyOtherChars"
{
    Subtype = Test;
    local procedure Show(Url: Text) begin Error('URL %1', Url); end;
    [Test] procedure CompanyOtherChars() begin Show(GetUrl(ClientType::Current, 'A€B')); end;
}
codeunit 50115 "NG R OtherCompanyUnknown"
{
    Subtype = Test;
    local procedure Show(Url: Text) begin Error('URL %1', Url); end;
    [Test] procedure OtherCompanyUnknown() begin Show(GetUrl(ClientType::Current, 'Nope', ObjectType::Page, Page::"NG Card")); end;
}
codeunit 50116 "NG R UndeclaredReport"
{
    Subtype = Test;
    local procedure Show(Url: Text) begin Error('URL %1', Url); end;
    [Test] procedure UndeclaredReport() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Report, 50199)); end;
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

// The probe's cells (tests/al-language-webservice-geturl/src/WsGetUrlCurrent.al): an xmlport, a page without an id and with id
// zero, a company with & / ' and a non-ASCII letter (its quote doubled), the empty company with a declared page, a codeunit a
// Tenant Web Service row publishes, a Card page with a record filtered on its key (UseFilters absent, false and true) and with
// a RecordRef, and a call in the test codeunit's OnRun (the probe's cells ran in a web-service action, not in a test method).
// The same on the three majors.
#[test]
fn the_probes_other_cells_are_served_and_flagged() {
    for bc in ["27.5", "28.4", "29.1"] {
        let rt = run_major(SHAPES, true, bc);
        for (test, url) in [
            ("ObjXmlport", "URL "),
            ("ObjPageNoId", "URL "),
            ("ObjPageZero", "URL "),
            (
                "CompanyChars",
                "URL http://localhost:7048/BC/ODataV4/Company('A%26B%2FC%27%27D%20%C3%A9')",
            ),
            ("EmptyCompanyPage", "URL "),
            ("TenantPublishedCodeunit", "URL "),
            ("PageRecordFiltered", "URL "),
            ("PageRecordFilteredFalse", "URL "),
            ("PageRecordFilteredTrue", "URL "),
            ("PageRecordRefFiltered", "URL "),
            ("InOnRun", "URL http://localhost:7048/BC/ODataV4"),
            ("PageRecordUnfiltered", "URL "),
            ("PageRecordNotInserted", "URL "),
            ("PageRecordOtherField", "URL "),
            ("PageRecordRange", "URL "),
            ("PageRecordOtherValue", "URL "),
            ("PageRecordTemporary", "URL "),
            ("ListPageRecord", "URL "),
            ("PageRecordRefUseFilters", "URL "),
            (
                "CompanyDigits",
                "URL http://localhost:7048/BC/ODataV4/Company('Company%202')",
            ),
            (
                "CompanyPercent",
                "URL http://localhost:7048/BC/ODataV4/Company('A%25B')",
            ),
            ("EmptyCompanyReport", "URL "),
            ("EmptyCompanyXmlport", "URL "),
            ("EmptyCompanyPageZero", "URL "),
            ("EmptyCompanyPageNoId", "URL "),
            ("OtherCompanyPage", "URL "),
            ("UndeclaredPage", "URL "),
            ("ObjPageNegative", "URL "),
            ("SystemPublishedCodeunit", "URL "),
            (
                "PublishedPage",
                "URL http://localhost:7048/BC/ODataV4/Company('CRONUS%20International%20Ltd.')/AccountantPortalActivityCues",
            ),
            (
                "PublishedPageEmptyCompany",
                "URL http://localhost:7048/BC/ODataV4/AccountantPortalActivityCues",
            ),
            (
                "PublishedPageMyCompany",
                "URL http://localhost:7048/BC/ODataV4/Company('My%20Company')/AccountantPortalActivityCues",
            ),
            ("SystemPublishedCodeunitMyCompany", "URL "),
        ] {
            assert_eq!(result(&rt, test).outcome, Outcome::Fail(url.into()), "{bc} {test}");
            assert!(flagged(&rt, test), "{bc} {test} is not flagged");
        }
    }
}

#[test]
fn an_argument_list_neither_measurement_covers_is_not_run() {
    let rt = run_major(SHAPES, true, "28.4");
    for (test, why) in [
        (
            "PageRecordEmptyCompany",
            "a company other than CompanyName() with a record",
        ),
        ("PublishedPageRecord", "a page published as a web service with a record"),
        ("CompanyOtherChars", "a company of other characters"),
        (
            "OtherCompanyUnknown",
            "a company other than CompanyName(), the empty text or My Company with an object",
        ),
        ("UndeclaredReport", "this object type or id"),
    ] {
        not_run(&rt, test, why);
        assert!(!flagged(&rt, test), "{test}: a refusal is flagged");
    }
}

// A major the probe did not measure inherits the newest measured one, flagged (owner 2026-12-01, `inherited_in`).
#[test]
fn on_a_major_not_measured_it_inherits_the_newest_and_is_flagged() {
    let rt = run_major(SHAPES, true, "30.0");
    assert_eq!(
        result(&rt, "Plain").outcome,
        Outcome::Fail("URL http://localhost:7048/BC/ODataV4".into())
    );
    assert!(flagged(&rt, "Plain"));
    assert!(
        result(&rt, "Plain")
            .assumptions
            .contains(&Assumption::VersionInheritsNearestMeasured)
    );
}

#[test]
fn without_the_option_current_keeps_the_web_address() {
    let rt = run_major(SHAPES, false, "28.4");
    assert_eq!(
        result(&rt, "Plain").outcome,
        Outcome::Fail("URL http://localhost:8080/BC".into())
    );
    assert!(!flagged(&rt, "Plain"));
}

// Objects the app's own WebServices.xml publishes (review round 3 of the pull request for al-runner issue 9707). The probe's
// page_published cell measures a page published by a TenantWebService element (ObjectType `Page`, Published `true`): the
// service address, with CompanyName(), the empty text and `My Company`; its codeunit_published cell a codeunit (`CodeUnit`)
// with CompanyName(): the empty text. Every other published shape of the file (and each of them in a file the runner cannot
// read) gives what it gives without the option, unmarked; a page it publishes with a record is not run.
const XML_SHAPES: &str = r#"
table 50150 "X Row" { fields { field(1; "No."; Code[20]) { } } keys { key(PK; "No.") { Clustered = true; } } }
page 50151 "X Card" { PageType = Card; SourceTable = "X Row"; }
query 50152 "X Query" { elements { dataitem(Row; "X Row") { column(No; "No.") { } } } }
codeunit 50153 "X Service" { }
page 50154 "X Unpublished" { PageType = Card; SourceTable = "X Row"; }
codeunit 50160 "X Tests"
{
    Subtype = Test;
    local procedure Show(Url: Text) begin Error('URL %1', Url); end;
    [Test] procedure XmlPage() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, 50151)); end;
    [Test] procedure XmlPageEmptyCompany() begin Show(GetUrl(ClientType::Current, '', ObjectType::Page, 50151)); end;
    [Test] procedure XmlPageMyCompany() begin Show(GetUrl(ClientType::Current, 'My Company', ObjectType::Page, 50151)); end;
    [Test] procedure XmlCodeunit() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Codeunit, 50153)); end;
    [Test] procedure XmlCodeunitEmptyCompany() begin Show(GetUrl(ClientType::Current, '', ObjectType::Codeunit, 50153)); end;
    [Test] procedure XmlQuery() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Query, 50152)); end;
    [Test] procedure XmlUnpublished() begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, 50154)); end;
    [Test] procedure XmlPageRecord() var R: Record "X Row"; begin Show(GetUrl(ClientType::Current, CompanyName(), ObjectType::Page, 50151, R)); end;
}
"#;

fn xml_row(object_type: &str, id: &str, name: &str, published: &str) -> al_ir::WebServicesXmlRow {
    al_ir::WebServicesXmlRow {
        tenant: true,
        object_type: object_type.into(),
        object_id: id.into(),
        service_name: name.into(),
        published: published.into(),
    }
}

fn run_with_xml(web_services: al_ir::WebServicesXml, no_client: bool) -> CorpusRuntime {
    let target = al_version::Target::for_bc(al_version::BcVersion::parse("29.1").unwrap());
    CorpusRuntime::run_suites_with(
        vec![AppSource {
            id: "main".into(),
            name: "main".into(),
            dependencies: vec![],
            files: vec![("main.al".into(), XML_SHAPES.into())],
        }],
        vec![al_sema::AppKind::Workspace],
        &[al_testrun::runtime::Manifest {
            web_services,
            ..Default::default()
        }],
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

/// A published object no cell measured: the outcome of the run without the option, not marked with the probe's assumption.
fn kept(rt: &CorpusRuntime, without: &CorpusRuntime, test: &str) {
    assert_eq!(result(rt, test).outcome, result(without, test).outcome, "{test}");
    assert!(!flagged(rt, test), "{test} is flagged");
}

#[test]
fn an_object_the_apps_web_services_xml_publishes() {
    let rows = || {
        al_ir::WebServicesXml::Rows(vec![
            xml_row("Page", "50151", "XCard", "true"),
            xml_row("CodeUnit", "50153", "XService", "true"),
            xml_row("Query", "50152", "XQuery", "true"),
            xml_row("Page", "50154", "XUnpublished", "false"),
        ])
    };
    let rt = run_with_xml(rows(), true);
    let without = run_with_xml(rows(), false);
    for (test, url) in [
        (
            "XmlPage",
            "URL http://localhost:7048/BC/ODataV4/Company('CRONUS%20International%20Ltd.')/XCard",
        ),
        ("XmlPageEmptyCompany", "URL http://localhost:7048/BC/ODataV4/XCard"),
        (
            "XmlPageMyCompany",
            "URL http://localhost:7048/BC/ODataV4/Company('My%20Company')/XCard",
        ),
        ("XmlCodeunit", "URL "),
    ] {
        assert_eq!(result(&rt, test).outcome, Outcome::Fail(url.into()), "{test}");
        assert!(flagged(&rt, test), "{test} is not flagged");
    }
    for test in ["XmlCodeunitEmptyCompany", "XmlQuery", "XmlUnpublished"] {
        kept(&rt, &without, test);
    }
    not_run(&rt, "XmlPageRecord", "a page published as a web service with a record");
    // A file the runner cannot read may publish any of them.
    let unread = || al_ir::WebServicesXml::Unread("WebServices.xml: element <Other>".into());
    let (rt, without) = (run_with_xml(unread(), true), run_with_xml(unread(), false));
    for test in ["XmlPage", "XmlCodeunit", "XmlQuery"] {
        kept(&rt, &without, test);
    }
}
