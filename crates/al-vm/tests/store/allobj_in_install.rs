//! AllObj (2000000038) and AllObjWithCaption (2000000058) read in an app's install session (al-runner issues 9807 and
//! 6924; corpus PR 1608, Y79InstallUnrelated.al AllObjInstall_*, assumption `allobj-in-install`), against fixture tables
//! with the platform's ids and field ids. Apps: 0 installs, 1 was installed before it, 2 is installed after it, 3 has no
//! known order to it, 4 is the platform's System app. The shapes the probe does not measure keep main's answer
//! (assumption `provider-tables-in-install-unmeasured`).

const SRC: &str = r#"
table 2000000038 AllObj
{
    fields
    {
        field(1; "Object Type"; Option) { OptionMembers = TableData,Table,,Report,,Codeunit,,,Page; }
        field(3; "Object ID"; Integer) { }
        field(4; "Object Name"; Text[30]) { }
        field(60; "App Package ID"; Guid) { }
        field(61; "App Runtime Package ID"; Guid) { }
        field(62; "AL Namespace"; Text[250]) { }
    }
    keys { key(PK; "Object Type", "Object ID") { } }
}
table 2000000058 AllObjWithCaption
{
    fields
    {
        field(1; "Object Type"; Option) { OptionMembers = TableData,Table,,Report,,Codeunit,,,Page; }
        field(3; "Object ID"; Integer) { }
        field(4; "Object Name"; Text[30]) { }
        field(20; "Object Caption"; Text[249]) { }
        field(30; "Object Subtype"; Text[30]) { }
        field(60; "App Package ID"; Guid) { }
        field(61; "App Runtime Package ID"; Guid) { }
        field(62; "App ID"; Guid) { }
        field(63; "AL Namespace"; Text[250]) { }
    }
    keys { key(PK; "Object Type", "Object ID") { } }
}
table 50110 OwnT { fields { field(1; K; Integer) { } } }
table 50111 BeforeT { fields { field(1; K; Integer) { } } }
table 50112 AfterT { fields { field(1; K; Integer) { } } }
table 50113 UnknownT { fields { field(1; K; Integer) { } } }
table 50114 PlatformT { fields { field(1; K; Integer) { } } }
page 50120 AfterP { }
// BC's test environment has the Test Runner app's codeunits (AllObj lists them; platform/objects.rs).
codeunit 130450 TR0 { }
codeunit 130451 TR1 { }
codeunit 130452 TR2 { }
codeunit 130453 TR3 { }
codeunit 130454 TR4 { }
codeunit 130455 TR5 { }
codeunit 50100 C
{
    // RetenPolAllowedTblImpl.ModuleOwnsTable's shape: AllObj.Get(Table, id), then its package id.
    procedure ObjPkg(Id: Integer): Text
    var
        O: Record AllObj;
    begin
        if not O.Get(O."Object Type"::Table, Id) then
            exit('No');
        exit(Format(O."App Package ID"));
    end;

    // RetenPolAllowedTblImpl.IsAllowedTable's shape: AllObjWithCaption.Get(Table, id).
    procedure CapFound(Id: Integer): Boolean
    var
        O: Record AllObjWithCaption;
    begin
        exit(O.Get(O."Object Type"::Table, Id));
    end;

    procedure CountOfPackage(Pkg: Text): Text
    var
        O: Record AllObj;
        Cap: Record AllObjWithCaption;
        G: Guid;
    begin
        Evaluate(G, Pkg);
        O.SetRange("App Package ID", G);
        Cap.SetRange("App Package ID", G);
        exit(Format(O.Count()) + ';' + Format(Cap.Count()));
    end;

    // AllObjInstallXa.al TryPackages' shape: a filter on Object Type and on a list of Object IDs.
    procedure Listed(): Text
    var
        O: Record AllObj;
        S: Text;
    begin
        O.SetFilter("Object Type", '%1|%2', O."Object Type"::Table, O."Object Type"::Codeunit);
        O.SetFilter("Object ID", '50110|50111|50112|50113');
        if O.FindSet() then
            repeat
                S += Format(O."Object ID") + ';';
            until O.Next() = 0;
        exit(S);
    end;

    procedure ByName(Name: Text): Integer
    var
        O: Record AllObj;
    begin
        O.SetRange("Object ID", 50110, 50113);
        O.SetRange("Object Name", Name);
        exit(O.Count());
    end;

    procedure Total(): Integer
    var
        O: Record AllObjWithCaption;
    begin
        exit(O.Count());
    end;

    procedure PageFound(Id: Integer): Boolean
    var
        O: Record AllObj;
    begin
        exit(O.Get(O."Object Type"::Page, Id));
    end;

    // ModuleOwnsTable's columns of the Table row: Object Name and App Runtime Package ID.
    procedure NameOf(Id: Integer): Text
    var
        O: Record AllObj;
    begin
        O.Get(O."Object Type"::Table, Id);
        exit(O."Object Name" + '|' + Format(O."App Runtime Package ID"));
    end;

    procedure CapColumns(Id: Integer): Text
    var
        O: Record AllObjWithCaption;
    begin
        O.Get(O."Object Type"::TableData, Id);
        exit(O."Object Caption" + '|' + O."Object Subtype" + '|' + Format(O."App ID") + '|' + O."AL Namespace");
    end;

    procedure CodeunitName(Id: Integer): Text
    var
        O: Record AllObj;
    begin
        O.Get(O."Object Type"::Codeunit, Id);
        exit(O."Object Name");
    end;
}
"#;

