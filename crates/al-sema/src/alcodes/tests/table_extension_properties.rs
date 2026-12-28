//! al-runner issue 11264: the diagnostics for the properties a table extension does not take (AL0404: must-not-compile 1415,
//! 1491 and 1498; AL0246 and AL0124: from 5418 on). The cases pin which shapes are refused; these
//! tests pin where the diagnostic is and what the check leaves alone.

use super::*;

const TABLE: &str =
    "table 50000 T { fields { field(1; No; Integer) { } } keys { key(PK; No) { Clustered = true; Unique = true; } } }";

/// `(code, message, the source text from the diagnostic on)` of each diagnostic of this check for `body` in a table extension
/// of [`TABLE`].
fn found(body: &str) -> Vec<(String, String, String)> {
    let src = format!("tableextension 50001 E extends T {{ {body} }}");
    let ws = load(&[TABLE, &src]);
    check_workspace(&ws)
        .into_iter()
        .filter(|d| ["AL0124", "AL0246", "AL0404"].contains(&d.code))
        .map(|d| (d.code.to_string(), d.message, src[d.offset..].to_string()))
        .collect()
}

fn key(properties: &str) -> String {
    format!("fields {{ field(50001; A; Integer) {{ }} }} keys {{ key(K; A) {{ {properties} }} }}")
}

fn field(properties: &str) -> String {
    format!("fields {{ field(50001; A; BigInteger) {{ {properties} }} }}")
}

fn modify(properties: &str) -> String {
    format!("fields {{ modify(No) {{ {properties} }} }}")
}

/// Asserts one diagnostic `code` at each of `names` in `body`, with `message` of the name.
fn at_each(code: &str, body: &str, names: &[&str], message: impl Fn(&str) -> String) {
    let got = found(body);
    assert_eq!(got.len(), names.len(), "{body}: {got:?}");
    for ((c, m, at), name) in got.iter().zip(names) {
        assert_eq!((c.as_str(), m), (code, &message(name)));
        assert!(at.starts_with(name), "{at}");
    }
}

#[test]
fn al0404_is_at_each_property_with_its_name_as_written() {
    let message = |name: &str| format!("Property '{name}' is not allowed on a table extension.");
    let body = key("MaintainSqlIndex = false; Clustered = true; unique = FALSE;");
    at_each("AL0404", &body, &["Clustered", "unique"], message);
    let body = field("Caption = 'x'; AutoIncrement = false; SQLTIMESTAMP = true;");
    at_each("AL0404", &body, &["AutoIncrement", "SQLTIMESTAMP"], message);
}

#[test]
fn al0246_is_at_each_property_of_a_modify_with_its_own_letter_case() {
    let body = modify("Caption = 'x'; autoincrement = false; SQLTIMESTAMP = true;");
    at_each("AL0246", &body, &["autoincrement", "SQLTIMESTAMP"], |name| {
        let own = if name.starts_with('a') {
            "AutoIncrement"
        } else {
            "SqlTimestamp"
        };
        format!("The property '{own}' cannot be customized.")
    });
}

#[test]
fn al0246_is_checked_only_for_the_two_properties_of_a_modify() {
    let text = |p: &str| {
        format!("The property '{p}' cannot be customized. This property is read-only in the current context.")
    };
    assert_eq!(not_checked_reason_for("AL0246", &text("SqlTimestamp")), None);
    assert!(not_checked_reason_for("AL0246", &text("DataPerCompany")).is_some());
}

#[test]
fn a_name_in_quotes_is_al0124_and_the_only_diagnostic() {
    let message = |name: &str| property_not_in_context(name);
    let body = key("Clustered = true; \"Unique\" = 1;");
    at_each("AL0124", &body, &["\"Unique\""], message);
    let body = modify("\"autoincrement\" = true; SqlTimestamp = true;");
    at_each("AL0124", &body, &["\"autoincrement\""], message);
}

#[test]
fn other_properties_and_places_have_no_diagnostic() {
    for body in [
        // Properties a key of a table extension takes.
        key("Enabled = false; MaintainSqlIndex = false; MaintainSiftIndex = false; Description = 'x';"),
        // The names on the other element kind (alc: AL0124, not decided).
        key("AutoIncrement = true; SqlTimestamp = true;"),
        field("Clustered = true; Unique = true;"),
        // alc gives AL0220 for a value that is no boolean literal, and none of these.
        key("Unique = 1;"),
        key("Unique = 'true';"),
        modify("AutoIncrement = 1;"),
        // Next to an error of member order alc gives none of these.
        format!("{} Description = 'x';", key("Unique = true;")),
        format!("{} Description = 'x';", modify("AutoIncrement = true;")),
        "keys { key(K; No) { Unique = true; } } fields { field(50001; A; Integer) { } }".to_string(),
        // alc's error is the one of the field.
        "fields { modify(Nope) { AutoIncrement = true; } }".to_string(),
        "fields { modify(No) { AutoIncrement = true; } modify(No) { AutoIncrement = true; } }".to_string(),
    ] {
        assert_eq!(found(&body), vec![], "{body}");
    }
    assert!(!codes(&[TABLE]).contains(&"AL0404".to_string()));
}

