//! CodeUnit Metadata (2000000137) and Feature Key (2000000211) read in an app's install session (al-runner issue 6924;
//! corpus PR 1730, CmFkInstallTests.al, and PR 1752, CmFkInstallUnmeasured.al), against fixture tables with the platform's
//! ids and field ids. Apps: 0 installs, 1 was installed before it, 2 is installed after it, 3 was installed before it
//! with no dependency path to it, 4 is the platform's System app. Every read there is the test session's but for the rows of an app not installed yet
//! (ADR-079 amendment 3, assumption `install-platform-tables-as-session`).

const SRC: &str = r#"
table 2000000137 "CodeUnit Metadata"
{
    fields
    {
        field(1; ID; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; TableNo; Integer) { }
        field(4; SingleInstance; Boolean) { }
        field(5; SubType; Option) { OptionMembers = Normal,Test,TestRunner,Upgrade; }
        field(6; "App ID"; Guid) { }
        field(7; Permissions; Text[30]) { }
        field(8; Entitlements; Text[30]) { }
        field(9; TestType; Option) { OptionMembers = None,UnitTest,IntegrationTest,Uncategorized,AITest; }
        field(10; RequiredTestIsolation; Option) { OptionMembers = None,Disabled,Codeunit,Function; }
        field(11; Namespace; Text[250]) { }
    }
    keys { key(PK; ID) { } }
}
table 2000000211 "Feature Key"
{
    fields
    {
        field(1; ID; Text[50]) { }
        field(2; Enabled; Option) { OptionMembers = None,"All Users"; }
        field(3; Description; Text[2048]) { }
        field(4; "Learn More Link"; Text[2048]) { }
        field(5; "Mandatory By"; Text[2048]) { }
        field(6; "Can Try"; Boolean) { }
        field(7; "Is One Way"; Boolean) { }
        field(8; "Data Update Required"; Boolean) { }
        field(9; "Mandatory By Version"; Text[2048]) { }
        field(10; "Description In English"; Text[2048]) { }
    }
    keys { key(PK; ID) { } }
}
codeunit 50100 C
{
    procedure GetName(Id: Integer): Text
    var
        M: Record "CodeUnit Metadata";
    begin
        if not M.Get(Id) then
            exit('No');
        exit(M.Name + '|' + Format(M.SubType) + '|' + Format(M.TableNo));
    end;

    procedure InRange(Lo: Integer; Hi: Integer): Text
    var
        M: Record "CodeUnit Metadata";
        S: Text;
    begin
        M.SetRange(ID, Lo, Hi);
        if M.FindSet() then
            repeat
                S += Format(M.ID) + ';';
            until M.Next() = 0;
        exit(S);
    end;

    procedure TestsInRange(Lo: Integer; Hi: Integer): Integer
    var
        M: Record "CodeUnit Metadata";
    begin
        M.SetFilter(ID, '%1..%2', Lo, Hi);
        M.SetRange(SubType, M.SubType::Test);
        exit(M.Count());
    end;

    procedure Total(): Integer
    var
        M: Record "CodeUnit Metadata";
    begin
        exit(M.Count());
    end;

    procedure TestTypeOf(Id: Integer): Text
    var
        M: Record "CodeUnit Metadata";
    begin
        M.Get(Id);
        exit(Format(M.TestType));
    end;

    procedure TestTypeOfCopy(Id: Integer): Text
    var
        M: Record "CodeUnit Metadata";
        Copy: Record "CodeUnit Metadata";
    begin
        M.Get(Id);
        Copy := M;
        exit(Format(Copy.TestType));
    end;

    procedure TestTypeAfterKeyChange(Id: Integer; Other: Integer): Text
    var
        M: Record "CodeUnit Metadata";
    begin
        M.Get(Id);
        M.ID := Other;
        exit(Format(M.TestType));
    end;

    procedure TestTypeTransferFields(Id: Integer): Text
    var
        M: Record "CodeUnit Metadata";
        Copy: Record "CodeUnit Metadata";
    begin
        M.Get(Id);
        Copy.TransferFields(M);
        exit(Format(Copy.TestType));
    end;

    procedure TestTypeByValTemp(Id: Integer): Text
    var
        M: Record "CodeUnit Metadata";
    begin
        M.Get(Id);
        exit(TestTypeOfTemp(M));
    end;

    local procedure TestTypeOfTemp(X: Record "CodeUnit Metadata" temporary): Text
    begin
        exit(Format(X.TestType));
    end;

    procedure QueryTestType(Id: Integer): Text
    var
        Q: Query "CM TestType";
    begin
        Q.SetRange(ID, Id);
        Q.Open();
        Q.Read();
        exit(Format(Q.TestType));
    end;

    procedure LaterCounts(Id: Integer): Text
    var
        M: Record "CodeUnit Metadata";
        S: Text;
    begin
        M.SetRange(ID, Id);
        S := Format(M.Count());
        M.SetRange(TestType, M.TestType::UnitTest);
        exit(S + '/' + Format(M.Count()));
    end;

    procedure ByTestType(): Integer
    var
        M: Record "CodeUnit Metadata";
    begin
        M.SetRange(ID, 50101, 50101);
        M.SetRange(TestType, M.TestType::UnitTest);
        exit(M.Count());
    end;

    procedure Keys(): Text
    var
        K: Record "Feature Key";
        S: Text;
    begin
        if K.FindSet() then
            repeat
                S += K.ID + '=' + Format(K.Enabled, 0, 9) + ';';
            until K.Next() = 0;
        exit(S);
    end;

    procedure KeyCanTry(): Text
    var
        K: Record "Feature Key";
    begin
        K.FindFirst();
        exit(Format(K."Can Try"));
    end;

    procedure CanTryCount(): Integer
    var
        K: Record "Feature Key";
    begin
        K.SetRange("Can Try", true);
        exit(K.Count());
    end;

    procedure ModifyKey()
    var
        K: Record "Feature Key";
    begin
        K.Get('SalesPrices');
        K.Enabled := K.Enabled::"All Users";
        K.Modify();
    end;
}
codeunit 50108 QueryInstall
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Q: Query "CM TestType";
    begin
        Q.Open();
    end;

    trigger OnInstallAppPerDatabase()
    var
        Q: Query "CM TestType";
        Opened: Boolean;
    begin
        Opened := Q.Open();
    end;
}
codeunit 50101 OwnTest
{
    Subtype = Test;
}
codeunit 50102 Before
{
}
codeunit 50103 After
{
}
codeunit 50104 Unknown
{
}
codeunit 50105 BeforeTest
{
    Subtype = Test;
}
codeunit 50106 PlatformCu
{
}
codeunit 50107 AfterTest
{
    Subtype = Test;
}
query 50100 "CM TestType"
{
    elements
    {
        dataitem(M; "CodeUnit Metadata")
        {
            column(ID; ID) { }
            column(TestType; TestType) { }
        }
    }
}
"#;

