//! CodeUnit Metadata (2000000137) and Feature Key (2000000211) read in an app's install session (al-runner issue 6924;
//! corpus PR 1730, CmFkInstallTests.al, assumptions `codeunit-metadata-in-install` and `feature-key-in-install`), against
//! fixture tables with the platform's ids and field ids. Apps: 0 installs, 1 was installed before it, 2 is installed after
//! it, 3 has no known order to it, 4 is the platform's System app. The columns PR 1730 does not read are served as corpus
//! PR 1752 measures them; the other unmeasured shapes keep main's answer (assumption `provider-tables-in-install-unmeasured`).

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

/// While app 0 installs: app 1 is installed, app 2 is not, app 3 has no known order.
fn installing(b: &mut al_testkit::Built) {
    b.session.set_apps_not_installed(Some([2].into()));
    b.session.set_apps_install_order_unknown(Some([3].into()));
    b.session.set_installing_app(Some(0));
}

/// While app 0 installs and the order of every other app is known: app 1 is installed, app 2 is not.
fn installing_in_order(b: &mut al_testkit::Built) {
    b.session.set_apps_not_installed(Some([2].into()));
    b.session.set_installing_app(Some(0));
}

fn install_ends(b: &mut al_testkit::Built) {
    b.session.set_apps_install_order_unknown(None);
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
    assert!(marks.contains(&Assumption::CodeunitMetadataInInstall), "{marks:?}");
    // The install ends: every app has its rows again, and nothing is marked.
    install_ends(&mut b);
    b.session.set_installing_app(None);
    let marks = hits(|| {
        assert_eq!(
            al_testkit::text(int_args(&mut b, "GetName", &[50103])),
            "After|Normal|0"
        )
    });
    assert!(!marks.contains(&Assumption::CodeunitMetadataInInstall), "{marks:?}");
}

/// A read that finds no row rests on the assumption too (the row could be missing only because of the install).
#[test]
fn a_codeunit_metadata_read_in_an_install_that_finds_no_row_marks_the_assumption() {
    let mut b = built();
    installing(&mut b);
    let marks = hits(|| assert_eq!(al_testkit::text(int_args(&mut b, "GetName", &[59999])), "No"));
    assert!(marks.contains(&al_builtins::assumptions::Assumption::CodeunitMetadataInInstall));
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
    assert!(marks.contains(&Assumption::FeatureKeyInInstall), "{marks:?}");
}

/// What `f` answers outside an install session (main's answer there too), and in one: its answer, the assumptions it
/// marks and whether its install footprint touches everything.
fn outside_and_in_install<T>(f: impl Fn(&mut al_testkit::Built) -> T) -> (T, T, Vec<Assumption>, bool) {
    outside_and_in(installing, f)
}

/// [`outside_and_in_install`] with the install view `install` sets.
fn outside_and_in<T>(
    install: fn(&mut al_testkit::Built),
    f: impl Fn(&mut al_testkit::Built) -> T,
) -> (T, T, Vec<Assumption>, bool) {
    let mut main = built();
    let want = f(&mut main);
    let mut b = built();
    install(&mut b);
    b.session.install_footprint_start();
    let mut got = None;
    let marks = hits(|| got = Some(f(&mut b)));
    let fp = b.session.install_footprint_take().unwrap();
    (want, got.unwrap(), marks, fp.touches_everything())
}

/// A read whose shape corpus PR 1730 does not measure keeps main's answer and main's footprint (it touches everything)
/// and marks `provider-tables-in-install-unmeasured`, not the measured entry (owner 2026-11-30).
fn keeps_mains_answer<T: PartialEq + std::fmt::Debug>(f: impl Fn(&mut al_testkit::Built) -> T, measured: Assumption) {
    let (want, got, marks, everything) = outside_and_in_install(f);
    assert_eq!(got, want);
    assert!(
        marks.contains(&Assumption::ProviderTablesInInstallUnmeasured),
        "{marks:?}"
    );
    assert!(!marks.contains(&measured), "{marks:?}");
    assert!(everything);
}

/// A read that could reach a row of an app with no known install order keeps main's answer; one whose filters leave it
/// out is served from the install listing.
#[test]
fn a_codeunit_metadata_read_that_reaches_an_app_of_unknown_order_keeps_mains_answer() {
    let measured = Assumption::CodeunitMetadataInInstall;
    keeps_mains_answer(|b| text_get(b, 50104), measured);
    keeps_mains_answer(|b| al_testkit::int(b.run_in("C", "Total")), measured);
    let mut b = built();
    installing(&mut b);
    assert_eq!(
        al_testkit::text(int_args(&mut b, "InRange", &[50101, 50103])),
        "50101;50102;"
    );
}

