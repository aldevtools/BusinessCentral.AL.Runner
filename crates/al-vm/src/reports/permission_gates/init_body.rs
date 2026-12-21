//! The OnInitReport bodies of the cells of corpus PR 2136 (ReportInherentTwins.al at 659d839750), the only ones a declaring report is
//! served with. The cells ran it empty (`LT RIT FIM`, :14739-:14884), with one logging call to a codeunit (`Log.Add('init');`, 104
//! reports, from :91) and with the logging call followed by `CurrReport.Quit()` (`LT RIT FIQ`, :15127-:15278; `report_features` keeps
//! refusing a `Quit`). No cell read another table, wrote, or raised an error in OnInitReport, so each such body keeps main's refusal.
//! The logging procedure (`LT RIT Log`.`Add`, :28-:31) appends its Text parameter to a global Text: that is the only callee admitted.

use al_ir as ir;
use al_ir::{Arg, Const, Expr, Place, Stmt};

/// Whether the OnInitReport routine `routine` of the report `object` has a body a cell ran: no statement, or one call of a codeunit's
/// procedure with a Text literal that only appends it to a global Text.
pub(super) fn measured(objects: &ir::Objects, object: usize, routine: usize) -> bool {
    let steps = statements(&objects[object].routines[routine].body);
    match steps.as_slice() {
        [] => true,
        [
            Stmt::Expr(Expr::Call {
                object: callee,
                routine: proc,
                instance: Some(_),
                args,
                try_call: false,
            }),
        ] => {
            matches!(args.as_slice(), [Arg::Value(text)] if text_literal(text))
                && objects[*callee].is_kind(ir::ObjKind::Codeunit)
                && objects[*callee].routines.get(*proc).is_some_and(appends_its_text)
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

/// `procedure Add(Tag: Text) begin Entries += Tag + ';'; end;`: a public procedure with one Text parameter by value and no result, whose
/// one statement assigns a global an expression of constants, variables and `+`.
fn appends_its_text(r: &ir::Routine) -> bool {
    use al_builtins::value::RtType;
    if r.is_trigger
        || r.local
        || r.internal
        || r.params != 1
        || r.by_var != [false]
        || r.ret.is_some()
        || !matches!(r.locals.first().map(|l| &l.ty), Some(RtType::Text(_)))
    {
        return false;
    }
    let steps = statements(&r.body);
    let [Stmt::Assign(Place::Global(_), value)] = steps.as_slice() else {
        return false;
    };
    let mut plain = true;
    ir::types::for_each_expr_post(&[Stmt::Expr(value.clone())], &mut |e| {
        plain &= matches!(
            e,
            Expr::Const(_)
                | Expr::Load(Place::Local(_) | Place::Global(_))
                | Expr::Binary(ir::BinOp::Add, ..)
                | Expr::Convert(..)
        );
    });
    plain
}
