//! What the procedures of an object do with its global slots, read from their code: the ones a routine writes, and whether a
//! routine can show what some held before it.

use al_ir::{Arg, Expr, Place, Routine, Stmt};
use std::collections::HashSet;

fn root(p: &Place, out: &mut Scan) {
    match p {
        Place::Global(n) => {
            out.slots.insert(*n);
        }
        Place::Index(base, _) | Place::Field(base, _) => root(base, out),
        Place::Local(_) | Place::BaseGlobal(_) | Place::ExtGlobal(..) | Place::RecGlobal(..) => {}
    }
}

fn stmts(body: &[Stmt], out: &mut Scan) {
    for s in body {
        match s {
            Stmt::Assign(p, e) => {
                root(p, out);
                expr(e, out);
            }
            Stmt::Expr(e) => expr(e, out),
            Stmt::If(c, a, b) => {
                expr(c, out);
                stmts(a, out);
                stmts(b, out);
            }
            Stmt::While(c, b) | Stmt::Repeat(b, c) => {
                expr(c, out);
                stmts(b, out);
            }
            Stmt::For {
                var, from, to, body, ..
            } => {
                root(var, out);
                expr(from, out);
                expr(to, out);
                stmts(body, out);
            }
            Stmt::Foreach { var, collection, body } => {
                root(var, out);
                expr(collection, out);
                stmts(body, out);
            }
            Stmt::Case {
                branches, otherwise, ..
            } => {
                for (_, b) in branches {
                    stmts(b, out);
                }
                stmts(otherwise, out);
            }
            Stmt::AssertError(b) => stmts(b, out),
            _ => {}
        }
    }
}

fn expr(e: &Expr, out: &mut Scan) {
    al_ir::types::children(e, &mut |c| expr(c, out));
    if let Expr::InterfaceCall { .. } = e {
        out.unknown = true;
    }
    if let Expr::Call {
        args, object, routine, ..
    } = e
    {
        if *object == out.object {
            out.follow.push(*routine);
        }
        for a in args {
            if let Arg::Ref(p) = a {
                root(p, out);
            }
        }
    }
}

/// What a scan of routines found: the slots written, and the routines of the same object that are called.
pub(super) struct Scan {
    object: usize,
    pub(super) slots: HashSet<usize>,
    follow: Vec<usize>,
    unknown: bool,
}

/// The global slots routine `start` of `object` assigns or passes to a `var` parameter, with those of the procedures of the
/// same object it calls. `None` when a call through an interface makes the writes unattributable.
pub(crate) fn written_by_routine(routines: &[al_ir::Routine], object: usize, start: usize) -> Option<HashSet<usize>> {
    let mut scan = Scan {
        object,
        slots: HashSet::new(),
        follow: vec![start],
        unknown: false,
    };
    let mut seen = HashSet::new();
    while let Some(r) = scan.follow.pop() {
        if seen.insert(r) {
            if let Some(r) = routines.get(r) {
                stmts(r.body.stmts(), &mut scan);
            }
        }
    }
    (!scan.unknown).then_some(scan.slots)
}

/// The slots of `held` that still hold what they held before the call when routine `start` of `object` ends. `None` when the
/// call can show one of those values, or may leave it or not: the routine reads the slot before it assigns it, or touches it
/// other than by an assignment that always runs.
pub(super) fn held_after(
    routines: &[Routine],
    object: usize,
    start: usize,
    mut held: HashSet<usize>,
) -> Option<HashSet<usize>> {
    for s in routines.get(start)?.body.stmts() {
        if held.is_empty() {
            break;
        }
        match s {
            Stmt::Assign(Place::Global(g), e) if held.contains(g) => {
                let value = [Stmt::Expr(e.clone())];
                if touches(routines, object, &value, &held, &mut HashSet::new()) {
                    return None;
                }
                held.remove(g);
            }
            _ => {
                let body = std::slice::from_ref(s);
                if touches(routines, object, body, &held, &mut HashSet::new()) || leaves(body) {
                    return None;
                }
            }
        }
    }
    Some(held)
}

