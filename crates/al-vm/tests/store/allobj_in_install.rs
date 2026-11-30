//! AllObj (2000000038) and AllObjWithCaption (2000000058) read in an app's install session (al-runner issues 9807 and
//! 6924; corpus PR 1608, Y79InstallUnrelated.al AllObjInstall_*), against fixture tables
//! with the platform's ids and field ids. Apps: 0 installs, 1 was installed before it, 2 is installed after it, 3 has no
//! known order to it, 4 is the platform's System app. Every read there is the test session's but for the rows of an app
//! not installed yet (ADR-079 amendment 3, assumption `install-platform-tables-as-session`).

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
codeunit 50103 UnknownC { }
// The AI Test Toolkit's "AIT Test Method Line" shape: a lookup FlowField on the Codeunit row's caption.
table 50115 MethodLine
{
    fields
    {
        field(1; "Codeunit ID"; Integer) { }
        field(2; "Codeunit Name"; Text[249])
        {
            FieldClass = FlowField;
            CalcFormula = lookup(AllObjWithCaption."Object Caption" where("Object Type" = const(Codeunit), "Object ID" = field("Codeunit ID")));
        }
    }
}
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

    procedure CodeunitCaption(Id: Integer): Text
    var
        L: Record MethodLine temporary;
    begin
        L."Codeunit ID" := Id;
        L.CalcFields("Codeunit Name");
        exit(L."Codeunit Name");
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
            "UnknownT" | "UnknownC" => 3,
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
    assert!(marks.contains(&Assumption::InstallPlatformTablesAsSession), "{marks:?}");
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

/// `f` answers as in the test session in an install session while app 3's install order is not known, marks the
/// default, and its footprint meets the apps `met` (ADR-079 amendment 3: every object type, row kind and column).
fn served_as_session<T: PartialEq + std::fmt::Debug>(f: impl Fn(&mut al_testkit::Built) -> T, met: &[u32]) -> T {
    let mut main = built();
    let want = f(&mut main);
    let (got, marks, got_met) = in_a_tie(f);
    assert_eq!(got, want);
    assert!(marks.contains(&Assumption::InstallPlatformTablesAsSession), "{marks:?}");
    assert_eq!(got_met.as_deref(), Some(met));
    got
}

/// Waldo's shape (al-runner issue 6924): the AI Test Toolkit's import validates "Codeunit ID", whose CalcFields of a
/// lookup on AllObjWithCaption reads the Codeunit row's caption. In a tie it is the test session's caption and meets
/// only the app of that codeunit: none for the installing app's own, app 3 for the codeunit of the app of unknown order.
#[test]
fn in_a_tie_a_codeunit_caption_by_calcfields_is_the_test_sessions() {
    let own = served_as_session(
        |b| al_testkit::text(call(b, "CodeunitCaption", vec![Value::Integer(50100)])),
        &[],
    );
    assert_eq!(own, "C");
    served_as_session(
        |b| al_testkit::text(call(b, "CodeunitCaption", vec![Value::Integer(50103)])),
        &[3],
    );
}

/// A filter on a column no probe read (Object Name) is served from the install listing: a table of an app installed
/// before is there, one of an app installed later is not.
#[test]
fn an_allobj_filter_on_another_column_is_served_without_the_apps_installed_later() {
    served_as_session(
        |b| al_testkit::int(call(b, "ByName", vec![Value::Text("BeforeT".into())])),
        &[1],
    );
    let (got, marks, met) = in_a_tie(|b| al_testkit::int(call(b, "ByName", vec![Value::Text("AfterT".into())])));
    assert_eq!((got, met), (0, Some(vec![2])));
    assert!(marks.contains(&Assumption::InstallPlatformTablesAsSession), "{marks:?}");
}

/// A row of the System app below the platform's ids (it has no package, so it meets no app) and the unfiltered Count are
/// served: the Count is the test session's less the rows of the app installed later.
#[test]
fn an_allobj_read_of_any_row_kind_is_served() {
    served_as_session(|b| obj_pkg(b, 50114), &[]);
    let mut main = built();
    let total = al_testkit::int(call(&mut main, "Total", vec![]));
    let pkg = obj_pkg(&mut main, 50112);
    let later: i64 = count_of_package(&mut main, &pkg)
        .split(';')
        .nth(1)
        .unwrap()
        .parse()
        .unwrap();
    let (got, _, met) = in_a_tie(|b| al_testkit::int(call(b, "Total", vec![])));
    assert_eq!(got as i64, total as i64 - later);
    assert_eq!(met, Some(vec![1, 2, 3]));
}

/// The AllObj columns probe (corpus PR 1756): in install code every column of the Table and TableData rows of the
/// platform's tables (AllObj, Company) is the test session's. A read of one is served and meets no app, also in a tie.
#[test]
fn an_allobj_read_of_a_platform_table_row_is_served() {
    let got = served_as_session(
        |b| {
            (
                obj_pkg(b, 2000000038),
                al_testkit::text(call(b, "NameOf", vec![Value::Integer(2000000038)])),
                cap_found(b, 2000000038),
            )
        },
        &[],
    );
    assert!(got.1.starts_with("AllObj|"), "{got:?}");
}

/// Every column of a Table, TableData or Codeunit row is the test session's, also of the app of unknown order, and the
/// read meets only the apps of the rows it keeps.
#[test]
fn in_a_tie_every_column_of_a_row_is_the_test_sessions() {
    let got = served_as_session(
        |b| {
            [50111, 50113]
                .iter()
                .map(|&id| al_testkit::text(call(b, "NameOf", vec![Value::Integer(id)])))
                .collect::<Vec<_>>()
        },
        &[1, 3],
    );
    assert!(got[0].starts_with("BeforeT|"), "{got:?}");
    served_as_session(
        |b| al_testkit::text(call(b, "CapColumns", vec![Value::Integer(50110)])),
        &[],
    );
    let cu = served_as_session(
        |b| al_testkit::text(call(b, "CodeunitName", vec![Value::Integer(130450)])),
        &[1],
    );
    assert_eq!(cu, "TR0");
}

/// Corpus PR 1608 TryCounts: the rows counted per App Package ID are the test session's, in both install orders.
#[test]
fn in_a_tie_a_count_of_a_package_is_served() {
    let mut main = built();
    let pkg = obj_pkg(&mut main, 50110);
    served_as_session(|b| count_of_package(b, &pkg), &[]);
}

/// The rows of an app installed later are not there, whatever their object type (corpus PR 1608 measures the Table,
/// TableData and Codeunit rows; a Page row follows the same rule, ADR-079 amendment 3).
#[test]
fn an_allobj_read_of_a_page_of_an_app_installed_later_finds_no_row() {
    let mut main = built();
    assert!(al_testkit::boolean(call(
        &mut main,
        "PageFound",
        vec![Value::Integer(50120)]
    )));
    let (got, marks, met) = in_a_tie(|b| al_testkit::boolean(call(b, "PageFound", vec![Value::Integer(50120)])));
    assert_eq!((got, met), (false, Some(vec![2])));
    assert!(marks.contains(&Assumption::InstallPlatformTablesAsSession), "{marks:?}");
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
    assert!(
        !marks.contains(&Assumption::InstallPlatformTablesAsSession),
        "{marks:?}"
    );
}
