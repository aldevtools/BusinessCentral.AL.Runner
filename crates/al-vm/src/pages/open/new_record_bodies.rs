//! The code the probe's triggers run (`new_record_error.rs`): corpus PR 2359, NreOpenModes.al pages 91174-91177 and codeunit 91172
//! "NRE Log". OnNewRecord calls one codeunit procedure that counts, appends to a trail and raises `Error(..)` under a flag;
//! OnOpenPage (and an OnOpenPageEvent subscriber) calls a counting procedure and `Rec.SetRange(Id, 100, 200)` under a flag.
//!
//! `trigger_bodies_measured` lets a page through only when every routine its OnNewRecord, OnOpenPage and OnOpenPageEvent
//! subscribers can reach does nothing the probe's does not: reads, text and number arithmetic, a `Text.StrPos`, `Error(..)`, a
//! `Rec.SetRange` (open page only), an `If`, an assignment to a local or to a global of a codeunit, and a call of a procedure of
//! a codeunit that passes the same test (four levels deep at most). An assignment to a field, a `Message`, a `Confirm`, a
//! `TestField`, a `FindFirst`, a `Reset`, a write or any other call is not measured: the page keeps main's answer.
use super::*;
use al_builtins::builtin_id::BuiltinId;
use al_ir as ir;

/// Calls of procedures that may follow each other: the probe's trigger reaches `NRE Log` once.
const MAX_DEPTH: usize = 4;
/// The built-ins the probe's routines call besides `Error`: `Text.StrPos` (the trail), and in OnOpenPage `Record.SetRange`.
const PURE_BUILTINS: &[&str] = &["Text.StrPos#1"];
const ERROR_BUILTINS: &[&str] = &["Dialog.Error#1", "Dialog.ErrorConstant#1"];
const FILTER_BUILTINS: &[&str] = &["Record.SetRange#1"];

/// What a routine may do besides the pure statements.
#[derive(Clone, Copy)]
struct Allowed {
    /// `Rec.SetRange` (the OnOpenPage cell).
    filter: bool,
}

fn builtin_in(id: BuiltinId, names: &[&str]) -> bool {
    names.iter().any(|n| BuiltinId::of(n) == Some(id))
}

fn expr_measured(program: &ir::Program, e: &ir::Expr, allowed: Allowed, depth: usize) -> bool {
    let sub = |e: &ir::Expr| expr_measured(program, e, allowed, depth);
    match e {
        ir::Expr::Const(_) | ir::Expr::Load(_) => true,
        ir::Expr::Unary(_, a) | ir::Expr::Convert(_, a) => sub(a),
        ir::Expr::Binary(_, a, b) => sub(a) && sub(b),
        ir::Expr::Ternary(a, b, c) => sub(a) && sub(b) && sub(c),
        ir::Expr::Call {
            object,
            routine,
            instance,
            args,
            try_call: false,
        } => {
            instance.as_deref().is_none_or(sub)
                && args.iter().all(|a| matches!(a, ir::Arg::Value(v) if sub(v)))
                && depth < MAX_DEPTH
                && program.objects.get(*object).is_some_and(|o| o.kind == ir::ObjKind::Codeunit)
                && routine_measured(program, *object, *routine, Allowed { filter: false }, depth + 1)
        }
        ir::Expr::Builtin { id, receiver, args, .. } => {
            let known = builtin_in(*id, PURE_BUILTINS)
                || builtin_in(*id, ERROR_BUILTINS)
                || (allowed.filter && builtin_in(*id, FILTER_BUILTINS));
            known
                && receiver.as_deref().is_none_or(|a| match a {
                    ir::Arg::Value(v) => sub(v),
                    ir::Arg::Ref(_) => true,
                })
                && args.iter().all(|a| matches!(a, ir::Arg::Value(v) if sub(v)))
        }
        _ => false,
    }
}

fn stmts_measured(program: &ir::Program, object: usize, stmts: &[ir::Stmt], allowed: Allowed, depth: usize) -> bool {
    let in_codeunit = program.objects[object].kind == ir::ObjKind::Codeunit;
    stmts.iter().all(|s| match s {
        ir::Stmt::Pos(_) | ir::Stmt::Assume(_) | ir::Stmt::TddMark(_) => true,
        ir::Stmt::Expr(e) | ir::Stmt::Exit(Some(e)) => expr_measured(program, e, allowed, depth),
        ir::Stmt::Exit(None) => true,
        ir::Stmt::If(c, a, b) => {
            expr_measured(program, c, allowed, depth)
                && stmts_measured(program, object, a, allowed, depth)
                && stmts_measured(program, object, b, allowed, depth)
        }
        ir::Stmt::Assign(place, e) => {
            let own = match place {
                ir::Place::Local(_) => true,
                ir::Place::Global(_) => in_codeunit,
                _ => false,
            };
            own && expr_measured(program, e, allowed, depth)
        }
        _ => false,
    })
}

fn routine_measured(program: &ir::Program, object: usize, routine: usize, allowed: Allowed, depth: usize) -> bool {
    program.objects[object]
        .routines
        .get(routine)
        .is_some_and(|r| stmts_measured(program, object, r.body.stmts(), allowed, depth))
}

impl Session {
    /// The bodies of the page's OnNewRecord, OnOpenPage and of every OnOpenPageEvent subscriber are the measured kind (see the
    /// module header).
    pub(super) fn trigger_bodies_measured(&self, st: &St) -> bool {
        let engine = self.engine();
        let object = st.borrow().object as usize;
        let program = &engine.program;
        let page = page_of(&engine, st);
        let triggers = page.triggers.iter().all(|(name, r)| {
            let filter = name == "onopenpage";
            routine_measured(program, object, *r, Allowed { filter }, 0)
        });
        triggers
            && engine
                .events
                .subscribers_of(object)
                .iter()
                .all(|(o, r)| routine_measured(program, *o, *r, Allowed { filter: true }, 0))
    }
}
