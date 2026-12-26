//! Name scope across apps and namespaces: a moved table stub of a dependency's table (al-runner issue 7914) and an enum
//! variable named outside its namespace (issue 7921, must-not-compile 0214).
use super::*;

const LIVE: &str =
    "table 50100 \"Probe Row\" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }";

fn stub(props: &str, name: &str) -> String {
    format!(
        "table 50100 \"{name}\" {{ {props} fields {{ field(1; Id; Integer) {{ }} }} keys {{ key(PK; Id) {{ Clustered = true; }} }} }}"
    )
}

const MOVED: &str = "ObsoleteState = Moved; ObsoleteReason = 'Moved'; ObsoleteTag = '1.0'; MovedTo = 'dep';";

// Issue 7914 (the reporter's alc 18.1 repro): the Moved stub of a table its direct dependency declares live compiles.
#[test]
fn al0264_not_reported_for_the_moved_stub_of_a_dependency_table() {
    assert!(codes_with_dependency(&[&stub(MOVED, "Probe Row")], Some(LIVE)).is_empty());
    // MovedTo in other letter case names the same app.
    let upper = MOVED.replace("'dep'", "'DEP'");
    assert!(codes_with_dependency(&[&stub(&upper, "Probe Row")], Some(LIVE)).is_empty());
}

// Neighbors of the issue 7914 pair keep main's AL0264 (must-not-compile 2149-table-id-of-dependency-app.al).
#[test]
fn al0264_kept_for_every_other_shape_of_a_moved_stub() {
    let al0264 = vec!["AL0264".to_string()];
    for (props, name) in [
        // No ObsoleteState, another state, no MovedTo, MovedTo another app, another name.
        ("", "Probe Row"),
        ("ObsoleteState = Pending; MovedTo = 'dep';", "Probe Row"),
        ("ObsoleteState = Removed; MovedTo = 'dep';", "Probe Row"),
        ("ObsoleteState = Moved;", "Probe Row"),
        ("ObsoleteState = Moved; MovedTo = 'other';", "Probe Row"),
        (MOVED, "Other Row"),
    ] {
        assert_eq!(
            codes_with_dependency(&[&stub(props, name)], Some(LIVE)),
            al0264,
            "{props} {name}"
        );
    }
    // The dependency's table is itself obsolete.
    let obsolete = LIVE.replace("{ fields", "{ ObsoleteState = Pending; fields");
    assert_eq!(
        codes_with_dependency(&[&stub(MOVED, "Probe Row")], Some(&obsolete)),
        al0264
    );
    // A codeunit is not a table (the properties are not a codeunit's either: AL0124, AL0169).
    let codeunit = codes_with_dependency(
        &["codeunit 50100 \"Probe C\" { ObsoleteState = Moved; MovedTo = 'dep'; }"],
        Some("codeunit 50100 \"Probe C\" { }"),
    );
    assert!(codeunit.contains(&"AL0264".to_string()), "{}", codeunit.join(","));
}

// Issue 7914: with the pair compiled, a name that finds both tables resolves to the dependency's, and the program carries
// the assumption every test of it is flagged with.
#[test]
fn the_moved_stub_gives_way_to_the_dependency_table() {
    let apps = vec![
        AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec!["dep".into()],
            files: vec![("f.al".into(), stub(MOVED, "Probe Row"))],
        },
        AppSource {
            id: "dep".into(),
            name: "dep".into(),
            dependencies: vec![],
            files: vec![("d.al".into(), LIVE.to_string())],
        },
    ];
    let kinds = vec![
        crate::workspace::AppKind::Workspace,
        crate::workspace::AppKind::Dependency,
    ];
    let ws = Workspace::load_apps(apps, kinds, &Default::default());
    let stub_i = ws.objects.iter().position(|o| o.app == 0).expect("stub");
    let live_i = ws.objects.iter().position(|o| o.app == 1).expect("live");
    assert_eq!(ws.moved_table_of_dependency(stub_i), Some(live_i));
    // A live table loaded as a dependency package is not the pinned pair (both apps compiled from source): it marks.
    assert_eq!(ws.moved_table_stubs_beyond_pin(), [stub_i, live_i]);
    let file = ws.objects[stub_i].file;
    assert!(matches!(
        ws.resolve_ref(file, ObjKind::Table, &["Probe Row".to_string()]),
        crate::workspace::Resolution::Found(i) if i == live_i
    ));
    assert!(matches!(
        ws.resolve_ref(file, ObjKind::Table, &["50100".to_string()]),
        crate::workspace::Resolution::Found(i) if i == live_i
    ));
}

