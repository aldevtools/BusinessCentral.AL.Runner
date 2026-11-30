//! OnBeforeValidate and OnAfterValidate of several table extensions of one app for one field (al-runner issue 9772):
//! ascending object id whatever the names, through assumption `same-app-table-ext-order-by-id` (corpus PR 1739,
//! table-objects/extensions/same-app-order/SaoOrderTests.al). The shapes the probe does not measure refuse: four
//! extensions of one app, an assumed pair beside an extension of another app, a field a table extension declares, and a
//! table of another app. Table-level triggers of two or three extensions of one app note the assumption in every name order.

use al_builtins::assumptions::{Assumption, take_hits};
use al_builtins::native::Signal;
use al_sema::workspace::AppSource;

fn app(id: &str, deps: &[&str], src: String) -> AppSource {
    AppSource {
        id: id.into(),
        name: format!("App {id}"),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files: vec![(format!("{id}.al"), src)],
    }
}

const TABLE: &str = r#"
table 50550 "SAR T"
{
    fields
    {
        field(1; K; Code[10]) { }
        field(2; F; Code[10]) { trigger OnValidate() begin Log += 'table;'; end; }
        field(3; Log; Text[250]) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}
tableextension 50551 "SAR Own" extends "SAR T"
{
    fields { field(50551; G; Code[10]) { } }
}
"#;

/// A table extension `name` with id `id` that logs its OnBeforeValidate and OnAfterValidate of `field`.
fn ext(id: u32, name: &str, field: &str) -> String {
    format!(
        "tableextension {id} \"SAR {name}\" extends \"SAR T\" {{ fields {{ modify({field}) {{ \
         trigger OnBeforeValidate() begin Log += '{id}-before;'; end; \
         trigger OnAfterValidate() begin Log += '{id}-after;'; end; }} }} }}\n"
    )
}

/// A codeunit that validates `field` and returns the log.
fn caller(field: &str) -> String {
    format!(
        "codeunit 50559 T {{ procedure Run(): Text var R: Record \"SAR T\"; begin R.Validate({field}, 'X'); exit(R.Log); end; }}\n"
    )
}

/// The log, or `refused: ` and the reason, and whether the run hit the assumption.
fn run(apps: Vec<AppSource>) -> (String, bool) {
    take_hits();
    let mut b = al_testkit::Built::new(al_testkit::compile_apps(apps));
    let got = match b.run_in("T", "Run") {
        Ok(v) => al_testkit::text(Ok(v)),
        Err(Signal::Unsupported(why)) => format!("refused: {why}"),
        Err(e) => panic!("{e:?}"),
    };
    (got, take_hits().contains(&Assumption::SameAppTableExtOrderById))
}

fn one_app(exts: &[(u32, &str)], field: &str) -> (String, bool) {
    let src: String = exts.iter().map(|&(id, n)| ext(id, n, field)).collect();
    run(vec![app("a", &[], format!("{TABLE}{src}{}", caller(field)))])
}

#[test]
fn two_extensions_whose_names_disagree_with_their_ids_run_in_id_order() {
    // SaoOrderTests.al T1_Validate_FieldWithOnValidate: 63010 "Z" before 63011 "A".
    let (got, assumed) = one_app(&[(50553, "A"), (50552, "Z")], "F");
    assert_eq!(got, "50552-before;50553-before;table;50552-after;50553-after;");
    assert!(assumed);
}

#[test]
fn three_extensions_run_in_id_order() {
    // SaoOrderTests.al T4_Validate_FieldWithOnValidate: 63016, 63017, 63018 whatever their names and files.
    let (got, assumed) = one_app(&[(50554, "B"), (50552, "C"), (50553, "A")], "F");
    assert_eq!(
        got,
        "50552-before;50553-before;50554-before;table;50552-after;50553-after;50554-after;"
    );
    assert!(assumed);
}

#[test]
fn two_extensions_whose_names_agree_with_their_ids_stay_pinned() {
    let (got, assumed) = one_app(&[(50553, "B"), (50552, "A")], "F");
    assert_eq!(got, "50552-before;50553-before;table;50552-after;50553-after;");
    assert!(!assumed);
}

#[test]
fn four_extensions_of_one_app_refuse() {
    let (got, _) = one_app(&[(50552, "A"), (50553, "B"), (50554, "C"), (50555, "D")], "F");
    assert!(got.starts_with("refused: Validate of SAR T.F"), "{got}");
}

#[test]
fn an_assumed_pair_beside_an_extension_of_another_app_refuses() {
    let main = format!("{TABLE}{}", ext(50552, "Z", "F"));
    let other = format!("{}{}{}", ext(50556, "B", "F"), ext(50557, "A", "F"), caller("F"));
    let (got, _) = run(vec![app("a", &[], main), app("b", &["a"], other)]);
    assert!(got.starts_with("refused: Validate of SAR T.F"), "{got}");
}

#[test]
fn an_assumed_pair_on_a_field_a_table_extension_declares_refuses() {
    let (got, _) = one_app(&[(50553, "A"), (50552, "Z")], "G");
    assert!(got.starts_with("refused: Validate of SAR T.G"), "{got}");
}

/// The extensions `exts` and the caller in app `b`, on the table of app `a`.
fn foreign_table(exts: &[(u32, &str)], field: &str) -> (String, bool) {
    let src: String = exts.iter().map(|&(id, n)| ext(id, n, field)).collect();
    run(vec![
        app("a", &[], TABLE.into()),
        app("b", &["a"], format!("{src}{}", caller(field))),
    ])
}

#[test]
fn three_extensions_on_a_table_of_another_app_refuse() {
    // Corpus PR 1739 measures tables of the extensions' own app only.
    let (got, _) = foreign_table(&[(50554, "B"), (50552, "C"), (50553, "A")], "F");
    assert!(got.starts_with("refused: Validate of SAR T.F"), "{got}");
}

#[test]
fn a_swapped_pair_on_a_table_of_another_app_refuses() {
    let (got, _) = foreign_table(&[(50553, "A"), (50552, "Z")], "F");
    assert!(got.starts_with("refused: Validate of SAR T.F"), "{got}");
}

#[test]
fn a_table_level_pair_whose_names_agree_with_their_ids_is_assumed() {
    // Only probe T2 of corpus PR 1739 measures the id order of table-level triggers; the pins cover the Validate triggers.
    let ins = |id: u32, n: &str| {
        format!(
            "tableextension {id} \"SAR {n}\" extends \"SAR T\" {{ trigger OnInsert() begin Log += '{id};'; end; }}\n"
        )
    };
    let call = "codeunit 50559 T { procedure Run(): Text var R: Record \"SAR T\"; begin R.K := 'A'; R.Insert(true); exit(R.Log); end; }\n";
    let (got, assumed) = run(vec![app(
        "a",
        &[],
        format!("{TABLE}{}{}{call}", ins(50552, "A"), ins(50553, "B")),
    )]);
    assert_eq!(got, "50552;50553;");
    assert!(assumed);
}