const PLATFORM_APP: &str = "8874ed3a-0643-4247-9ced-7a7002f7135d";

use al_builtins::assumptions::Assumption;

fn app(id: &str, name: &str) -> al_ir::AppInfo {
    al_ir::AppInfo {
        id: id.into(),
        name: name.into(),
        publisher: "Repro".into(),
        version: "1.0.0.0".into(),
        ..Default::default()
    }
}

fn built() -> al_testkit::Built {
    let mut l = al_testkit::compile(SRC);
    let program = std::sync::Arc::make_mut(&mut l.program);
    program.apps = vec![
        app("aa006924-0000-4000-8000-000000000000", "Installing"),
        app("bb006924-0000-4000-8000-000000000000", "Before"),
        app("cc006924-0000-4000-8000-000000000000", "After"),
        app("dd006924-0000-4000-8000-000000000000", "Unknown"),
        app(PLATFORM_APP, "System"),
    ];
    // The platform tables belong to the System app; each codeunit to the app its name says.
    for o in &mut program.objects {
        o.app = match o.name.as_str() {
            "CodeUnit Metadata" | "Feature Key" => 4,
            "Before" | "BeforeTest" => 1,
            "After" | "AfterTest" => 2,
            "Unknown" => 3,
            "PlatformCu" => 4,
            _ => 0,
        };
    }
    let mut engine = al_testkit::engine(&l);
    std::sync::Arc::get_mut(&mut engine).unwrap().target =
        Some(al_version::Target::for_bc(al_version::BcVersion::new(27, 5)));
    al_testkit::Built {
        session: al_vm::Session::new(engine),
        lowered: l,
    }
}