/// The corpus fixture apps of the Moved stub pair, all compiled from source in one run (corpus commit 00450b0a,
/// tests/al-language-xapp-a/MvXaLiveTable.al:6, tests/al-language-xapp-b/MvXbMovedStub.al:6-12): `xa` declares the
/// table live, `xb` depends on `xa` and declares the stub, `main` depends on both and names the table. `stub_first`
/// loads `xb` before `xa`. The diagnostics of every app, with the codes of the workspace load and of the check.
fn source_pair_codes(stub_props: &str, stub_first: bool) -> (Workspace, Vec<String>) {
    let user = "codeunit 50101 \"Probe User\" { procedure P(): Integer var R: Record \"Probe Row\"; begin \
                R.Get(7); exit(Database::\"Probe Row\"); end; }";
    let kinds = [crate::workspace::AppKind::Workspace; 3];
    let (ws, diagnostics) = moved_apps(
        &stub(stub_props, "Probe Row"),
        stub_first,
        &["xa", "xb"],
        user,
        kinds,
        NO_PROPAGATION,
    );
    let mut codes: Vec<String> = diagnostics.iter().map(|d| d.code.to_string()).collect();
    codes.sort();
    (ws, codes)
}

/// `xa` (the live table), `xb` (depends on `xa`, holds `stub_src`) and `main` (depends on `main_deps`, holds `user`),
/// loaded with `kinds` in that order (`xb` first when `stub_first`), with `propagate` the apps whose
/// `propagateDependencies` the caller knows. The workspace and the diagnostics of the load and of the check.
fn moved_apps(
    stub_src: &str,
    stub_first: bool,
    main_deps: &[&str],
    user: &str,
    kinds: [crate::workspace::AppKind; 3],
    propagate: &[(&str, bool)],
) -> (Workspace, Vec<crate::workspace::Diagnostic>) {
    let app = |id: &str, deps: &[&str], src: String| AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files: vec![(format!("{id}.al"), src)],
    };
    let live = app("xa", &[], LIVE.to_string());
    let stub_app = app("xb", &["xa"], stub_src.to_string());
    let (mut apps, mut kinds) = (vec![live, stub_app], kinds.to_vec());
    if stub_first {
        apps.swap(0, 1);
        kinds.swap(0, 1);
    }
    apps.push(app("main", main_deps, user.to_string()));
    let mut ws = Workspace::load_apps(apps, kinds, &Default::default());
    ws.set_propagate_dependencies(propagate.iter().map(|&(id, p)| (id.to_string(), p)).collect());
    let m = crate::members::build(&ws);
    let r = crate::check::check(&ws, &m, &Catalog::load());
    let diagnostics = ws.diagnostics.iter().chain(&r.diagnostics).cloned().collect();
    (ws, diagnostics)
}

/// The messages (`CODE text`) of the shapes of corpus PR 1939 (MvXbShapeStubs.al, must-not-compile 4120 to 4123): the
/// stub of `xb` with `extra` (a field or a trigger), and `main` on `main_deps` with the members `vars`, `BODY` in them
/// replaced by `body`. `package` loads `xa` as a dependency package. No app propagates its dependencies.
fn moved_shape_messages(extra: &str, main_deps: &[&str], vars: &str, body: &str, package: bool) -> Vec<String> {
    moved_shape_messages_propagating(extra, main_deps, vars, body, package, NO_PROPAGATION)
}

/// Every app of [`moved_apps`] with `propagateDependencies: false`, as the corpus fixtures A and B (corpus PR 1939).
const NO_PROPAGATION: &[(&str, bool)] = &[("xa", false), ("xb", false), ("main", false)];

