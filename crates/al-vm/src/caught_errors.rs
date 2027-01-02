//! The count of errors AL code caught in a session. Code that clears or restores the last error (ClearLastError, a caught
//! error with the same text as the one before) leaves the count as it was, so "the code caught an error" is read from the
//! count, never from a change of the last error. Its reader: the close of the pinned Document after its ModalPageHandler
//! raised (pages/document_handler_error.rs `close_document_after_handler_error`), whose pinned handler catches nothing
//! (corpus:"CEM Document Tests"/CemDocModal `CemDocModal`).
//!
//! The write-back of a failed routine (`Session::error_finals`) is for the AL call site the error reaches next
//! (corpus:"Test TryFunction Contracts"/TryFunction_VarParam_SetBeforeError_VisibleToCaller, corpus:"Test Scope Isolation Contracts"/Test03AssertErrorVarParamChangesVisibleToCaller). Its owner is that call
//! site: it clears the field before each call (interp.rs, before `call_with_facts`), so it writes back only what its own
//! routine left. The catches here clear it too, so that a session whose last error was caught here is at rest again
//! (install_left.rs `at_rest`). Page, report and xmlport paths that write `last_error` themselves leave it set until the
//! next call (al-vm tests/language/error_finals_after_catch.rs).
//!
//! The count of errors AL code caught: asserterror, a TryFunction call, `Codeunit.Run` with its
//! result used, an isolated subscriber, and builtins that write the last error through
//! `Ctx::set_last_error`. Read by the close of the pinned Document after a handler error. A failing
//! page background task's error caught right at its call keeps the last error (`pages/background.rs`
//! `bg_catch_keeps_last_error`), and so does the error of a StartSession statement whose session did not
//! open (`started_open.rs` `caught_not_opened`). Entry points: `catch_error`, `set_last_error_of_builtin`,
//! `caught_errors`, `subscriber_write_kept`.

use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::{AlError, ExceptionKind, Signal};
use al_builtins::value::Value;

use std::rc::Rc;

use crate::Session;

/// Whether the publisher's variable, which holds `had`, takes the value `v` a subscriber's `var` parameter held when the
/// subscriber raised its error: as a procedure's does (corpus:"Test Scope Isolation Contracts"/Test03AssertErrorVarParamChangesVisibleToCaller).
/// Pinned for an Option (OptionVarMemberlessHeard.al:360-375), assumed for the types listed here (`subscriber-error-keeps-var-writes`).
/// An array and a record share their writes with the subscriber already; any other type keeps `had`.
pub(crate) fn subscriber_write_kept(v: &Value, had: &Value) -> bool {
    use al_builtins::library_kind::LibraryKind as Kind;
    // A handle is written when the subscriber assigned another one; a write into the same one the caller has already.
    let written = match (v, had) {
        (Value::Option(..) | Value::CaptionedOption(_), _) => return true,
        (
            Value::Text(_)
            | Value::Code(_)
            | Value::Integer(_)
            | Value::BigInteger(_)
            | Value::Decimal(_)
            | Value::Boolean(_)
            | Value::Char(_)
            | Value::Byte(_)
            | Value::Date(..)
            | Value::Time(_)
            | Value::DateTime(_)
            | Value::Duration(_)
            | Value::Guid(_)
            | Value::DateFormula(_)
            | Value::Enum(..),
            _,
        ) => {
            // A Variant may hold another type than before: equal numbers of two types are a write.
            let same_type = std::mem::discriminant(v) == std::mem::discriminant(had);
            !(same_type && al_builtins::value_codec::same_stored(v, had))
        }
        (Value::List(a), Value::List(b)) => !Rc::ptr_eq(a, b),
        (Value::Dictionary(a), Value::Dictionary(b)) => !Rc::ptr_eq(a, b),
        (Value::Codeunit(a), Value::Codeunit(b)) => !Rc::ptr_eq(a, b),
        (
            Value::Library(
                Kind::RecordId | Kind::RecordRef | Kind::JsonObject | Kind::TextBuilder | Kind::XmlDocument,
                a,
            ),
            Value::Library(_, b),
        ) => !Rc::ptr_eq(a, b),
        _ => false,
    };
    if written {
        assume(Assumption::SubscriberErrorKeepsVarWrites);
    }
    written
}

/// What trapped an error of AL code ([`Session::catch_error`]): every trap names it, for the rule of the number sequences
/// (`Session::runner_log_trapped`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum TrappedBy {
    /// `lone`: what its body is when it is one statement.
    AssertError { lone: crate::exec::LoneBody },
    /// `Codeunit.Run` with its result used, whose OnRun raised the error.
    GuardedRun,
    /// A TryFunction call whose result is used: it rolls nothing back.
    TryFunction,
    /// An isolated event's subscriber.
    IsolatedSubscriber,
    /// The arguments of a TryFunction call.
    TryArguments,
    /// A guarded run that fails at its commit.
    FailedCommit,
}