/// While app 0 installs: app 1 is installed, app 2 is not, app 3 (no dependency path to app 0) is installed before it, as
/// the fixed order of ADR-082 decision 2 puts it.
fn installing(b: &mut al_testkit::Built) {
    b.session.set_apps_not_installed(Some([2].into()));
    b.session.set_installing_app(Some(0));
}

fn install_ends(b: &mut al_testkit::Built) {
    b.session.set_installing_app(None);
    b.session.set_apps_not_installed(None);
}

fn int_args(
    b: &mut al_testkit::Built,
    routine: &str,
    args: &[i32],
) -> Result<al_builtins::value::Value, al_builtins::native::Signal> {
    let args = args.iter().map(|&n| al_builtins::value::Value::Integer(n)).collect();
    let (oi, ri) = b.routine_in("C", routine);
    b.call(oi, ri, args).map(|(v, _)| v)
}

fn hits(f: impl FnOnce()) -> Vec<al_builtins::assumptions::Assumption> {
    al_builtins::assumptions::clear_hits();
    f();
    al_builtins::assumptions::take_hits().into_iter().collect()
}

/// CmFkInstallTests.al: the installing app and the apps installed before it have rows, with the test session's Name,
/// SubType and TableNo; an app installed later has none; a Get and a SetRange(ID) FindSet agree.
#[test]
fn codeunit_metadata_in_an_install_lists_the_installing_app_and_the_apps_installed_before_it() {
    let mut b = built();
    let test_own = al_testkit::text(int_args(&mut b, "GetName", &[50101]));
    assert_eq!(
        al_testkit::text(int_args(&mut b, "GetName", &[50103])),
        "After|Normal|0"
    );
    installing(&mut b);
    let mut got = Vec::new();
    let marks = hits(|| {
        got.push(al_testkit::text(int_args(&mut b, "GetName", &[50101])));
        got.push(al_testkit::text(int_args(&mut b, "GetName", &[50102])));
        got.push(al_testkit::text(int_args(&mut b, "GetName", &[50103])));
        got.push(al_testkit::text(int_args(&mut b, "InRange", &[50101, 50103])));
        got.push(al_testkit::int(int_args(&mut b, "TestsInRange", &[50101, 50103])).to_string());
        got.push(al_testkit::int(int_args(&mut b, "TestsInRange", &[50105, 50105])).to_string());
    });
    assert_eq!(
        got,
        [test_own.as_str(), "Before|Normal|0", "No", "50101;50102;", "1", "1"]
    );
    assert!(marks.contains(&Assumption::InstallPlatformTablesAsSession), "{marks:?}");
    // The install ends: every app has its rows again, and nothing is marked.
    install_ends(&mut b);
    let marks = hits(|| {
        assert_eq!(
            al_testkit::text(int_args(&mut b, "GetName", &[50103])),
            "After|Normal|0"
        )
    });
    assert!(
        !marks.contains(&Assumption::InstallPlatformTablesAsSession),
        "{marks:?}"
    );
}

/// A read that finds no row rests on the assumption too (the row could be missing only because of the install).
#[test]
fn a_codeunit_metadata_read_in_an_install_that_finds_no_row_marks_the_assumption() {
    let mut b = built();
    installing(&mut b);
    let marks = hits(|| assert_eq!(al_testkit::text(int_args(&mut b, "GetName", &[59999])), "No"));
    assert!(marks.contains(&al_builtins::assumptions::Assumption::InstallPlatformTablesAsSession));
}

