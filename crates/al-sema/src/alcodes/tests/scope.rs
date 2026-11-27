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

// Issue 7914: with the pair compiled, a name that finds both tables resolves to the dependency's; the stub keeps the live
// table's fields and keys (the pinned shape, MvXbMovedStub.al:13-22), so the program is not flagged.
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
    assert!(!ws.has_unmeasured_moved_table_stub());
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

/// The stub app `a` (depends on `dep`) and the live app `dep`, loaded with `kinds` (stub app first when `stub_first`); the
/// AL codes of the check, whether `moved_table_of_dependency` finds the live table, and whether the program is flagged.
fn moved_pair(
    stub_src: &str,
    dep_kind: crate::workspace::AppKind,
    stub_first: bool,
) -> (Vec<&'static str>, bool, bool) {
    let stub_app = AppSource {
        id: "a".into(),
        name: "a".into(),
        dependencies: vec!["dep".into()],
        files: vec![("f.al".into(), stub_src.to_string())],
    };
    let live_app = AppSource {
        id: "dep".into(),
        name: "dep".into(),
        dependencies: vec![],
        files: vec![("d.al".into(), LIVE.to_string())],
    };
    let ws_kind = crate::workspace::AppKind::Workspace;
    let (apps, kinds) = if stub_first {
        (vec![stub_app, live_app], vec![ws_kind, dep_kind])
    } else {
        (vec![live_app, stub_app], vec![dep_kind, ws_kind])
    };
    let ws = Workspace::load_apps(apps, kinds, &Default::default());
    let stub_i = ws.objects.iter().position(|o| ws.apps[o.app].id == "a").expect("stub");
    let live_i = ws
        .objects
        .iter()
        .position(|o| ws.apps[o.app].id == "dep")
        .expect("live");
    let found = ws.moved_table_of_dependency(stub_i) == Some(live_i);
    let m = crate::members::build(&ws);
    let r = crate::check::check(&ws, &m, &Catalog::load());
    let codes = r
        .diagnostics
        .iter()
        .map(|d| d.code)
        .filter(|c| c.starts_with("AL"))
        .collect();
    (codes, found, ws.has_unmeasured_moved_table_stub())
}

// Corpus al-language-xapp-b/MvXbMovedStub.al:6-23 (the stub) and al-language-xapp-a/MvXaLiveTable.al:6-19 (the live table):
// the `MovedTo` app compiles from source in the same run, the stub keeps the live table's fields and keys. It compiles, the
// name resolves to the live table (al-language/table-objects/moved-tables/MvMovedTableTests.al:18-42), and nothing is flagged.
#[test]
fn moved_stub_of_a_workspace_app_table_with_the_same_fields_compiles() {
    for stub_first in [true, false] {
        let (codes, found, flagged) = moved_pair(
            &stub(MOVED, "Probe Row"),
            crate::workspace::AppKind::Workspace,
            stub_first,
        );
        assert!(codes.is_empty(), "stub first: {stub_first}: {codes:?}");
        assert!(found && !flagged, "stub first: {stub_first}");
    }
}

// The same pair with the `MovedTo` app loaded as a dependency package: the pinned shape (in BC every app compiles against
// the symbols of the apps it depends on), so it is not flagged either.
#[test]
fn moved_stub_of_a_package_table_with_the_same_fields_is_not_flagged() {
    let (codes, found, flagged) = moved_pair(&stub(MOVED, "Probe Row"), crate::workspace::AppKind::Dependency, true);
    assert!(codes.is_empty() && found && !flagged, "{codes:?}");
}

// Neighbor: the stub's fields or keys differ from the live table's (not measured). A package `MovedTo` app keeps main's
// result (compiles, flagged with `moved-table-stub-of-dependency`); a workspace `MovedTo` app keeps main's AL0264.
#[test]
fn moved_stub_with_other_fields_or_keys_keeps_main() {
    let other_field = stub(MOVED, "Probe Row").replace(
        "field(1; Id; Integer) { }",
        "field(1; Id; Integer) { } field(2; N; Code[10]) { }",
    );
    let other_key = stub(MOVED, "Probe Row").replace("Clustered = true;", "");
    for src in [&other_field, &other_key] {
        let (codes, found, flagged) = moved_pair(src, crate::workspace::AppKind::Dependency, true);
        assert!(codes.is_empty() && found && flagged, "{src}: {codes:?}");
        for stub_first in [true, false] {
            let (codes, found, flagged) = moved_pair(src, crate::workspace::AppKind::Workspace, stub_first);
            assert_eq!(codes, vec!["AL0264"], "{src} stub first: {stub_first}");
            assert!(!found && !flagged, "{src} stub first: {stub_first}");
        }
    }
}

/// The workspace's own duplicate diagnostics (AR0001) of the stub app `a` and the live app `dep`, both compiled from source.
fn duplicate_diagnostics(stub_src: &str, stub_first: bool) -> usize {
    let stub_app = AppSource {
        id: "a".into(),
        name: "a".into(),
        dependencies: vec!["dep".into()],
        files: vec![("f.al".into(), stub_src.to_string())],
    };
    let live_app = AppSource {
        id: "dep".into(),
        name: "dep".into(),
        dependencies: vec![],
        files: vec![("d.al".into(), LIVE.to_string())],
    };
    let apps = if stub_first {
        vec![stub_app, live_app]
    } else {
        vec![live_app, stub_app]
    };
    let kinds = vec![crate::workspace::AppKind::Workspace; 2];
    let ws = Workspace::load_apps(apps, kinds, &Default::default());
    ws.diagnostics.iter().filter(|d| d.code == "AR0001").count()
}

// Issue 7914, the golden regeneration (corpus_resolve_deps): the pinned pair (MvXbMovedStub.al:6-23, MvXaLiveTable.al:6-19)
// shares id and name, which the workspace reported as AR0001. The pair compiles in BC (MvMovedTableTests.al:18-42), so the
// workspace does not report it; a stub with other fields keeps main's AL0264 and AR0001.
#[test]
fn the_pinned_moved_pair_is_no_duplicate_of_the_workspace() {
    let other_field = stub(MOVED, "Probe Row").replace(
        "field(1; Id; Integer) { }",
        "field(1; Id; Integer) { } field(2; N; Code[10]) { }",
    );
    for stub_first in [true, false] {
        assert_eq!(
            duplicate_diagnostics(&stub(MOVED, "Probe Row"), stub_first),
            0,
            "stub first: {stub_first}"
        );
        assert_eq!(
            duplicate_diagnostics(&other_field, stub_first),
            2,
            "stub first: {stub_first}"
        );
    }
}
