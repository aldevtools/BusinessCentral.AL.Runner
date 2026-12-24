//! An `if` or `case` whose comparison has no answer, because it looks at a number this runtime does not know
//! (`al_builtins::unknown_number`, al-runner issue 11423). Which branch Business Central takes is not known. The statement runs only
//! when no test can see which one it was: every branch just assigns variables of the routine or its object with expressions that
//! have no effect and cannot raise ([`plain_body`], decided once when the routine is compiled). Both branches are then evaluated from the same
//! values, and each variable one of them assigns is unknown afterwards. A branch that raises refuses, because Business Central could
//! raise there. Every other statement keeps the refusal of the comparison.
//!
//! No instruction is added: only the error of a comparison instruction reads the table of the statements (`Chunk::open_branches`).

use std::ops::Range;

use al_builtins::native::Signal;
use al_builtins::value::{RtType, Value};
use al_builtins::{placeholder_output, unknown_number};
use al_ir as ir;
use al_ir::types::ExprTy;
use rust_decimal::Decimal;

use super::Chunk;
use super::compile::Compiler;
use crate::{Frame, Session};

/// A statement an unknown comparison may leave open.
#[derive(Debug, Clone)]
pub(crate) struct OpenBranch {
    /// The instructions of the condition or the labels where a comparison may have no answer.
    tests: Vec<Range<u32>>,
    /// The instructions of each branch, a branch that is not written included (it is empty).
    branches: Vec<Range<u32>>,
    /// Every variable a branch assigns.
    assigned: Vec<ir::Place>,
    /// The instruction after the statement.
    end: u32,
}

/// The positive list of the expression forms a branch may hold: no effect, and no error for any value in the known range. Every
/// other form disqualifies the statement. The list leaves to the run only an overflow or a failed conversion: both branches are
/// evaluated on both ends of each unknown range (`unknown_number`), and an end that raises refuses.
fn plain(e: &ir::Expr) -> bool {
    use ir::BinOp as B;
    use ir::Expr as E;
    match e {
        E::Const(_) | E::Load(ir::Place::Local(_) | ir::Place::Global(_)) => true,
        E::Unary(_, a) => plain(a),
        E::Convert(
            RtType::Integer | RtType::BigInteger | RtType::Decimal | RtType::Boolean | RtType::Text(None),
            a,
        ) => plain(a),
        E::Binary(B::Div | B::IntDiv | B::Mod, l, r) => plain(l) && safe_divisor(r),
        E::Binary(
            B::Add | B::Sub | B::Mul | B::And | B::Or | B::Xor | B::Eq | B::Ne | B::Lt | B::Le | B::Gt | B::Ge,
            l,
            r,
        ) => plain(l) && plain(r),
        E::Builtin {
            id,
            receiver: None,
            args,
            ..
        } => {
            // The arguments that say how to round or format are constants: a variable one can be one the builtin raises on.
            let constant_from = match id.name() {
                "System.Round#1" | "System.Format#1" | "System.Format#2" => 1,
                "System.Abs#1" => args.len(),
                name if name == placeholder_output::STR_SUBST_NO => args.len(),
                _ => return false,
            };
            args.iter().enumerate().all(|(i, a)| {
                matches!(a, ir::Arg::Value(v) if if i < constant_from { plain(v) } else { matches!(v, E::Const(_)) })
            })
        }
        _ => false,
    }
}

/// Whether a division by `e` cannot fail: a constant 1, or one with an absolute value of 2 or more. 0 raises, and -1 overflows on
/// the least Integer.
fn safe_divisor(e: &ir::Expr) -> bool {
    constant_number(e).is_some_and(|v| v == Decimal::ONE || v.abs() >= Decimal::TWO)
}

/// The number a constant expression writes, its sign and conversions included.
fn constant_number(e: &ir::Expr) -> Option<Decimal> {
    use ir::Const as C;
    use ir::Expr as E;
    match e {
        E::Const(C::Integer(n)) => Some(Decimal::from(*n)),
        E::Const(C::BigInteger(n)) => Some(Decimal::from(*n)),
        E::Const(C::Decimal(n)) => n.parse::<Decimal>().ok(),
        E::Unary(ir::UnOp::Neg, a) => constant_number(a).map(|n| -n),
        E::Convert(RtType::Integer | RtType::BigInteger | RtType::Decimal, a) => constant_number(a),
        _ => None,
    }
}

