//! `setrange_written_id`: the id lowering gives a `FieldRef.SetRange`, `FieldRef.SetFilter` or `Record.SetRange` call by how
//! its values are written (al-vm `setrange_convert` converts a value of another type than the field's by it, al-runner
//! issue 8857).

use crate::workspace::{AppSource, Workspace};
use al_ir as ir;

/// The builtin id of the first statement of procedure `P` with locals `vars` and body `body`.
fn first_call_id(vars: &str, body: &str) -> String {
    let src = format!(
        "table 50100 T {{ fields {{ field(1; Id; Integer) {{ }} field(2; D; Date) {{ }} }} }}
codeunit 50100 C {{ procedure P() var R: RecordRef; F: FieldRef; F2: FieldRef; Rec: Record T; {vars} begin {body} end; }}"
    );
    let ws = Workspace::load(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("f.al".into(), src)],
        }],
        &Default::default(),
    );
    let members = crate::members::build(&ws);
    let checked = crate::check::check(&ws, &members, &al_builtins::catalog::Catalog::load());
    let l = super::lower_with_positions(&ws, &members, &checked, false);
    let p = l
        .program
        .objects
        .iter()
        .flat_map(|o| &o.routines)
        .find(|r| r.name == "P")
        .expect("P");
    match &p.body[0] {
        ir::Stmt::Expr(ir::Expr::Builtin { id, .. }) => id.name().to_string(),
        s => panic!("{s:?}"),
    }
}

#[test]
fn typed_values_take_the_typed_id() {
    for (vars, body) in [
        ("", "F.SetRange(20240101);"),
        ("X: Integer;", "F.SetRange(X, X);"),
        ("X: Text;", "F.SetRange(X);"),
        ("X: Date;", "F.SetRange(X, 20240101D);"),
    ] {
        assert_eq!(first_call_id(vars, body), "FieldRef.SetRangeTyped#1", "{body}");
    }
    assert_eq!(
        first_call_id("X: Code[20];", "F.SetFilter('%1', X);"),
        "FieldRef.SetFilterTyped#1"
    );
}

/// The forms a pinned cell writes take the Boolean id; every other one keeps the id of a typed value.
#[test]
fn one_boolean_takes_the_boolean_id_when_a_cell_writes_it_so() {
    for (vars, body, id) in [
        ("X: Boolean;", "F.SetRange(X);", "FieldRef.SetRangeBoolean#1"),
        ("", "F.SetRange(true);", "FieldRef.SetRangeBoolean#1"),
        ("X: Boolean;", "F.SetFilter('%1', X);", "FieldRef.SetFilterBoolean#1"),
        ("", "F.SetFilter('%1', false);", "FieldRef.SetFilterBoolean#1"),
        ("X: Boolean;", "F.SetRange(X, X);", "FieldRef.SetRangeTyped#1"),
        ("X: Boolean;", "F.SetRange((X));", "FieldRef.SetRangeTyped#1"),
        ("X: Boolean;", "F.SetRange(not X);", "FieldRef.SetRangeTyped#1"),
        (
            "X: array[2] of Boolean;",
            "F.SetRange(X[1]);",
            "FieldRef.SetRangeTyped#1",
        ),
        ("X: Boolean;", "F.SetFilter('%1', not X);", "FieldRef.SetFilterTyped#1"),
        (
            "X: Boolean;",
            "F.SetFilter('%1|%2', X, X);",
            "FieldRef.SetFilterTyped#1",
        ),
    ] {
        assert_eq!(first_call_id(vars, body), id, "{body}");
    }
}

#[test]
fn one_label_in_a_setfilter_takes_the_label_id() {
    assert_eq!(
        first_call_id("L: Label 'x', Locked = true;", "F.SetFilter('<>%1', L);"),
        "FieldRef.SetFilterLabel#1"
    );
    // A Label in SetRange, or with a second value, keeps the catalog id.
    for (body, id) in [
        ("F.SetRange(L);", "FieldRef.SetRange#1"),
        ("F.SetFilter('%1|%2', L, L);", "FieldRef.SetFilter#1"),
    ] {
        assert_eq!(first_call_id("L: Label 'x', Locked = true;", body), id, "{body}");
    }
}

#[test]
fn variant_values_take_the_variant_id() {
    for body in ["F.SetRange(V);", "F.SetRange(V, V);"] {
        assert_eq!(
            first_call_id("V: Variant;", body),
            "FieldRef.SetRangeVariant#1",
            "{body}"
        );
    }
    for body in [
        "F.SetFilter('%1', V);",
        "F.SetFilter('%1|%2', V, V);",
        "F.SetFilter('%1|%2|%3', V, V, V);",
    ] {
        assert_eq!(
            first_call_id("V: Variant;", body),
            "FieldRef.SetFilterVariant#1",
            "{body}"
        );
    }
    assert_eq!(
        first_call_id("V: Variant;", "Rec.SetRange(D, V);"),
        "Record.SetRangeVariant#1"
    );
}

#[test]
fn a_variant_and_a_typed_value_take_the_mixed_id() {
    for body in ["F.SetRange(V, 20240101);", "F.SetRange(20240101, V);"] {
        assert_eq!(first_call_id("V: Variant;", body), "FieldRef.SetRangeMixed#1", "{body}");
    }
}

