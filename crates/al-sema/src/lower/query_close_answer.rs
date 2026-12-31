//! The return value of a Boolean OnQueryClosePage (a page's, a request page's, a page extension's) starts as Yes
//! (al-runner issue 12341, assumption `query-close-answer-starts-yes`). A plain `exit;` and the end of the body answer the
//! value it holds then; `exit(value)` answers the value.
//!
//! The end of the body and the plain reads of a named return value are pinned (corpus:"LT QCR Branch Tests",
//! corpus:"LT QCR Named Tests"). Only a plain `exit;` without a named return value, and a statement that hands a named one
//! on by reference before a `:=` gave it a value, carry the mark.
//!
//! Entry point: `Lowerer::start_query_close_answer`, on the lowered body.

use super::*;
use al_builtins::assumptions::Assumption;
use al_ir::types;
use ir::Stmt as S;

fn yes() -> ir::Expr {
    ir::Expr::Const(ir::Const::Boolean(true))
}

const MARK: S = S::Assume(Assumption::QueryCloseAnswerStartsYes);

/// Whether `r` is a trigger with the answer this module owns; `ret` is its return type.
pub(super) fn applies(r: &ast::Routine, ret: Option<&RtType>) -> bool {
    r.is_trigger() && r.name().eq_ignore_ascii_case("onqueryclosepage") && matches!(ret, Some(RtType::Boolean))
}

/// `body` with the answer that starts as Yes; `ret` is the local of a named return value.
pub(super) fn start(body: Vec<S>, ret: Option<usize>, locals: &mut Vec<ir::Slot>) -> Vec<S> {
    let Some(ret) = ret else {
        let mut body = rewrite(body, &mut |s, out| match s {
            S::Exit(None) => out.extend([MARK, S::Exit(Some(yes()))]),
            other => out.push(other),
        });
        body.push(S::Exit(Some(yes())));
        return body;
    };
    let ret = ir::Place::Local(ret);
    let mut by_ref = false;
    types::for_each_expr_post(&body, &mut |e| types::expr_refs(e, &mut |p| by_ref |= *p == ret));
    let mut body = if by_ref {
        let given = ir::Place::Local(locals.len());
        locals.push(ir::Slot::new("__given", RtType::Boolean));
        mark_references(body, &ret, &given)
    } else {
        body
    };
    body.insert(0, S::Assign(ret, yes()));
    body
}

/// `body` with the mark before each statement that hands `ret` on by reference while `given` is false; each `:=` to `ret`
/// sets `given`.
fn mark_references(body: Vec<S>, ret: &ir::Place, given: &ir::Place) -> Vec<S> {
    rewrite(body, &mut |s, out| {
        let mut hands_on = false;
        types::stmt_roots_nested(&s, &mut |e, nested| {
            if !nested {
                types::for_each_expr_post(&[S::Expr(e.clone())], &mut |e| {
                    types::expr_refs(e, &mut |p| hands_on |= p == ret);
                });
            }
        });
        if hands_on {
            let not_given = ir::Expr::Unary(ir::UnOp::Not, Box::new(ir::Expr::Load(given.clone())));
            out.push(S::If(not_given, vec![MARK], Vec::new()));
        }
        let gives = matches!(&s, S::Assign(p, _) if p == ret);
        out.push(s);
        if gives {
            out.push(S::Assign(given.clone(), yes()));
        }
    })
}

/// `body` with every statement, the nested ones first, replaced by what `f` pushes for it.
fn rewrite(body: Vec<S>, f: &mut dyn FnMut(S, &mut Vec<S>)) -> Vec<S> {
    let mut out = Vec::with_capacity(body.len());
    for s in body {
        let s = match s {
            S::If(c, a, b) => S::If(c, rewrite(a, f), rewrite(b, f)),
            S::While(c, b) => S::While(c, rewrite(b, f)),
            S::Repeat(b, c) => S::Repeat(rewrite(b, f), c),
            S::AssertError(b) => S::AssertError(rewrite(b, f)),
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
                body: rewrite(body, f),
            },
            S::Foreach { var, collection, body } => S::Foreach {
                var,
                collection,
                body: rewrite(body, f),
            },
            S::Case {
                scrutinee,
                branches,
                otherwise,
            } => S::Case {
                scrutinee,
                branches: branches.into_iter().map(|(e, b)| (e, rewrite(b, f))).collect(),
                otherwise: rewrite(otherwise, f),
            },
            other => other,
        };
        f(s, &mut out);
    }
    out
}
