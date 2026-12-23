//! The OnInitReport bodies of the cells of corpus PR 2136 (ReportInherentTwins.al at 659d839750), the only ones a declaring report is
//! served with. The cells ran it empty (`LT RIT FIM`, :14739-:14884), with one logging call on a global codeunit variable of the
//! report (`Log.Add('init');`, `Log: Codeunit "LT RIT Log"`, 104 reports, from :91) and with the logging call followed by `CurrReport.Quit()` (`LT RIT FIQ`, :15127-:15278; `report_features` keeps
//! refusing a `Quit`). No cell read another table, wrote, or raised an error in OnInitReport, so each such body keeps main's refusal.
//! No cell took the codeunit from another expression either (`GetLog().Add('init')`, `Logs[PickIndex()].Add('init')`, a local variable):
//! such an expression can run code this gate does not read, so it keeps main's refusal too. A `with` in the trigger or in the logging
//! procedure does as well (`ir::Routine::has_with`): the lowering keeps only its body, and no cell has one.
//! The logging procedure (`LT RIT Log`.`Add`, :28-:31) is a public procedure with one unbounded Text parameter by value and no result, whose one statement is `Entries += Tag + '<literal>'` on an unbounded global Text of its codeunit: that is the only callee admitted.

use al_ir as ir;
use al_ir::{Arg, Const, Expr, Place, Stmt};

/// Whether the OnInitReport routine `routine` of the report `object` has a body a cell ran: no statement, or one call, on a global
/// codeunit variable of the report and with a Text literal, of a procedure that is a public procedure with one unbounded Text parameter by value and no result, whose one statement is `Entries += Tag + '<literal>'` on an unbounded global Text of its codeunit.
pub(super) fn measured(objects: &ir::Objects, object: usize, routine: usize) -> bool {
    let trigger = &objects[object].routines[routine];
    if trigger.has_with {
        return false;
    }
    let steps = statements(&trigger.body);
    match steps.as_slice() {
        [] => true,
        [
            Stmt::Expr(Expr::Call {
                object: callee,
                routine: proc,
                instance: Some(receiver),
                args,
                try_call: false,
            }),
        ] => {
            matches!(**receiver, Expr::Load(Place::Global(_)))
                && matches!(args.as_slice(), [Arg::Value(text)] if text_literal(text))
                && objects[*callee].is_kind(ir::ObjKind::Codeunit)
                && objects[*callee]
                    .routines
                    .get(*proc)
                    .is_some_and(|r| appends_its_text(&objects[*callee], r))
        }
        _ => false,
    }
}

/// The statements of a body without the position marks the lowering puts before them.
fn statements(body: &ir::Body) -> Vec<&Stmt> {
    body.stmts().iter().filter(|s| !matches!(s, Stmt::Pos(_))).collect()
}

fn text_literal(e: &Expr) -> bool {
    match e {
        Expr::Const(Const::Text(_)) => true,
        Expr::Convert(_, inner) => text_literal(inner),
        _ => false,
    }
}

/// `procedure Add(Tag: Text) begin Entries += Tag + ';'; end;` of `LT RIT Log` (:28-:31), `Entries: Text` (:25): a public procedure with one
/// unbounded Text parameter by value and no result, whose one statement is `Entries := Entries + (Tag + <text literal>)` on an unbounded
/// Text global of its codeunit. A bounded Text (`Text[3]`) or a Code can raise a length error, which no cell raised in OnInitReport.
fn appends_its_text(callee: &ir::Object, r: &ir::Routine) -> bool {
    use al_builtins::value::RtType;
    if r.is_trigger
        || r.local
        || r.internal
        || r.has_with
        || r.params != 1
        || r.by_var != [false]
        || r.ret.is_some()
        || !matches!(r.locals.first().map(|l| &l.ty), Some(RtType::Text(None)))
    {
        return false;
    }
    let unbounded_global = |p: &Place| matches!(p, Place::Global(g) if matches!(callee.globals.get(*g).map(|s| &s.ty), Some(RtType::Text(None))));
    let steps = statements(&r.body);
    let [Stmt::Assign(target, value)] = steps.as_slice() else {
        return false;
    };
    let Expr::Binary(ir::BinOp::Add, old, tail) = unwrap(value) else {
        return false;
    };
    let Expr::Binary(ir::BinOp::Add, tag, literal) = unwrap(tail) else {
        return false;
    };
    unbounded_global(target)
        && matches!(unwrap(old), Expr::Load(p) if p == target)
        && matches!(unwrap(tag), Expr::Load(Place::Local(0)))
        && text_literal(literal)
}

/// The expression without the conversions the lowering puts around it.
fn unwrap(e: &Expr) -> &Expr {
    match e {
        Expr::Convert(_, inner) => unwrap(inner),
        _ => e,
    }
}
