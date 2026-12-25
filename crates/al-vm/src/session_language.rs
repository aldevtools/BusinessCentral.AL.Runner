//! The session language (`GlobalLanguage`) and its one writer, `Session::set_language` (al-runner issue 7659). Besides
//! the field, the language lives in three copies the builtins read without the session: `EventStats::language` (the
//! Report Layout List's Description follows it), the thread-local Turkish `i` rule of Code conversions
//! (`al_builtins::ops::set_turkic_code`, corpus:"LT TxB CaseConv"/PYC_CodeAssign_Turkish) and the language a new field filter records
//! (`al_builtins::filter::set_filter_language`). The value can only be made here, so every change keeps the copies in step.
//!
//! The session language (`GlobalLanguage`) and its one writer `Session::set_language`, which keeps
//! the copies in step: `EventStats::language`, the thread-local Turkish `i` rule
//! (`al_builtins::ops::set_turkic_code`) and the field filter language
//! (`al_builtins::filter::set_filter_language`). `SessionLanguage` can only be made there; read it
//! with `Session::global_language` (al-runner issue 7659).

use crate::Session;

/// The session's `GlobalLanguage`; read with [`Session::global_language`], changed only by [`Session::set_language`].
#[derive(Debug, Clone, PartialEq, Eq)]
pub(crate) struct SessionLanguage {
    language: i32,
    /// The calls (`CallFrame::serial`) that ran `GlobalLanguage(n)`, with their last `n`, innermost last
    /// ([`Session::platform_text_language`]).
    set_by: Vec<(u64, i32)>,
    /// The language a page background task's child session started with; `None` in the test session, which started with the
    /// host's.
    started_with: Option<i32>,
}

/// The test session's part of [`SessionLanguage`] while a page background task's worker runs.
pub(crate) struct ParkedLanguage {
    set_by: Vec<(u64, i32)>,
    started_with: Option<i32>,
}

impl SessionLanguage {
    /// A placeholder until the new session's [`Session::set_language`] runs.
    pub(crate) fn unset() -> SessionLanguage {
        SessionLanguage {
            language: 0,
            set_by: Vec::new(),
            started_with: None,
        }
    }

    /// The worker of a page background task starts in the language `GlobalLanguage()` answers in the test session, whichever
    /// call set it (corpus-pr2818:"LT HtT Test Messages"/TestResponse_SetStatus_RefusedCodes_InsideABackgroundTask).
    pub(crate) fn enter_worker(&mut self) -> ParkedLanguage {
        ParkedLanguage {
            set_by: std::mem::take(&mut self.set_by),
            started_with: self.started_with.replace(self.language),
        }
    }

    pub(crate) fn leave_worker(&mut self, parked: ParkedLanguage) {
        self.set_by = parked.set_by;
        self.started_with = parked.started_with;
    }
}

impl Session {
    /// The session's `GlobalLanguage`.
    pub(crate) fn global_language(&self) -> i32 {
        self.global_language.language
    }

    /// Sets the session language to `language` and every copy of it.
    pub fn set_language(&mut self, language: i32) {
        self.global_language.language = language;
        self.events.event_stats.language.set(language);
        al_builtins::ops::set_turkic_code(al_builtins::native::is_turkic_language(language));
        al_builtins::filter::set_filter_language(language);
    }

    /// `GlobalLanguage(language)` in the running call.
    pub(crate) fn set_language_in_call(&mut self, language: i32) {
        self.set_language(language);
        let running = |serial: u64| self.call_stack.iter().any(|f| f.serial == serial);
        self.global_language.set_by.retain(|(serial, _)| running(*serial));
        let Some(call) = self.call_stack.last().map(|f| f.serial) else {
            return;
        };
        self.global_language.set_by.retain(|(serial, _)| *serial != call);
        self.global_language.set_by.push((call, language));
    }

    /// The language of the text of a refused mocked HTTP status (another text needs its own probe): what `GlobalLanguage(n)` set in the running call or in one it runs under. A
    /// call that has returned or failed does not count, although `GlobalLanguage` keeps its value, and neither does an earlier
    /// test (assumption `http-mocked-status-refused`,
    /// corpus-pr2818:"LT HtT Test Messages"/TestResponse_SetStatus_RefusedCodes_LanguageSetInACalledProcedure,
    /// corpus-pr2818:"LT HtT Test Messages"/TestResponse_SetStatus_RefusedCodes_LanguageSetByASubscriberOrTrigger,
    /// corpus-pr2818:"LT AY Http Handler"/Handler_SetRefusedStatus_LanguageOfCallerAndHandler,
    /// corpus-pr2818:"LT HtT Test Messages"/TestResponse_SetStatus_RefusedCodes_LanguageSetByTheTestBefore).
    /// `None` in a session StartSession started: what it starts with is not measured.
    pub(crate) fn platform_text_language(&self) -> Option<i32> {
        if self.background_session {
            return None;
        }
        let running = |serial: u64| self.call_stack.iter().any(|f| f.serial == serial);
        let set = self.global_language.set_by.iter().rev().find(|(s, _)| running(*s));
        let started_with = || {
            let host = || self.host.identity.global_language();
            self.global_language.started_with.unwrap_or_else(host)
        };
        Some(set.map_or_else(started_with, |(_, language)| *language))
    }
}
