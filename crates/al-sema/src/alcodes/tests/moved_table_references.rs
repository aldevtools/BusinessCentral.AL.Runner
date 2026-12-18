//! AL0797 for a name that finds a table whose ObsoleteState is Moved and whose MovedTo names no app in view (al-runner issue
//! 10956; must-not-compile 5523 to 5526 of corpus PR 2377, assumption `moved-table-without-live-app`).

use super::*;

const MOVED: &str = "ObsoleteState = Moved; ObsoleteReason = 'Moved to another app.'; ObsoleteTag = '1.0'; \
                     MovedTo = '5c6d7e8f-1a2b-4c3d-9e0f-a1b2c3d4e5f8';";
const AL0797: &str = "AL0797 Table 'Moved Row' is moved. Reason: Moved to another app.. Tag: 1.0.";

fn moved(props: &str) -> String {
    format!(
        "table 50100 \"Moved Row\" {{ {props} fields {{ field(1; Code; Code[20]) {{ }} }} keys {{ key(PK; Code) {{ }} }} }}"
    )
}

fn other() -> String {
    "table 50101 \"Other Row\" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { } } }".into()
}

fn source(relation: &str) -> String {
    format!(
        "table 50102 \"Source Row\" {{ fields {{ field(1; Id; Integer) {{ }} field(2; Kind; Option) {{ OptionMembers = A,B; }} \
         field(3; Rel; Code[20]) {{ TableRelation = {relation}; }} }} keys {{ key(PK; Id) {{ }} }} }}"
    )
}

fn codes(files: &[&str]) -> Vec<String> {
    let ws = load(files);
    check_workspace(&ws)
        .into_iter()
        .filter(|d| d.code == "AL0797")
        .map(|d| format!("{} {}", d.code, d.message))
        .collect()
}

// Corpus PR 2377: 5523 the table, 5525 one branch of a conditional relation, 5526 a field of the table.
#[test]
fn a_table_field_relation_onto_a_moved_table_is_al0797() {
    for relation in [
        "\"Moved Row\"",
        "if (Kind = const(A)) \"Moved Row\" else \"Other Row\"",
        "if (Kind = const(A)) \"Other Row\" else \"Moved Row\"",
        "\"Moved Row\".Code",
    ] {
        assert_eq!(
            codes(&[&moved(MOVED), &other(), &source(relation)]),
            vec![AL0797],
            "{relation}"
        );
    }
}

// Corpus PR 2377, 5524: a field a table extension adds.
#[test]
fn a_table_extension_field_relation_onto_a_moved_table_is_al0797() {
    let ext = "tableextension 50103 \"Ext\" extends \"Source Row\" { fields { field(50103; Rel2; Code[20]) { TableRelation = \"Moved Row\"; } } }";
    assert_eq!(
        codes(&[&moved(MOVED), &source("\"Other Row\""), &other(), ext]),
        vec![AL0797]
    );
}

// The other sites of a table name, measured with a local AL compiler (BC 27.5 and 28.4 symbols; no probe pull request yet).
#[test]
fn the_other_sites_that_name_a_moved_table_are_al0797() {
    let page = "page 50104 \"P\" { PageType = Card; SourceTable = \"Source Row\"; layout { area(Content) { field(Rel; Rec.Rel) { TableRelation = \"Moved Row\"; } } } }";
    let list = "page 50104 \"P\" { PageType = List; SourceTable = \"Moved Row\"; }";
    let modify = "tableextension 50104 \"E\" extends \"Source Row\" { fields { modify(Rel) { TableRelation = \"Moved Row\"; } } }";
    let calc = "table 50104 \"C\" { fields { field(1; Id; Integer) { } field(2; N; Integer) { FieldClass = FlowField; CalcFormula = count(\"Moved Row\"); } } keys { key(PK; Id) { } } }";
    let var = "codeunit 50104 \"U\" { procedure P() var R: Record \"Moved Row\"; begin R.Init(); end; }";
    let param = "codeunit 50104 \"U\" { procedure P(var R: Record \"Moved Row\") begin end; }";
    for extra in [page, list, modify, calc, var, param] {
        assert_eq!(
            codes(&[&moved(MOVED), &source("\"Other Row\""), &other(), extra]),
            vec![AL0797],
            "{extra}"
        );
    }
}