#[test]
fn every_other_shape_keeps_the_catalog_id() {
    for (vars, body, id) in [
        ("", "F.SetRange();", "FieldRef.SetRange#1"),
        ("V: Variant;", "F.SetRange(V, F2.Value());", "FieldRef.SetRange#1"),
        ("", "F.SetRange(F2);", "FieldRef.SetRange#1"),
        ("V: Variant;", "F.SetFilter('%1|%2', V, 5);", "FieldRef.SetFilter#1"),
        ("", "F.SetFilter('a');", "FieldRef.SetFilter#1"),
        ("X: Date;", "Rec.SetRange(D, X);", "Record.SetRange#1"),
        ("", "Rec.SetRange(D);", "Record.SetRange#1"),
        ("V: Variant;", "Rec.SetRange(D, F2.Value(), V);", "Record.SetRange#1"),
        ("X: Date;", "Rec.SetFilter(D, '%1', X);", "Record.SetFilter#1"),
        (
            "V: Variant;",
            "Rec.SetFilter(D, '%1|%2', V, 20240101D);",
            "Record.SetFilter#1",
        ),
        // Two values, a Record.SetRange of two values, a value of a type lowering does not know: the catalog id.
        (
            "",
            "Rec.SetFilter(D, '%1|%2', F2.Value(), F2.Value());",
            "Record.SetFilter#1",
        ),
        ("X: Text;", "Rec.SetRange(D, X, X);", "Record.SetRange#1"),
        ("X: Text;", "Rec.SetFilter(D, '%1|%2', X, X);", "Record.SetFilter#1"),
        (
            "X: Text;",
            "Rec.SetFilter(D, '%1|%2', X, F2.Value());",
            "Record.SetFilter#1",
        ),
        ("", "Rec.SetFilter(D, 'a');", "Record.SetFilter#1"),
        (
            "X: Integer;",
            "F.SetFilter('%1|%2', X, F2.Value());",
            "FieldRef.SetFilter#1",
        ),
    ] {
        assert_eq!(first_call_id(vars, body), id, "{body}");
    }
}

/// The shapes corpus PR 1677 adds (SrcIntegerIntoCodeShapes.al): `Record.SetRange` with two Variants (rec_setrange_range),
/// `Record.SetFilter` with Variants (rec_setfilter_pct1, rec_setfilter_range, rec_setfilter_ne), `FieldRef.SetFilter` with more
/// typed values (fr_setfilter_or), one `FieldRef.Value()` as the value (rec_fieldref_value, fr_value_of_integer_field) and a
/// range of a Variant and a `FieldRef.Value()` in `Record.SetRange` (rec_range_variant_fieldrefvalue).
#[test]
fn the_shapes_of_corpus_pr_1677_take_their_ids() {
    for (vars, body, id) in [
        ("V: Variant;", "Rec.SetRange(D, V, V);", "Record.SetRangeVariant#1"),
        ("V: Variant;", "Rec.SetFilter(D, '%1', V);", "Record.SetFilterVariant#1"),
        (
            "V: Variant;",
            "Rec.SetFilter(D, '%1..%2', V, V);",
            "Record.SetFilterVariant#1",
        ),
        (
            "X: Integer;",
            "F.SetFilter('%1|%2', X, X);",
            "FieldRef.SetFilterTyped#1",
        ),
        ("", "Rec.SetRange(D, F2.Value());", "Record.SetRangeFieldRefValue#1"),
        ("", "F.SetRange(F2.Value());", "FieldRef.SetRangeFieldRefValue#1"),
        ("", "F.SetRange(F2.Value);", "FieldRef.SetRangeFieldRefValue#1"),
        // rec_range_variant_fieldrefvalue
        (
            "V: Variant;",
            "Rec.SetRange(D, V, F2.Value());",
            "Record.SetRangeVariantFieldRefValue#1",
        ),
    ] {
        assert_eq!(first_call_id(vars, body), id, "{body}");
    }
}

/// A Text, Code or Label value of `Record.SetRange` and `Record.SetFilter`, and one `FieldRef.Value()` of `Record.SetFilter`
/// and `FieldRef.SetFilter` (al-runner issue 9656, corpus PR 2022: GuidFieldTextFilter.al, GuidFieldTextFilterMore.al).
#[test]
fn a_text_value_and_a_fieldref_value_take_their_ids() {
    for (vars, body, id) in [
        ("X: Text[100];", "Rec.SetRange(D, X);", "Record.SetRangeText#1"),
        ("X: Code[50];", "Rec.SetRange(D, X);", "Record.SetRangeText#1"),
        (
            "",
            "Rec.SetRange(D, '{00000000-0000-0000-0000-000000000000}');",
            "Record.SetRangeText#1",
        ),
        (
            "L: Label 'x', Locked = true;",
            "Rec.SetRange(D, L);",
            "Record.SetRangeText#1",
        ),
        ("X: Text;", "Rec.SetFilter(D, '<>%1', X);", "Record.SetFilterText#1"),
        ("X: Code[50];", "Rec.SetFilter(D, '>%1', X);", "Record.SetFilterText#1"),
        ("", "Rec.SetFilter(D, '%1', 'x');", "Record.SetFilterText#1"),
        (
            "L: Label 'x', Locked = true;",
            "Rec.SetFilter(D, '<>%1', L);",
            "Record.SetFilterText#1",
        ),
        (
            "",
            "Rec.SetFilter(D, '<>%1', F2.Value());",
            "Record.SetFilterFieldRefValue#1",
        ),
        (
            "",
            "F.SetFilter('<>%1', F2.Value());",
            "FieldRef.SetFilterFieldRefValue#1",
        ),
        (
            "",
            "F.SetFilter('%1', F2.Value());",
            "FieldRef.SetFilterFieldRefValue#1",
        ),
    ] {
        assert_eq!(first_call_id(vars, body), id, "{body}");
    }
}
