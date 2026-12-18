//! AL0797 for a name that finds a table whose ObsoleteState is Moved and that has no table of its name in view (al-runner
//! issue 10956; must-not-compile 5523 to 5526 of corpus PR 2377 and the matrix of assumption `moved-table-without-live-app`,
//! measured with the AL compiler on BC 27, 28 and 29).

use super::*;
use crate::workspace::AppKind;

const GUID: &str = "5c6d7e8f-1a2b-4c3d-9e0f-a1b2c3d4e5f8";
const MOVED: &str = "ObsoleteState = Moved; ObsoleteReason = 'Moved to another app.'; ObsoleteTag = '1.0'; \
                     MovedTo = '5c6d7e8f-1a2b-4c3d-9e0f-a1b2c3d4e5f8';";
const AL0797: &str = "AL0797 Table 'Moved Row' is moved. Reason: Moved to another app.. Tag: 1.0.";

fn moved(props: &str) -> String {
    format!(
        "table 50100 \"Moved Row\" {{ {props} fields {{ field(1; Code; Code[20]) {{ }} field(2; Amt; Decimal) {{ }} }} \
         keys {{ key(PK; Code) {{ }} }} }}"
    )
}

fn other() -> String {
    "table 50101 \"Other Row\" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { } } }".into()
}

/// The table of `Source Row` with `field(3; Rel)` holding `props`.
fn source(props: &str) -> String {
    format!(
        "table 50102 \"Source Row\" {{ fields {{ field(1; Id; Integer) {{ }} field(2; Kind; Option) {{ OptionMembers = A,B; }} \
         field(3; Rel; Code[20]) {{ {props} }} }} keys {{ key(PK; Id) {{ }} }} }}"
    )
}

fn relation(text: &str) -> String {
    source(&format!("TableRelation = {text};"))
}

/// The AL0797 diagnostics of the alcodes pass and of the checker for the apps, sorted.
fn al0797(ws: &Workspace) -> Vec<String> {
    let m = crate::members::build(ws);
    let mut v: Vec<String> = check_workspace(ws)
        .into_iter()
        .chain(crate::check::check(ws, &m, &Catalog::load()).diagnostics)
        .filter(|d| d.code == "AL0797")
        .map(|d| format!("{} {}", d.code, d.message))
        .collect();
    v.sort();
    v.dedup();
    v
}

fn got(files: &[&str]) -> Vec<String> {
    al0797(&load(files))
}

fn app(id: &str, deps: &[&str], files: &[String]) -> AppSource {
    AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files: files
            .iter()
            .enumerate()
            .map(|(i, s)| (format!("{id}{i}.al"), s.clone()))
            .collect(),
    }
}

/// `apps` in load order, the last one the workspace app, the others dependencies; `propagate` is what the manifests say.
fn got_apps(apps: Vec<AppSource>, propagate: &[(&str, bool)]) -> Vec<String> {
    let mut kinds = vec![AppKind::Dependency; apps.len()];
    *kinds.last_mut().unwrap() = AppKind::Workspace;
    let mut ws = Workspace::load_apps(apps, kinds, &Default::default());
    ws.set_propagate_dependencies(propagate.iter().map(|&(id, p)| (id.to_string(), p)).collect());
    al0797(&ws)
}

// Corpus PR 2377: 5523 the table, 5525 one branch of a conditional relation, 5526 a field of the table. The `filter`
// condition: a relation `parse` drops whole.
#[test]
fn a_table_field_relation_onto_a_moved_table_is_al0797() {
    for text in [
        "\"Moved Row\"",
        "if (Kind = const(A)) \"Moved Row\" else \"Other Row\"",
        "if (Kind = const(A)) \"Other Row\" else \"Moved Row\"",
        "if (Kind = filter(A|B)) \"Moved Row\" else \"Other Row\"",
        "if (Kind = filter(A|B)) \"Other Row\" else if (Kind = const(B)) \"Moved Row\"",
        "\"Moved Row\".Code",
        "\"Moved Row\".Code where (Code = filter(<>''))",
    ] {
        assert_eq!(got(&[&moved(MOVED), &other(), &relation(text)]), vec![AL0797], "{text}");
    }
}

