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
    /// `GlobalLanguage(n)` replaced this language while it was also the language of the running report.
    replaced_in_report: Option<i32>,
}

impl SessionLanguage {
    /// A placeholder until the new session's [`Session::set_language`] runs.
    pub(crate) fn unset() -> SessionLanguage {
        SessionLanguage {
            language: 0,
            set_by: Vec::new(),
            replaced_in_report: None,
        }
    }
}

/// What a report's run puts back at its end ([`Session::end_report_language`]).
pub(crate) struct OuterReportLanguage {
    /// The language `CurrReport.Language` set in the report that runs around it.
    report: Option<i32>,
    session: i32,
    replaced_in_report: Option<i32>,
}

impl Session {
    /// A report starts: `CurrReport.Language` is not set in it yet.
    pub(crate) fn begin_report_language(&mut self) -> OuterReportLanguage {
        OuterReportLanguage {
            report: self.report.curr_report_language.take(),
            session: self.global_language(),
            replaced_in_report: self.global_language.replaced_in_report.take(),
        }
    }

    /// The report has ended. `run_language` is already that of the report around it.
    pub(crate) fn end_report_language(&mut self, outer: OuterReportLanguage) {
        self.report.curr_report_language = outer.report;
        let around = outer.report.or(self.report.run_language);
        let replaced = around == Some(outer.session) && self.global_language() != outer.session;
        self.global_language.replaced_in_report = replaced.then_some(outer.session).or(outer.replaced_in_report);
    }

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
        let before = self.global_language();
        let in_report = self.report.curr_report_language.or(self.report.run_language) == Some(before);
        self.global_language.replaced_in_report = in_report.then_some(before);
        self.set_language(language);
        self.restore_language_set_by_call(Some(language));
    }

    /// The language that `GlobalLanguage(n)` set in the running call itself.
    pub(crate) fn language_set_by_call(&self) -> Option<i32> {
        let call = self.call_stack.last()?.serial;
        let set = self.global_language.set_by.iter().find(|(serial, _)| *serial == call);
        set.map(|(_, language)| *language)
    }

    /// Notes `language` as what the running call set itself. An `asserterror` that catches an error takes back what its
    /// body set there, although `GlobalLanguage` keeps the value
    /// (corpus-pr2809:"LT QOJ Outer Flow Below Join"/GetFilters_SystemFieldCaptions_LanguageSetBeforeAnError).
    pub(crate) fn restore_language_set_by_call(&mut self, language: Option<i32>) {
        let Some(call) = self.call_stack.last().map(|f| f.serial) else {
            return;
        };
        let running = |serial: u64| self.call_stack.iter().any(|f| f.serial == serial);
        let set_by = &mut self.global_language.set_by;
        set_by.retain(|(serial, _)| *serial != call && running(*serial));
        set_by.extend(language.map(|n| (call, n)));
    }

    /// The language of the platform's own texts, such as the captions of system fields: what `GlobalLanguage(n)` set in the
    /// running call or in one it runs under. A call that has returned does not count, although `GlobalLanguage` keeps its
    /// value, and neither does the language of a report (assumption `query-flowfield-column-name`,
    /// corpus-pr2809:"LT QOJ Outer Flow Below Join"/GetFilters_SystemFieldCaptions_LanguageSetInACalledProcedure).
    pub(crate) fn platform_text_language(&self) -> i32 {
        let running = |serial: u64| self.call_stack.iter().any(|f| f.serial == serial);
        let set = self.global_language.set_by.iter().rev().find(|(s, _)| running(*s));
        set.map_or_else(|| self.host.identity.global_language(), |(_, language)| *language)
    }

    /// The languages in which a caption of the app is searched, first one first: the running report's, then the session's.
    /// `Err` where the report variable sets the language (`SaveAs`), and where `GlobalLanguage(n)` replaced the language that the
    /// report had too.
    pub(crate) fn caption_languages(&self) -> Result<[i32; 2], String> {
        let session = self.global_language();
        let report = match (self.report.curr_report_language, self.report.run_language) {
            (Some(set), _) => set,
            (None, Some(variable)) if variable != session => {
                return Err(format!(
                    "a report variable in language {variable} under GlobalLanguage {session} (not pinned)"
                ));
            }
            (None, _) => session,
        };
        if report != session && self.global_language.replaced_in_report == Some(report) {
            return Err(format!(
                "GlobalLanguage {session} set in a report in the same language {report} (not pinned)"
            ));
        }
        Ok([report, session])
    }
}