/// [`moved_shape_messages`] with `propagate` given to [`moved_apps`].
fn moved_shape_messages_propagating(
    extra: &str,
    main_deps: &[&str],
    vars: &str,
    body: &str,
    package: bool,
    propagate: &[(&str, bool)],
) -> Vec<String> {
    use crate::workspace::AppKind;
    let (field, trigger) = if extra.starts_with("trigger") {
        ("", extra)
    } else {
        (extra, "")
    };
    let stub_src = format!(
        "table 50100 \"Probe Row\" {{ {SHAPE_MOVED} fields {{ field(1; Id; Integer) {{ }} {field} }} keys {{ key(PK; Id) {{ }} }} {trigger} }}"
    );
    let user = format!("codeunit 50101 \"Probe User\" {{ {vars} }}").replace("BODY", body);
    let xa = if package {
        AppKind::Dependency
    } else {
        AppKind::Workspace
    };
    let kinds = [xa, AppKind::Workspace, AppKind::Workspace];
    let (_, diagnostics) = moved_apps(&stub_src, false, main_deps, &user, kinds, propagate);
    diagnostics
        .iter()
        .map(|d| format!("{} {}", d.code, d.message))
        .collect()
}

/// The stub properties of corpus PR 1939's fixture B (MvXbShapeStubs.al:10-13), with `xa` for fixture A's app id.
const SHAPE_MOVED: &str =
    "ObsoleteState = Moved; ObsoleteReason = 'Moved to AL Language XApp A'; ObsoleteTag = '1.0'; MovedTo = 'xa';";

const AL0797: &str = "AL0797 Table 'Probe Row' is moved. Reason: Moved to AL Language XApp A. Tag: 1.0.";

// Corpus PR 1939, measured on BC 27, 28 and 29: an app that depends on the stub's app and not on the live table's app
// cannot name the table: a local Record variable (must-not-compile 4120), `Database::` (4121), a stub with its own
// OnInsert (4122), a global variable (4124), a parameter (4125), a trigger's variable (4126), a temporary variable (4127),
// a named return value (4128), an id (4129). With the live app as a package, the same.
#[test]
fn al0797_for_a_moved_stub_named_from_an_app_that_sees_only_the_stub() {
    let record = "procedure P() var R: Record \"Probe Row\"; begin BODY end;";
    let trigger = "trigger OnInsert() begin Id := 1; end;";
    let shapes = [
        ("", record, "R.Id := 1;"),
        (
            "",
            "procedure P(): Integer begin BODY end;",
            "exit(Database::\"Probe Row\");",
        ),
        (trigger, record, "R.Id := 1;"),
        (
            "",
            "var G: Record \"Probe Row\"; procedure P() begin BODY end;",
            "G.Id := 1;",
        ),
        (
            "",
            "procedure P(var R: Record \"Probe Row\") begin BODY end;",
            "R.Id := 1;",
        ),
        (
            "",
            "trigger OnRun() var R: Record \"Probe Row\"; begin BODY end;",
            "R.Id := 1;",
        ),
        (
            "",
            "procedure P() var R: Record \"Probe Row\" temporary; begin BODY end;",
            "R.Id := 1;",
        ),
        (
            "",
            "procedure P() R: Record \"Probe Row\" begin BODY end;",
            "R.Id := 1;",
        ),
        ("", "procedure P() var R: Record 50100; begin BODY end;", "R.Id := 1;"),
    ];
    for package in [false, true] {
        for (extra, vars, body) in shapes {
            assert_eq!(
                moved_shape_messages(extra, &["xb"], vars, body, package),
                vec![AL0797],
                "{vars}"
            );
        }
    }
}

// Corpus PR 1939, must-not-compile 4136 to 4138: a stub without ObsoleteReason, ObsoleteTag or both leaves that part out
// of the text; without both the text ends in a space.
#[test]
fn al0797_text_without_obsolete_reason_or_tag() {
    let record = "procedure P() var R: Record \"Probe Row\"; begin BODY end;";
    for (props, text) in [
        ("ObsoleteTag = '1.0';", "Table 'Probe Row' is moved. Tag: 1.0."),
        ("ObsoleteReason = 'R';", "Table 'Probe Row' is moved. Reason: R."),
        ("", "Table 'Probe Row' is moved. "),
    ] {
        let stub_src = format!(
            "table 50100 \"Probe Row\" {{ ObsoleteState = Moved; {props} MovedTo = 'xa'; fields {{ field(1; Id; Integer) {{ }} }} keys {{ key(PK; Id) {{ }} }} }}"
        );
        let user = format!("codeunit 50101 \"Probe User\" {{ {record} }}").replace("BODY", "R.Id := 1;");
        let kinds = [crate::workspace::AppKind::Workspace; 3];
        let (_, diagnostics) = moved_apps(&stub_src, false, &["xb"], &user, kinds, NO_PROPAGATION);
        let got: Vec<String> = diagnostics
            .iter()
            .map(|d| format!("{} {}", d.code, d.message))
            .collect();
        assert_eq!(got, vec![format!("AL0797 {text}")], "{props}");
    }
}