/// Whether `body` only assigns local or global variables with [`plain`] expressions; `assigned` takes the variables.
fn plain_body(body: &[ir::Stmt], assigned: &mut Vec<ir::Place>) -> bool {
    body.iter().all(|s| match s {
        ir::Stmt::Pos(_) => true,
        ir::Stmt::Assign(p @ (ir::Place::Local(_) | ir::Place::Global(_)), e) => {
            if !assigned.contains(p) {
                assigned.push(p.clone());
            }
            plain(e)
        }
        ir::Stmt::If(c, a, b) => plain(c) && plain_body(a, assigned) && plain_body(b, assigned),
        ir::Stmt::Case {
            scrutinee,
            branches,
            otherwise,
        } => {
            plain(scrutinee)
                && branches
                    .iter()
                    .all(|(labels, b)| labels.iter().all(|l| label_exprs(l).all(plain)) && plain_body(b, assigned))
                && plain_body(otherwise, assigned)
        }
        _ => false,
    })
}

fn label_exprs(l: &ir::SetElem) -> impl Iterator<Item = &ir::Expr> {
    let (a, b) = match l {
        ir::SetElem::One(e) => (Some(e), None),
        ir::SetElem::Range(lo, hi) => (lo.as_ref(), hi.as_ref()),
    };
    a.into_iter().chain(b)
}

impl<'a> Compiler<'a> {
    /// Whether evaluating `e` has no effect and cannot raise: the rest of a condition or of the labels is not evaluated once a
    /// comparison of it has no answer.
    fn settled(&self, e: &'a ir::Expr) -> bool {
        use ir::BinOp as B;
        use ir::Expr as E;
        match e {
            E::Const(_) => true,
            E::Load(ir::Place::Local(_) | ir::Place::Global(_)) => matches!(
                self.tys.lowered.of(e),
                ExprTy::Integer | ExprTy::BigInteger | ExprTy::Decimal | ExprTy::Boolean | ExprTy::Text
            ),
            E::Convert(_, a) => matches!(**a, E::Const(_)),
            E::Unary(ir::UnOp::Not, a) => self.settled(a),
            E::Binary(op, l, r) => {
                matches!(
                    op,
                    B::And | B::Or | B::Xor | B::Eq | B::Ne | B::Lt | B::Le | B::Gt | B::Ge
                ) && self.settled(l)
                    && self.settled(r)
            }
            E::In(v, set) => self.settled(v) && set.iter().all(|l| label_exprs(l).all(|e| self.settled(e))),
            _ => false,
        }
    }