const PLATFORM_APP: &str = "8874ed3a-0643-4247-9ced-7a7002f7135d";

use al_builtins::assumptions::Assumption;
use al_builtins::value::Value;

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
        app("aa009807-0000-4000-8000-000000000000", "Installing"),
        app("bb009807-0000-4000-8000-000000000000", "Before"),
        app("cc009807-0000-4000-8000-000000000000", "After"),
        app("dd009807-0000-4000-8000-000000000000", "Unknown"),
        app(PLATFORM_APP, "System"),
    ];
    // The platform tables belong to the System app; each table to the app its name says.
    for o in &mut program.objects {
        o.app = match o.name.as_str() {
            "AllObj" | "AllObjWithCaption" | "PlatformT" => 4,
            "BeforeT" | "TR0" | "TR1" | "TR2" | "TR3" | "TR4" | "TR5" => 1,
            "AfterT" | "AfterP" => 2,
            "UnknownT" => 3,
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

fn call(b: &mut al_testkit::Built, routine: &str, args: Vec<Value>) -> Result<Value, al_builtins::native::Signal> {
    let (oi, ri) = b.routine_in("C", routine);
    b.call(oi, ri, args).map(|(v, _)| v)
}

fn obj_pkg(b: &mut al_testkit::Built, id: i32) -> String {
    al_testkit::text(call(b, "ObjPkg", vec![Value::Integer(id)]))
}

fn cap_found(b: &mut al_testkit::Built, id: i32) -> bool {
    al_testkit::boolean(call(b, "CapFound", vec![Value::Integer(id)]))
}

fn count_of_package(b: &mut al_testkit::Built, pkg: &str) -> String {
    al_testkit::text(call(b, "CountOfPackage", vec![Value::Text(pkg.into())]))
}

fn hits(f: impl FnOnce()) -> Vec<Assumption> {
    al_builtins::assumptions::clear_hits();
    f();
    al_builtins::assumptions::take_hits().into_iter().collect()
}

/// AllObjInstall_A/B/D_db/co (Y79InstallUnrelated.al :751-797 at corpus PR 1608): during an install both tables hold the
/// installing app's objects and those of the apps installed before it, with or without a dependency path, with the test
/// session's App Package ID; an app installed after it is in neither table; the rows counted per App Package ID equal
/// the test session's. An app of unknown order counts as installed before (its presence is a meet).
#[test]
fn allobj_in_an_install_holds_the_installing_app_and_the_apps_installed_before_it() {
    let mut b = built();
    let pkgs: Vec<String> = [50110, 50111, 50112, 50113]
        .iter()
        .map(|&id| obj_pkg(&mut b, id))
        .collect();
    let counts: Vec<String> = pkgs.iter().map(|p| count_of_package(&mut b, p)).collect();
    assert!(pkgs.iter().all(|p| p != "No"), "{pkgs:?}");
    installing(&mut b);
    let mut got = Vec::new();
    let marks = hits(|| {
        for id in [50110, 50111, 50112, 50113] {
            got.push(format!("{}|{}", obj_pkg(&mut b, id), cap_found(&mut b, id)));
        }
        got.push(count_of_package(&mut b, &pkgs[0]));
        got.push(count_of_package(&mut b, &pkgs[1]));
        got.push(al_testkit::text(call(&mut b, "Listed", vec![])));
    });
    let want = [
        format!("{}|true", pkgs[0]),
        format!("{}|true", pkgs[1]),
        "No|false".to_string(),
        format!("{}|true", pkgs[3]),
        counts[0].clone(),
        counts[1].clone(),
        "50110;50111;50113;".to_string(),
    ];
    assert_eq!(got, want);
    assert!(marks.contains(&Assumption::AllobjInInstall), "{marks:?}");
}

/// In the install footprint (ADR-079) a read of either table meets only the apps whose rows pass its key or filters in
/// the test session's listing: the installing app's own table meets no other app, a table of an app of unknown order or
/// of an app installed later meets that app, an id no object has meets none. None touches everything.
#[test]
fn an_allobj_read_in_an_install_meets_the_apps_of_the_rows_it_keeps() {
    let mut b = built();
    installing(&mut b);
    let mut met = |f: &dyn Fn(&mut al_testkit::Built)| {
        b.session.install_footprint_start();
        f(&mut b);
        let fp = b.session.install_footprint_take().unwrap();
        assert!(!fp.touches_everything(), "{:?}", fp.everything);
        fp.apps_met.iter().copied().filter(|&a| a != 0).collect::<Vec<_>>()
    };
    assert_eq!(met(&|b| drop(obj_pkg(b, 50110))), Vec::<u32>::new());
    assert_eq!(
        met(&|b| {
            cap_found(b, 50110);
        }),
        Vec::<u32>::new()
    );
    assert_eq!(
        met(&|b| {
            cap_found(b, 50113);
        }),
        [3]
    );
    assert_eq!(met(&|b| drop(obj_pkg(b, 50112))), [2]);
    assert_eq!(met(&|b| drop(obj_pkg(b, 50199))), Vec::<u32>::new());
    assert_eq!(met(&|b| drop(al_testkit::text(call(b, "Listed", vec![])))), [1, 2, 3]);
}

/// What `f` answers outside an install session (main's answer there too), and in one: its answer, the assumptions it
/// marks and whether its install footprint touches everything.
fn outside_and_in_install<T>(f: impl Fn(&mut al_testkit::Built) -> T) -> (T, T, Vec<Assumption>, bool) {
    let mut main = built();
    let want = f(&mut main);
    let mut b = built();
    installing(&mut b);
    b.session.install_footprint_start();
    let mut got = None;
    let marks = hits(|| got = Some(f(&mut b)));
    let fp = b.session.install_footprint_take().unwrap();
    (want, got.unwrap(), marks, fp.touches_everything())
}

/// A read whose shape corpus PR 1608 does not measure keeps main's answer and main's footprint (it touches everything)
/// and marks `provider-tables-in-install-unmeasured`, not `allobj-in-install` (owner 2026-11-30: no new refusal).
fn keeps_mains_answer<T: PartialEq + std::fmt::Debug>(f: impl Fn(&mut al_testkit::Built) -> T) {
    let (want, got, marks, everything) = outside_and_in_install(f);
    assert_eq!(got, want);
    assert!(
        marks.contains(&Assumption::ProviderTablesInInstallUnmeasured),
        "{marks:?}"
    );
    assert!(!marks.contains(&Assumption::AllobjInInstall), "{marks:?}");
    assert!(everything);
}

/// The probe filters on Object Type, Object ID and App Package ID only: a filter on Object Name keeps main's answer.
#[test]
fn an_allobj_filter_on_a_column_the_probe_did_not_measure_keeps_mains_answer() {
    keeps_mains_answer(|b| al_testkit::int(call(b, "ByName", vec![Value::Text("AfterT".into())])));
}

/// The probe of the AllObj columns (allobj-in-install) reads the Table and TableData rows of the platform's tables only: a
/// Get of an object of the System app below the platform's ids (no package), and a read whose filters keep a platform row
/// of another type (the unfiltered Count), keep main's answer.
#[test]
fn an_allobj_read_that_keeps_a_platform_row_the_probe_did_not_read_keeps_mains_answer() {
    keeps_mains_answer(|b| obj_pkg(b, 50114));
    keeps_mains_answer(|b| al_testkit::int(call(b, "Total", vec![])));
}

/// What `f` answers in an install session while app 3's install order is not known, with the assumptions it marks and the
/// apps its install footprint meets (`None`: it touches everything).
fn in_a_tie<T>(f: impl Fn(&mut al_testkit::Built) -> T) -> (T, Vec<Assumption>, Option<Vec<u32>>) {
    let mut b = built();
    installing(&mut b);
    b.session.install_footprint_start();
    let mut got = None;
    let marks = hits(|| got = Some(f(&mut b)));
    let fp = b.session.install_footprint_take().unwrap();
    let met = (!fp.touches_everything()).then(|| fp.apps_met.iter().copied().filter(|&a| a != 0).collect());
    (got.unwrap(), marks, met)
}

/// The AllObj columns probe (allobj-in-install): in install code every column of the Table and TableData rows of the
/// platform's tables (AllObj, Company) is the test session's. A read of one is served and meets no app, also in a tie.
#[test]
fn an_allobj_read_of_a_platform_table_row_is_served() {
    let mut main = built();
    let want = (
        obj_pkg(&mut main, 2000000038),
        al_testkit::text(call(&mut main, "NameOf", vec![Value::Integer(2000000038)])),
        cap_found(&mut main, 2000000038),
    );
    let (got, marks, met) = in_a_tie(|b| {
        (
            obj_pkg(b, 2000000038),
            al_testkit::text(call(b, "NameOf", vec![Value::Integer(2000000038)])),
            cap_found(b, 2000000038),
        )
    });
    assert_eq!(got, want);
    assert!(want.1.starts_with("AllObj|"), "{want:?}");
    assert!(marks.contains(&Assumption::AllobjInInstall), "{marks:?}");
    assert!(
        !marks.contains(&Assumption::ProviderTablesInInstallUnmeasured),
        "{marks:?}"
    );
    assert_eq!(met, Some(vec![]));
}

/// The AllObj columns probe (allobj-in-install): in install code every column of a Table or TableData row of the installing
/// app and of an app installed before it is the test session's: a read of one is served and marks only the served entry.
/// A Codeunit row's Object Name is not measured: it has main's value and marks the unmeasured entry next to the served one.
#[test]
fn an_allobj_column_of_a_table_row_is_served_and_of_a_codeunit_row_has_mains_value() {
    let read = |b: &mut al_testkit::Built| {
        (
            al_testkit::text(call(b, "NameOf", vec![Value::Integer(50111)])),
            al_testkit::text(call(b, "CapColumns", vec![Value::Integer(50110)])),
        )
    };
    let mut main = built();
    let want = read(&mut main);
    let want_cu = al_testkit::text(call(&mut main, "CodeunitName", vec![Value::Integer(130450)]));
    let mut b = built();
    b.session.set_apps_not_installed(Some([2].into()));
    b.session.set_installing_app(Some(0));
    let mut got = None;
    let marks = hits(|| got = Some(read(&mut b)));
    assert_eq!(got.unwrap(), want);
    assert!(want.0.starts_with("BeforeT|"), "{want:?}");
    assert!(marks.contains(&Assumption::AllobjInInstall), "{marks:?}");
    assert!(
        !marks.contains(&Assumption::ProviderTablesInInstallUnmeasured),
        "{marks:?}"
    );
    let mut got_cu = String::new();
    let marks = hits(|| got_cu = al_testkit::text(call(&mut b, "CodeunitName", vec![Value::Integer(130450)])));
    assert_eq!((want_cu.as_str(), got_cu.as_str()), ("TR0", "TR0"));
    assert!(
        marks.contains(&Assumption::ProviderTablesInInstallUnmeasured),
        "{marks:?}"
    );
}

/// While the install order of app 3 is not known, the measured columns of a Table row (ModuleOwnsTable's Object Name and
/// App Runtime Package ID) are served, also for app 3's own table, and the read meets only the apps of the rows it keeps.
/// A read that keeps a Codeunit row (columns no probe measured in a tie) gets main's answer: main's value, and the
/// footprint touches everything, as on main.
#[test]
fn in_a_tie_a_table_row_column_is_served_and_a_codeunit_name_gets_mains_answer() {
    let mut main = built();
    let want: Vec<String> = [50111, 50113]
        .iter()
        .map(|&id| al_testkit::text(call(&mut main, "NameOf", vec![Value::Integer(id)])))
        .collect();
    let (got, marks, met) = in_a_tie(|b| {
        [50111, 50113]
            .iter()
            .map(|&id| al_testkit::text(call(b, "NameOf", vec![Value::Integer(id)])))
            .collect::<Vec<_>>()
    });
    assert_eq!(got, want);
    assert!(
        !marks.contains(&Assumption::ProviderTablesInInstallUnmeasured),
        "{marks:?}"
    );
    assert_eq!(met, Some(vec![1, 3]));
    let (got, marks, met) = in_a_tie(|b| al_testkit::text(call(b, "CodeunitName", vec![Value::Integer(130450)])));
    assert_eq!(got, "TR0");
    assert!(
        marks.contains(&Assumption::ProviderTablesInInstallUnmeasured),
        "{marks:?}"
    );
    assert_eq!(met, None);
}

/// Corpus PR 1608 TryCounts: the rows counted per App Package ID are the test session's, in both install orders. A Count
/// returns no row, so no column the probes did not read reaches code: in a tie a Count of a package with Codeunit rows is
/// served and meets only the apps of the rows it keeps.
#[test]
fn in_a_tie_a_count_of_a_package_with_codeunit_rows_is_served() {
    let mut main = built();
    let pkg = obj_pkg(&mut main, 50110);
    let want = count_of_package(&mut main, &pkg);
    let (got, marks, met) = in_a_tie(|b| count_of_package(b, &pkg));
    assert_eq!(got, want);
    assert!(marks.contains(&Assumption::AllobjInInstall), "{marks:?}");
    assert_eq!(met, Some(vec![]));
}

/// The probe measures the absence of an app installed later for its Table, TableData and Codeunit rows only: a Get of its
/// page keeps main's answer.
#[test]
fn an_allobj_read_of_a_page_of_an_app_installed_later_keeps_mains_answer() {
    keeps_mains_answer(|b| al_testkit::boolean(call(b, "PageFound", vec![Value::Integer(50120)])));
}

/// Outside an install session (no installing app) a read of either table keeps main's footprint: it touches everything,
/// and marks neither entry.
#[test]
fn an_allobj_read_outside_an_install_session_keeps_touching_everything() {
    let mut b = built();
    b.session.install_footprint_start();
    let marks = hits(|| {
        cap_found(&mut b, 50110);
    });
    let fp = b.session.install_footprint_take().unwrap();
    assert!(fp.touches_everything());
    assert!(!marks.contains(&Assumption::AllobjInInstall), "{marks:?}");
}
