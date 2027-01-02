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
    let hits = take_hits();
    let got = match hits.contains(&Assumption::CrossAppTableExtTriggerOrder) {
        true => format!("cross:{got}"),
        false => got,
    };
    (got, hits.contains(&Assumption::SameAppTableExtOrderById))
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

/// The served order of `ids`: every before trigger, the table's OnValidate, every after trigger.
fn served(ids: &[u32]) -> String {
    let of = |when: &str| ids.iter().map(|id| format!("{id}-{when};")).collect::<String>();
    format!("{}table;{}", of("before"), of("after"))
}

#[test]
fn four_extensions_of_one_app_run_in_id_order() {
    // Corpus PR 2284 TxNameTests.al N9: four in the table's own app, whatever their names.
    let (got, assumed) = one_app(&[(50552, "D"), (50553, "C"), (50554, "B"), (50555, "A")], "F");
    assert_eq!(got, served(&[50552, 50553, 50554, 50555]));
    assert!(assumed);
}

#[test]
fn an_assumed_pair_beside_an_extension_of_another_app_runs_app_by_app() {
    // Corpus PR 2284 TxNameTests.al N6: the table's app first, then the other app, by object id inside each.
    let main = format!("{TABLE}{}", ext(50558, "Z", "F"));
    let other = format!("{}{}{}", ext(50556, "B", "F"), ext(50557, "A", "F"), caller("F"));
    let (got, assumed) = run(vec![app("a", &[], main), app("b", &["a"], other)]);
    assert_eq!(got, format!("cross:{}", served(&[50558, 50556, 50557])));
    assert!(!assumed);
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
fn three_extensions_on_a_table_of_another_app_run_in_id_order() {
    // Corpus PR 2284 TxNameTests.al N0.
    let (got, assumed) = foreign_table(&[(50554, "B"), (50552, "C"), (50553, "A")], "F");
    assert_eq!(got, format!("cross:{}", served(&[50552, 50553, 50554])));
    assert!(!assumed);
}

#[test]
fn a_swapped_pair_on_a_table_of_another_app_runs_in_id_order() {
    // Corpus PR 2284 TxNameTests.al N0: the names do not order.
    let (got, assumed) = foreign_table(&[(50553, "A"), (50552, "Z")], "F");
    assert_eq!(got, format!("cross:{}", served(&[50552, 50553])));
    assert!(!assumed);
}

/// Two extensions 50552 "A" and 50553 "B" of the table's app (or of app `b` with `foreign`) declaring `trigger`, and a caller
/// that inserts, modifies and deletes a row: the log and whether the run hit the assumption.
fn table_level_pair(trigger: &str, foreign: bool) -> (String, bool) {
    let ext = |id: u32, n: &str| {
        format!(
            "tableextension {id} \"SAR {n}\" extends \"SAR T\" {{ trigger {trigger}() begin Log += '{id};'; end; }}\n"
        )
    };
    let call = "codeunit 50559 T { procedure Run(): Text var R: Record \"SAR T\"; begin R.K := 'A'; R.Insert(true); \
                R.Modify(true); R.Delete(true); exit(R.Log); end; }\n";
    let exts = format!("{}{}{call}", ext(50552, "A"), ext(50553, "B"));
    match foreign {
        false => run(vec![app("a", &[], format!("{TABLE}{exts}"))]),
        true => run(vec![app("a", &[], TABLE.into()), app("b", &["a"], exts)]),
    }
}

#[test]
fn a_table_level_pair_whose_names_agree_with_their_ids_is_pinned_for_insert_and_modify() {
    // table-objects/PnATableExtTriggers.al:139-172 and :319-321 (70103 "Ext A", 70104 "Ext B", OnInsert and OnModify);
    // corpus:tableextension:"PA Ev Row Ext A", corpus:tableextension:"PA Ev Row Ext B", corpus:"PA Event Contracts"/ExtensionTriggers_TwoExtensionsSameTrigger_Order (69800 "Ext A", 69801 "Ext B", OnInsert).
    assert_eq!(table_level_pair("OnInsert", false), ("50552;50553;".into(), false));
    assert_eq!(table_level_pair("OnModify", false), ("50552;50553;".into(), false));
}

#[test]
fn a_table_level_pair_the_pins_do_not_measure_is_assumed() {
    // Only probe T2 of corpus PR 1739 measures the other table-level triggers; the pins have the table in the extensions' app.
    assert_eq!(table_level_pair("OnBeforeInsert", false), ("50552;50553;".into(), true));
    assert_eq!(table_level_pair("OnInsert", true), ("50552;50553;".into(), true));
}
