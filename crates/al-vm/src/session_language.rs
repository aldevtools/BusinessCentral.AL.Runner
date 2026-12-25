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
}

impl SessionLanguage {
    /// A placeholder until the new session's [`Session::set_language`] runs.
    pub(crate) fn unset() -> SessionLanguage {
        SessionLanguage {
            language: 0,
            set_by: Vec::new(),
        }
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

    /// The language of the platform's own texts: what `GlobalLanguage(n)` set in the running call or in one it runs under. A
    /// call that has returned or failed does not count, although `GlobalLanguage` keeps its value, and neither does an earlier
    /// test (assumption `http-mocked-status-refused`,
    /// corpus-pr2818:"LT HtT Test Messages"/TestResponse_SetStatus_RefusedCodes_LanguageSetInACalledProcedure,
    /// corpus-pr2818:"LT HtT Test Messages"/TestResponse_SetStatus_RefusedCodes_LanguageSetByTheTestBefore).
    pub(crate) fn platform_text_language(&self) -> i32 {
        let running = |serial: u64| self.call_stack.iter().any(|f| f.serial == serial);
        let set = self.global_language.set_by.iter().rev().find(|(s, _)| running(*s));
        set.map_or_else(|| self.host.identity.global_language(), |(_, language)| *language)
    }
}