/// CmFkInstallTests.al does not assert the rows of the platform's System app (App ID blank) in an install session: a
/// read whose filters keep one keeps main's answer; one whose filters leave them out is served from the install listing.
#[test]
fn a_codeunit_metadata_read_that_keeps_a_platform_row_keeps_mains_answer() {
    let measured = Assumption::CodeunitMetadataInInstall;
    keeps_mains_answer(|b| text_get(b, 50106), measured);
    keeps_mains_answer(|b| al_testkit::text(int_args(b, "InRange", &[50105, 50106])), measured);
    let mut b = built();
    installing(&mut b);
    assert_eq!(al_testkit::int(int_args(&mut b, "TestsInRange", &[50101, 50106])), 2);
}

/// Corpus PR 1752 (CmFkInstallUnmeasured.al, "Results"): in every install session the unmeasured columns hold the test
/// session's values, and a filter on one keeps exactly the test session's rows of the apps that have rows. A read of one
/// from a served row has the test session's value; a filter on one is served from the install listing (no row of the app
/// installed later). Both mark the unmeasured entry and keep the served footprint.
#[test]
fn a_codeunit_metadata_column_the_probe_did_not_measure_is_served_from_the_install_listing() {
    let (want, got, marks, everything) = outside_and_in_install(|b| al_testkit::int(b.run_in("C", "ByTestType")));
    assert_eq!((want, got), (1, 1));
    for m in [
        Assumption::CodeunitMetadataInInstall,
        Assumption::ProviderTablesInInstallUnmeasured,
    ] {
        assert!(marks.contains(&m), "{marks:?}");
    }
    assert!(
        !everything,
        "a filter on an unmeasured column meets only the apps of the rows it keeps"
    );
    let (want, got, _, everything) = outside_and_in_install(|b| al_testkit::text(int_args(b, "LaterCounts", &[50107])));
    assert_eq!((want.as_str(), got.as_str()), ("1/1", "0/0"));
    assert!(!everything);
    let (want, got, marks, _) = outside_and_in(installing_in_order, |b| {
        al_testkit::text(int_args(b, "TestTypeOf", &[50101]))
    });
    assert_eq!((want.as_str(), got.as_str()), ("UnitTest", "UnitTest"));
    assert!(
        marks.contains(&Assumption::ProviderTablesInInstallUnmeasured),
        "{marks:?}"
    );
}

/// Corpus PR 1752: the unmeasured columns hold the test session's values in the install of each of two apps with no
/// dependency path, in the one install order the host picks, for the app installed first and the app installed
/// second. So in a tie (the install order of an app is not known) every reader of such a column gets the test session's value, marks the unmeasured entry, and the read keeps the served footprint: a field
/// read, a copy by `:=`, a read after the key changed, TransferFields, a temporary by-value parameter and a query column.
#[test]
fn an_unmeasured_column_read_in_a_tie_install_has_the_test_sessions_value_and_the_served_footprint() {
    for (routine, args) in [
        ("TestTypeOf", &[50101][..]),
        ("TestTypeOfCopy", &[50101][..]),
        ("TestTypeAfterKeyChange", &[50101, 50102][..]),
        ("TestTypeTransferFields", &[50101][..]),
        ("TestTypeByValTemp", &[50101][..]),
        ("QueryTestType", &[50101][..]),
    ] {
        let (want, got, marks, everything) = outside_and_in_install(|b| al_testkit::text(int_args(b, routine, args)));
        assert_eq!((want.as_str(), got.as_str()), ("UnitTest", "UnitTest"), "{routine}");
        assert!(
            marks.contains(&Assumption::ProviderTablesInInstallUnmeasured),
            "{routine}: {marks:?}"
        );
        assert!(!everything, "{routine}: the served footprint");
    }
    let (want, got, _, everything) = outside_and_in_install(|b| al_testkit::text(b.run_in("C", "KeyCanTry")));
    assert_eq!((want.as_str(), got.as_str()), ("No", "No"));
    assert!(
        !everything,
        "a Feature Key column the probe did not measure, read in a tie install"
    );
}