impl Session {
    /// AL code caught error `e`: asserterror, a TryFunction call whose result is used, `Codeunit.Run` with its result used,
    /// an isolated event subscriber, or a builtin with its result used (`by`). `e` becomes the last error and the count goes up.
    ///
    /// The record of a Rename that raised the SQL range error of its new key still lives where the error is caught: what it
    /// holds then is not measured (corpus:"LT SD Floor 1753"/Rename_DateKey_1, corpus:"LT SD Floor 1753"/Rename_DateKey_2, corpus:"LT SD Floor 1753"/Rename_DateKey_NextAccess_1, corpus:"LT SD Floor 1753"/Rename_DateKey_NextAccess_2, corpus:"LT SD Floor 1753"/Rename_DateTimeKey_1, corpus:"LT SD Floor 1753"/Rename_DateTimeKey_2 reads only the stored row), so that is refused.
    pub(crate) fn catch_error(&mut self, e: AlError, by: TrappedBy) -> Result<(), Signal> {
        self.runner_log_trapped(by);
        // Whoever catches it, the page open's read denial is no longer on its way out.
        self.pages.read_denial = None;
        self.refuse_live_failed_rename()?;
        let new = match self.bg_catch_keeps_last_error() {
            true => None,
            false => self.caught_not_opened(e, by),
        };
        match new {
            Some(e) => self.note_caught(e.caught_by_assert_error(self.call_stack.len())),
            None => {
                self.clear_trigger_origin();
                self.caught_errors += 1;
                self.effect_log.caught();
            }
        }
        Ok(())
    }

    /// Error `e` reached the catcher `by`, which is no `asserterror`; `Ok`: it catches the error. A page abort
    /// (`AlError::page_abort`) goes on through a TryFunction call and its arguments, a guarded `Codeunit.Run` and an isolated
    /// event's subscriber (corpus PR 2602 (open), PageOpenModesDialogMatrix.al, the Try_*Tf* and Try_*Div* cells; local BC
    /// runs for runner PR 10778, C_*, U0_* and G0_* cells). Each site asks before it undoes or notes anything.
    pub(crate) fn caught_here(e: Box<AlError>, by: TrappedBy) -> Result<Box<AlError>, Signal> {
        if e.page_abort.is_none() {
            return Ok(e);
        }
        match by {
            TrappedBy::TryFunction
            | TrappedBy::GuardedRun
            | TrappedBy::IsolatedSubscriber
            | TrappedBy::TryArguments => Err(Signal::Error(e)),
            TrappedBy::AssertError { .. } | TrappedBy::FailedCommit => Err(Self::abort_not_measured()),
        }
    }

    fn abort_not_measured() -> Signal {
        Signal::unsupported(
            "an error that aborts a dialog page at its open, kept or caught by a path that was not measured (asserterror, a TryFunction call, a guarded Codeunit.Run and an isolated event's subscriber are)",
        )
    }

    /// A page, report or xmlport path ended a trigger's error itself, or a bind or unbind answered false: `e` is the last
    /// error without AL code catching it (the count stays). The record of a failed Rename is refused there as in [`Self::catch_error`].
    pub(crate) fn hold_error(&mut self, e: AlError) -> Result<(), Signal> {
        if e.page_abort.is_some() {
            return Err(Self::abort_not_measured());
        }
        self.refuse_live_failed_rename()?;
        self.clear_trigger_origin();
        self.error_finals = None;
        self.replace_last_error(e);
        Ok(())
    }

    fn refuse_live_failed_rename(&mut self) -> Result<(), Signal> {
        if self.tx.failed_sql_rename.take().is_some_and(|r| r.upgrade().is_some()) {
            return Err(Signal::unsupported(
                "a record whose Rename raised the SQL range error of its new key is still alive where the error is caught (what it holds is not measured)",
            ));
        }
        Ok(())
    }

    fn note_caught(&mut self, e: AlError) {
        self.clear_trigger_origin();
        self.error_finals = None;
        self.replace_last_error(e);
        self.caught_errors += 1;
        self.effect_log.caught();
    }

    /// `Ctx::set_last_error`: ClearLastError writes the cleared error (native/error_fns.rs `clear_last_error`); every other
    /// builtin that calls it caught `e` because its result is used.
    pub(crate) fn set_last_error_of_builtin(&mut self, e: AlError) {
        if e.exception == ExceptionKind::Cleared {
            self.replace_last_error(e);
        } else {
            self.note_caught(e);
        }
    }

    /// How many errors AL code caught in this session so far.
    pub(crate) fn caught_errors(&self) -> u64 {
        self.caught_errors
    }
}