// Corpus PR 1939, must-not-compile 4140 to 4143: an app that sees the live table's app through a dependency with
// `propagateDependencies: true` names the live table, no AL0797. Where the runner did not read a manifest on the way
// (a dependency package), the answer is not known: main's result, no AL0797.
#[test]
fn no_al0797_when_the_live_app_is_seen_through_a_propagating_dependency_or_not_known() {
    let record = "procedure P() var R: Record \"Probe Row\"; begin BODY end;";
    let propagating: &[(&str, bool)] = &[("xa", false), ("xb", true), ("main", false)];
    let unknown: &[(&str, bool)] = &[("xa", false), ("main", false)];
    for propagate in [propagating, unknown] {
        for package in [false, true] {
            let got = moved_shape_messages_propagating("", &["xb"], record, "R.Id := 1;", package, propagate);
            assert!(got.is_empty(), "{propagate:?}: {got:?}");
        }
    }
}

// Corpus PR 1939 (must-not-compile 4123, MvMovedStubShapes.al:42): an app on both apps names the live table, so a field
// only the stub declares does not exist.
#[test]
fn al0132_for_a_field_only_the_moved_stub_declares() {
    let record = "procedure P() var R: Record \"Probe Row\"; begin BODY end;";
    let mut got = moved_shape_messages(
        "field(3; Extra; Integer) { }",
        &["xa", "xb"],
        record,
        "R.Extra := 1;",
        false,
    );
    // The runner's own AR1002 says the same; the case judges the AL codes.
    got.retain(|m| m.starts_with("AL"));
    assert_eq!(
        got,
        vec!["AL0132 'Record \"Probe Row\"' does not contain a definition for 'Extra'".to_string()]
    );
}

// Neighbors of the corpus PR 1939 cells: the app on both apps (the pinned control) and the app on the live app only
// compile; RecordRef.Open by id from the stub-only app compiles (must-not-compile 4135); `Database::` by id is not
// measured and keeps main's result (it compiles).
#[test]
fn al0797_not_reported_outside_the_measured_shapes() {
    let record = "procedure P() var R: Record \"Probe Row\"; begin BODY end;";
    for deps in [&["xa", "xb"][..], &["xa"]] {
        assert!(
            moved_shape_messages("", deps, record, "R.Id := 1;", false).is_empty(),
            "{deps:?}"
        );
    }
    for (vars, body) in [
        ("procedure P() var R: RecordRef; begin BODY end;", "R.Open(50100);"),
        ("procedure P(): Integer begin BODY end;", "exit(Database::50100);"),
    ] {
        let got = moved_shape_messages("", &["xb"], vars, body, false);
        assert!(!got.iter().any(|m| m.starts_with("AL0797")), "{vars}: {got:?}");
    }
}

// Corpus commit 00450b0a (probe of assumption `moved-table-stub-of-dependency`, corpus PR 1363): the stub app compiles
// against the live app, so a run that compiles both from source compiles the pair, and the app that depends on both
// names one table (tests/al-language/table-objects/moved-tables/MvMovedTableTests.al:19, :29-30).
#[test]
fn the_moved_stub_compiles_when_both_apps_are_compiled_from_source() {
    let moved = MOVED.replace("'dep'", "'xa'");
    for stub_first in [false, true] {
        let (ws, codes) = source_pair_codes(&moved, stub_first);
        assert!(codes.is_empty(), "stub first {stub_first}: {}", codes.join(","));
        let live_i = ws.objects.iter().position(|o| ws.apps[o.app].id == "xa").expect("live");
        let stub_i = ws.objects.iter().position(|o| ws.apps[o.app].id == "xb").expect("stub");
        assert_eq!(ws.moved_table_of_dependency(stub_i), Some(live_i));
        let user = ws
            .objects
            .iter()
            .position(|o| ws.apps[o.app].id == "main")
            .expect("user");
        let file = ws.objects[user].file;
        for name in ["Probe Row", "50100"] {
            assert!(matches!(
                ws.resolve_ref(file, ObjKind::Table, &[name.to_string()]),
                crate::workspace::Resolution::Found(i) if i == live_i
            ));
        }
    }
}