/// CmFkInstallTests.al (FK1, FK2): the Feature Key rows and their Enabled values are the test session's in every install
/// session.
#[test]
fn feature_key_in_an_install_has_the_test_sessions_rows() {
    let mut b = built();
    let test = al_testkit::text(b.run_in("C", "Keys"));
    installing(&mut b);
    let mut got = String::new();
    let marks = hits(|| got = al_testkit::text(b.run_in("C", "Keys")));
    assert_eq!(got, test);
    assert!(marks.contains(&Assumption::InstallPlatformTablesAsSession), "{marks:?}");
}

/// What `f` answers outside an install session, and in one: its answer and the assumptions it marks.
fn outside_and_in_install<T>(f: impl Fn(&mut al_testkit::Built) -> T) -> (T, T, Vec<Assumption>) {
    let mut main = built();
    let want = f(&mut main);
    let mut b = built();
    installing(&mut b);
    let mut got = None;
    let marks = hits(|| got = Some(f(&mut b)));
    (want, got.unwrap(), marks)
}

/// A read is served as in the test session, with the default marked (ADR-079 amendment 3).
fn served_as_session<T: PartialEq + std::fmt::Debug>(f: impl Fn(&mut al_testkit::Built) -> T) {
    let (want, got, marks) = outside_and_in_install(f);
    assert_eq!(got, want);
    assert!(marks.contains(&Assumption::InstallPlatformTablesAsSession), "{marks:?}");
}

/// A read that keeps a row of an app installed before with no dependency path is served; the rows of the app installed
/// later are left out of a count.
#[test]
fn a_codeunit_metadata_read_of_an_app_installed_before_without_a_dependency_is_served() {
    served_as_session(|b| text_get(b, 50104));
    let (want, got, _) = outside_and_in_install(|b| al_testkit::int(b.run_in("C", "Total")));
    assert_eq!(got, want - 2, "the two rows of the app installed later are left out");
}

/// A read that keeps a row of the platform's System app (App ID blank) is served.
#[test]
fn a_codeunit_metadata_read_that_keeps_a_platform_row_is_served() {
    served_as_session(|b| text_get(b, 50106));
    served_as_session(|b| al_testkit::text(int_args(b, "InRange", &[50105, 50106])));
}

/// Corpus PR 1752 (CmFkInstallUnmeasured.al, "Results"): in every install session the unmeasured columns hold the test
/// session's values, and a filter on one keeps exactly the test session's rows of the apps that have rows. A read of one
/// from a served row has the test session's value; a filter on one is served from the install listing (no row of the app
/// installed later). Both mark the default.
#[test]
fn a_codeunit_metadata_column_the_probe_did_not_measure_is_served_from_the_install_listing() {
    let (want, got, marks) = outside_and_in_install(|b| al_testkit::int(b.run_in("C", "ByTestType")));
    assert_eq!((want, got), (1, 1));
    assert!(marks.contains(&Assumption::InstallPlatformTablesAsSession), "{marks:?}");
    let (want, got, _) = outside_and_in_install(|b| al_testkit::text(int_args(b, "LaterCounts", &[50107])));
    assert_eq!((want.as_str(), got.as_str()), ("1/1", "0/0"));
    let (want, got, marks) = outside_and_in_install(|b| al_testkit::text(int_args(b, "TestTypeOf", &[50101])));
    assert_eq!((want.as_str(), got.as_str()), ("UnitTest", "UnitTest"));
    assert!(marks.contains(&Assumption::InstallPlatformTablesAsSession), "{marks:?}");
}

