//! Which variables a piece of code names, found by reading its statements: the question of a run that must know whether AL
//! code can see a record (`xmlports/linked_view.rs`, `report_handler_unshown.rs`).

use al_ir as ir;

/// Whether code of `stmts` names a variable `is` accepts: reads it, writes it, passes it to a `var` parameter or calls a method
/// on it. `is` gets the variable itself, not the field or the element named on it. A procedure the code calls is not followed.
pub(crate) fn stmts_name(stmts: &[ir::Stmt], is: &dyn Fn(&ir::Place) -> bool) -> bool {
    let mut named = stmts.iter().any(|s| stmt_place_names(s, is));
    ir::types::for_each_expr_post(stmts, &mut |e| named |= expr_names(e, is));
    named
}

/// Whether a place a statement of `s` writes (an assignment or a loop variable), or one nested in it, starts at a variable `is` accepts.
fn stmt_place_names(s: &ir::Stmt, is: &dyn Fn(&ir::Place) -> bool) -> bool {
    use ir::Stmt;
    let any = |b: &[Stmt]| b.iter().any(|s| stmt_place_names(s, is));
    match s {
        Stmt::Assign(p, _) => is(root(p)),
        Stmt::For { var, body, .. } | Stmt::Foreach { var, body, .. } => is(root(var)) || any(body),
        Stmt::If(_, a, b) => any(a) || any(b),
        Stmt::While(_, b) | Stmt::Repeat(b, _) | Stmt::AssertError(b) => any(b),
        Stmt::Case {
            branches, otherwise, ..
        } => branches.iter().any(|(_, b)| any(b)) || any(otherwise),
        Stmt::Expr(_)
        | Stmt::Exit(_)
        | Stmt::Break
        | Stmt::Pos(_)
        | Stmt::Assume(_)
        | Stmt::TddMark(_)
        | Stmt::Continue => false,
    }
}

/// Whether expression node `e` itself (not the nodes inside it) names a variable `is` accepts: a load, a `var` argument or a receiver.
fn expr_names(e: &ir::Expr, is: &dyn Fn(&ir::Place) -> bool) -> bool {
    use ir::Expr;
    let arg = |a: &ir::Arg| matches!(a, ir::Arg::Ref(p) if is(root(p)));
    match e {
        Expr::Load(p) => is(root(p)),
        Expr::Call { args, .. } | Expr::InterfaceCall { args, .. } | Expr::DotNet { args, .. } => args.iter().any(arg),
        Expr::Builtin { receiver, args, .. } => receiver.as_deref().is_some_and(arg) || args.iter().any(arg),
        Expr::Const(_)
        | Expr::Unary(..)
        | Expr::Binary(..)
        | Expr::In(..)
        | Expr::Ternary(..)
        | Expr::Convert(..)
        | Expr::BaseInstance
        | Expr::ThisInstance
        | Expr::Refused(_)
        | Expr::Fail { .. }
        | Expr::ControlAddInCall { .. }
        | Expr::InterfaceTest { .. }
        | Expr::EnumImpl { .. }
        | Expr::Control { .. }
        | Expr::FieldOf(..)
        | Expr::QueryColumn { .. }
        | Expr::CharAt(..)
        | Expr::DotNetCoerce(..)
        | Expr::DotNetOperand(..)
        | Expr::TddStub { .. }
        | Expr::TddFit { .. }
        | Expr::FitOrRefuse { .. }
        | Expr::VarSectionValue(_)
        | Expr::CompoundFieldValue(_) => false,
    }
}

/// The variable a place starts from.
fn root(p: &ir::Place) -> &ir::Place {
    match p {
        ir::Place::Index(b, _) | ir::Place::Field(b, _) | ir::Place::RecGlobal(b, ..) => root(b),
        ir::Place::Global(_) | ir::Place::Local(_) | ir::Place::BaseGlobal(_) | ir::Place::ExtGlobal(..) => p,
    }
}
