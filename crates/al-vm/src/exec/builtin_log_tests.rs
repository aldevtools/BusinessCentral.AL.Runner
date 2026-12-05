//! Every builtin id compiles, as a statement of its own, to exactly one op that dispatches it and passes
//! `Session::note_dispatch` (an `Op::Builtin` or `Op::Special` of that id, [`Effect::Logged`]), or to a fault that raises
//! instead, and to no other op that is not [`Effect::Pure`]. A new fast path or special that runs a builtin without the
//! entry fails here (`fieldref_reach.rs` and the runner's log read every builtin through that entry).

use super::{Chunk, Effect, Op, compile};
use crate::ir::{Arg, Const, Expr, Place, Stmt};
use al_builtins::builtin_id::BuiltinId;

/// The builtin id a logged op dispatches (`None`: a DotNet call, which carries no id).
fn logged_id(c: &Chunk, op: &Op) -> Option<BuiltinId> {
    match op {
        Op::Builtin { s, .. } => Some(c.builtins[*s as usize].id),
        Op::Special { s, .. } => Some(c.specials[*s as usize].id),
        _ => None,
    }
}

#[test]
fn every_builtin_compiles_to_one_logged_op_or_a_fault() {
    let l = al_testkit::compile("codeunit 50990 \"Log Probe\" { procedure P() var I: Integer; begin end; }");
    let mut program = (*l.program).clone();
    let o = (0..program.objects.len())
        .find(|&o| program.objects[o].name == "Log Probe")
        .unwrap();
    let r = (program.objects[o].routines.iter().position(|r| r.name == "P")).unwrap();
    let catalog = al_builtins::catalog::Catalog::shared();
    let mut wrong = Vec::new();
    for id in BuiltinId::all() {
        let sig = catalog.by_id(id.name());
        let (instance, n) = sig.map_or((true, 1), |s| (s.instance, s.params.len()));
        let routine = &mut program.objects.get_mut(o).unwrap().routines[r];
        routine.expr_tys.clear();
        routine.body = vec![Stmt::Expr(Expr::Builtin {
            id,
            receiver: instance.then(|| Box::new(Arg::Ref(Place::Local(0)))),
            args: (0..n).map(|_| Arg::Value(Expr::Const(Const::Integer(0)))).collect(),
            ret_used: false,
        })]
        .into();
        let Some(c) = compile(&program, o, r, false) else {
            wrong.push(format!("{id}: no chunk"));
            continue;
        };
        let effects: Vec<Effect> = c.code.iter().map(Op::session_effect).collect();
        let logged: Vec<Option<BuiltinId>> = (c.code.iter().zip(&effects))
            .filter(|(_, e)| **e == Effect::Logged)
            .map(|(op, _)| logged_id(&c, op))
            .collect();
        let faults = c.code.iter().filter(|op| matches!(op, Op::Fault { .. })).count();
        let counted = effects
            .iter()
            .filter(|e| matches!(e, Effect::CountedCall | Effect::CountedRollback))
            .count();
        let ok = match (logged.as_slice(), faults, counted) {
            ([Some(l)], 0, 0) => *l == id,
            ([], f, 0) => f > 0,
            _ => false,
        };
        if !ok {
            wrong.push(format!("{id}: {:?}", c.code));
        }
    }
    assert!(wrong.is_empty(), "{} ids:\n{}", wrong.len(), wrong.join("\n"));
}