// A live duplicate in the dependent app does not compile (must-not-compile 2149-table-id-of-dependency-app.al:1); nor does
// a stub of another obsolete state, or one whose MovedTo names no app it depends on.
#[test]
fn a_duplicate_compiled_from_source_that_is_not_the_moved_stub_keeps_its_errors() {
    for props in [
        "",
        "ObsoleteState = Pending; MovedTo = 'xa';",
        "ObsoleteState = Moved; MovedTo = 'main';",
    ] {
        for stub_first in [false, true] {
            let (_, codes) = source_pair_codes(props, stub_first);
            assert!(codes.contains(&"AL0264".to_string()), "{props}: {}", codes.join(","));
            assert!(codes.contains(&"AR0001".to_string()), "{props}: {}", codes.join(","));
        }
    }
}

const KIND: &str =
    "namespace Acme.Kinds; enum 50100 \"Widget Kind\" { Extensible = true; value(0; A) { } value(1; B) { } }";

fn user(head: &str, var: &str) -> String {
    format!(
        "{head} codeunit 50101 \"Widget User\" {{ procedure UnqDecl(): Integer var K: {var}; begin exit(K.AsInteger()); end; }}"
    )
}

// Issue 7921 (the reporter's alc 18.1 repro): an enum of another namespace of the same app named by its plain name in a
// procedure variable, without a using, is AL0185 `Enum 'Widget Kind' is missing`.
#[test]
fn al0185_enum_of_another_namespace_without_its_using() {
    assert_eq!(
        messages_with_platform(&[KIND, &user("namespace Acme.Logic;", "Enum \"Widget Kind\"")], ""),
        vec!["AL0185 Enum 'Widget Kind' is missing".to_string()]
    );
    // The reporter's controls: with the using, and named qualified, it compiles.
    for (head, var) in [
        ("namespace Acme.Logic; using Acme.Kinds;", "Enum \"Widget Kind\""),
        ("namespace Acme.Logic;", "Enum Acme.Kinds.\"Widget Kind\""),
        ("namespace Acme.Kinds;", "Enum \"Widget Kind\""),
    ] {
        assert!(
            codes_with_platform(&[KIND, &user(head, var)], "").is_empty(),
            "{head} {var}"
        );
    }
}

// Neighbors of the issue 7921 shape that no measurement covers keep main's result (they compile).
#[test]
fn al0185_enum_not_judged_outside_the_measured_shapes() {
    let global = "namespace Acme.Logic; codeunit 50101 \"Widget User\" { var K: Enum \"Widget Kind\"; procedure F(): Integer begin exit(K.AsInteger()); end; }";
    let param = "namespace Acme.Logic; codeunit 50101 \"Widget User\" { procedure F(K: Enum \"Widget Kind\"): Integer begin exit(K.AsInteger()); end; }";
    let trigger = "namespace Acme.Logic; codeunit 50101 \"Widget User\" { trigger OnRun() var K: Enum \"Widget Kind\"; begin end; }";
    let no_ns = user("", "Enum \"Widget Kind\"");
    let child = user("namespace Acme.Kinds.Sub;", "Enum \"Widget Kind\"");
    let parent = user("namespace Acme;", "Enum \"Widget Kind\"");
    // A namespace that shares no parent with the enum's (the reporter's two namespaces share `Acme`).
    let apart = user("namespace Other.Logic;", "Enum \"Widget Kind\"");
    let top = user("namespace Logic;", "Enum \"Widget Kind\"");
    for src in [global, param, trigger, &no_ns, &child, &parent, &apart, &top] {
        assert!(codes_with_platform(&[KIND, src], "").is_empty(), "{src}");
    }
    // Two enums of that name in two other namespaces of the app.
    let second = KIND.replace("Acme.Kinds", "Acme.Sorts").replace("50100", "50102");
    let src = user("namespace Acme.Logic;", "Enum \"Widget Kind\"");
    assert!(codes_with_platform(&[KIND, &second, &src], "").is_empty());
    // An enum of a dependency app in another namespace is not judged.
    assert!(codes_with_dependency(&[&user("namespace Acme.Logic;", "Enum \"Widget Kind\"")], Some(KIND)).is_empty());
}