// Corpus PR 2377, 5524: a field a table extension adds. The compiler: the same for a `modify` block, a page field and a
// page extension field.
#[test]
fn a_relation_in_another_kind_of_object_is_al0797() {
    let ext =
        |members: &str| format!("tableextension 50103 \"Ext\" extends \"Source Row\" {{ fields {{ {members} }} }}");
    let files = [
        ext("field(50103; Rel2; Code[20]) { TableRelation = \"Moved Row\"; }"),
        ext("modify(Rel) { TableRelation = \"Moved Row\"; }"),
        ext("field(50103; Rel2; Integer) { FieldClass = FlowField; CalcFormula = count(\"Moved Row\"); }"),
        "page 50104 \"P\" { PageType = Card; SourceTable = \"Source Row\"; layout { area(Content) { field(Rel; Rec.Rel) { TableRelation = \"Moved Row\"; } } } }".into(),
        "report 50104 \"R\" { requestpage { layout { area(Content) { field(F; Fv) { TableRelation = \"Moved Row\"; } } } } var Fv: Code[20]; }".into(),
        "xmlport 50104 \"X\" { schema { textelement(Root) { } } requestpage { layout { area(Content) { field(F; Fv) { TableRelation = \"Moved Row\"; } } } } var Fv: Code[20]; }".into(),
    ];
    for extra in &files {
        assert_eq!(
            got(&[&moved(MOVED), &other(), &relation("\"Other Row\""), extra]),
            vec![AL0797],
            "{extra}"
        );
    }
}

// FlowFields (calc, exist, lookup, sum), page and report properties, data items, permissions.
#[test]
fn the_other_sites_that_name_a_moved_table_are_al0797() {
    let flow = |f: &str| {
        format!(
            "table 50104 \"C\" {{ fields {{ field(1; Id; Integer) {{ }} field(2; N; Decimal) {{ FieldClass = FlowField; \
             CalcFormula = {f}; }} }} keys {{ key(PK; Id) {{ }} }} }}"
        )
    };
    let files = [
        flow("count(\"Moved Row\")"),
        flow("exist(\"Moved Row\" where (Code = field(Id)))"),
        flow("lookup(\"Moved Row\".Code where (Code = const('A')))"),
        flow("sum(\"Moved Row\".Amt where (Code = const('A')))"),
        "page 50104 \"P\" { PageType = List; SourceTable = \"Moved Row\"; }".into(),
        "codeunit 50104 \"U\" { TableNo = \"Moved Row\"; trigger OnRun() begin end; }".into(),
        "report 50104 \"R\" { dataset { dataitem(D; \"Moved Row\") { column(Code; Code) { } } } }".into(),
        "query 50104 \"Q\" { elements { dataitem(D; \"Moved Row\") { column(Code; Code) { } } } }".into(),
        "xmlport 50104 \"X\" { schema { textelement(Root) { tableelement(E; \"Moved Row\") { fieldelement(C; E.Code) { } } } } }".into(),
        "permissionset 50104 \"S\" { Assignable = true; Permissions = tabledata \"Other Row\" = R, tabledata \"Moved Row\" = RIMD; }".into(),
        "permissionset 50104 \"S\" { Assignable = true; Permissions = table \"Moved Row\" = X; }".into(),
        "codeunit 50104 \"U\" { Permissions = tabledata \"Moved Row\" = R; }".into(),
        "report 50104 \"R\" { Permissions = tabledata \"Moved Row\" = R; }".into(),
        "query 50104 \"Q\" { Permissions = tabledata \"Moved Row\" = R; elements { dataitem(D; \"Other Row\") { column(Code; Code) { } } } }".into(),
    ];
    for extra in &files {
        assert_eq!(
            got(&[&moved(MOVED), &other(), &source(""), extra]),
            vec![AL0797],
            "{extra}"
        );
    }
}