/// Corpus PR 1752: the unmeasured columns hold the test session's values in the install of each of two apps with no
/// dependency path, for the app installed first and the app installed second. So every reader of such a column gets the
/// test session's value and marks the default: a field read, a copy by `:=`, a read after the key changed,
/// TransferFields and a temporary by-value parameter. No query reads such a column: see the next test.
#[test]
fn an_unmeasured_column_read_in_an_install_has_the_test_sessions_value() {
    for (routine, args) in [
        ("TestTypeOf", &[50101][..]),
        ("TestTypeOfCopy", &[50101][..]),
        ("TestTypeAfterKeyChange", &[50101, 50102][..]),
        ("TestTypeTransferFields", &[50101][..]),
        ("TestTypeByValTemp", &[50101][..]),
    ] {
        let (want, got, marks) = outside_and_in_install(|b| al_testkit::text(int_args(b, routine, args)));
        assert_eq!((want.as_str(), got.as_str()), ("UnitTest", "UnitTest"), "{routine}");
        assert!(
            marks.contains(&Assumption::InstallPlatformTablesAsSession),
            "{routine}: {marks:?}"
        );
    }
    let (want, got, _) = outside_and_in_install(|b| al_testkit::text(b.run_in("C", "KeyCanTry")));
    assert_eq!((want.as_str(), got.as_str()), ("No", "No"));
}

/// A query over CodeUnit Metadata raises BC's error at Open, in the test session and in both triggers of an install
/// codeunit (standalone probes on a local BC 28.5: the publish fails; assumption `query-over-virtual-table`). A procedure
/// that code around the tests runs otherwise (no install trigger below it, or the company opening) is not measured and
/// keeps main's rows.
#[test]
fn a_query_over_codeunit_metadata_raises_in_install_triggers_and_keeps_its_rows_in_other_setup_code() {
    const ERROR: &str = "A query cannot be based on a virtual table.";
    let (want, plain, _) = outside_and_in_install(|b| format!("{:?}", int_args(b, "QueryTestType", &[50101])));
    assert!(want.contains(ERROR), "{want}");
    assert!(!plain.contains(ERROR), "{plain}");
    for trigger in ["OnInstallAppPerCompany", "OnInstallAppPerDatabase"] {
        let mut b = built();
        installing(&mut b);
        let marks = hits(|| {
            let got = format!("{:?}", b.run_in("QueryInstall", trigger));
            assert!(got.contains(ERROR), "{trigger}: {got}");
        });
        assert!(marks.contains(&Assumption::QueryOverVirtualTable), "{marks:?}");
    }
    let mut b = built();
    b.session.opening_company = true;
    let got = format!("{:?}", int_args(&mut b, "QueryTestType", &[50101]));
    assert!(!got.contains(ERROR), "{got}");
}

/// A Feature Key filter on any column is served as in the test session.
#[test]
fn a_feature_key_filter_on_any_column_is_served() {
    served_as_session(|b| al_testkit::int(b.run_in("C", "CanTryCount")));
    served_as_session(|b| al_testkit::text(b.run_in("C", "KeyCanTry")));
}

/// FK3 (a Modify of Enabled in install code) is not measured: a read in an install session after one keeps main's answer
/// (the stored row; the Modify marks `feature-key-enabled-modify`, the read marks what it marks outside an install, not
/// `install-platform-tables-as-session`), as a read outside an install session does (owner 2026-11-30: no new refusal of a
/// shape main runs).
#[test]
fn a_feature_key_read_in_an_install_after_a_modify_keeps_mains_answer() {
    let mut main = built();
    main.run_in("C", "ModifyKey").unwrap();
    let mut want = String::new();
    let want_marks = hits(|| want = al_testkit::text(main.run_in("C", "Keys")));
    let mut b = built();
    installing(&mut b);
    let modify_marks = hits(|| b.run_in("C", "ModifyKey").map(drop).unwrap());
    let mut got = String::new();
    let marks = hits(|| got = al_testkit::text(b.run_in("C", "Keys")));
    assert_eq!(got, want);
    assert!(got.contains("SalesPrices=1;"), "{got}");
    assert!(
        modify_marks.contains(&Assumption::FeatureKeyEnabledModify),
        "{modify_marks:?}"
    );
    assert_eq!(marks, want_marks);
}

fn text_get(b: &mut al_testkit::Built, id: i32) -> String {
    al_testkit::text(int_args(b, "GetName", &[id]))
}