// must-not-compile 0214-unknown-enum-type.al:7: a procedure variable of an enum type no app declares.
#[test]
fn al0185_variable_of_an_unknown_enum_type() {
    let src = "codeunit 50019 \"MNC C214\" { procedure Run1() var E: Enum \"MNC No Such Enum\"; begin end; }";
    assert_eq!(
        messages_with_platform(&[src], ""),
        vec!["AL0185 Enum 'MNC No Such Enum' is missing".to_string()]
    );
    // Without the platform app loaded the name may exist there: not judged.
    assert!(codes(&[src]).is_empty());
}

/// The messages (`CODE text`) of `main`, which depends on `z` only; `z` depends on `xb` (the stub of corpus PR 1939's
/// shapes) and holds no object; `xb` depends on `xa` (the live table). `propagate` lists the apps whose
/// `propagateDependencies` the caller knows.
fn messages_through_z(vars: &str, body: &str, propagate: &[(&str, bool)]) -> Vec<String> {
    use crate::workspace::AppKind;
    let app = |id: &str, deps: &[&str], src: String| AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files: vec![(format!("{id}.al"), src)],
    };
    let stub_src = format!(
        "table 50100 \"Probe Row\" {{ {SHAPE_MOVED} fields {{ field(1; Id; Integer) {{ }} }} keys {{ key(PK; Id) {{ }} }} }}"
    );
    let user = format!("codeunit 50101 \"Probe User\" {{ {vars} }}").replace("BODY", body);
    let apps = vec![
        app("xa", &[], LIVE.to_string()),
        app("xb", &["xa"], stub_src),
        app("z", &["xb"], String::new()),
        app("main", &["z"], user),
    ];
    let mut ws = Workspace::load_apps(apps, vec![AppKind::Workspace; 4], &Default::default());
    ws.set_propagate_dependencies(propagate.iter().map(|&(id, p)| (id.to_string(), p)).collect());
    let m = crate::members::build(&ws);
    let r = crate::check::check(&ws, &m, &Catalog::load());
    ws.diagnostics
        .iter()
        .chain(&r.diagnostics)
        .filter(|d| d.code.starts_with("AL"))
        .map(|d| format!("{} {}", d.code, d.message))
        .collect()
}

// Corpus PR 1939, must-not-compile 4144 and 4145: an app on fixture V only, where V depends on fixture B with
// `propagateDependencies: true` and B does not propagate A, sees the stub and not the live table: AL0797 for a Record by
// name and for `Database::` by name. When `z` does not propagate (the app does not see the stub on BC) or its manifest
// was not read, main's result: no AL0797.
#[test]
fn al0797_when_the_stub_app_is_seen_through_a_propagating_dependency() {
    let shapes = [
        (
            "procedure P() var R: Record \"Probe Row\"; begin BODY end;",
            "R.Id := 1;",
        ),
        (
            "procedure P(): Integer begin BODY end;",
            "exit(Database::\"Probe Row\");",
        ),
    ];
    let through_z: &[(&str, bool)] = &[("xa", false), ("xb", false), ("z", true), ("main", false)];
    for (vars, body) in shapes {
        assert_eq!(
            messages_through_z(vars, body, through_z),
            vec![AL0797.to_string()],
            "{vars}"
        );
    }
    let z_closed: &[(&str, bool)] = &[("xa", false), ("xb", false), ("z", false), ("main", false)];
    let z_unknown: &[(&str, bool)] = &[("xa", false), ("xb", false), ("main", false)];
    for propagate in [z_closed, z_unknown] {
        for (vars, body) in shapes {
            let got = messages_through_z(vars, body, propagate);
            assert!(
                !got.iter().any(|m| m.starts_with("AL0797")),
                "{propagate:?} {vars}: {got:?}"
            );
        }
    }
}

// Corpus PR 1939, must-not-compile 4139 and 4133: from an app that sees the stub's app and not the live table's app, the
// name binds the stub, so a member only the stub declares is known: AL0797 alone for the plain name (4139), no AL0132.
// From an app on both apps the name binds the live table (4123: AL0132).
#[test]
fn a_name_from_a_stub_only_app_binds_the_stub() {
    let record = "procedure P() var R: Record \"Probe Row\"; begin BODY end;";
    let mut got = moved_shape_messages("field(3; Extra; Integer) { }", &["xb"], record, "R.Extra := 1;", false);
    got.retain(|m| m.starts_with("AL"));
    assert_eq!(got, vec![AL0797.to_string()]);
}
