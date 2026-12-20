//! Whether the Boolean of the shared trace codeunit can ever be true (issue 11008), decided from the program alone, so the
//! answer does not depend on when it is asked or on which test codeunit ran before.
//!
//! The Boolean is a global of a codeunit: only the codeunit's own routines can write it (`:=`, or by reference), and a
//! routine that assigns it from its parameter writes what its callers pass. It stays false when every write is the constant
//! false, or the value of a by-value parameter of a routine that every call in the program (direct or through an interface)
//! calls with the constant false. The pinned corpus never calls `WriteTable(true)` (corpus b9d177abd,
//! SHTrace.Codeunit.al:41-44 is the one writer; no call outside it), so there the trace's Add only appends to its list.
//! One scan of the program per codeunit and slot, kept in `Engine::trace_never_on`.

use al_ir as ir;

/// Global `slot` of codeunit `object` is false at every point of every run of the program.
pub(super) fn never_on(engine: &crate::Engine, object: usize, slot: usize) -> bool {
    *engine
        .trace_never_on
        .lock()
        .unwrap_or_else(std::sync::PoisonError::into_inner)
        .entry((object, slot))
        .or_insert_with(|| scan(&engine.program, object, slot))
}

fn scan(program: &ir::Program, object: usize, slot: usize) -> bool {
    let me = ir::Place::Global(slot);
    let is_false = |e: &ir::Expr| matches!(e.unconverted(), ir::Expr::Const(ir::Const::Boolean(false)));
    // The routines of the codeunit that write the slot: only from a constant false or their one by-value parameter.
    let mut setters = Vec::new();
    let mut other_write = false;
    for (ri, r) in program.objects[object].routines.iter().enumerate() {
        let body = r.body.stmts();
        let from_param = r.params == 1 && r.by_var == [false];
        ir::types::stmt_assigns(body, &mut |p, v| {
            if *p == me {
                match v.map(ir::Expr::unconverted) {
                    Some(v) if is_false(v) => {}
                    Some(ir::Expr::Load(ir::Place::Local(0))) if from_param => setters.push(ri),
                    _ => other_write = true,
                }
            }
        });
        ir::types::for_each_expr_post(body, &mut |e| ir::types::expr_refs(e, &mut |p| other_write |= *p == me));
    }
    if other_write {
        return false;
    }
    // Every call of a setter anywhere in the program passes the constant false.
    let mut turned_on = false;
    for o in &program.objects {
        for r in &o.routines {
            ir::types::for_each_expr_post(r.body.stmts(), &mut |e| match e {
                ir::Expr::Call {
                    object: callee,
                    routine,
                    args,
                    ..
                } if *callee == object && setters.contains(routine) => {
                    turned_on |= !matches!(args.as_slice(), [ir::Arg::Value(v)] if is_false(v));
                }
                ir::Expr::InterfaceCall { targets, .. } => {
                    turned_on |= targets.iter().any(|(o, r)| *o == object && setters.contains(r));
                }
                _ => {}
            });
        }
    }
    !turned_on
}
