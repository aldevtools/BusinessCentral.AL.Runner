//! The cross-app order of table extension insert triggers (`ext_validate_order.rs` `Session::ext_triggers_in_order`,
//! assumption `cross-app-table-ext-trigger-order`): served only where every app is as in an order cell of corpus PRs 1802 and
//! 1812 (known, outside Microsoft's apps, not the table's app); every other placement keeps main's id order, unflagged.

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
}
"#;

/// Runs an `Insert(true)` on "XO Row" (table of dependency app A) with an extension in A when `in_a`, one in dependency app B
/// (on A) when `in_b`, and one in the app under test W (id 50050, the lowest); B's publisher is `b_publisher`. The log of
/// the extensions' OnInsert, and whether the order assumption was noted.
fn run(in_a: bool, in_b: bool, b_publisher: &str) -> (String, bool) {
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
            app(W, &[A, B], format!("{}{RUN}", ext(50050, "W"))),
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
    let got = al_testkit::Built::new(l).run_in("XO Run", "Go");
    let hit = take_hits().contains(&Assumption::CrossAppTableExtTriggerOrder);
    (al_testkit::text(got), hit)
}

/// The measured placement: the table in A, the extensions in B and in the app under test. The visit order puts B (a
/// dependency of W) first, against the id order: flagged (corpus PR 1802 `Multi3_*`, B before the test app).
#[test]
fn extensions_outside_the_table_app_run_in_the_visit_order() {
    assert_eq!(run(false, true, "Partner"), ("B;W;".into(), true));
}

/// An extension in the table's own app: no order cell has one, so main's id order runs, unflagged (review of PR 9915 r5, H2).
#[test]
fn an_extension_in_the_table_app_keeps_the_id_order() {
    assert_eq!(run(true, false, "Partner"), ("W;A;".into(), false));
}

/// An extension in a Microsoft app: no order cell has one, so main's id order runs, unflagged (review of PR 9915 r5, H2).
#[test]
fn an_extension_in_a_microsoft_app_keeps_the_id_order() {
    assert_eq!(run(false, true, "Microsoft"), ("W;B;".into(), false));
}
