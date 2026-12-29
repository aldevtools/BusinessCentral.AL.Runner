//! The assumption marks of a page's Boolean close and record triggers (al-runner issue 12341). Their return value starts
//! as Yes and is read at the end as it is: al-vm presets it (pages/record_trigger_answer.rs `starts_yes`), so the body
//! needs no change here. This module only marks the runs in which that preset gives an answer or a read the pinned
//! corpus does not have yet (corpus PR 3020). It never decides an answer.
//!
//! Entry point: `mark_preset`, on the lowered body.

use super::stmt::guard_exits;
use super::*;
use al_builtins::assumptions::Assumption;
use al_ir::types;

const CLOSE: &str = "onqueryclosepage";
const RECORD: [&str; 2] = ["oninsertrecord", "onmodifyrecord"];

fn constant(b: bool) -> ir::Expr {
    ir::Expr::Const(ir::Const::Boolean(b))
}

/// The named return value `ret` of a trigger, and the hidden local `given` that is true once a `:=` gave it a value.
struct Marks {
    ret: ir::Place,
    given: usize,
    /// A plain read of the preset is pinned (OnQueryClosePage, corpus:"LT QCR Named Tests"/OnQueryClosePage_NamedReadsResultFirstHandlerOk_Observed);
    /// only handing it on by reference is not.
    reads_pinned: bool,
}

impl Marks {
    /// The mark, for the runs in which no `:=` gave the value yet.
    fn mark(&self) -> ir::Stmt {
        let given = ir::Expr::Load(ir::Place::Local(self.given));
        let mark = vec![ir::Stmt::Assume(Assumption::PageTriggerAnswerStartsYes)];
        ir::Stmt::If(ir::Expr::Unary(ir::UnOp::Not, Box::new(given)), mark, Vec::new())
    }

    /// Whether an expression of `s` itself, not of a statement nested in it, sees the return value.
    fn sees(&self, s: &ir::Stmt) -> bool {
        let mut seen = false;
        types::stmt_roots_nested(s, &mut |e, nested| {
            if !nested {
                types::for_each_expr_post(&[ir::Stmt::Expr(e.clone())], &mut |e| {
                    seen |= !self.reads_pinned && matches!(e, ir::Expr::Load(p) if *p == self.ret);
                    types::expr_refs(e, &mut |p| seen |= *p == self.ret);
                });
            }
        });
        seen
    }

    /// `body` with the mark before each statement that sees the return value, and `given` set after each `:=` to it.
    fn body(&self, body: Vec<ir::Stmt>) -> Vec<ir::Stmt> {
        use ir::Stmt as S;
        let mut out = Vec::with_capacity(body.len());
        for s in body {
            let sees = self.sees(&s);
            // The condition of a `repeat` runs after its body.
            if sees && !matches!(s, S::Repeat(..)) {
                out.push(self.mark());
            }
            let assigns = matches!(&s, S::Assign(p, _) if *p == self.ret);
            out.push(match s {
                S::If(c, a, b) => S::If(c, self.body(a), self.body(b)),
                S::While(c, b) => S::While(c, self.body(b)),
                S::Repeat(b, c) => {
                    let mut b = self.body(b);
                    b.extend(sees.then(|| self.mark()));
                    S::Repeat(b, c)
                }
                S::AssertError(b) => S::AssertError(self.body(b)),
                S::For {
                    var,
                    from,
                    to,
                    down,
                    body,
                } => S::For {
                    var,
                    from,
                    to,
                    down,
                    body: self.body(body),
                },
                S::Foreach { var, collection, body } => S::Foreach {
                    var,
                    collection,
                    body: self.body(body),
                },
                S::Case {
                    scrutinee,
                    branches,
                    otherwise,
                } => S::Case {
                    scrutinee,
                    branches: branches.into_iter().map(|(e, b)| (e, self.body(b))).collect(),
                    otherwise: self.body(otherwise),
                },
                other => other,
            });
            if assigns {
                out.push(S::Assign(ir::Place::Local(self.given), constant(true)));
            }
        }
        out
    }
}

impl Lowerer<'_> {
    /// The lowered `body` of the Boolean trigger `trigger` with the marks of its preset answer; `ret` is the local of its
    /// named return value.
    pub(super) fn mark_preset(
        &self,
        trigger: &str,
        ret: Option<usize>,
        mut body: Vec<ir::Stmt>,
        locals: &mut Vec<ir::Slot>,
    ) -> Vec<ir::Stmt> {
        let close = trigger == CLOSE;
        if !close && !RECORD.contains(&trigger) {
            return body;
        }
        let Some(ret) = ret else {
            if close {
                // The end of the body answers Yes, pinned (corpus:"LT QCR Branch Tests"/OnQueryClosePage_NamedTrueIfFlagFlagFalseHandlerOk_Observed);
                // the page matchers of al-vm know the body with this last `exit(true)`. A bare `exit;` answers the preset too.
                body = guard_exits(body, &[ir::Stmt::Assume(Assumption::PageTriggerAnswerStartsYes)]);
                body.push(ir::Stmt::Exit(Some(constant(true))));
            }
            // A record trigger: al-vm pages/record_trigger_answer.rs marks it, where the pinned pages are known.
            return body;
        };
        let marks = Marks {
            ret: ir::Place::Local(ret),
            given: locals.len(),
            reads_pinned: close,
        };
        let mut assigned = false;
        types::stmt_assigns(&body, &mut |p, _| assigned |= *p == marks.ret);
        let mut sees = false;
        types::for_each_expr_post(&body, &mut |e| {
            sees |= marks.sees(&ir::Stmt::Expr(e.clone()));
        });
        // Where the end without a `:=` answered something else before the preset: the page's own trigger that has a `:=`
        // was refused, an extension's with an `exit(value)` was a veto. The close trigger's is pinned (corpus:"LT QCR Named Tests").
        let end = match self.ws.objects[self.oi].kind {
            _ if close => false,
            ObjKind::PageExtension => ir::walk::any_exit(&body, true),
            _ => assigned,
        };
        // Every run that reaches an end gave the value: a `:=` of the body itself with no exit before it.
        let first = body
            .iter()
            .position(|s| matches!(s, ir::Stmt::Assign(p, _) if *p == marks.ret));
        let end = end && first.is_none_or(|i| ir::walk::any_exit(&body[..i], false));
        if !sees && !end {
            return body;
        }
        locals.push(ir::Slot::new("__given", RtType::Boolean));
        body = marks.body(body);
        if end {
            body = guard_exits(body, &[marks.mark()]);
            body.push(marks.mark());
        }
        body
    }
}
