//! What a TryFunctionWrite error names: the caller of the procedure that uses the result of the TryFunction. The one owner of
//! that name; `transactions.rs` raises the error.
//!
//! Pinned: a helper of the test method uses it, so the test method is named (corpus:"LT CU Try Tests"/TryInsertThenError_IfNotForm); the
//! test method uses it itself, so the root scope of the runner is (corpus:"LT CU Try Tests"/MaskRunnerScope and corpus commit ff42e3d3:
//! 'RunTests' under the classic runner on BC 27.5, 'RootMethodScope' under the TestRunnerHub runner on 28.5/29.0); the OnRun of a
//! guarded `Codeunit.Run` ([`Session::guarded_run_caller`]). Every deeper caller goes through assumption
//! `try-function-write-caller-name` (corpus PR 2523, ReportHandlerTryNames.al, S1 to S9; corpus PR 2532, ReportHandlerEventTryNames.al, D1 to D19 and C1). Any other caller has no name: the error is
//! raised with an unpinned text.

use crate::{AlError, Session, events};
use al_builtins::assumptions::{Assumption, HitBits, inherited_in};
use al_ir::ObjKind;

/// The caller of a subscriber of an event the platform raises, which no AL procedure publishes: BC's own scope, whoever wrote or
/// validated (corpus PR 2532, D1 to D10 and D14 to D19).
const PLATFORM_EVENT_SCOPE: &str = "InjectedEventMethodScope";

/// Whether subscriber `routine` handles an event of the platform that the cells have (corpus PR 2532): a table's Before and After event of
/// Insert, Modify, Delete, Rename and Validate, and a page's of Validate (D18 and D19, inside the text of the validation error). For the
/// OnOpenPageEvent of a page BC raises another error (D11), so it has no name here.
fn measured_platform_event(routine: &al_ir::Routine) -> bool {
    routine.attributes.iter().any(|a| {
        if !a.name.eq_ignore_ascii_case("EventSubscriber") {
            return false;
        }
        let args = events::split_args(&a.text);
        let [kind, _, event, ..] = args.as_slice() else {
            return false;
        };
        let event = events::unquote(event).to_ascii_lowercase();
        let of = (event.strip_prefix("onbefore").or_else(|| event.strip_prefix("onafter")))
            .and_then(|rest| rest.strip_suffix("event"));
        match kind.to_ascii_lowercase().as_str() {
            "objecttype::table" => matches!(of, Some("insert" | "modify" | "delete" | "rename" | "validate")),
            "objecttype::page" => of == Some("validate"),
            _ => false,
        }
    })
}

/// The name a TryFunctionWrite error gives.
pub(crate) struct TryScope {
    name: String,
    /// It rests on assumption `try-function-write-caller-name`.
    assumed: bool,
}

impl TryScope {
    pub(crate) fn name(&self) -> &str {
        &self.name
    }

    /// The marks of an error whose text holds the name (`AlError::read_hits`): a pass that never reads the error stays clean.
    pub(crate) fn read_hits(&self) -> HitBits {
        if self.assumed {
            HitBits::EMPTY.with(Assumption::TryFunctionWriteCallerName)
        } else {
            HitBits::EMPTY
        }
    }
}

/// What `main` refuses where it does not know the name of TryFunctionWrite error `e` rests on the name, whether or not the test reads the
/// text: a guarded `Codeunit.Run` that traps it and the validation error of a page built from it.
pub(crate) fn mark_name_use(e: &AlError) {
    if e.code == crate::transactions::TRY_FUNCTION_WRITE {
        e.mark_read();
    }
}

impl Session {
    /// Error `e` ends at a guarded `Codeunit.Run`. That the run traps a TryFunctionWrite rests on its name: with an unpinned one the
    /// run is refused.
    pub(crate) fn trap_in_guarded_run(&self, e: &mut AlError) {
        mark_name_use(e);
        self.add_top_frame(e);
    }