// A Record type of every kind, by name and by id, and `Database::`.
#[test]
fn a_record_type_and_database_of_a_moved_table_are_al0797() {
    let files = [
        "codeunit 50104 \"U\" { procedure P() var R: Record \"Moved Row\"; begin R.Init(); end; }",
        "codeunit 50104 \"U\" { var R: Record \"Moved Row\"; procedure P() begin R.Init(); end; }",
        "codeunit 50104 \"U\" { procedure P(var R: Record \"Moved Row\") begin end; }",
        "codeunit 50104 \"U\" { procedure P() R: Record \"Moved Row\" begin end; }",
        "codeunit 50104 \"U\" { procedure P() var R: Record \"Moved Row\" temporary; begin R.Init(); end; }",
        "codeunit 50104 \"U\" { procedure P() var R: Record 50100; begin R.Init(); end; }",
        "page 50104 \"P\" { PageType = List; SourceTable = 50100; }",
        "report 50104 \"R\" { dataset { dataitem(D; 50100) { } } }",
        "codeunit 50104 \"U\" { TableNo = 50100; trigger OnRun() begin end; }",
        "codeunit 50104 \"U\" { Permissions = tabledata 50100 = R; }",
        "codeunit 50104 \"U\" { procedure P(): Integer begin exit(Database::\"Moved Row\"); end; }",
        "codeunit 50104 \"U\" { [Obsolete('r', '1.0')] procedure P() var R: Record \"Moved Row\"; begin end; }",
        // 5540, 5577 and 5542: an event subscriber's `Database::`, and a report extension's data item.
        "codeunit 50104 \"U\" { [EventSubscriber(ObjectType::Table, Database::\"Moved Row\", OnAfterInsertEvent, '', false, false)] local procedure S() begin end; }",
        "codeunit 50104 \"U\" { [Obsolete('r', '1.0')] [EventSubscriber(ObjectType::Table, Database::\"Moved Row\", OnAfterInsertEvent, '', false, false)] local procedure S() begin end; }",
        "report 50104 \"R\" { dataset { dataitem(Base; Integer) { } } } reportextension 50105 \"RX\" extends \"R\" { dataset { addlast(Base) { dataitem(D; \"Moved Row\") { } } } }",
    ];
    for extra in &files {
        assert_eq!(got(&[&moved(MOVED), &other(), extra]), vec![AL0797], "{extra}");
    }
}

// A name with its namespace compiles at every site but `Database::`; a name found through `using` is a plain name.
#[test]
fn a_qualified_name_is_al0797_only_after_database() {
    let table = format!("namespace Ns; {}", moved(MOVED));
    let user = |body: &str| format!("namespace Other; using Ns; {body}");
    let qualified = [
        "table 50102 \"S\" { fields { field(1; Id; Integer) { TableRelation = Ns.\"Moved Row\"; } } keys { key(PK; Id) { } } }",
        "page 50104 \"P\" { PageType = List; SourceTable = Ns.\"Moved Row\"; }",
        "codeunit 50104 \"U\" { procedure P() var R: Record Ns.\"Moved Row\"; begin end; }",
        "codeunit 50104 \"U\" { Permissions = tabledata Ns.\"Moved Row\" = R; }",
        "report 50104 \"R\" { dataset { dataitem(D; Ns.\"Moved Row\") { } } }",
    ];
    for body in qualified {
        assert!(got(&[&table, &user(body)]).is_empty(), "{body}");
    }
    let message = vec![AL0797.to_string()];
    let subscriber = "codeunit 50104 \"U\" { [EventSubscriber(ObjectType::Table, Database::Ns.\"Moved Row\", OnAfterInsertEvent, '', false, false)] local procedure S() begin end; }";
    assert_eq!(got(&[&table, &user(subscriber)]), message);
    let database = "codeunit 50104 \"U\" { procedure P(): Integer begin exit(Database::Ns.\"Moved Row\"); end; }";
    assert_eq!(got(&[&table, &user(database)]), message);
    let plain = "codeunit 50104 \"U\" { procedure P() var R: Record \"Moved Row\"; begin end; }";
    assert_eq!(got(&[&table, &user(plain)]), message);
}

