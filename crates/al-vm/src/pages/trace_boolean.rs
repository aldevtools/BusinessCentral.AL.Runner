//! Whether the Boolean of the shared trace codeunit can ever be true (issue 11008), decided from the program alone, so the
//! answer does not depend on when it is asked or on which test codeunit ran before.
//!
//! The Boolean is a global of a codeunit: only the codeunit's own routines can write it (`:=`, or by reference). It is
//! proved never on by listing the harmless forms, and everything else counts as a way to turn it on: every write of the
//! global is the constant false, or the one statement of a setter, a routine `procedure P(On: Boolean) begin G := On; end`
//! with no attribute (so no event subscriber, handler or test), no other statement (so the parameter reaches the
//! assignment unchanged) and no trigger. A setter only runs by a call, and every call in the program (direct or through an
//! interface) must pass the constant false. The pinned corpus never calls `WriteTable(true)` (corpus b9d177abd,
//! SHTrace.Codeunit.al:41-44 is the one writer; no call outside it), so there the trace's Add only appends to its list.
//! One scan of the program per codeunit and slot, kept in `Engine::trace_never_on`.

use al_ir as ir;

/// Global `slot` of codeunit `object` is false at every point of every run of the program.
pub(crate) fn never_on(engine: &crate::Engine, object: usize, slot: usize) -> bool {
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
    let mut setters = Vec::new();
    let mut other_write = false;
    for (ri, r) in program.objects[object].routines.iter().enumerate() {
        r.body.read(|body| {
            // The setter form: its one statement hands the only local, the by-value parameter, to the global.
            let code: Vec<&ir::Stmt> = body.iter().filter(|s| !matches!(s, ir::Stmt::Pos(_))).collect();
            let setter = r.attributes.is_empty()
                && !r.is_trigger
                && r.params == 1
                && r.by_var == [false]
                && r.locals.len() == 1
                && r.ret.is_none()
                && matches!(code.as_slice(), [ir::Stmt::Assign(p, v)]
                    if *p == me && matches!(v.unconverted(), ir::Expr::Load(ir::Place::Local(0))));
            if setter {
                setters.push(ri);
            } else {
                ir::types::stmt_assigns(body, &mut |p, v| {
                    other_write |= *p == me && !v.is_some_and(is_false);
                });
            }
            ir::types::for_each_expr_post(body, &mut |e| ir::types::expr_refs(e, &mut |p| other_write |= *p == me));
        });
    }
    if other_write {
        return false;
    }
    // Every call of a setter anywhere in the program passes the constant false.
    let mut turned_on = false;
    for o in &program.objects {
        for r in &o.routines {
            r.body.read(|body| {
                ir::types::for_each_expr_post(body, &mut |e| match e {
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
            });
        }
    }
    !turned_on
}
