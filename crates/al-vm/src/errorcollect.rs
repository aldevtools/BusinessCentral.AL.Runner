//! Error collection: `[ErrorBehavior(ErrorBehavior::Collect)]`, `Error(ErrorInfo)` of a collectible
//! error, `GetCollectedErrors`, `HasCollectedErrors`, `ClearCollectedErrors`, `IsCollectingErrors`.
//!
//! Every rule is pinned by corpus:"Test ErrorInfo Type" (its header, findings A to D, and
//! the tests at corpus:"Test ErrorInfo Type"/CollectibleError_UnderCollectScope_DoesNotAbortCaller, corpus:"Test ErrorInfo Type"/CollectibleError_IsCollectedWithItsMessage, corpus:"Test ErrorInfo Type"/NonCollectibleError_InCollectScope_IsNotCollected, corpus:"Test ErrorInfo Type"/CollectedErrors_AccumulateInRaiseOrder, corpus:"Test ErrorInfo Type"/ClearCollectedErrors_EmptiesTheSetInsideTheScope); what it does not pin is refused or listed in docs/probes-needed.md.
//!
//! - The attribute opens a scope for the dynamic extent of the procedure it is on. It does not
//!   catch an `Error` raised in that procedure's own body, only in what it calls (finding B).
//! - A collectible `Error(ErrorInfo)` inside a scope is kept and the call returns normally; a
//!   non-collectible one unwinds as usual (corpus:"Test ErrorInfo Type"/NonCollectibleError_InCollectScope_IsNotCollected).
//! - Closing the OUTERMOST scope rethrows what it holds: the message itself for one error, a
//!   summary for several; the set is gone afterwards (finding C). An inner scope hands its errors
//!   to the outer one.
//! - `HasCollectedErrors` is a within-scope predicate and answers true outside any (finding D).
//!
//! ErrorBehavior::Collect scopes. Entry points: `declares_collect`, `collect_error`,
//! `close_error_scope`.

use crate::{AlError, Session, Signal};
use al_builtins::builtin_id::ids;
use al_builtins::native::{Collection, mark_collection};
use al_builtins::value::Value;
use std::cell::RefCell;
use std::rc::Rc;

/// The open collecting scopes (each the number of errors held when it opened) and the errors held.
#[derive(Debug, Default)]
pub(crate) struct Scopes {
    starts: Vec<usize>,
    held: Vec<Value>,
}

impl Scopes {
    /// Holds what a new session holds (`install_left.rs`). Every field is named: a new one does not compile here until
    /// it is decided.
    pub(crate) fn as_new(&self) -> bool {
        let Scopes { starts, held } = self;
        starts.is_empty() && held.is_empty()
    }

    pub(crate) fn open(&mut self) {
        self.starts.push(self.held.len());
    }

    /// The errors held since the innermost scope opened.
    fn visible(&self) -> &[Value] {
        match self.starts.last() {
            Some(&s) => &self.held[s..],
            None => &[],
        }
    }
}

/// Whether the routine carries `[ErrorBehavior(ErrorBehavior::Collect)]`. `Default` is refused: the
/// corpus never uses it, so what it does inside an outer collecting scope is not pinned.
pub(crate) fn declares_collect(attrs: &[al_ir::Attribute]) -> Result<bool, Signal> {
    let mut collect = false;
    for a in attrs.iter().filter(|a| a.name.eq_ignore_ascii_case("ErrorBehavior")) {
        let t = a.text.to_ascii_lowercase();
        match t.split_once("::").map(|(_, v)| v.trim_end_matches([')', ']', ' '])) {
            Some("collect") => collect = true,
            _ => {
                return Err(Signal::unsupported(format!(
                    "{} (only ErrorBehavior::Collect is pinned)",
                    a.text
                )));
            }
        }
    }
    Ok(collect)
}

/// The text a scope raises when it closes holding several errors. The corpus pins that it carries
/// the first message and calls it a "Multiple errors occurred..." summary (errorinfo/
/// the file header of corpus:"Test ErrorInfo Type", corpus:"Test ErrorInfo Type"/CollectedErrors_AccumulateInRaiseOrder); the whole text is corpus:"PA Misc Contracts"/ErrorCollection_ScopeExitText.
fn summary(first: &str) -> String {
    format!(
        "Multiple errors occurred during the operation the first of which is: {first}. All errors can be found under 'Detailed Information'."
    )
}

impl Session {
    /// Whether a collecting scope is open, so that `collect_error` keeps a collectible error. A TestField with a collectible
    /// ErrorInfo asks it too (records/recmeta.rs); in a page background task's worker the test session's scope is not open,
    /// so the worker's TestField fails the task (corpus PR 1516, BgTaskWorkerSessionShapes.al:98).
    pub(crate) fn collect_error_if_collecting(&self) -> bool {
        self.bg_note_worker_collection();
        !self.error_scopes.starts.is_empty()
    }

    /// How many scopes are open, how many errors they hold and how many of those are Internal, `(open, held, held Internal)`.
    pub(crate) fn error_scopes_open_and_held(&self) -> (usize, usize, usize) {
        let held = &self.error_scopes.held;
        let internal = held.iter().filter(|e| al_builtins::errorinfo::is_internal(e)).count();
        (self.error_scopes.starts.len(), held.len(), internal)
    }