/// Whether `body`, or a routine of the same object it calls, reads or writes a slot of `held`, or calls through an interface.
fn touches(
    routines: &[Routine],
    object: usize,
    body: &[Stmt],
    held: &HashSet<usize>,
    seen: &mut HashSet<usize>,
) -> bool {
    let mut scan = Scan {
        object,
        slots: HashSet::new(),
        follow: Vec::new(),
        unknown: false,
    };
    stmts(body, &mut scan);
    al_ir::types::for_each_expr_post(body, &mut |e| match e {
        Expr::Load(p) => root(p, &mut scan),
        Expr::Builtin { receiver, args, .. } => {
            for a in receiver.as_deref().into_iter().chain(args) {
                if let Arg::Ref(p) = a {
                    root(p, &mut scan);
                }
            }
        }
        e => expr(e, &mut scan),
    });
    scan.unknown
        || !scan.slots.is_disjoint(held)
        || (scan.follow.iter())
            .filter_map(|r| routines.get(*r).filter(|_| seen.insert(*r)).map(|r| r.body.stmts()))
            .collect::<Vec<_>>()
            .into_iter()
            .any(|b| touches(routines, object, b, held, seen))
}

/// Whether an `exit` in `body` can end the routine.
fn leaves(body: &[Stmt]) -> bool {
    body.iter().any(|s| match s {
        Stmt::Exit(_) => true,
        Stmt::If(_, a, b) => leaves(a) || leaves(b),
        Stmt::While(_, b) | Stmt::Repeat(b, _) | Stmt::AssertError(b) => leaves(b),
        Stmt::For { body, .. } | Stmt::Foreach { body, .. } => leaves(body),
        Stmt::Case {
            branches, otherwise, ..
        } => branches.iter().any(|(_, b)| leaves(b)) || leaves(otherwise),
        _ => false,
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use al_ir::Const;

    const HELD: [usize; 2] = [0, 1];

    fn routine(body: Vec<Stmt>) -> Routine {
        Routine {
            name: "R".into(),
            field: None,
            container: None,
            is_trigger: false,
            attributes: vec![],
            params: 0,
            by_var: vec![],
            locals: vec![],
            ret: None,
            ret_local: None,
            pos: 0,
            end_pos: al_ir::NO_POS,
            begin_pos: al_ir::NO_POS,
            body: body.into(),
            expr_tys: vec![],
            reads_var_max_len: false,
            has_with: false,
            signature: Default::default(),
            local: false,
            internal: false,
            protected: false,
        }
    }

    fn held(body: Vec<Stmt>) -> Option<Vec<usize>> {
        let left = held_after(&[routine(body)], 0, 0, HELD.into())?;
        let mut left: Vec<usize> = left.into_iter().collect();
        left.sort();
        Some(left)
    }

    fn yes() -> Expr {
        Expr::Const(Const::Boolean(true))
    }

    fn set(slot: usize, e: Expr) -> Stmt {
        Stmt::Assign(Place::Global(slot), e)
    }

    fn global(slot: usize) -> Expr {
        Expr::Load(Place::Global(slot))
    }

    #[test]
    fn a_plain_setter_shows_nothing_and_leaves_the_slots_it_does_not_write() {
        assert_eq!(held(vec![set(0, yes())]), Some(vec![1]));
        assert_eq!(held(vec![set(0, yes()), set(1, global(0))]), Some(vec![]));
        assert_eq!(held(vec![set(7, yes())]), Some(vec![0, 1]));
    }

    #[test]
    fn a_called_procedure_of_the_same_object_counts() {
        let call = |object| {
            Stmt::Expr(Expr::Call {
                object,
                routine: 1,
                instance: None,
                args: vec![],
                try_call: false,
            })
        };
        let after = |object| {
            let routines = [routine(vec![call(object)]), routine(vec![set(0, yes())])];
            held_after(&routines, 0, 0, HELD.into())
        };
        assert_eq!(after(0), None);
        assert_eq!(after(1), Some(HELD.into()));
    }

    #[test]
    fn a_routine_that_reads_a_held_slot_or_may_not_write_it_shows_it() {
        for (what, body) in [
            ("getter", vec![Stmt::Exit(Some(global(0)))]),
            ("any exit counts", vec![Stmt::Exit(Some(global(7)))]),
            ("reads itself", vec![set(0, global(0))]),
            ("reads another one", vec![set(0, global(1))]),
            ("writes in a branch", vec![Stmt::If(yes(), vec![set(0, yes())], vec![])]),
            (
                "leaves before the write",
                vec![Stmt::If(yes(), vec![Stmt::Exit(None)], vec![]), set(0, yes())],
            ),
        ] {
            assert_eq!(held(body), None, "{what}");
        }
    }
}
