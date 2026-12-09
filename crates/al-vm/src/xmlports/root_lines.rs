//! The root table element with `MaxOccurs = Once` and `MinOccurs = Zero` of an export that has a linked line table element
//! below it (`shape::zero_once_root_with_lines`): the two export ports of a partner EDI app (al-runner issue 6924), measured by
//! corpus PR 2069 (`XpRootTableOnceZeroExport.al`, ROZL_*, assumption `xmlport-root-once-zero-lines`).
//!
//! The root holds leaf text elements and one line table element. The line is linked to the root with LinkFields, holds leaf text
//! elements, and its only trigger is an OnAfterGetRecord that assigns one text variable from `Format` calls of its own fields
//! and constants (`Reference := Format(Line."Line No.") + '/' + Format(Line.Qty)`). The ports declare either everything the
//! cells declare (text elements with MaxOccurs = Once, the line with MaxOccurs = Unbounded) or nothing below the root (the
//! control ports); a mix is not measured.

use super::*;
use al_builtins::builtin_id::ids;
use ir::{Arg, BinOp, Expr, Place};

/// Whether root `top` has the measured OnAfterGetRecord, no OnPostXmlPort, and the measured text elements and one measured
/// linked line element below it.
pub(super) fn measured(schema: &Schema, top: usize) -> bool {
    let no_post = !schema.engine.program.objects[schema.object]
        .routines
        .iter()
        .any(|r| r.is_trigger && r.name.eq_ignore_ascii_case("OnPostXmlPort"));
    no_post && root_body_measured(schema, top) && measured_children(schema, top)
}

/// The root's OnAfterGetRecord is one assignment of a field of the root record to a text variable (ROZL_*:
/// `DocumentNumber := Document."No."`); no other body (not none, not a flow request) is measured with a line below the root.
fn root_body_measured(schema: &Schema, top: usize) -> bool {
    let (Some(slot), Some(r)) = (schema.node(top).slot, schema.node(top).trigger("onaftergetrecord")) else {
        return false;
    };
    let program = &schema.engine.program;
    let routine = &program.objects[schema.object].routines[r];
    let stmts: Vec<&ir::Stmt> = routine
        .body
        .stmts()
        .iter()
        .filter(|s| !matches!(s, ir::Stmt::Pos(_)))
        .collect();
    let [ir::Stmt::Assign(Place::Global(g), e)] = stmts.as_slice() else {
        return false;
    };
    // The lowering converts the field's value to the variable's type.
    let e = if let Expr::Convert(_, inner) = e { &**inner } else { e };
    matches!(e, Expr::Load(Place::Field(base, _)) if matches!(**base, Place::Global(b) if b == slot))
        && text_global(schema, *g)
}

fn text_global(schema: &Schema, g: usize) -> bool {
    schema.engine.program.objects[schema.object]
        .globals
        .get(g)
        .is_some_and(|s| matches!(s.ty, al_builtins::value::RtType::Text(_)))
}

fn measured_children(schema: &Schema, top: usize) -> bool {
    let kids = schema.children(top);
    let (lines, texts): (Vec<usize>, Vec<usize>) = kids
        .iter()
        .partition(|&&k| schema.node(k).kind == ir::XmlNodeKind::Table);
    let [line] = lines[..] else {
        return false;
    };
    // Either all root text elements declare MaxOccurs = Once (the ports with the declarations) or none does (the control port).
    let declared = texts
        .first()
        .is_some_and(|&k| schema.node(k).max_unbounded == Some(false));
    // Every text element comes before the line (nodes are numbered in schema order); an element after it is not measured.
    !texts.is_empty()
        && texts.iter().all(|&k| k < line && text_element(schema, k, declared))
        && line_element(schema, top, line)
}

/// A leaf text element: without triggers, MaxOccurs = Once exactly when `declared`.
fn text_element(schema: &Schema, k: usize, declared: bool) -> bool {
    let m = schema.node(k);
    m.kind == ir::XmlNodeKind::Text
        && m.triggers.is_empty()
        && !m.min_zero
        && m.max_unbounded == declared.then_some(false)
        && !m.unbound
        && schema.children(k).is_empty()
}

fn line_element(schema: &Schema, top: usize, line: usize) -> bool {
    let n = schema.node(line);
    // MaxOccurs = Unbounded or none: an explicit one on a linked table element is the default (`xmlports.rs`, TS_Linked_Unbounded_*),
    // and MinOccurs = Once is the default of a linked one on an export (XpNestedMinOnceExport.al NMO_LinkedMin_Export).
    matches!(n.max_unbounded, None | Some(true))
        && !n.min_zero
        && n.parent == Some(top)
        && n.link_node == Some(top)
        && !n.link_fields.is_empty()
        && !n.use_temporary
        && n.source_view.is_none()
        && n.calc_fields.is_empty()
        && n.triggers.iter().all(|(name, _)| name == "onaftergetrecord")
        && n.trigger("onaftergetrecord")
            .is_none_or(|r| body_measured(schema, line, r))
        && {
            // The line's own text elements declare nothing (ROZL_*: `textelement(Reference) { }`).
            let kids = schema.children(line);
            !kids.is_empty() && kids.iter().all(|&k| text_element(schema, k, false))
        }
}

/// The body of the line's OnAfterGetRecord is one assignment to a text variable of constants and `Format` of its own fields,
/// joined with `+` (ROZL_*: `Reference := Format(Line."Line No.") + '/' + Format(Line.Qty)`).
fn body_measured(schema: &Schema, line: usize, r: usize) -> bool {
    let Some(slot) = schema.node(line).slot else {
        return false;
    };
    let program = &schema.engine.program;
    let routine = &program.objects[schema.object].routines[r];
    let stmts: Vec<&ir::Stmt> = routine
        .body
        .stmts()
        .iter()
        .filter(|s| !matches!(s, ir::Stmt::Pos(_)))
        .collect();
    let [ir::Stmt::Assign(Place::Global(g), e)] = stmts.as_slice() else {
        return false;
    };
    text_global(schema, *g) && concatenation(e, slot)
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
