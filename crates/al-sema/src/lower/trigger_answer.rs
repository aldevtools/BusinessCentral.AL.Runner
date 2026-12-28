//! What a page's Boolean close and record triggers answer when no `exit(value)` states it (al-runner issue 12341):
//! the client presets their return value to Yes. A bare `exit;` and the end of the trigger hand that preset back.
//! The other Boolean triggers (OnFindRecord, a control's OnLookup) start as No, the type's default, and OnNextRecord
//! as 0: the plain rule of a procedure, so they need nothing here (corpus PR TBD).
//!
//! Entry points: `named_close_answer` (before the body is lowered) and `answer_preset` (after).

use super::stmt::guard_exits;
use super::*;
use al_builtins::assumptions::Assumption;

/// The triggers whose return value the client presets to Yes. OnDeleteRecord is not among them: no TestPage call
/// deletes a row, so the client never reads its answer here.
const PRESET_YES: [&str; 3] = ["onqueryclosepage", "oninsertrecord", "onmodifyrecord"];

fn yes() -> ir::Expr {
    ir::Expr::Const(ir::Const::Boolean(true))
}

impl Lowerer<'_> {
    /// OnQueryClosePage with a named Boolean return value (corpus:"LT QCR Named Tests"): never assigned, the trigger
    /// answers Yes and the page closes (corpus:"LT QCR Named Tests"/OnQueryClosePage_NamedNeverAssignedHandlerOk_Observed, corpus:"LT QCR Named Tests"/OnQueryClosePage_NamedNeverAssignedHandlerCancel_Observed);
    /// read before an assignment it reads as Yes (corpus:"LT QCR Named Tests"/OnQueryClosePage_NamedReadsResultFirstHandlerOk_Observed, corpus:"LT QCR Named Tests"/OnQueryClosePage_NamedReadsResultFirstHandlerCancel_Observed, see the Load in
    /// lower/expr.rs); assigned false and ending without `exit`, the page stays open (corpus:"LT QCR Named Tests"/OnQueryClosePage_NamedFalseThenFallThroughHandlerOk_Observed, corpus:"LT QCR Named Tests"/OnQueryClosePage_NamedFalseThenFallThroughHandlerCancel_Observed). The `__assigned` flag
    /// tells an unassigned value from an assigned one.
    pub(super) fn named_close_answer(
        &mut self,
        trigger: Option<&str>,
        ret_local: Option<usize>,
        locals: &mut Vec<ir::Slot>,
    ) {
        if trigger != Some("onqueryclosepage") {
            return;
        }
        if let Some(l) = ret_local {
            let flag = locals.len();
            locals.push(ir::Slot::new("__assigned", RtType::Boolean));
            self.qcp_ret = Some((l, flag));
        }
    }

    /// The body of the Boolean trigger `trigger` with the client's preset answer where no `exit(value)` states one.
    pub(super) fn answer_preset(&mut self, trigger: Option<&str>, mut body: Vec<ir::Stmt>) -> Vec<ir::Stmt> {
        let Some(name) = trigger.filter(|n| PRESET_YES.contains(n)) else {
            return body;
        };
        if name == "onqueryclosepage" {
            // A Boolean OnQueryClosePage that reaches its end without a value lets the page close
            // (corpus:"LT QCR Branch Tests"/OnQueryClosePage_NamedTrueIfFlagFlagFalseHandlerOk_Observed and its siblings).
            if let Some((l, flag)) = self.qcp_ret.take() {
                let guard = vec![ir::Stmt::If(
                    ir::Expr::Unary(ir::UnOp::Not, Box::new(ir::Expr::Load(ir::Place::Local(flag)))),
                    vec![ir::Stmt::Assign(ir::Place::Local(l), yes())],
                    Vec::new(),
                )];
                body = guard_exits(body, &guard);
                body.extend(guard);
                return body;
            }
            body.push(ir::Stmt::Exit(Some(yes())));
        }
        // A named return value of OnInsertRecord and OnModifyRecord answers with the value it ends with
        // (al-vm pages/record_trigger_answer.rs). Without any `exit(value)` their client saves the row, so a bare
        // `exit;` needs the preset only beside one (in a page extension's trigger too).
        if self.named_ret.is_none() && ir::walk::any_exit(&body, true) {
            let preset = [
                ir::Stmt::Assume(Assumption::TriggerBareExitAnswersYes),
                ir::Stmt::Exit(Some(yes())),
            ];
            body = guard_exits(body, &preset);
        }
        body
    }
}