// Obsolete members: a field or an object with `Pending` or `Removed` still gives AL0797, one that is Moved compiles.
#[test]
fn an_obsolete_member_gives_al0797_unless_it_is_moved() {
    let state = |s: &str| format!("ObsoleteState = {s}; ObsoleteReason = 'r'; ObsoleteTag = '1.0';");
    for s in ["Pending", "Removed"] {
        let field = source(&format!("{} TableRelation = \"Moved Row\";", state(s)));
        assert_eq!(got(&[&moved(MOVED), &field]), vec![AL0797], "field {s}");
        let host = format!(
            "table 50102 \"Source Row\" {{ {} fields {{ field(1; Id; Integer) {{ TableRelation = \"Moved Row\"; }} }} keys {{ key(PK; Id) {{ }} }} }}",
            state(s)
        );
        assert_eq!(got(&[&moved(MOVED), &host]), vec![AL0797], "table {s}");
        let cu = format!(
            "codeunit 50104 \"U\" {{ {} procedure P() var R: Record \"Moved Row\"; begin end; }}",
            state(s)
        );
        assert_eq!(got(&[&moved(MOVED), &cu]), vec![AL0797], "codeunit {s}");
    }
    let moved_to = format!("MovedTo = '{GUID}';");
    let field = source(&format!("{} {moved_to} TableRelation = \"Moved Row\";", state("Moved")));
    assert!(got(&[&moved(MOVED), &field]).is_empty());
    let host = format!(
        "table 50102 \"Source Row\" {{ {MOVED} fields {{ field(1; Id; Integer) {{ TableRelation = \"Moved Row\"; }} }} keys {{ key(PK; Id) {{ }} }} }}"
    );
    assert!(got(&[&moved(MOVED), &host]).is_empty());
}

// The text without a reason or a tag is the compiler's (4136 to 4138 of corpus PR 1939 for the stub, the matrix here).
#[test]
fn the_text_follows_the_reason_and_the_tag() {
    let to = format!("MovedTo = '{GUID}';");
    let rel = relation("\"Moved Row\"");
    let text = |props: &str| got(&[&moved(props), &rel]);
    assert_eq!(
        text(&format!("ObsoleteState = Moved; ObsoleteTag = '1.0'; {to}")),
        vec!["AL0797 Table 'Moved Row' is moved. Tag: 1.0."]
    );
    assert_eq!(
        text(&format!("ObsoleteState = Moved; ObsoleteReason = 'R'; {to}")),
        vec!["AL0797 Table 'Moved Row' is moved. Reason: R."]
    );
    assert_eq!(
        text(&format!("ObsoleteState = Moved; {to}")),
        vec!["AL0797 Table 'Moved Row' is moved. "]
    );
}

// Another state of the table, no `MovedTo`: main's result (the compiler gives another code, or AL0834 with it).
#[test]
fn the_unmeasured_neighbors_give_no_al0797() {
    let rel = relation("\"Moved Row\"");
    for props in [
        "",
        "ObsoleteState = Pending; ObsoleteReason = 'R'; ObsoleteTag = '1.0';",
        "ObsoleteState = Removed; ObsoleteReason = 'R'; ObsoleteTag = '1.0';",
        "ObsoleteState = Moved; ObsoleteReason = 'R'; ObsoleteTag = '1.0';",
    ] {
        assert!(got(&[&moved(props), &other(), &rel]).is_empty(), "{props}");
    }
    assert!(got(&[&moved(MOVED), &other(), &relation("\"Other Row\"")]).is_empty());
    // A `modify` block with `ObsoleteState = Moved` gives AL0797 (5578).
    let ext = format!(
        "tableextension 50103 \"Ext\" extends \"Source Row\" {{ fields {{ modify(Rel) {{ ObsoleteState = Moved; ObsoleteReason = 'r'; ObsoleteTag = '1'; MovedTo = '{GUID}'; TableRelation = \"Moved Row\"; }} }} }}"
    );
    assert_eq!(
        got(&[&moved(MOVED), &other(), &relation("\"Other Row\""), &ext]),
        vec![AL0797]
    );
}