/// Only ID and Enabled of Feature Key are measured in an install session: a filter on another column keeps main's
/// answer; a read of one from a served row has main's value and marks the unmeasured entry.
#[test]
fn a_feature_key_column_the_probe_did_not_measure_keeps_mains_answer() {
    keeps_mains_answer(
        |b| al_testkit::int(b.run_in("C", "CanTryCount")),
        Assumption::FeatureKeyInInstall,
    );
    let (want, got, marks, _) = outside_and_in(installing_in_order, |b| al_testkit::text(b.run_in("C", "KeyCanTry")));
    assert_eq!((want.as_str(), got.as_str()), ("No", "No"));
    assert!(
        marks.contains(&Assumption::ProviderTablesInInstallUnmeasured),
        "{marks:?}"
    );
}

/// FK3 (a Modify of Enabled in install code) is not measured: a read in an install session after one keeps main's answer
/// (the stored row; the Modify marks `feature-key-enabled-modify`, the read marks what it marks outside an install, not
/// `feature-key-in-install`) and main's footprint (it touches everything), as a read outside an install session does
/// (owner 2026-11-30: no new refusal of a shape main runs).
#[test]
fn a_feature_key_read_in_an_install_after_a_modify_keeps_mains_answer() {
    let mut main = built();
    main.run_in("C", "ModifyKey").unwrap();
    let mut want = String::new();
    let want_marks = hits(|| want = al_testkit::text(main.run_in("C", "Keys")));
    let mut b = built();
    installing(&mut b);
    let modify_marks = hits(|| b.run_in("C", "ModifyKey").map(drop).unwrap());
    b.session.install_footprint_start();
    let mut got = String::new();
    let marks = hits(|| got = al_testkit::text(b.run_in("C", "Keys")));
    let fp = b.session.install_footprint_take().unwrap();
    assert_eq!(got, want);
    assert!(got.contains("SalesPrices=1;"), "{got}");
    assert!(
        modify_marks.contains(&Assumption::FeatureKeyEnabledModify),
        "{modify_marks:?}"
    );
    assert_eq!(marks, want_marks);
    assert!(fp.touches_everything());
}

/// In the install footprint (ADR-079) a CodeUnit Metadata read meets only the apps whose rows pass its filters in the
/// test session's listing, an app installed later and one of unknown order included; it touches nothing else.
#[test]
fn a_codeunit_metadata_read_in_an_install_meets_the_apps_of_the_rows_its_filters_keep() {
    let mut b = built();
    installing(&mut b);
    b.session.install_footprint_start();
    assert_eq!(
        al_testkit::text(int_args(&mut b, "InRange", &[50101, 50102])),
        "50101;50102;"
    );
    let fp = b.session.install_footprint_take().unwrap();
    assert!(!fp.touches_everything(), "{:?}", fp.everything);
    assert_eq!(fp.apps_met.iter().copied().filter(|&a| a != 0).collect::<Vec<_>>(), [1]);
    b.session.install_footprint_start();
    assert_eq!(text_get(&mut b, 50103), "No");
    let fp = b.session.install_footprint_take().unwrap();
    assert!(!fp.touches_everything(), "{:?}", fp.everything);
    assert!(fp.apps_met.contains(&2), "{:?}", fp.apps_met);
}

fn text_get(b: &mut al_testkit::Built, id: i32) -> String {
    al_testkit::text(int_args(b, "GetName", &[id]))
}

/// A Feature Key read in an install session meets no app; a Modify there touches everything, as on main.
#[test]
fn a_feature_key_read_in_an_install_meets_no_app_and_a_modify_touches_everything() {
    let mut b = built();
    installing(&mut b);
    b.session.install_footprint_start();
    al_testkit::text(b.run_in("C", "Keys"));
    let fp = b.session.install_footprint_take().unwrap();
    assert!(!fp.touches_everything(), "{:?}", fp.everything);
    b.session.install_footprint_start();
    b.run_in("C", "ModifyKey").unwrap();
    let fp = b.session.install_footprint_take().unwrap();
    assert!(fp.touches_everything());
}

/// Outside an install session (no installing app) a read of either table keeps main's footprint: it touches everything.
#[test]
fn a_read_outside_an_install_session_keeps_touching_everything() {
    let mut b = built();
    b.session.install_footprint_start();
    al_testkit::text(b.run_in("C", "Keys"));
    let fp = b.session.install_footprint_take().unwrap();
    assert!(fp.touches_everything());
    b.session.install_footprint_start();
    al_testkit::int(b.run_in("C", "Total"));
    let fp = b.session.install_footprint_take().unwrap();
    assert!(fp.touches_everything());
}