// `Database::` is the checker's (`check/infer.rs`).
#[test]
fn database_of_a_moved_table_is_al0797() {
    let db = "codeunit 50104 \"U\" { procedure P(): Integer begin exit(Database::\"Moved Row\"); end; }";
    let ws = load(&[&moved(MOVED), db]);
    let m = crate::members::build(&ws);
    let got: Vec<String> = crate::check::check(&ws, &m, &Catalog::load())
        .diagnostics
        .iter()
        .filter(|d| d.code == "AL0797")
        .map(|d| format!("{} {}", d.code, d.message))
        .collect();
    assert_eq!(got, vec![AL0797]);
}

// A moved table of a dependency app (measured on 28.4 with the dependency as a package), and the object that is itself
// Moved (the compiler accepts the name there).
#[test]
fn a_moved_table_of_a_dependency_and_a_moved_source() {
    let dep = |moved_to: &str, deps: &[&str]| {
        let app = |id: &str, deps: &[&str], src: String| AppSource {
            id: id.into(),
            name: id.into(),
            dependencies: deps.iter().map(|d| d.to_string()).collect(),
            files: vec![(format!("{id}.al"), src)],
        };
        let props = MOVED.replace("5c6d7e8f-1a2b-4c3d-9e0f-a1b2c3d4e5f8", moved_to);
        let apps = vec![
            app("lib", deps, moved(&props)),
            app("main", &["lib"], source("\"Moved Row\"")),
        ];
        let kinds = vec![
            crate::workspace::AppKind::Dependency,
            crate::workspace::AppKind::Workspace,
        ];
        let ws = Workspace::load_apps(apps, kinds, &Default::default());
        check_workspace(&ws).into_iter().filter(|d| d.code == "AL0797").count()
    };
    assert_eq!(dep("5c6d7e8f-1a2b-4c3d-9e0f-a1b2c3d4e5f8", &[]), 1);
    // The dependency itself depends on the app `MovedTo` names, which the run does not load: the name may find the live table.
    assert_eq!(
        dep(
            "5c6d7e8f-1a2b-4c3d-9e0f-a1b2c3d4e5f8",
            &["5c6d7e8f-1a2b-4c3d-9e0f-a1b2c3d4e5f8"]
        ),
        0
    );
    let moved_source = format!(
        "table 50102 \"Source Row\" {{ {MOVED} fields {{ field(1; Id; Integer) {{ }} field(2; Rel; Code[20]) {{ TableRelation = \"Moved Row\"; }} }} keys {{ key(PK; Id) {{ }} }} }}"
    );
    assert!(codes(&[&moved(MOVED), &moved_source]).is_empty());
}

// Shapes the probe does not measure keep main's result: no AL0797.
#[test]
fn the_unmeasured_neighbors_give_no_al0797() {
    let rel = source("\"Moved Row\"");
    for props in [
        "",
        "ObsoleteState = Pending; ObsoleteReason = 'R'; ObsoleteTag = '1.0';",
        "ObsoleteState = Moved; ObsoleteReason = 'R'; ObsoleteTag = '1.0';",
        "ObsoleteState = Moved; ObsoleteReason = 'R'; ObsoleteTag = '1.0'; MovedTo = 'a';",
        "ObsoleteState = Moved; ObsoleteTag = '1.0'; MovedTo = '5c6d7e8f-1a2b-4c3d-9e0f-a1b2c3d4e5f8';",
    ] {
        assert!(codes(&[&moved(props), &other(), &rel]).is_empty(), "{props}");
    }
    // A relation onto the table that is not moved.
    assert!(codes(&[&moved(MOVED), &other(), &source("\"Other Row\"")]).is_empty());
}