    /// The name for a TryFunction whose result the routine on top of the call stack uses.
    pub(crate) fn used_try_scope(&self) -> Option<TryScope> {
        let pinned = |name: String| TryScope { name, assumed: false };
        if let Some(report) = self.request_handler_report() {
            return Some(pinned(report));
        }
        let base = self.test_frame_base();
        let user = (self.call_stack.len()).checked_sub(1).filter(|&u| u > base);
        let Some(user) = user else {
            // The runner's name per major (al_version::test_runner_root_scope, corpus commit ff42e3d3).
            let target = self.engine.target.as_ref();
            let root = al_version::test_runner_root_scope(target);
            return Some(pinned(inherited_in(target, root).to_string()));
        };
        if self.tx.guarded_runs.last() == Some(&user) {
            return self.guarded_run_caller(base, user).map(pinned);
        }
        let caller = user - 1;
        let event = self.call_stack[caller].event;
        let no_publisher = self.call_stack[user].subscriber && !event;
        if !self.is_test_method(self.frames[base], self.call_stack[base].routine) {
            return None;
        }
        if caller == base && !event && !no_publisher {
            return Some(pinned(self.routine_at(base).1.name.clone()));
        }
        // The cells run in the session of the test: another one keeps the unpinned text.
        if self.background_session || self.pages.bg_worker.is_some() {
            return None;
        }
        if no_publisher {
            // The platform raises the event, so no publisher stands above the subscriber.
            return measured_platform_event(self.routine_at(user).1).then(|| TryScope {
                name: PLATFORM_EVENT_SCOPE.to_string(),
                assumed: true,
            });
        }
        let name = self
            .measured_user(user)
            .then(|| self.measured_caller_name(caller))
            .flatten()?;
        Some(TryScope { name, assumed: true })
    }

    /// The OnRun of a guarded `Codeunit.Run`, frame `user`, uses the result: what is named is the routine that called the run, when a
    /// helper of the test method did (errors/Y68Small.al:191-201, 221-225 'RunMode'). The test method calling the run
    /// itself is not pinned.
    fn guarded_run_caller(&self, base: usize, user: usize) -> Option<String> {
        (user == base + 2 && self.is_test_method(self.frames[base], self.call_stack[base].routine))
            .then(|| self.routine_at(base + 1).1.name.clone())
    }

    /// Whether the cells have the routine of frame `user` as the one that uses the result: a procedure, an event subscriber, a
    /// `[MessageHandler]` and a `[ConfirmHandler]` (corpus PR 2532, C1). A trigger and the other handlers are not measured.
    fn measured_user(&self, user: usize) -> bool {
        let (_, routine) = self.routine_at(user);
        !routine.is_trigger
            && (routine.attributes.iter()).all(|a| {
                let name = a.name.to_ascii_lowercase();
                matches!(name.as_str(), "messagehandler" | "confirmhandler") || !name.ends_with("handler")
            })
    }

    /// The name of the routine of frame `caller`, for the kinds the cells have: a procedure (S1 to S3, S6, S7), the publisher of the
    /// event a subscriber handles (S4, S5), the OnRun of a `Codeunit.Run` as a statement (S8) and the OnValidate of a table field, with the
    /// field (S9).
    fn measured_caller_name(&self, caller: usize) -> Option<String> {
        let (object, routine) = self.routine_at(caller);
        if !routine.is_trigger {
            return Some(routine.name.clone());
        }
        match (object.kind, routine.field) {
            (ObjKind::Codeunit, None) if routine.name.eq_ignore_ascii_case("OnRun") => {
                (!self.tx.guarded_runs.contains(&caller)).then(|| "OnRun".to_string())
            }
            (ObjKind::Table, Some(field)) if routine.name.eq_ignore_ascii_case("OnValidate") => {
                let field = object.table.as_ref()?.fields.get(field)?;
                Some(format!("{} - OnValidate", field.name))
            }
            _ => None,
        }
    }
}
