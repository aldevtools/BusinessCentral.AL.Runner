//! The root table element with `MaxOccurs = Once` and `MinOccurs = Zero` of an export that has a linked line table element
//! below it (`shape::zero_once_root_with_lines`): the two export ports of a partner EDI app (al-runner issue 6924), measured by
//! corpus PR 2069 (`XpRootTableOnceZeroExport.al`, ROZL_*, assumption `xmlport-root-once-zero-lines`).
//!
//! The root holds leaf text elements and one line table element. The line is linked to the root with LinkFields, holds leaf text
//! elements, and its only trigger is an OnAfterGetRecord that assigns one of the line's own text elements from `Format` calls of
//! its own fields and constants (`Reference := Format(Line."Line No.") + '/' + Format(Line.Qty)`); the root's only trigger is an
//! OnAfterGetRecord that assigns one of the root's own text elements from a field of the root record. The port holds no other
//! trigger or procedure and no request page. The ports declare either everything the cells declare (root text elements with
//! MinOccurs = Once and MaxOccurs = Once, the line with MinOccurs = Once and MaxOccurs = Unbounded, the line's text elements
//! bare) or nothing below the root (the control port); every other mix of declarations is not measured. The run is the static
//! `Xmlport.Export(Id, OutStream, Record)` with a filtered record (`refuse_unmeasured_run_form`).

use super::*;
use al_builtins::builtin_id::ids;
use ir::{Arg, BinOp, Expr, Place};

/// Whether root `top` is the measured port: its two OnAfterGetRecord triggers are the only routines, the root's is one assignment
/// of a field of the root record to a text element of the root, the measured text elements and one measured linked line element
/// below it, and no request page.
pub(super) fn measured(schema: &Schema, top: usize) -> bool {
    let kids = schema.children(top);
    let (lines, texts): (Vec<usize>, Vec<usize>) = kids
        .iter()
        .partition(|&&k| schema.node(k).kind == ir::XmlNodeKind::Table);
    let [line] = lines[..] else {
        return false;
    };
    let (Some(root_trigger), Some(line_trigger)) = (
        schema.node(top).trigger("onaftergetrecord"),
        schema.node(line).trigger("onaftergetrecord"),
    ) else {
        return false;
    };
    // Neither OnInitXmlPort, OnPreXmlPort, OnPostXmlPort nor a procedure: the ROZL_* ports have none.
    let two_triggers_only =
        schema.engine.program.objects[schema.object].routines.len() == 2 && root_trigger != line_trigger;
    // Either all declarations of the cells or none (ROZL_Utf16MinOnce, ROZL_Utf8MinOnce against ROZL_Utf16Default).
    let declared = texts.first().is_some_and(|&k| schema.node(k).min_once);
    two_triggers_only
        && !schema.xp().request_page
        && root_body_measured(schema, top, root_trigger)
        && !texts.is_empty()
        // Every text element comes before the line (nodes are numbered in schema order); an element after it is not measured.
        && texts.iter().all(|&k| k < line && text_element(schema, k, declared))
        && line_element(schema, top, line, line_trigger, declared)
}

/// Refuses an export of a port with the measured root that runs in a form no cell measures: every ROZL_* cell is the static
/// `Xmlport.Export(Id, OutStream, Head)` with a record that carries a filter (SetRecFilter, SetRange, SetFilter). `record` is the
/// static call's record argument, `None` for the instance form.
pub(super) fn refuse_unmeasured_run_form(schema: &Schema, record: Option<&Value>) -> Result<(), Signal> {
    let filtered = matches!(record, Some(Value::Record(r)) if !r.borrow().filters.is_empty());
    let root_with_lines = schema
        .xp()
        .nodes
        .iter()
        .position(|n| n.parent.is_none())
        .is_some_and(|top| shape::zero_once_root_with_lines(schema, top));
    if root_with_lines && !filtered {
        return unsupported(
            "XmlPort export of a root with MaxOccurs = Once and a linked line element other than the static Export with a filtered record (not pinned)",
        );
    }
    Ok(())
}