    /// Notes the `if` on `c` that was just compiled: `test` holds its instructions, `bodies` the two branches.
    pub(super) fn note_open_if(
        &mut self,
        c: &'a ir::Expr,
        test: Range<u32>,
        bodies: [(&'a [ir::Stmt], Range<u32>); 2],
    ) {
        use ir::BinOp as B;
        let test = if self.settled(c) {
            test
        } else if matches!(c, ir::Expr::Binary(B::Eq | B::Ne | B::Lt | B::Le | B::Gt | B::Ge, ..)) {
            // One comparison: both operands are evaluated when it is made. It is the last instruction before the jump, or the
            // jump itself.
            test.end.saturating_sub(2).max(test.start)..test.end
        } else {
            return;
        };
        self.note_open(vec![test], bodies.into());
    }

    /// Notes the `case` that was just compiled: `tests` holds the instructions of each branch's labels.
    pub(super) fn note_open_case(
        &mut self,
        tests: Vec<(&'a [ir::SetElem], Range<u32>)>,
        bodies: Vec<(&'a [ir::Stmt], Range<u32>)>,
    ) {
        if tests
            .iter()
            .all(|(labels, _)| labels.iter().all(|l| label_exprs(l).all(|e| self.settled(e))))
        {
            self.note_open(tests.into_iter().map(|(_, r)| r).collect(), bodies);
        }
    }

    fn note_open(&mut self, tests: Vec<Range<u32>>, bodies: Vec<(&'a [ir::Stmt], Range<u32>)>) {
        let mut assigned = Vec::new();
        if bodies.iter().all(|(b, _)| plain_body(b, &mut assigned)) {
            let end = self.chunk.code.len() as u32;
            let branches = bodies.into_iter().map(|(_, r)| r).collect();
            self.chunk.open_branches.push(OpenBranch {
                tests,
                branches,
                assigned,
                end,
            });
        }
    }
}

impl Session {
    /// The comparison instruction `at` of registers `a` and `b` failed with `why`. When it has no answer and stands in the condition
    /// of a statement of `Chunk::open_branches`: evaluates the branches, joins the variables, and gives the instruction after it.
    #[cold]
    #[inline(never)]
    pub(super) fn open_branch(
        &mut self,
        chunk: &Chunk,
        f: &mut Frame,
        at: usize,
        (a, b): (u16, u16),
        why: Signal,
    ) -> Result<usize, Signal> {
        let Some(mark) = unknown_number::undecided(&f.locals[a as usize], &f.locals[b as usize]) else {
            return Err(why);
        };
        if [a, b]
            .iter()
            .any(|r| unknown_number::only_against_zero(&f.locals[*r as usize]))
        {
            return Err(why);
        }
        let holds = |s: &&OpenBranch| s.tests.iter().any(|r| r.contains(&(at as u32)));
        let Some(site) = chunk.open_branches.iter().find(holds) else {
            return Err(why);
        };
        // A variable of a type without an unknown form (a `Text[n]` among them: a text of unknown length is not stored there), a
        // global of a SingleInstance codeunit (later tests see it) and a parameter that shares a global keep the refusal.
        let joins = f.aliases.is_empty()
            && site.assigned.iter().all(|p| {
                let known = matches!(
                    self.place_type(p, f),
                    RtType::Integer | RtType::BigInteger | RtType::Decimal | RtType::Text(None)
                );
                let single = || self.engine.object_facts[f.instance.borrow().object as usize].single_instance;
                known && !(matches!(p, ir::Place::Global(_)) && single())
            });
        // A comparison of numbers was refused by `size_order`, one of size texts was not.
        let numbers = [a, b]
            .iter()
            .any(|r| matches!(f.locals[*r as usize], Value::PlaceholderSize(_)));
        if !joins || !placeholder_output::answer_not_needed(numbers) {
            return Err(why);
        }
        let before: Vec<Value> = site.assigned.iter().map(|p| held(p, f)).collect();
        let mut after: Vec<Vec<Value>> = vec![Vec::new(); before.len()];
        for branch in &site.branches {
            for (p, v) in site.assigned.iter().zip(&before) {
                hold(p, v.clone(), f);
            }
            match self.run_range::<true>(chunk, f, branch.start as usize, branch.end as usize) {
                Ok(_) => {}
                Err(Signal::Error(_)) => return Err(why),
                Err(other) => return Err(other),
            }
            for (values, p) in after.iter_mut().zip(&site.assigned) {
                values.push(held(p, f));
            }
        }
        for (p, values) in site.assigned.iter().zip(&after) {
            match unknown_number::either(&mark, values) {
                Some(v) => hold(p, v, f),
                None => return Err(why),
            }
        }
        Ok(site.end as usize)
    }
}

/// The value of an assigned variable as its slot holds it.
fn held(p: &ir::Place, f: &Frame) -> Value {
    match p {
        ir::Place::Local(i) => f.locals[*i].clone(),
        ir::Place::Global(i) => f.instance.borrow().globals[*i].clone(),
        _ => unreachable!("plain_body takes only locals and globals"),
    }
}

/// Puts `v` into the slot of an assigned variable, without the conversion of an assignment: every value it can have went through one.
fn hold(p: &ir::Place, v: Value, f: &mut Frame) {
    match p {
        ir::Place::Local(i) => f.locals[*i] = v,
        ir::Place::Global(i) => f.instance.borrow_mut().globals[*i] = v,
        _ => unreachable!("plain_body takes only locals and globals"),
    }
}
