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
    // A relation in a `modify` block with `ObsoleteState = Moved` gives AL0797 (5578; it hides the AL0246 of the state).
    let ext = format!(
        "tableextension 50103 \"Ext\" extends \"Source Row\" {{ fields {{ modify(Rel) {{ ObsoleteState = Moved; ObsoleteReason = 'r'; ObsoleteTag = '1'; MovedTo = '{GUID}'; TableRelation = \"Moved Row\"; }} }} }}"
    );
    assert_eq!(
        got(&[&moved(MOVED), &other(), &relation("\"Other Row\""), &ext]),
        vec![AL0797]
    );
}

// A table of the name in view is found by the fold name resolution uses (Unicode lower case), not by ASCII case alone: the
// Moved `Über Row` of `lib` and the table `über Row` of `live` are one name, so the name finds `live`'s table.
#[test]
fn the_table_of_a_name_in_view_is_found_with_the_fold_of_name_resolution() {
    let lib = app("lib", &[], &[moved(MOVED).replace("Moved Row", "Über Row")]);
    let live = |name: &str| {
        app(
            "live",
            &[],
            &[format!(
                "table 50150 \"{name}\" {{ fields {{ field(1; Code; Code[20]) {{ }} }} keys {{ key(PK; Code) {{ }} }} }}"
            )],
        )
    };
    let user = relation("\"über Row\"");
    let run = |live: AppSource| {
        got_apps(
            vec![
                live,
                lib.clone(),
                app("main", &["lib", "live"], std::slice::from_ref(&user)),
            ],
            &[("lib", false), ("live", false)],
        )
    };
    assert!(run(live("über Row")).is_empty());
    assert_eq!(run(live("Else Row")), vec![AL0797.replace("Moved Row", "Über Row")]);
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

const OBSOLETE: &str = "ObsoleteState = {S}; ObsoleteReason = 'r'; ObsoleteTag = '1.0';";

/// The holder's `ObsoleteState` as a property list: `None` for no state.
fn state(s: Option<&str>) -> String {
    match s {
        None => String::new(),
        Some("Moved") => format!("{} MovedTo = '{GUID}';", OBSOLETE.replace("{S}", "Moved")),
        Some(s) => OBSOLETE.replace("{S}", s),
    }
}

const RECORD: &str = "var R: Record \"Moved Row\"; begin R.Init(); end;";
const DATABASE: &str = "var I: Integer; begin I := Database::\"Moved Row\"; end;";

// Matrix `r4/` (corpus 5586 to 5603, same on BC 27, 28 and 29): a Record variable, and a relation, compile when the table or
// the field that holds them is Moved; `Database::` in a field's trigger when that field is Moved, and in a table's own trigger
// or procedure when the table is Moved. Every other state of the holder gives AL0797.
#[test]
fn a_name_in_a_trigger_follows_the_state_of_the_member_that_holds_it() {
    let holder = |host: Option<&str>, field: Option<&str>, trigger: &str| {
        format!(
            "table 50102 \"Host\" {{ {} fields {{ field(1; Id; Integer) {{ }} field(2; X; Code[20]) {{ {} trigger OnValidate() {trigger} }} }} \
             keys {{ key(PK; Id) {{ }} }} }}",
            state(host),
            state(field)
        )
    };
    let states = [None, Some("Pending"), Some("Removed"), Some("Moved")];
    for host in states {
        for field in states {
            let is_moved = |s: Option<&str>| s == Some("Moved");
            // A field cannot be Pending or Removed in a Moved table's key; X is no key field.
            let var_compiles = is_moved(host) || is_moved(field);
            let db_compiles = is_moved(field);
            for (trigger, compiles) in [(RECORD, var_compiles), (DATABASE, db_compiles)] {
                let got = got(&[&moved(MOVED), &holder(host, field, trigger)]);
                let want = if compiles { vec![] } else { vec![AL0797.to_string()] };
                assert_eq!(got, want, "host {host:?} field {field:?} {trigger}");
            }
        }
    }
    // The table's own trigger and procedure, and the variable sections: the table decides.
    for host in states {
        let body = |b: &str| {
            format!(
                "table 50102 \"Host\" {{ {} fields {{ field(1; Id; Integer) {{ }} }} keys {{ key(PK; Id) {{ }} }} \
                 trigger OnInsert() {b} procedure Q() {b} procedure Q2(P: Record \"Moved Row\") R: Record \"Moved Row\" begin end; \
                 var Global: Record \"Moved Row\"; }}",
                state(host)
            )
        };
        let want = if host == Some("Moved") {
            vec![]
        } else {
            vec![AL0797.to_string()]
        };
        for b in [RECORD, DATABASE] {
            assert_eq!(got(&[&moved(MOVED), &body(b)]), want, "host {host:?} {b}");
        }
    }
}

// The same holders in a table extension (the new fields; a `modify` block holds no state, its base field's decides: `a_modify_block_follows_the_state_of_its_base_field`) and on a page
// (a control and an action with `Pending` or no state; a page cannot be Moved).
#[test]
fn a_name_in_a_trigger_of_an_extension_or_a_page_is_al0797() {
    let base = "table 50102 \"Host\" { fields { field(1; Id; Integer) { } field(2; X; Code[20]) { } } keys { key(PK; Id) { } } }";
    for trigger in [RECORD, DATABASE] {
        let ext = |member: &str| format!("tableextension 50103 \"Ext\" extends \"Host\" {{ fields {{ {member} }} }}");
        let page = |member: &str| format!("page 50104 \"P\" {{ PageType = Card; SourceTable = \"Host\"; {member} }}");
        let field = |s: Option<&str>| {
            format!(
                "layout {{ area(Content) {{ field(X; Rec.X) {{ {} trigger OnValidate() {trigger} }} }} }}",
                state(s)
            )
        };
        let wants_al0797 = [
            ext(&format!(
                "field(50103; Y; Code[20]) {{ trigger OnValidate() {trigger} }}"
            )),
            ext(&format!(
                "field(50103; Y; Code[20]) {{ {} trigger OnValidate() {trigger} }}",
                state(Some("Pending"))
            )),
            ext(&format!("modify(X) {{ trigger OnAfterValidate() {trigger} }}")),
            page(&field(None)),
            page(&field(Some("Pending"))),
            page(&format!(
                "actions {{ area(Processing) {{ action(A) {{ trigger OnAction() {trigger} }} }} }}"
            )),
            page(&format!("trigger OnOpenPage() {trigger}")),
            format!("codeunit 50105 \"U\" {{ trigger OnRun() {trigger} }}"),
            format!("report 50105 \"R\" {{ trigger OnPreReport() {trigger} }}"),
        ];
        for extra in &wants_al0797 {
            assert_eq!(got(&[&moved(MOVED), base, extra]), vec![AL0797], "{extra}");
        }
        // A new field of a table extension that is Moved compiles.
        let moved_field = ext(&format!(
            "field(50103; Y; Code[20]) {{ {} trigger OnValidate() {trigger} }}",
            state(Some("Moved"))
        ));
        assert!(got(&[&moved(MOVED), base, &moved_field]).is_empty(), "{trigger}");
    }
}

// Corpus 5604 to 5611 (and 0005 of the matrix `site/perm-*`): `Permissions` of a table, page, XmlPort, query, codeunit and
// report names the table by name and by id (AL0797); a permission set by name only, and its `table` entries; a table extension,
// a page extension and a report extension cannot hold the property (AL0246, AL0124), a codeunit's `table` entry is a syntax error.
#[test]
fn permissions_are_judged_in_the_object_kinds_that_compile_them() {
    let entries = ["tabledata \"Moved Row\" = R", "tabledata 50100 = R"];
    for entry in entries {
        let by_id = entry.contains("50100");
        let kinds = [
            format!(
                "table 50104 \"T\" {{ Permissions = {entry}; fields {{ field(1; Id; Integer) {{ }} }} keys {{ key(PK; Id) {{ }} }} }}"
            ),
            format!("page 50104 \"P\" {{ PageType = Card; Permissions = {entry}; }}"),
            format!("xmlport 50104 \"X\" {{ Permissions = {entry}; schema {{ textelement(Root) {{ }} }} }}"),
            format!(
                "query 50104 \"Q\" {{ Permissions = {entry}; elements {{ dataitem(D; \"Other Row\") {{ column(Code; Code) {{ }} }} }} }}"
            ),
            format!("codeunit 50104 \"U\" {{ Permissions = {entry}; }}"),
            format!("report 50104 \"R\" {{ Permissions = {entry}; }}"),
        ];
        for extra in &kinds {
            assert_eq!(got(&[&moved(MOVED), &other(), extra]), vec![AL0797], "{extra}");
        }
        let set = format!("permissionset 50104 \"S\" {{ Assignable = true; Permissions = {entry}; }}");
        let want = if by_id { vec![] } else { vec![AL0797.to_string()] };
        assert_eq!(got(&[&moved(MOVED), &other(), &set]), want, "{set}");
        let not_compiled = [
            format!("tableextension 50104 \"E\" extends \"Other Row\" {{ Permissions = {entry}; }}"),
            format!(
                "page 50104 \"P\" {{ PageType = Card; }} pageextension 50105 \"E\" extends \"P\" {{ Permissions = {entry}; }}"
            ),
            format!("report 50104 \"R\" {{ }} reportextension 50105 \"E\" extends \"R\" {{ Permissions = {entry}; }}"),
        ];
        for extra in &not_compiled {
            assert!(got(&[&moved(MOVED), &other(), extra]).is_empty(), "{extra}");
        }
    }
    // The `table` entry is a permission set's: in a codeunit it is a syntax error.
    let table_entry = "codeunit 50104 \"U\" { Permissions = table \"Moved Row\" = X; }";
    assert!(got(&[&moved(MOVED), &other(), table_entry]).is_empty());
}

// An app that lists the `Application` aggregate, which is never loaded, hides nothing once Base Application is seen: the
// same missing-dependency rule as `has_unloaded_dependency` for the apps on the way (`sees_on_bc`). `live` is an app that
// `main` does not see, with a table of the name; Base Application's manifest says nothing on `propagateDependencies`.
#[test]
fn the_unloaded_aggregate_hides_nothing_once_base_application_is_seen() {
    use crate::workspace::{APPLICATION_AGGREGATE_APP_ID, BASE_APPLICATION_APP_ID};
    let user = relation("\"Moved Row\"");
    let live = "table 50150 \"Moved Row\" { fields { field(1; Code; Code[20]) { } } keys { key(PK; Code) { } } }";
    let apps = |deps: &[&str]| {
        vec![
            app(
                BASE_APPLICATION_APP_ID,
                &[APPLICATION_AGGREGATE_APP_ID],
                &["codeunit 50199 \"Base\" { }".to_string()],
            ),
            app("lib", &[], &[moved(MOVED)]),
            app("live", &[], &[live.to_string()]),
            app("main", deps, std::slice::from_ref(&user)),
        ]
    };
    assert_eq!(
        got_apps(apps(&["lib", BASE_APPLICATION_APP_ID]), &[("lib", false)]),
        vec![AL0797]
    );
    // An app on the way that lists an id nobody loaded may declare the table.
    let mut missing = apps(&["lib", "elsewhere"]);
    missing[1].dependencies.clear();
    assert!(got_apps(missing, &[("lib", false)]).is_empty());
}

// MED 1: where a name binds a Moved table over a table of its name that only the runner's wider view finds (`mid` does not
// propagate `live` on BC), the program is flagged: no BC run measured what such a name does at run time where it compiles (a
// qualified name, a Moved holder). A table of the id and another name in BC's view stops the binding by id.
#[test]
fn a_moved_table_bound_over_a_table_of_an_unseen_app_flags_the_program() {
    let live = |name: &str| {
        format!(
            "table 50100 \"{name}\" {{ fields {{ field(1; Code; Code[20]) {{ }} }} keys {{ key(PK; Code) {{ }} }} }}"
        )
    };
    let apps = |live_name: &str, main_deps: &[&str]| {
        vec![
            app("live", &[], &[live(live_name)]),
            app("lib", &[], &[moved(MOVED).replace("50100", "50101")]),
            app("mid", &["live"], &["codeunit 50199 \"Mid\" { }".to_string()]),
            app("main", main_deps, &[relation("\"Moved Row\"")]),
        ]
    };
    let flagged = |apps: Vec<AppSource>, propagate: &[(&str, bool)]| {
        let mut kinds = vec![AppKind::Dependency; apps.len()];
        *kinds.last_mut().unwrap() = AppKind::Workspace;
        let mut ws = Workspace::load_apps(apps, kinds, &Default::default());
        ws.set_propagate_dependencies(propagate.iter().map(|&(id, p)| (id.to_string(), p)).collect());
        let marked = ws.moved_tables_bound_over_unseen();
        // The Moved table is marked, and the table of `main` whose relation names it; never the table of the app that `main`
        // does not see.
        assert!(
            (marked.iter()).all(|&t| ["lib", "main"].contains(&ws.apps[ws.objects[t].app].id.as_str())),
            "{marked:?}"
        );
        !marked.is_empty()
    };
    let no_propagation = [("live", false), ("lib", false), ("mid", false)];
    // `live` has the name, `main` sees `lib` and `mid` only, and `mid` does not propagate `live`: the Moved table is alone.
    assert!(flagged(apps("Moved Row", &["lib", "mid"]), &no_propagation));
    // `mid` propagates `live`: BC sees a table of the name, nothing binds the Moved table.
    assert!(!flagged(
        apps("Moved Row", &["lib", "mid"]),
        &[("live", false), ("lib", false), ("mid", true)]
    ));
    // No table of the name elsewhere, or the table of the name is a dependency of `main`.
    assert!(!flagged(apps("Else Row", &["lib", "mid"]), &no_propagation));
    assert!(!flagged(apps("Moved Row", &["lib", "live"]), &no_propagation));
    // No flag where main binds no other table: the Moved table alone in the workspace, or the table of its name in the
    // naming app itself.
    assert!(!flagged(
        vec![
            app("lib", &[], &[moved(MOVED)]),
            app("main", &["lib"], &[relation("\"Moved Row\"")])
        ],
        &no_propagation
    ));
    let own = vec![
        app("lib", &[], &[moved(MOVED)]),
        app(
            "main",
            &["lib"],
            &[live("Moved Row").replace("50100", "50102"), relation("\"Moved Row\"")],
        ),
    ];
    assert!(!flagged(own, &no_propagation));
    // A table of the id and another name in BC's view is a table of the id: the id finds it.
    let id_view = |deps: &[&str]| {
        let mut a = apps("Else Row", deps);
        a[1] = app("lib", &[], &[moved(MOVED)]);
        a[3] = app("main", deps, &[relation("50100")]);
        flagged(a, &no_propagation)
    };
    assert!(id_view(&["lib", "mid"]));
    assert!(!id_view(&["lib", "live"]));
    // No name of the Moved table anywhere (the apps of `mid` and `main` only declare tables and name "Other Row"): the
    // declarations alone bind nothing.
    let mut unnamed = apps("Moved Row", &["lib", "mid"]);
    unnamed[3] = app("main", &["lib", "mid"], &[relation("\"Other Row\"")]);
    assert!(!flagged(unnamed, &no_propagation));
    // The name is found as the compiler finds it: Unicode case folds, and a `"` in the name is written `""` in source.
    for (declared, written) in [("Über Row", "über Row"), ("Quote \"Row", "quote \"row")] {
        let escaped = |n: &str| n.replace('"', "\"\"");
        let mut a = apps("Moved Row", &["lib", "mid"]);
        a[0] = app("live", &[], &[live(&escaped(declared))]);
        a[1] = app(
            "lib",
            &[],
            &[moved(MOVED)
                .replace("Moved Row", &escaped(declared))
                .replace("50100", "50101")],
        );
        a[3] = app(
            "main",
            &["lib", "mid"],
            &[relation(&format!("\"{}\"", escaped(written)))],
        );
        assert!(flagged(a.clone(), &no_propagation), "{written}");
        // The same names without a site of the table in `main`.
        a[3] = app("main", &["lib", "mid"], &[relation("\"Other Row\"")]);
        assert!(!flagged(a, &no_propagation), "{written}");
    }
    // Two unrelated pairs, no name of either table in any app.
    let pair = |tag: &str| {
        let renamed = |n: u32, name: &str| live(name).replace("50100", &n.to_string());
        vec![
            app(&format!("live{tag}"), &[], &[renamed(50300, "Pair Row")]),
            app(
                &format!("lib{tag}"),
                &[],
                &[moved(MOVED).replace("50100", "50301").replace("Moved Row", "Pair Row")],
            ),
        ]
    };
    let mut two = pair("a");
    two.extend(pair("b"));
    two.push(app("main", &["liba", "libb"], &[relation("\"Other Row\"")]));
    assert!(!flagged(two, &no_propagation));
}

// Corpus 5620 to 5628 and 5633 to 5681 (same on BC 27, 28 and 29): a modify block cannot carry a state of its own (AL0246,
// 5620 to 5622). A name in its trigger gives AL0797 in a table extension (a base field), a page extension (a control, an
// action) and a report extension (a data item, a request page control), whatever the state of the base member, of the
// extension and of the extended table. `Database::` is not judged where another error hides it: a `Removed` base member
// (5626, 5656), a column (5664), a `Moved` extended table (5674). A request page action's trigger is not analyzed (5647,
// 5648), a member the extended object does not declare was not measured.
#[test]
fn a_modify_block_in_an_extension_is_judged_whatever_the_state_of_its_base_member() {
    let pending = "ObsoleteState = Pending; ObsoleteReason = 'r'; ObsoleteTag = '1';";
    let removed = "ObsoleteState = Removed; ObsoleteReason = 'r'; ObsoleteTag = '1';";
    let moved_state = format!("ObsoleteState = Moved; ObsoleteReason = 'r'; ObsoleteTag = '1'; MovedTo = '{GUID}';");
    let host = |table: &str, field: &str| {
        format!(
            "table 50102 \"Host\" {{ {table} fields {{ field(1; Id; Integer) {{ }} field(2; X; Code[20]) {{ {field} }} }} keys {{ key(PK; Id) {{ }} }} }}"
        )
    };
    let page = |control: &str, action: &str| {
        format!(
            "page 50104 \"Base\" {{ PageType = Card; SourceTable = \"Host\"; layout {{ area(Content) {{ field(X; Rec.X) {{ {control} }} }} }} \
             actions {{ area(Processing) {{ action(A) {{ {action} }} }} }} }}"
        )
    };
    let report = |item: &str, control: &str, action: &str| {
        format!(
            "report 50106 \"Rp\" {{ dataset {{ dataitem(Hst; \"Host\") {{ {item} column(Id; Id) {{ }} }} }} requestpage {{ layout {{ area(Content) {{ \
             field(Flt; Flt) {{ {control} }} }} }} actions {{ area(Processing) {{ action(Act) {{ {action} }} }} }} }} var Flt: Text[10]; }}"
        )
    };
    // The answer of a name `body` in the trigger of a modify block whose base member is judged with `Database::` or not.
    let want = |body: &str, judged_with_database: bool| {
        if body == DATABASE && !judged_with_database {
            vec![]
        } else {
            vec![AL0797.to_string()]
        }
    };
    for body in [RECORD, DATABASE] {
        // A table extension, the base field and the extended table in each state.
        for (table, field, judged) in [
            ("", "", true),
            (pending, "", true),
            ("", pending, true),
            ("", removed, false),
            (removed, "", true),
            ("", moved_state.as_str(), true),
            (moved_state.as_str(), "", false),
        ] {
            let ext = format!(
                "tableextension 50103 \"Ext\" extends \"Host\" {{ fields {{ modify(X) {{ trigger OnAfterValidate() {body} }} }} }}"
            );
            assert_eq!(
                got(&[&moved(MOVED), &host(table, field), &ext]),
                want(body, judged),
                "table extension {table} {field} {body}"
            );
        }
        // A page extension: the base control and the base action in each state, the extension itself Pending.
        for (control, action, ext_state) in [
            ("", "", ""),
            (pending, pending, ""),
            ("", "", pending),
            (removed, removed, ""),
        ] {
            let layout = format!("layout {{ modify(X) {{ trigger OnAfterValidate() {body} }} }}");
            let actions = format!("actions {{ modify(A) {{ trigger OnAfterAction() {body} }} }}");
            for (member_state, members) in [(control, layout), (action, actions)] {
                let ext = format!("pageextension 50105 \"PExt\" extends \"Base\" {{ {ext_state} {members} }}");
                assert_eq!(
                    got(&[&moved(MOVED), &host("", ""), &page(control, action), &ext]),
                    want(body, member_state != removed),
                    "page extension {control} {action} {ext_state} {body}"
                );
            }
        }
        // A report extension: a data item and a request page control are judged; a request page action is not analyzed and a
        // column with `Database::` has AL0162 first.
        let rp_ext = |dataset: &str, layout: &str, actions: &str| {
            format!(
                "reportextension 50107 \"RExt\" extends \"Rp\" {{ dataset {{ {dataset} }} requestpage {{ layout {{ {layout} }} actions {{ {actions} }} }} }}"
            )
        };
        let trigger = |name: &str| format!("modify(%) {{ trigger {name}() {body} }}");
        for state in ["", pending, removed] {
            let item = rp_ext(&trigger("OnAfterAfterGetRecord").replace('%', "Hst"), "", "");
            let control = rp_ext("", &trigger("OnAfterValidate").replace('%', "Flt"), "");
            let action = rp_ext("", "", &trigger("OnAfterAction").replace('%', "Act"));
            let judged = state != removed;
            assert_eq!(
                got(&[&moved(MOVED), &host("", ""), &report(state, "", ""), &item]),
                want(body, judged),
                "{state} {body}"
            );
            assert_eq!(
                got(&[&moved(MOVED), &host("", ""), &report("", state, ""), &control]),
                want(body, judged),
                "{state} {body}"
            );
            assert!(
                got(&[&moved(MOVED), &host("", ""), &report("", "", state), &action]).is_empty(),
                "{state} {body}"
            );
        }
        let column = rp_ext(&trigger("OnAfterAfterGetRecord").replace('%', "Id"), "", "");
        assert_eq!(
            got(&[&moved(MOVED), &host("", ""), &report("", "", ""), &column]),
            want(body, false),
            "{body}"
        );
    }
    // A member that nothing declares and an own state of the block (AL0246 comes first): not measured, main's answer.
    let ext = |member: &str, state: &str| {
        format!(
            "tableextension 50103 \"Ext\" extends \"Host\" {{ fields {{ modify({member}) {{ {state} trigger OnAfterValidate() {RECORD} }} }} }}"
        )
    };
    assert!(got(&[&moved(MOVED), &host("", ""), &ext("Nope", "")]).is_empty());
    assert!(got(&[&moved(MOVED), &host("", ""), &ext("X", pending)]).is_empty());
}

const PENDING: &str = "ObsoleteState = Pending; ObsoleteReason = 'r'; ObsoleteTag = '1';";
const REMOVED: &str = "ObsoleteState = Removed; ObsoleteReason = 'r'; ObsoleteTag = '1';";

/// The answer for a name `body` in a trigger whose judged member holds `Removed` or sits in an object that holds one:
/// `Database::` has AL0169 first (5626, 5656, and the cells of round 8), a Record variable is judged.
fn want_unless_removed(body: &str, removed: bool) -> Vec<String> {
    if body == DATABASE && removed {
        vec![]
    } else {
        vec![AL0797.to_string()]
    }
}

// Corpus PR 2394, round 8: the part of the block (`dataset`, `layout`, `actions`) decides where the member is looked up. A
// report's column and its request page control may share a name (a page's control and action may not: AL0155), and the
// `modify` of the control gets the answer of the control, not of the column found first in the source.
#[test]
fn a_modify_block_changes_the_member_of_its_own_part() {
    let host = "table 50102 \"Host\" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }";
    let report = |item: &str, column: &str, control: &str| {
        format!(
            "report 50106 \"Rp\" {{ dataset {{ dataitem(Hst; \"Host\") {{ {item} column(Flt; Id) {{ {column} }} }} }} \
             requestpage {{ layout {{ area(Content) {{ field(Flt; Fx) {{ {control} }} }} }} }} var Fx: Text[10]; }}"
        )
    };
    let in_control = |body: &str| {
        format!(
            "reportextension 50107 \"RExt\" extends \"Rp\" {{ requestpage {{ layout {{ modify(Flt) {{ trigger OnAfterValidate() {body} }} }} }} }}"
        )
    };
    for body in [RECORD, DATABASE] {
        // The control is judged whatever the column of its name holds (T17 to T22, T31 to T36 of the round).
        for (column, control, removed) in [
            ("", "", false),
            (REMOVED, "", true),
            (PENDING, "", false),
            ("", PENDING, false),
            ("", REMOVED, true),
        ] {
            assert_eq!(
                got(&[&moved(MOVED), host, &report("", column, control), &in_control(body)]),
                want_unless_removed(body, removed),
                "column {column} control {control} {body}"
            );
        }
    }
    // A data item that shares its name with a request page control: the block in `dataset` finds the data item.
    let item_report = |item: &str, control: &str| {
        format!(
            "report 50106 \"Rp\" {{ dataset {{ dataitem(Flt; \"Host\") {{ {item} column(Cc; Id) {{ }} }} }} \
             requestpage {{ layout {{ area(Content) {{ field(Flt; Fx) {{ {control} }} }} }} }} var Fx: Text[10]; }}"
        )
    };
    for body in [RECORD, DATABASE] {
        let in_item = format!(
            "reportextension 50107 \"RExt\" extends \"Rp\" {{ dataset {{ modify(Flt) {{ trigger OnAfterAfterGetRecord() {body} }} }} }}"
        );
        for (item, control, removed) in [
            ("", PENDING, false),
            (PENDING, "", false),
            (REMOVED, "", true),
            ("", REMOVED, true),
        ] {
            assert_eq!(
                got(&[&moved(MOVED), host, &item_report(item, control), &in_item]),
                want_unless_removed(body, removed),
                "item {item} control {control} {body}"
            );
        }
    }
}

// Corpus PR 2394, round 8 (U1 to U8, U24 to U31): a page or a report that is `Pending` or `Removed` is extended like one
// that is not marked. `Removed` is no value of a page or a report (AL0169): `Database::` has that error first.
#[test]
fn a_modify_block_of_an_extended_page_or_report_in_any_state() {
    let host = "table 50102 \"Host\" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }";
    for state in ["", PENDING, REMOVED] {
        let page = format!(
            "page 50104 \"Base\" {{ {state} PageType = Card; SourceTable = \"Host\"; layout {{ area(Content) {{ field(Id; Rec.Id) {{ }} }} }} \
             actions {{ area(Processing) {{ action(A) {{ }} }} }} }}"
        );
        let report = format!(
            "report 50106 \"Rp\" {{ {state} dataset {{ dataitem(Hst; \"Host\") {{ column(Id; Id) {{ }} }} }} \
             requestpage {{ layout {{ area(Content) {{ field(Flt; Fx) {{ }} }} }} }} var Fx: Text[10]; }}"
        );
        for body in [RECORD, DATABASE] {
            let blocks = [
                (
                    "pageextension 50105 \"PExt\" extends \"Base\"",
                    "layout { modify(Id) { trigger OnAfterValidate() % } }",
                    &page,
                ),
                (
                    "pageextension 50105 \"PExt\" extends \"Base\"",
                    "actions { modify(A) { trigger OnAfterAction() % } }",
                    &page,
                ),
                (
                    "reportextension 50107 \"RExt\" extends \"Rp\"",
                    "dataset { modify(Hst) { trigger OnAfterAfterGetRecord() % } }",
                    &report,
                ),
                (
                    "reportextension 50107 \"RExt\" extends \"Rp\"",
                    "requestpage { layout { modify(Flt) { trigger OnAfterValidate() % } } }",
                    &report,
                ),
            ];
            for (head, members, base) in blocks {
                let ext = format!("{head} {{ {} }}", members.replace('%', body));
                assert_eq!(
                    got(&[&moved(MOVED), host, base, &ext]),
                    want_unless_removed(body, state == REMOVED),
                    "{state} {head} {members} {body}"
                );
            }
        }
    }
}

// Corpus PR 2394, round 8: the compiler accepts the `modify` of a member another extension adds, and gives AL0797 in its
// trigger as in a base member (U9 to U46, X-D0, X-D1, Y-M0, Y-M1). The other extension is of the same app.
#[test]
fn a_modify_block_changes_a_member_another_extension_adds() {
    let host = "table 50102 \"Host\" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }";
    let page = "page 50104 \"Base\" { PageType = Card; SourceTable = \"Host\"; layout { area(Content) { field(Id; Rec.Id) { } } } \
                actions { area(Processing) { action(A) { } } } }";
    let report = "report 50106 \"Rp\" { dataset { dataitem(Hst; \"Host\") { column(Id; Id) { } } } \
                  requestpage { layout { area(Content) { field(Flt; Fx) { } } } } var Fx: Text[10]; }";
    let moved_field = format!("ObsoleteState = Moved; ObsoleteReason = 'r'; ObsoleteTag = '1'; MovedTo = '{GUID}';");
    for body in [RECORD, DATABASE] {
        for (state, judged) in [("", true), (PENDING, true), (REMOVED, false)] {
            let cases = [
                (
                    page,
                    format!(
                        "pageextension 50105 \"PA\" extends \"Base\" {{ layout {{ addlast(Content) {{ field(Added; Rec.Id) {{ {state} }} }} }} }}"
                    ),
                    format!(
                        "pageextension 50108 \"PB\" extends \"Base\" {{ layout {{ modify(Added) {{ trigger OnAfterValidate() {body} }} }} }}"
                    ),
                ),
                (
                    page,
                    format!(
                        "pageextension 50105 \"PA\" extends \"Base\" {{ actions {{ addlast(Processing) {{ action(Added) {{ {state} }} }} }} }}"
                    ),
                    format!(
                        "pageextension 50108 \"PB\" extends \"Base\" {{ actions {{ modify(Added) {{ trigger OnAfterAction() {body} }} }} }}"
                    ),
                ),
                (
                    report,
                    format!(
                        "reportextension 50105 \"RA\" extends \"Rp\" {{ requestpage {{ layout {{ addlast(Content) {{ field(Added; Fy) {{ {state} }} }} }} }} var Fy: Text[10]; }}"
                    ),
                    format!(
                        "reportextension 50108 \"RB\" extends \"Rp\" {{ requestpage {{ layout {{ modify(Added) {{ trigger OnAfterValidate() {body} }} }} }} }}"
                    ),
                ),
                (
                    report,
                    format!(
                        "reportextension 50105 \"RA\" extends \"Rp\" {{ dataset {{ addlast(Hst) {{ dataitem(Added; \"Host\") {{ {state} }} }} }} }}"
                    ),
                    format!(
                        "reportextension 50108 \"RB\" extends \"Rp\" {{ dataset {{ modify(Added) {{ trigger OnAfterAfterGetRecord() {body} }} }} }}"
                    ),
                ),
                (
                    "",
                    format!(
                        "tableextension 50105 \"TA\" extends \"Host\" {{ fields {{ field(50500; Added; Integer) {{ {state} }} }} }}"
                    ),
                    format!(
                        "tableextension 50108 \"TB\" extends \"Host\" {{ fields {{ modify(Added) {{ trigger OnAfterValidate() {body} }} }} }}"
                    ),
                ),
            ];
            for (base, adds, modifies) in &cases {
                assert_eq!(
                    got(&[&moved(MOVED), host, base, adds, modifies]),
                    want_unless_removed(body, !judged),
                    "{state} {adds} {modifies}"
                );
            }
        }
        // A field another table extension adds with `Moved`: judged like a base field of that state (Y-M0, Y-M1).
        let adds = format!(
            "tableextension 50105 \"TA\" extends \"Host\" {{ fields {{ field(50500; Added; Integer) {{ {moved_field} }} }} }}"
        );
        let modifies = format!(
            "tableextension 50108 \"TB\" extends \"Host\" {{ fields {{ modify(Added) {{ trigger OnAfterValidate() {body} }} }} }}"
        );
        assert_eq!(got(&[&moved(MOVED), host, &adds, &modifies]), vec![AL0797], "{body}");
    }
}

// Corpus PR 2406, 5762 and 5763 (a table field), and corpus PR 2657, 6100 to 6107 (a page control, an action, a request
// page control and a report data item): the other extension is in a dependency.
#[test]
fn a_modify_block_changes_a_member_an_extension_of_a_dependency_adds() {
    let host = "table 50102 \"Host\" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }";
    let page = "page 50104 \"Base\" { PageType = Card; SourceTable = \"Host\"; layout { area(Content) { field(Id; Rec.Id) { } } } \
                actions { area(Processing) { action(A) { } } } }";
    let report = "report 50106 \"Rp\" { dataset { dataitem(Hst; \"Host\") { column(Id; Id) { } } } \
                  requestpage { layout { area(Content) { field(Flt; Fx) { } } } } var Fx: Text[10]; }";
    let lib = app("lib", &[], &[host.to_string(), page.to_string(), report.to_string()]);
    let shapes = [
        (
            "pageextension 50105 \"PA\" extends \"Base\" { layout { addlast(Content) { field(Added; Rec.Id) { } } } }",
            "pageextension 50108 \"PB\" extends \"Base\" { layout { modify(Added) { trigger OnAfterValidate() BODY } } }",
        ),
        (
            "pageextension 50105 \"PA\" extends \"Base\" { actions { addlast(Processing) { action(Added) { } } } }",
            "pageextension 50108 \"PB\" extends \"Base\" { actions { modify(Added) { trigger OnAfterAction() BODY } } }",
        ),
        (
            "reportextension 50105 \"RA\" extends \"Rp\" { requestpage { layout { addlast(Content) { field(Added; Fy) { } } } } var Fy: Text[10]; }",
            "reportextension 50108 \"RB\" extends \"Rp\" { requestpage { layout { modify(Added) { trigger OnAfterValidate() BODY } } } }",
        ),
        (
            "reportextension 50105 \"RA\" extends \"Rp\" { dataset { addlast(Hst) { dataitem(Added; \"Host\") { } } } }",
            "reportextension 50108 \"RB\" extends \"Rp\" { dataset { modify(Added) { trigger OnAfterAfterGetRecord() BODY } } }",
        ),
    ];
    for body in [RECORD, DATABASE] {
        for (adds, modifies) in shapes {
            let dep = app("dep", &["lib"], &[adds.to_string()]);
            let main = app("main", &["lib", "dep"], &[moved(MOVED), modifies.replace("BODY", body)]);
            assert_eq!(
                got_apps(vec![lib.clone(), dep, main], &[]),
                vec![AL0797],
                "{body} {modifies}"
            );
        }
    }
}

// An extension of an app the naming app does not see adds nothing to the lookup, whatever it holds: not its `Removed`
// field beside the one a dependency adds, and not a field only it adds (main's result).
#[test]
fn a_modify_block_ignores_the_members_of_an_app_the_naming_app_does_not_see() {
    let host = "table 50102 \"Host\" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }";
    let ext = |id: u32, state: &str| {
        format!(
            "tableextension {id} \"T{id}\" extends \"Host\" {{ fields {{ field(50500; Added; Integer) {{ {state} }} }} }}"
        )
    };
    let modify = |body: &str| {
        format!(
            "tableextension 50108 \"TB\" extends \"Host\" {{ fields {{ modify(Added) {{ trigger OnAfterValidate() {body} }} }} }}"
        )
    };
    let lib = app("lib", &[], &[host.to_string()]);
    let far = app("far", &["lib"], &[ext(50105, REMOVED)]);
    let mid = app("mid", &["lib", "far"], &["codeunit 50199 \"Mid\" { }".to_string()]);
    for body in [RECORD, DATABASE] {
        let dep = app("dep", &["lib"], &[ext(50106, "")]);
        let main = app("main", &["lib", "dep", "mid"], &[moved(MOVED), modify(body)]);
        let apps = vec![lib.clone(), far.clone(), mid.clone(), dep, main];
        assert_eq!(got_apps(apps, &[("mid", false)]), vec![AL0797], "{body}");
        let main = app("main", &["lib", "mid"], &[moved(MOVED), modify(body)]);
        let apps = vec![lib.clone(), far.clone(), mid.clone(), main];
        assert!(got_apps(apps, &[("mid", false)]).is_empty(), "{body}");
    }
}