/// The root's OnAfterGetRecord `r` is one assignment of a field of the root record to a text element of the root (ROZL_*:
/// `DocumentNumber := Document."No."`); no other body (not none, not a flow request) is measured with a line below the root.
fn root_body_measured(schema: &Schema, top: usize, r: usize) -> bool {
    let (Some(slot), Some(e)) = (schema.node(top).slot, own_text_assignment(schema, top, r)) else {
        return false;
    };
    // The lowering converts the field's value to the variable's type.
    let e = if let Expr::Convert(_, inner) = e { &**inner } else { e };
    matches!(e, Expr::Load(Place::Field(base, _)) if matches!(**base, Place::Global(b) if b == slot))
}

/// The value of the one statement of trigger routine `r` of table element `node` when it assigns a text element of `node` itself
/// (not one of another element and not a variable that is no element: ROZL_* assign `DocumentNumber` in the root and `Reference`
/// in the line).
fn own_text_assignment(schema: &Schema, node: usize, r: usize) -> Option<&Expr> {
    let (g, e) = single_global_assign(schema, r)?;
    schema
        .children(node)
        .iter()
        .any(|&k| schema.node(k).kind == ir::XmlNodeKind::Text && schema.node(k).slot == Some(g))
        .then_some(e)
}

/// The one statement of trigger routine `r` when it is an assignment to a global variable: its slot and the value.
fn single_global_assign(schema: &Schema, r: usize) -> Option<(usize, &Expr)> {
    let routine = &schema.engine.program.objects[schema.object].routines[r];
    let mut stmts = routine.body.stmts().iter().filter(|s| !matches!(s, ir::Stmt::Pos(_)));
    match (stmts.next(), stmts.next()) {
        (Some(ir::Stmt::Assign(Place::Global(g), e)), None) => Some((*g, e)),
        _ => None,
    }
}

/// A leaf text element: without triggers, MinOccurs = Once and MaxOccurs = Once exactly when `declared`, else neither.
fn text_element(schema: &Schema, k: usize, declared: bool) -> bool {
    let m = schema.node(k);
    m.kind == ir::XmlNodeKind::Text
        && m.triggers.is_empty()
        && !m.min_zero
        && m.min_once == declared
        && m.max_unbounded == declared.then_some(false)
        && !m.unbound
        && !m.big_text
        && schema.children(k).is_empty()
}

/// The linked line element: MinOccurs = Once and MaxOccurs = Unbounded exactly when `declared`, else neither (ROZL_*), an
/// OnAfterGetRecord `r` of the measured body, and text elements that declare nothing (ROZL_*: `textelement(Reference) { }`).
fn line_element(schema: &Schema, top: usize, line: usize, r: usize, declared: bool) -> bool {
    let n = schema.node(line);
    !n.min_zero
        && n.min_once == declared
        && n.max_unbounded == declared.then_some(true)
        && n.parent == Some(top)
        && n.link_node == Some(top)
        && !n.link_fields.is_empty()
        && !n.use_temporary
        && n.source_view.is_none()
        && n.calc_fields.is_empty()
        && n.triggers.iter().all(|(name, _)| name == "onaftergetrecord")
        && body_measured(schema, line, r)
        && {
            let kids = schema.children(line);
            !kids.is_empty() && kids.iter().all(|&k| text_element(schema, k, false))
        }
}

/// The body of the line's OnAfterGetRecord is one assignment to a text element of the line of constants and `Format` of its own
/// fields, joined with `+` (ROZL_*: `Reference := Format(Line."Line No.") + '/' + Format(Line.Qty)`).
fn body_measured(schema: &Schema, line: usize, r: usize) -> bool {
    let (Some(slot), Some(e)) = (schema.node(line).slot, own_text_assignment(schema, line, r)) else {
        return false;
    };
    concatenation(e, slot)
}

fn concatenation(e: &Expr, slot: usize) -> bool {
    match e {
        Expr::Convert(_, inner) => concatenation(inner, slot),
        Expr::Binary(BinOp::Add, a, b) => concatenation(a, slot) && concatenation(b, slot),
        Expr::Const(ir::Const::Text(_)) => true,
        Expr::Builtin {
            id,
            receiver: None,
            args,
            ..
        } if *id == ids::SYSTEM_FORMAT_1 => matches!(
            args.as_slice(),
            [Arg::Value(Expr::Load(Place::Field(base, _)))] if matches!(**base, Place::Global(g) if g == slot)
        ),
        _ => false,
    }
}
