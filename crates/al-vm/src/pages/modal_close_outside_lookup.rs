//! The close of a modal page outside lookup mode after its ModalPageHandler raised an error (al-runner issue 6924; the pin
//! of `close_modal_after_handler_error`). The platform asks the open parts that declare OnQueryClosePage with None, the last
//! part of the layout first, and stops at the first part that refuses; it asks the page with OK only when no part refused.
//! RunModal then raises the handler's error. Entry point: `close_outside_lookup_pinned`.
//!
//! The measured shapes (assumption `modal-handler-error-close-outside-lookup`): a modal page run by a Page variable's
//! `RunModal()`, with `LookupMode(false)` or none, of page type Worksheet, Card, List or Document, whose parts are ListParts.
//! Cells of corpus PR 2350 (WbModalHandlerCloseTests.al, `VarNoLookup_*_Allowed` and `VarLookupFalse_*_Allowed`: `Part:None|Page:OK`)
//! and of corpus PR 2352 (ModalCloseOutsideLookup{Document,Card,List,Worksheet}.al, `NoLookup_<type>_*_Allowed`: a part that
//! declares OnQueryClosePage gets None, one that declares none is not asked, then the page gets OK). Parts of any number:
//! two ListParts (ModalCloseTwoParts.al, TrigTrig, TrigPlain and PlainTrig cells: `PartB:None|PartA:None|Page:OK`,
//! `PartA:None|Page:OK`, `PartB:None|Page:OK`) and three (ModalCloseThreeParts.al, TrigTrigTrig
//! `PartC:None|PartB:None|PartA:None|Page:OK`, PlainTrigPlain `PartB:None|Page:OK`), all cells equal on each of the three
//! majors. The handler raised the error itself (code Dialog) or invoked an action of the page that raised (code
//! TestWrapped:Dialog). Every other run form or part kind keeps the refusal.
//!
//! A refused close (a part or the page answered false) raises FormCloseNotAllowed ("The page cannot be closed at this time.")
//! from RunModal only when the `asserterror` statement itself holds the RunModal call, in whatever method that statement
//! stands; RunModal called one or more frames below the asserterror leaves the handler's or the action's error (corpus PR 2352
//! `NoLookup_*_Refused`: FormCloseNotAllowed, the call is `asserterror P.RunModal();`; corpus PR 2350 `Var*_Refused`,
//! `Twin2352_*_ViaProc_*_Refused`: the handler's or action's error, the call is in a local procedure; the probe
//! ModalCloseErrorOrigin.al of the same corpus: the frame decides, not the method, the variable's scope, a Commit before, nor the
//! error source). [`run_modal_held`] is the static half (the body of the asserterror is that one call), `Session::run_modal_asserted`
//! the frame half; the page keeps the answer in `PageState::run_asserted`.

use super::pinned_shape::{TestCall, TreeCall};
use super::*;
use al_builtins::page_op::PageMethod;

/// The page types of the measured cells.
const PAGE_TYPES: [&str; 4] = ["worksheet", "card", "list", "document"];

/// The body of an `asserterror` holds exactly one Page variable `RunModal()` and holds it itself: the statement is the call
/// (`asserterror P.RunModal();`), its result assigned (`asserterror Act := P.RunModal();`) or the condition of an `if` that compares
/// it with a constant (`asserterror if P.RunModal() = Action::OK then Ok := true;`), the three forms of the probe
/// ModalCloseErrorOrigin.al (`Direct_*`, `G_ResultAssign_*`, `G_ResultIf_*`). A call nested in the arguments of another call, or a
/// second call, is not this shape (not measured: the handler's error stays).
pub(crate) fn run_modal_held(body: &[ir::Stmt]) -> bool {
    use ir::{Arg, Expr, Stmt};
    let is_run_modal = |e: &Expr| {
        matches!(
            e.unconverted(),
            Expr::Builtin { id, receiver: Some(r), args, .. }
                if *id == al_builtins::builtin_id::ids::PAGE_RUNMODAL_1 && args.is_empty() && matches!(**r, Arg::Ref(_))
        )
    };
    // The statements the branches of the `if` form hold: plain assignments of a constant or a variable, which call nothing.
    let plain = |stmts: &[Stmt]| {
        stmts.iter().all(|s| match s {
            Stmt::Pos(_) | Stmt::Assume(_) => true,
            Stmt::Assign(_, v) => matches!(v.unconverted(), Expr::Const(_) | Expr::Load(_)),
            _ => false,
        })
    };
    let mut real = body.iter().filter(|s| !matches!(s, Stmt::Pos(_) | Stmt::Assume(_)));
    match (real.next(), real.next()) {
        (Some(Stmt::Expr(e) | Stmt::Assign(_, e)), None) => is_run_modal(e),
        (Some(Stmt::If(cond, then, otherwise)), None) => {
            let constant = |e: &Expr| matches!(e.unconverted(), Expr::Const(_));
            let compared = match cond.unconverted() {
                Expr::Binary(_, a, b) => (is_run_modal(a) && constant(b)) || (is_run_modal(b) && constant(a)),
                other => is_run_modal(other),
            };
            compared && plain(then) && plain(otherwise)
        }
        _ => false,
    }
}

impl Session {
    /// The Page variable `RunModal()` that runs now is the one call its `asserterror` holds itself, in the frame that asserterror
    /// opened (`Op::Assert::run_modal` at compile time, `Session::assert_run_modal` the depth of the running asserterror; a call
    /// of a handler or procedure below runs at a deeper frame).
    pub(super) fn run_modal_asserted(&self) -> bool {
        self.assert_run_modal == Some(self.call_stack.len())
    }

    /// Whether the close of `st` after the handler's error `e` is the measured one: every fact below by equality with the
    /// cells, `parts` the open parts of `st`.
    pub(super) fn close_outside_lookup_pinned(&self, st: &St, parts: &[St], e: &Signal) -> bool {
        let Signal::Error(error) = e else { return false };
        let engine = self.engine();
        let host = st.borrow();
        let handler_calls = match (error.code.as_str(), host.tree_calls.as_slice()) {
            // The handler's own `Error(...)`: no call on the page.
            ("Dialog", []) => true,
            // The handler invoked an action of the page whose OnAction raised.
            (
                "TestWrapped:Dialog",
                [
                    TreeCall {
                        part: None,
                        call: TestCall::Other(PageMethod::Invoke),
                        no: false,
                        failed: true,
                        ..
                    },
                ],
            ) => true,
            _ => false,
        };
        // A host without a source table was measured with one part only (the pages of corpus PR 2350); the order of several parts of such
        // a host is `no_source_host_part_close_order`'s.
        let order_measured = self.has_source(st) || parts.len() == 1;
        handler_calls
            && order_measured
            && host.modal
            && !host.lookup
            && host.modal_run == ModalRun::Variable
            && host.host.is_none()
            && !host.tree_calls_unknown
            && PAGE_TYPES.contains(&engine.object_facts[host.object as usize].page_type_lower())
            && !self.close_trigger_extended(st)
            && parts.iter().all(|part| {
                engine.object_facts[part.borrow().object as usize].page_type_lower() == "listpart"
                    && !self.close_trigger_extended(part)
            })
            && !self.is_request_page(st)
    }
}
