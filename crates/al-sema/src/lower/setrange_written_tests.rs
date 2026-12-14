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
    // A Code named alone is source V (`FieldRef.SetFilterSrcV#1`); main's id for it is `FieldRef.SetFilterTyped#1`.
    assert_eq!(
        first_call_id("X: Code[20];", "F.SetFilter('%1', X);"),
        "FieldRef.SetFilterSrcV#1"
    );
    assert_eq!(
        first_call_id("X: Code[20];", "F.SetFilter('%1', X + X);"),
        "FieldRef.SetFilterTyped#1"
    );
}

#[test]
fn one_label_in_a_setfilter_takes_the_label_id() {
    assert_eq!(
        first_call_id("L: Label 'x', Locked = true;", "F.SetFilter('<>%1', L);"),
        "FieldRef.SetFilterLabel#1"
    );
    // A Label in SetRange, or in a pair no cell measures (Label, Label is measured: `a_label_pair_takes_the_label_id_only_in_the_measured_orders`), keeps the catalog id.
    for (body, id) in [
        ("F.SetRange(L);", "FieldRef.SetRange#1"),
        ("F.SetFilter('%1|%2|%3', L, L, L);", "FieldRef.SetFilter#1"),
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
    assert_eq!(
        first_call_id("V: Variant;", "F.SetFilter('%1', V);"),
        "FieldRef.SetFilterVariant#1"
    );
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
        ("V: Variant;", "F.SetFilter('%1|%2', V, V);", "FieldRef.SetFilter#1"),
        ("", "F.SetFilter('a');", "FieldRef.SetFilter#1"),
        ("X: Date;", "Rec.SetRange(D, X);", "Record.SetRange#1"),
        ("", "Rec.SetRange(D);", "Record.SetRange#1"),
        ("V: Variant;", "Rec.SetRange(D, F2.Value(), V);", "Record.SetRange#1"),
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

/// A Text, Code or Label value of `Record.SetRange`, a Text or Code value of `Record.SetFilter`, and one `FieldRef.Value()` of
/// `Record.SetFilter` and `FieldRef.SetFilter` (al-runner issue 9656, corpus PR 2022: GuidFieldTextFilter.al,
/// GuidFieldTextFilterMore.al). Main's ids; a Label of `Record.SetFilter` takes the source id (the test below).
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

/// The source ids (corpus PR 1985: GuidSetFilterTextCells.al, GuidSetFilterMixedCells.al, GuidSetFilterShapeCells.al): the
/// source of each value is `V` (a Text or Code named alone, local or by-value parameter; a Guid named alone, local), `L` (a
/// text literal) or `B` (a Label).
#[test]
fn a_setfilter_with_measured_sources_takes_the_source_id() {
    let v = "X: Text; C: Code[20]; G: Guid; L: Label 'x', Locked = true; M: Label 'y', Locked = true;";
    for (body, id) in [
        ("Rec.SetFilter(D, '%1', X);", "Record.SetFilterSrcV#1"),
        ("Rec.SetFilter(D, '<>%1', C);", "Record.SetFilterSrcV#1"),
        ("Rec.SetFilter(D, '%1', 'x');", "Record.SetFilterSrcL#1"),
        ("Rec.SetFilter(D, '%1', L);", "Record.SetFilterSrcB#1"),
        ("Rec.SetFilter(D, '%1|%2', X, C);", "Record.SetFilterSrcVV#1"),
        ("Rec.SetFilter(D, '%1|%2', G, X);", "Record.SetFilterSrcVV#1"),
        ("Rec.SetFilter(D, '%1|%2', X, 'x');", "Record.SetFilterSrcVL#1"),
        ("Rec.SetFilter(D, '%1|%2', 'x', X);", "Record.SetFilterSrcLV#1"),
        ("Rec.SetFilter(D, '%1|%2', 'x', 'y');", "Record.SetFilterSrcLL#1"),
        ("Rec.SetFilter(D, '%1|%2', L, M);", "Record.SetFilterSrcBB#1"),
        ("Rec.SetFilter(D, '%1|%2', X, L);", "Record.SetFilterSrcVB#1"),
        ("Rec.SetFilter(D, '%1|%2', L, G);", "Record.SetFilterSrcBV#1"),
        ("F.SetFilter('%1', X);", "FieldRef.SetFilterSrcV#1"),
        ("F.SetFilter('%1', 'x');", "FieldRef.SetFilterSrcL#1"),
        ("F.SetFilter('%1|%2', X, 'x');", "FieldRef.SetFilterSrcVL#1"),
        ("F.SetFilter('%1|%2', L, M);", "FieldRef.SetFilterSrcBB#1"),
        ("F.SetFilter('%1|%2', X, L);", "FieldRef.SetFilterSrcVB#1"),
    ] {
        assert_eq!(first_call_id(v, body), id, "{body}");
    }
}

/// A by-value parameter is a source `V` for a Text or Code, not for a Guid; a `var` parameter is no source.
#[test]
fn parameters_are_sources_only_by_value() {
    let src = |sig: &str, body: &str| {
        let s = format!(
            "table 50100 T {{ fields {{ field(1; D; Date) {{ }} }} }}
codeunit 50100 C {{ procedure P({sig}) var Rec: Record T; begin {body} end; }}"
        );
        let ws = Workspace::load(
            vec![AppSource {
                id: "a".into(),
                name: "a".into(),
                dependencies: vec![],
                files: vec![("f.al".into(), s)],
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
    };
    assert_eq!(src("X: Text", "Rec.SetFilter(D, '%1', X);"), "Record.SetFilterSrcV#1");
    assert_eq!(
        src("var X: Text", "Rec.SetFilter(D, '%1', X);"),
        "Record.SetFilterText#1"
    );
    assert_eq!(src("G: Guid", "Rec.SetFilter(D, '%1|%2', G, G);"), "Record.SetFilter#1");
}

/// Every source no cell measures keeps main's id (HIGH 1 of the review of PR 10374): a global, a field, a procedure result,
/// an expression, an array element, a Guid value alone, an Integer, a Variant; a literal beside a Label, three values.
#[test]
fn an_unmeasured_source_keeps_main_id() {
    let v = "X: Text; G: Guid; I: Integer; A: array[2] of Text; L: Label 'x', Locked = true;";
    for (body, id) in [
        ("Rec.SetFilter(D, '%1', F2.Value());", "Record.SetFilterFieldRefValue#1"),
        ("Rec.SetFilter(D, '%1', X + 'a');", "Record.SetFilterText#1"),
        ("Rec.SetFilter(D, '%1', A[1]);", "Record.SetFilterText#1"),
        ("Rec.SetFilter(D, '%1', G);", "Record.SetFilter#1"),
        ("Rec.SetFilter(D, '%1|%2', G, G);", "Record.SetFilter#1"),
        ("Rec.SetFilter(D, '%1', I);", "Record.SetFilter#1"),
        ("Rec.SetFilter(D, '%1|%2', 'x', L);", "Record.SetFilter#1"),
        ("Rec.SetFilter(D, '%1|%2|%3', X, X, X);", "Record.SetFilter#1"),
        ("F.SetFilter('%1', L);", "FieldRef.SetFilterLabel#1"),
        ("F.SetFilter('%1', X + 'a');", "FieldRef.SetFilterTyped#1"),
        ("F.SetFilter('%1', G);", "FieldRef.SetFilterTyped#1"),
    ] {
        assert_eq!(first_call_id(v, body), id, "{body}");
    }
}
