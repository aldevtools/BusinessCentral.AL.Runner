//! The cross-app order of table extension insert and modify triggers (`ext_validate_order.rs` `Session::ext_triggers_in_order`):
//! served only where every app is as in an order cell of corpus PRs 1802 and 1812, either known apps outside Microsoft's
//! that are not the table's app (assumption `cross-app-table-ext-trigger-order`, insert and delete triggers), or the table
//! and one extension in one dependency app with the others in their own apps (assumption `table-ext-same-dependency-app`,
//! also the modify triggers); every other placement keeps main's id order, unflagged.

use al_builtins::assumptions::{Assumption, take_hits};
use al_sema::workspace::{AppKind, AppSource};

const A: &str = "a0000000-0000-0000-0000-000000000001";
const B: &str = "b0000000-0000-0000-0000-000000000002";
const W: &str = "c0000000-0000-0000-0000-000000000003";

const TABLE: &str = r#"
table 50100 "XO Row"
{
    fields { field(1; "Entry No."; Integer) { } }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}
codeunit 50101 "XO Log"
{
    SingleInstance = true;
    var L: Text;
    procedure Add(T: Text) begin L += T + ';'; end;
    procedure Get(): Text begin exit(L); end;
}
"#;

fn ext(id: u32, tag: &str) -> String {
    format!(
        r#"tableextension {id} "XO Ext {tag}" extends "XO Row"
{{
    trigger OnInsert() var Log: Codeunit "XO Log"; begin Log.Add('{tag}'); end;
    trigger OnModify() var Log: Codeunit "XO Log"; begin Log.Add('{tag}'); end;
}}
"#
    )
}

const RUN: &str = r#"
codeunit 50051 "XO Run"
{
    procedure Go(): Text
    var R: Record "XO Row"; Log: Codeunit "XO Log";
    begin
        R."Entry No." := 1;
        R.Insert(true);
        exit(Log.Get());
    end;

    procedure GoModify(): Text
    var R: Record "XO Row"; Log: Codeunit "XO Log";
    begin
        R."Entry No." := 1;
        R.Insert(false);
        R.Modify(true);
        exit(Log.Get());
    end;
}
"#;

/// A subscriber of the table's OnAfterInsertEvent in the app under test.
const SUBSCRIBER: &str = r#"
codeunit 50052 "XO Sub"
{
    [EventSubscriber(ObjectType::Table, Database::"XO Row", 'OnAfterInsertEvent', '', false, false)]
    local procedure AfterInsert(var Rec: Record "XO Row")
    begin
    end;
}
"#;

/// The shape of one run: extensions in A and B, B's publisher, the procedure of "XO Run", a subscriber in the app under test.
struct Shape {
    in_a: bool,
    in_b: bool,
    b_publisher: &'static str,
    go: &'static str,
    subscriber: bool,
}

const SHAPE: Shape = Shape {
    in_a: false,
    in_b: true,
    b_publisher: "Partner",
    go: "Go",
    subscriber: false,
};

/// Runs `go` (an `Insert(true)`, or a `Modify(true)`) on "XO Row" (table of dependency app A) with an extension in A when
/// `in_a`, one in dependency app B (on A) when `in_b`, and one in the app under test W (id 50050, the lowest); B's publisher
/// is `b_publisher`. The log of the extensions' trigger, and the order assumption noted, if any.
fn run(s: Shape) -> (String, Option<Assumption>) {
    let Shape {
        in_a,
        in_b,
        b_publisher,
        go,
        subscriber,
    } = s;
    let app = |id: &str, deps: &[&str], src: String| AppSource {
        id: id.into(),
        name: format!("App {id}"),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files: vec![(format!("{id}.al"), src)],
    };
    let a_src = format!("{TABLE}{}", if in_a { ext(50102, "A") } else { String::new() });
    let b_src = if in_b { ext(50200, "B") } else { String::new() };
    let (w, mut l) = al_sema::lower::compile_apps_with(
        vec![
            app(A, &[], a_src),
            app(B, &[A], b_src),
            app(
                W,
                &[A, B],
                format!("{}{RUN}{}", ext(50050, "W"), if subscriber { SUBSCRIBER } else { "" }),
            ),
        ],
        vec![AppKind::Dependency, AppKind::Dependency, AppKind::Workspace],
        &Default::default(),
        None,
        Default::default(),
    );
    assert!(w.diagnostics.is_empty(), "{:?}", w.diagnostics);
    for a in &mut std::sync::Arc::make_mut(&mut l.program).apps {
        a.publisher = if a.id == B { b_publisher } else { "Partner" }.to_string();
    }
    let _ = take_hits();
    let got = al_testkit::Built::new(l).run_in("XO Run", go);
    let hits = take_hits();
    let hit = [
        Assumption::CrossAppTableExtTriggerOrder,
        Assumption::TableExtSameDependencyApp,
    ]
    .into_iter()
    .find(|a| hits.contains(a));
    (al_testkit::text(got), hit)
}

/// The measured placement: the table in A, the extensions in B and in the app under test. The visit order puts B (a
/// dependency of W) first, against the id order: flagged (corpus PR 1802 `Multi3_*`, B before the test app).
#[test]
fn extensions_outside_the_table_app_run_in_the_visit_order() {
    assert_eq!(
        run(SHAPE),
        ("B;W;".into(), Some(Assumption::CrossAppTableExtTriggerOrder))
    );
}

/// The table and an extension in dependency app A, one more in the app under test: A first, against the id order
/// (corpus PR 1812 XRecSameDepTests.al `SameAM_Insert_True`).
#[test]
fn an_extension_in_the_table_app_runs_first() {
    let shape = Shape {
        in_a: true,
        in_b: false,
        ..SHAPE
    };
    assert_eq!(run(shape), ("A;W;".into(), Some(Assumption::TableExtSameDependencyApp)));
}

/// A, then B, then the app under test, for Insert and Modify (corpus PR 1812 XRecSameDepTests.al `SameABM_Insert_True`,
/// `SameABM_Modify_True`).
#[test]
fn the_table_app_then_its_dependents_on_insert_and_modify() {
    for go in ["Go", "GoModify"] {
        let shape = Shape {
            in_a: true,
            go,
            ..SHAPE
        };
        assert_eq!(
            run(shape),
            ("A;B;W;".into(), Some(Assumption::TableExtSameDependencyApp)),
            "{go}"
        );
    }
}

/// A Modify across apps none of which is the table's: no cell measures it, main's id order, unflagged.
#[test]
fn a_modify_outside_the_table_app_keeps_the_id_order() {
    let shape = Shape {
        go: "GoModify",
        ..SHAPE
    };
    assert_eq!(run(shape), ("W;B;".into(), None));
}

/// A subscriber of the table's events with an extension in the table's app: not measured, main's id order, unflagged.
#[test]
fn a_subscriber_with_an_extension_in_the_table_app_keeps_the_id_order() {
    let shape = Shape {
        in_a: true,
        subscriber: true,
        ..SHAPE
    };
    assert_eq!(run(shape), ("W;A;B;".into(), None));
}

/// An extension in a Microsoft app: no order cell has one, so main's id order runs, unflagged (review of PR 9915 r5, H2),
/// also next to an extension in the table's app.
#[test]
fn an_extension_in_a_microsoft_app_keeps_the_id_order() {
    let shape = Shape {
        b_publisher: "Microsoft",
        ..SHAPE
    };
    assert_eq!(run(shape), ("W;B;".into(), None));
    let shape = Shape {
        in_a: true,
        b_publisher: "Microsoft",
        ..SHAPE
    };
    assert_eq!(run(shape), ("W;A;B;".into(), None));
}