    /// Whether a held error is an Internal one a measured collection gave.
    pub(crate) fn error_scopes_hold_measured_internal(&self) -> bool {
        self.error_scopes
            .held
            .iter()
            .any(al_builtins::errorinfo::collected_measured)
    }

    /// `Error(ErrorInfo)` of a collectible error: kept when a scope is open.
    pub(crate) fn collect_error(&mut self, info: &Value) -> bool {
        self.bg_note_worker_collection();
        if self.error_scopes.starts.is_empty() {
            return false;
        }
        match al_builtins::errorinfo::copy_of(info) {
            Some(copy) => {
                al_builtins::errorinfo::set_callstack_of(&copy, &self.collected_call_stack());
                self.error_scopes.held.push(copy);
                true
            }
            None => false,
        }
    }

    /// Ends the scope the procedure opened. A failure discards what the scope held and goes on
    /// unwinding; a normal end of the outermost scope rethrows what it held.
    pub(crate) fn close_error_scope(&mut self, outcome: Result<(), Signal>) -> Result<(), Signal> {
        let sc = &mut self.error_scopes;
        let start = sc.starts.pop().unwrap_or(0);
        if matches!(&outcome, Err(e) if !matches!(e, Signal::Exit(_) | Signal::Break | Signal::Continue)) {
            let dropped = sc.held.split_off(start);
            self.keep_collected(dropped);
            return mark_collection(outcome, Collection::Scope);
        }
        if !sc.starts.is_empty() || sc.held.len() <= start {
            return outcome;
        }
        let held = std::mem::take(&mut sc.held);
        // An Internal error raises its own error (al-builtins `errorinfo::internal_scope_end_error`). As the first of several,
        // the summary is not measured.
        if al_builtins::errorinfo::is_internal(&held[0]) {
            if held.len() > 1 {
                self.keep_collected(held);
                return Err(Signal::Unsupported(
                    "several collected errors at the end of the scope, the first an Internal one (the summary text is not pinned)"
                        .into(),
                ));
            }
            let collected = al_builtins::errorinfo::message_of(&held[0]).unwrap_or_default();
            return mark_collection(
                Err(Signal::Error(Box::new(
                    al_builtins::errorinfo::internal_scope_end_error(&held[0], &collected),
                ))),
                Collection::Scope,
            );
        }
        let first = al_builtins::errorinfo::message_of(&held[0]).unwrap_or_default();
        let message = if held.len() == 1 { first } else { summary(&first) };
        // corpus:"PA Misc Contracts"/ErrorCollection_ScopeExitText, ErrorCollection_SingleError: code Dialog.
        let error = Signal::Error(Box::new(AlError {
            message,
            code: "Dialog".into(),
            call_stack: String::new(),
            ..Default::default()
        }));
        let raised = crate::field_error_flag::scope_end_error(&held, error);
        self.keep_collected(held);
        mark_collection(Err(raised), Collection::Scope)
    }

    /// Drops what the innermost open scope holds (`ClearCollectedErrors`, `GetCollectedErrors(true)`).
    fn clear_collected(&mut self) {
        if let Some(&s) = self.error_scopes.starts.last() {
            let dropped = self.error_scopes.held.split_off(s);
            self.keep_collected(dropped);
        }
    }

    /// The error-collection builtins; `None` when `id` is not one of them.
    pub(crate) fn error_collection_op(
        &mut self,
        id: al_ir::BuiltinId,
        args: &[Value],
    ) -> Option<Result<Value, Signal>> {
        let result = match id {
            ids::SYSTEM_ISCOLLECTINGERRORS_1 => Ok(Value::Boolean(!self.error_scopes.starts.is_empty())),
            // Outside a scope the platform computes 0 < 0 - (-1), which is true
            // (the file header of corpus:"Test ErrorInfo Type", corpus docs/al-language-coverage-gaps.md:518).
            ids::SYSTEM_HASCOLLECTEDERRORS_1 => Ok(Value::Boolean(
                self.error_scopes.starts.is_empty() || !self.error_scopes.visible().is_empty(),
            )),
            ids::SYSTEM_CLEARCOLLECTEDERRORS_1 => {
                self.clear_collected();
                Ok(Value::Null)
            }
            ids::SYSTEM_GETCOLLECTEDERRORS_1 => {
                // The list is what the scope holds; with `Clear` true the scope is emptied afterwards, as the
                // documentation says (corpus:"PW Refused Builtins Probe"/FieldError_WithErrorInfo_InCollectScope pins the
                // list a call with true returns; that it empties the scope is the documented meaning only).
                let clear = match args.first() {
                    None | Some(Value::Null) => false,
                    Some(Value::Boolean(b)) => *b,
                    Some(other) => {
                        return Some(Err(Signal::unsupported(format!(
                            "GetCollectedErrors with {}",
                            al_builtins::describe::Describe::describe(other)
                        ))));
                    }
                };
                let copies = self
                    .error_scopes
                    .visible()
                    .iter()
                    .filter_map(al_builtins::errorinfo::copy_handed_out)
                    .collect();
                if clear {
                    self.clear_collected();
                }
                Ok(Value::List(Rc::new(RefCell::new(copies))))
            }
            _ => return None,
        };
        self.bg_note_worker_collection();
        Some(result)
    }
}
