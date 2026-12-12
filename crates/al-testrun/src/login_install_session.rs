//! Which login subscribers of the apps under test do nothing in an install session. BC raises OnAfterInitialization and
//! OnAfterLogin to the subscribers of every app in each company of an install session (corpus PR 1589,
//! install-upgrade/IsInstallSessionTests.al:65, :78-79: the sequence and the rows of "xapp a subscriber"), and the session's
//! client is SOAP (IsInstallSessionTests.al:89, :94: `client=SOAP`, `gui=No`). A subscriber whose first statement is
//! `if <condition> then exit;` with a condition that is true for that client leaves at once: it changes nothing in the
//! other company's install session, so it does not make the tables it writes `company_open_elsewhere`
//! (`install::refuse_company_open_elsewhere`). Any other body keeps the refusal: running the subscriber with these
//! facts is not done here (the facts are worked out before a session exists).
//! Corpus: tests/al-language/events/platform-triggers/LgnRunnerSessionsFill.al:114-124 (the subscriber 87626 exits unless
//! the client is Web) and :583 (the test codeunit 87634 whose OnRun writes the table through ChangeCompany).

use al_ir::{BinOp, Const, Expr, Stmt, UnOp};
use al_sema::lower::Lowered;

/// The ordinal of `ClientType::SOAP` (corpus:"PX2 Misc Probe"/ClientType_OrdinalsAndNames, `al-builtins` `sysenum.rs`).
const SOAP: i32 = 4;

/// Whether routine `r` of app-under-test object `o` leaves at its first statement in an install session.
pub(crate) fn exits_at_once(lowered: &Lowered, o: usize, r: usize) -> bool {
    if lowered.dependency[o] {
        return false;
    }
    let body = lowered.program.objects[o].routines[r].body.stmts();
    let mut stmts = body.iter().filter(|s| !matches!(s, Stmt::Pos(_)));
    let Some(Stmt::If(cond, then, otherwise)) = stmts.next() else {
        return false;
    };
    let then: Vec<&Stmt> = then.iter().filter(|s| !matches!(s, Stmt::Pos(_))).collect();
    matches!(then[..], [Stmt::Exit(None)]) && otherwise.is_empty() && is_true(cond) == Some(true)
}

/// The value of `e` for a SOAP client: `CurrentClientType() = / <> ClientType::X`, `not`, `and`, `or` of those.
fn is_true(e: &Expr) -> Option<bool> {
    match e.unconverted() {
        Expr::Unary(UnOp::Not, x) => is_true(x).map(|v| !v),
        Expr::Binary(BinOp::And, a, b) => Some(is_true(a)? && is_true(b)?),
        Expr::Binary(BinOp::Or, a, b) => Some(is_true(a)? || is_true(b)?),
        Expr::Binary(op @ (BinOp::Eq | BinOp::Ne), a, b) => {
            let member = client_member(a, b).or_else(|| client_member(b, a))?;
            Some((member == SOAP) == (*op == BinOp::Eq))
        }
        _ => None,
    }
}

/// The ordinal `ClientType::X` that `client` (`CurrentClientType()`) is compared with in `member`.
fn client_member(client: &Expr, member: &Expr) -> Option<i32> {
    let is_client =
        matches!(client.unconverted(), Expr::Builtin { id, .. } if id.name() == "Session.CurrentClientType#1");
    match member.unconverted() {
        Expr::Const(Const::Option(n, members)) if is_client && al_builtins::sysenum::is_client_type(members) => {
            Some(*n)
        }
        _ => None,
    }
}