/// The workspace may lack a table that exists (must-not-compile 1415 extends Customer, which the checker does not load).
#[test]
fn without_the_base_table_only_the_added_field_is_judged() {
    let modified = "tableextension 50001 E extends Customer { fields { modify(No) { AutoIncrement = true; } } }";
    let added =
        "tableextension 50001 E extends Customer { fields { field(50001; A; Integer) { AutoIncrement = true; } } }";
    assert_eq!(codes(&[added]), vec!["AL0404"]);
    assert_eq!(codes(&[modified]), Vec::<String>::new());
}

/// The compile of app `own` (an extension of [`TABLE`] with `modify(<name>) { AutoIncrement = true; }`), which names `base` and
/// `named` as dependencies: its codes, and whether it used an implied dependency when `implied` says `named` are such. App
/// `third` adds field X and a Moved field L to the table; `middle` names `third` and adds the live field L.
fn compile_beside_apps(field: &str, named: &[&str], implied: bool) -> (Vec<&'static str>, bool) {
    let own =
        format!("tableextension 50001 E extends T {{ fields {{ modify({field}) {{ AutoIncrement = true; }} }} }}");
    let third = "tableextension 50000 X extends T { fields { field(50000; X; Integer) { } \
                 field(50002; L; Integer) { ObsoleteState = Moved; MovedTo = 'middle'; } } }";
    let middle = "tableextension 50003 M extends T { fields { field(50002; L; Integer) { } } }";
    let app = |id: &str, dependencies: &[&str], src: &str| AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: dependencies.iter().map(|d| d.to_string()).collect(),
        files: vec![(format!("{id}.al"), src.to_string())],
    };
    let apps = vec![
        app("own", &[&["base"], named].concat(), &own),
        app("base", &[], TABLE),
        app("third", &["base"], third),
        app("middle", &["base", "third"], middle),
    ];
    let mut kinds = vec![crate::workspace::AppKind::Dependency; apps.len()];
    kinds[0] = crate::workspace::AppKind::Workspace;
    let mut ws = Workspace::load_apps(apps, kinds, &Default::default());
    if implied {
        ws.set_implied_dependencies(vec![("own".into(), named.iter().map(|n| n.to_string()).collect())]);
    }
    let codes = check_workspace(&ws).into_iter().map(|d| d.code).collect();
    (codes, !ws.apps_using_implied_dependencies().is_empty())
}

/// A field that app `third` adds to a table of app `base` is one the `modify` changes when the app names `third` as a
/// dependency (must-not-compile 5429), and an unknown one when it reaches `third` only through `middle` (5430, AL0295).
#[test]
fn al0246_needs_an_app_of_the_field_that_the_app_sees() {
    assert_eq!(compile_beside_apps("X", &["third"], false).0, vec!["AL0246"]);
    assert!(compile_beside_apps("X", &["middle"], false).0.is_empty());
}

/// The live declaration is the field beside a Moved one that the app sees too (must-not-compile 5445). With the Moved one alone
/// alc gives AL0797 (5427), which is not decided here.
#[test]
fn al0246_is_judged_by_the_live_declaration_of_a_moved_field() {
    assert_eq!(compile_beside_apps("L", &["third", "middle"], false).0, vec!["AL0246"]);
    assert!(compile_beside_apps("L", &["third"], false).0.is_empty());
}

/// A field that no app declares records no use of an implied dependency, so the app's tests stay clean passes; one that only
/// the implied dependency declares does, and has the AL0246 (5446).
#[test]
fn a_lookup_that_decides_nothing_uses_no_implied_dependency() {
    assert_eq!(compile_beside_apps("Missing", &["third"], true), (vec![], false));
    assert_eq!(compile_beside_apps("X", &["third"], true), (vec!["AL0246"], true));
}

/// alc compiles each app on its own: an error of one leaves the diagnostics of the other.
#[test]
fn an_app_keeps_its_diagnostics_beside_another_with_an_earlier_kind() {
    let app = |id: &str, body: &str| AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: vec![],
        files: vec![(
            format!("{id}.al"),
            format!("{TABLE} tableextension 50001 E extends T {{ {body} }}"),
        )],
    };
    let apps = vec![
        app("quoted", &key("\"Unique\" = true;")),
        app("order", "keys { } keys { key(K; No) { Unique = true; } }"),
        app("added", &key("Unique = true;")),
        app("modified", &modify("AutoIncrement = true;")),
    ];
    let kinds = vec![crate::workspace::AppKind::Workspace; apps.len()];
    let ws = Workspace::load_apps(apps, kinds, &Default::default());
    let mut codes: Vec<_> = check_workspace(&ws).into_iter().map(|d| d.code).collect();
    codes.retain(|c| ["AL0124", "AL0246", "AL0404"].contains(c));
    assert_eq!(codes, vec!["AL0124", "AL0404", "AL0246"]);
}