// The visibility of BC (`propagateDependencies`), the table of a dependency, a table of its name in view. Each shape of the
// matrix (`vis/` cases) was the same on BC 27, 28 and 29; `MovedTo` names an app that is not loaded in the first rows.
#[test]
fn the_apps_in_view_decide() {
    let table = |extra: &str| moved(&format!("{MOVED}{extra}"));
    let live = |name: &str, id: u32| {
        format!(
            "table {id} \"{name}\" {{ fields {{ field(1; Code; Code[20]) {{ }} }} keys {{ key(PK; Code) {{ }} }} }}"
        )
    };
    let user = relation("\"Moved Row\"");
    let lib = || app("lib", &[], &[table("")]);
    // Directly named dependency: AL0797. One level down without propagation: the compiler gives AL0185, no AL0797 here.
    assert_eq!(
        got_apps(vec![lib(), app("main", &["lib"], std::slice::from_ref(&user))], &[]),
        vec![AL0797]
    );
    let mid = |deps: &[&str]| app("mid", deps, &["codeunit 50199 \"Mid\" { }".to_string()]);
    let through = |p: bool| {
        got_apps(
            vec![lib(), mid(&["lib"]), app("main", &["mid"], std::slice::from_ref(&user))],
            &[("mid", p), ("lib", false)],
        )
    };
    assert_eq!(through(true), vec![AL0797]);
    assert!(through(false).is_empty());
    // Without the manifest of `mid` the answer is not known.
    assert!(
        got_apps(
            vec![lib(), mid(&["lib"]), app("main", &["mid"], std::slice::from_ref(&user))],
            &[]
        )
        .is_empty()
    );
    // A table of the same name in an app in view: the name finds it, whatever app `MovedTo` names (here `live`'s id, then not).
    let live_app = |name: &str, id: u32| app("live", &[], &[live(name, id)]);
    let both = |live: AppSource, moved_to_live: bool| {
        let lib = if moved_to_live {
            app("lib", &[], &[moved(&MOVED.replace(GUID, "live"))])
        } else {
            lib()
        };
        got_apps(
            vec![live, lib, app("main", &["lib", "live"], std::slice::from_ref(&user))],
            &[("lib", false), ("live", false)],
        )
    };
    for moved_to_live in [true, false] {
        assert!(both(live_app("Moved Row", 50100), moved_to_live).is_empty());
        assert!(both(live_app("Moved Row", 50150), moved_to_live).is_empty());
        // A table of another name with the id of the moved one is no table of its name.
        assert_eq!(both(live_app("Else Row", 50100), moved_to_live), vec![AL0797]);
    }
    // Seen through an app that propagates, and not seen through one that does not.
    let via = |p: bool| {
        got_apps(
            vec![
                live_app("Moved Row", 50100),
                lib(),
                app("mid", &["live"], &["codeunit 50199 \"Mid\" { }".to_string()]),
                app("main", &["lib", "mid"], std::slice::from_ref(&user)),
            ],
            &[("lib", false), ("live", false), ("mid", p)],
        )
    };
    assert!(via(true).is_empty());
    assert_eq!(via(false), vec![AL0797]);
    // A dependency that is not loaded may propagate a table of that name: main's result.
    assert!(
        got_apps(
            vec![lib(), app("main", &["lib", "elsewhere"], std::slice::from_ref(&user))],
            &[("lib", false)]
        )
        .is_empty()
    );
}

// A table id in a relation, a formula or `Database::` is a syntax error on BC (5564 to 5566), in a permission set too (5567):
// main's result, no AL0797.
#[test]
fn an_id_where_the_compiler_has_a_syntax_error_gives_no_al0797() {
    let files = [
        relation("50100"),
        source("FieldClass = FlowField; CalcFormula = count(50100);"),
        "codeunit 50104 \"U\" { procedure P(): Integer begin exit(Database::50100); end; }".into(),
        "codeunit 50104 \"U\" { [EventSubscriber(ObjectType::Table, Database::50100, OnAfterInsertEvent, '', false, false)] local procedure S() begin end; }".into(),
        "permissionset 50104 \"S\" { Assignable = true; Permissions = tabledata 50100 = R; }".into(),
    ];
    for extra in &files {
        assert!(got(&[&moved(MOVED), &other(), extra]).is_empty(), "{extra}");
    }
}
