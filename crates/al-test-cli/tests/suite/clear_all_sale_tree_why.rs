//! The refusal text of `ClearAll()` over a codeunit tree the tree rule of `sale_tree.rs` does not serve: after the fact
//! the store rule fails, it names the first fact of the tree rule the tree fails (`TreeFail::describe`), so a reader
//! sees which node blocks the tree. Shapes: the view node of corpus PR 1810 with an Integer global (neighbor NV1), and a
//! session that holds the view through an Interface variable (the IfaceVar file of PR 1810). A diagnostic only (ADR-009).

use al_test_cli::report::Outcome;

/// A sale tree of PR 1810 in small: "WS Sale" (level 0) holds "WS Front" (1), which holds the SingleInstance "WS Sess"
/// (2), which holds the sale back, a Text (so no node of an interface tree of PR 1805) and the view through global
/// `View` of type `held_as`.
fn tree(view_globals: &str, held_as: &str, take: &str) -> String {
    format!(
        r#"
interface "WS Face" {{ procedure Get(): Integer; }}
codeunit 62950 "WS View" implements "WS Face" {{ var J: JsonObject; {view_globals}
    procedure Get(): Integer begin exit(J.Keys().Count()); end;
    procedure Dirty() begin J.Add('k', 1); end; }}
codeunit 62951 "WS Sess" {{ SingleInstance = true; var Sale: Codeunit "WS Sale"; View: {held_as}; Note: Text;
    procedure Take(S: Codeunit "WS Sale") var V: Codeunit "WS View"; begin Sale := S; {take} end; }}
codeunit 62952 "WS Front" {{ var Sess: Codeunit "WS Sess"; N: Integer;
    procedure Hook(S: Codeunit "WS Sale") begin Sess.Take(S); N += 1; end; }}
codeunit 62953 "WS Sale" {{ var Front: Codeunit "WS Front"; N: Integer;
    procedure Init(Me: Codeunit "WS Sale") begin Front.Hook(Me); N += 1; end; }}
codeunit 62954 "WS Tests" {{ Subtype = Test; var S: Codeunit "WS Sale";
    [Test] procedure Tree_ClearAll() begin S.Init(S); ClearAll(); end; }}
"#
    )
}

/// The refusal of the one test of `src`.
fn refusal(src: &str) -> String {
    match al_testkit::outcomes_in(src, "WS Tests").as_slice() {
        [(_, Outcome::NotRun(why))] => why.clone(),
        other => panic!("one refused test expected: {other:?}"),
    }
}

#[test]
fn a_view_with_an_integer_global_is_named() {
    let why = refusal(&tree(
        "Extra: Integer;",
        r#"Codeunit "WS View""#,
        "V.Dirty(); View := V;",
    ));
    assert!(
        why.contains(
            "as a codeunit tree: codeunit \"WS View\" at level 3 of the codeunit tree is no node a cell measures: it \
             implements an interface and its global \"Extra\" is no JsonObject, JsonArray, Guid, Boolean or Enum"
        ),
        "{why}"
    );
}

#[test]
fn a_session_holding_the_view_through_an_interface_is_named() {
    let why = refusal(&tree("", r#"Interface "WS Face""#, "V.Dirty(); View := V;"));
    assert!(
        why.contains(
            "as a codeunit tree: codeunit \"WS Sess\" at level 2 of the codeunit tree is no node a cell measures: its \
             global \"View\" is of a kind no cell of the codeunit tree declares"
        ),
        "{why}"
    );
}
