//! The return value of a Boolean OnQueryClosePage (a page's, a request page's, a page extension's) starts as Yes
//! (al-runner issue 12341, assumption `query-close-answer-starts-yes`). A plain `exit;` and the end of the body answer the
//! value it holds then; `exit(value)` answers the value.
//!
//! The end of the body and the plain reads of a named return value are pinned (corpus:"LT QCR Branch Tests",
//! corpus:"LT QCR Named Tests"). A statement that hands a named one on by reference before a `:=` gave it a value carries
//! the mark. A plain `exit;` without a named return value stays an exit without a value: al-vm `query_close_answer`
//! (pages.rs) answers Yes for it and sets the mark where that decides the close.
//!
//! Entry point: `start`, on the lowered body.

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

/// `body` with the answer that starts as Yes; `ret` is the local of a named return value; `page_extension` for the trigger
/// of a pageextension.
pub(super) fn start(mut body: Vec<S>, ret: Option<usize>, locals: &mut Vec<ir::Slot>, page_extension: bool) -> Vec<S> {
    let Some(ret) = ret else {
        body.push(S::Exit(Some(yes())));
        return body;
    };
    let ret = ir::Place::Local(ret);
    let mut by_ref = false;
    types::for_each_expr_post(&body, &mut |e| types::expr_refs(e, &mut |p| by_ref |= *p == ret));
    if by_ref {
        let mut flag = |name: &str| {
            locals.push(ir::Slot::new(name, RtType::Boolean));
            ir::Place::Local(locals.len() - 1)
        };
        let (given, handed) = (flag("__given"), flag("__handed"));
        body = mark_references(body, &ret, &given, &handed);
        if page_extension {
            body = refuse_handed_false(body, &ret, &handed);
        }
    }
    body.insert(0, S::Assign(ret, yes()));
    body
}

/// A page extension's trigger without any `exit(value)` that ends with `ret` false after a `:=` gave it a value and a later
/// statement handed it on by reference (`Result := true; Clear(Result);`) is refused. The close this answer refuses leaves a
/// card open, and the runner does not ask the card's trigger again when its TestPage goes out of scope (al-runner issue
/// 11902).
fn refuse_handed_false(body: Vec<S>, ret: &ir::Place, handed: &ir::Place) -> Vec<S> {
    let refusal = ir::Expr::Refused(
        "a page extension's OnQueryClosePage that ends with its named return value set to false (not pinned)".into(),
    );
    let answers_false = S::If(ir::Expr::Load(ret.clone()), Vec::new(), vec![S::Expr(refusal)]);
    let guard = S::If(ir::Expr::Load(handed.clone()), vec![answers_false], Vec::new());
    let mut value_exit = false;
    let mut guarded = rewrite(body.clone(), &mut |s, out| {
        value_exit |= matches!(s, S::Exit(Some(_)));
        if matches!(s, S::Exit(None)) {
            out.push(guard.clone());
        }
        out.push(s);
    });
    if value_exit {
        return body;
    }
    guarded.push(guard);
    guarded
}

/// `body` with the mark before each statement that hands `ret` on by reference while `given` is false; each `:=` to `ret`
/// sets `given`. `handed` says that such a statement ran after the latest `:=`.
fn mark_references(body: Vec<S>, ret: &ir::Place, given: &ir::Place, handed: &ir::Place) -> Vec<S> {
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
            let after = vec![S::Assign(handed.clone(), yes())];
            out.push(S::If(ir::Expr::Load(given.clone()), after, vec![MARK]));
        }
        let gives = matches!(&s, S::Assign(p, _) if p == ret);
        out.push(s);
        if gives {
            out.push(S::Assign(given.clone(), yes()));
            out.push(S::Assign(handed.clone(), ir::Expr::Const(ir::Const::Boolean(false))));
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
