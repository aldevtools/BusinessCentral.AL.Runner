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

use std::cell::RefCell;
use std::rc::Rc;

use al_builtins::value::Instance;

use crate::Session;
use crate::state::ReportStart;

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
    /// `GlobalLanguage(n)` replaced this language while it was also the language of the running report.
    replaced_in_report: Option<i32>,
}

/// The test session's part of [`SessionLanguage`] while a page background task's worker or a session `StartSession` started runs.
pub(crate) struct ParkedLanguage {
    language: i32,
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
            replaced_in_report: None,
        }
    }

    /// The worker of a page background task starts in the language `GlobalLanguage()` answers in the test session, whichever
    /// call set it (corpus-pr2818:"LT HtT Test Messages"/TestResponse_SetStatus_RefusedCodes_InsideABackgroundTask).
    fn enter_worker(&mut self) -> ParkedLanguage {
        ParkedLanguage {
            language: self.language,
            set_by: std::mem::take(&mut self.set_by),
            started_with: self.started_with.replace(self.language),
        }
    }

    fn leave_worker(&mut self, parked: ParkedLanguage) {
        self.set_by = parked.set_by;
        self.started_with = parked.started_with;
    }
}

/// What a report's run puts back at its end ([`Session::end_report_language`]).
pub(crate) struct OuterReportLanguage {
    /// The language `CurrReport.Language` set in the report that runs around it.
    report: Option<i32>,
    /// The note of the OnInitReport runs around it (`ReportState::init_language`).
    init_language: Option<Option<i32>>,
    run_language: Option<i32>,
    region_after_language: bool,
    session: i32,
    replaced_in_report: Option<i32>,
}

impl Session {
    /// `CurrReport.Language := n` in a trigger. OnInitReport runs before the run begins: the value before it is noted for
    /// [`Session::begin_report_language`]. False when the assignment has no effect: the run of a report variable keeps the
    /// variable's own Language (corpus PR 3103 "Test Report Language Shapes" SaveAsVariable1031_PreAssigns2057,
    /// ExecuteVariable1031_GetAssigns1036).
    pub(crate) fn set_report_language(&mut self, n: i32, running: &Rc<RefCell<Instance>>) -> bool {
        let initializing = self.report.report_preview_pinned.last() == Some(&ReportStart::Init);
        let culture = self.variable_culture_of(running);
        if !initializing && let Some((i, ..)) = culture {
            // Read back after the run, also when it has no effect on the run.
            self.report.variable_culture[i].assigned = Some(n);
        }
        let own = culture.and_then(|(_, language, _)| language);
        // Assigning the variable's own language changes nothing, so it keeps the unmarked answer.
        if !initializing && own.is_some_and(|own| own != n && self.variable_language_wins(own)) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ReportLanguageEveryStart);
            return false;
        }
        let before = self.report.curr_report_language.replace(n);
        if initializing {
            // OnInitReport of several variables can run before one of them does: the first value before is the caller's.
            self.report.init_language.get_or_insert(before);
        } else {
            self.report.init_language = None;
        }
        true
    }

    /// A report's run starts in `run_language`, the language of its variable or of the report around it. `CurrReport.Language`
    /// is not set in it yet. `own_language_run` says that Run or Execute of a report variable starts it in the variable's
    /// own Language. The caller then has the language it had before any OnInitReport again, of this variable or another
    /// one: OnInitReport never changes it (corpus PR 3103 "Test Report Language Shapes" ExecuteVariable1031_Init1036,
    /// TwoVariables1031_BothInitialized). In every other start an OnInitReport language counts as the caller's: that
    /// differs from corpus PR 2444 "LT RLN Tests" RLN_AloneRun_OnInitReport_*, and serving it would mark passes that
    /// never read the language.
    pub(crate) fn begin_report_language(
        &mut self,
        run_language: Option<i32>,
        own_language_run: bool,
    ) -> OuterReportLanguage {
        let init_language = self.report.init_language.take();
        let outer_run_language = std::mem::replace(&mut self.report.run_language, run_language);
        let set = self.report.curr_report_language.take();
        let report = match init_language {
            Some(before) if own_language_run => {
                al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ReportLanguageEveryStart);
                before
            }
            _ => set,
        };
        OuterReportLanguage {
            report,
            init_language,
            run_language: outer_run_language,
            region_after_language: std::mem::take(&mut self.report.region_after_language),
            session: self.global_language(),
            replaced_in_report: self.global_language.replaced_in_report.take(),
        }
    }

    /// The report has ended: the report around it has its own languages again.
    pub(crate) fn end_report_language(&mut self, outer: OuterReportLanguage) {
        self.report.run_language = outer.run_language;
        self.report.curr_report_language = outer.report;
        self.report.init_language = outer.init_language;
        self.report.region_after_language = outer.region_after_language;
        let around = outer.report.or(self.report.run_language);
        let replaced = around == Some(outer.session) && self.global_language() != outer.session;
        self.global_language.replaced_in_report = replaced.then_some(outer.session).or(outer.replaced_in_report);
    }

    /// A page background task's worker starts (`SessionLanguage::enter_worker`).
    pub(crate) fn language_enter_worker(&mut self) -> ParkedLanguage {
        self.global_language.enter_worker()
    }

    /// The worker has ended: the test session goes on in its own language, whatever the worker set (same test, `1031, after
    /// that task`). The end of a session `StartSession` started is the same (corpus-pr2924:"LT SHV Tests"/StartedSession_SETOPEN_AFTER):
    /// `assumed` is the entry of the caller.
    pub(crate) fn language_leave_worker(
        &mut self,
        parked: ParkedLanguage,
        assumed: al_builtins::assumptions::Assumption,
    ) {
        if self.global_language() != parked.language {
            al_builtins::assumptions::assume(assumed);
            self.events.caption_context_revision += 1;
            self.set_language(parked.language);
        }
        self.global_language.leave_worker(parked);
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
        let running = |serial: u64| self.call_stack.iter().any(|f| f.serial == serial);
        self.global_language.set_by.retain(|(serial, _)| running(*serial));
        let Some(call) = self.call_stack.last().map(|f| f.serial) else {
            return;
        };
        self.global_language.set_by.retain(|(serial, _)| *serial != call);
        self.global_language.set_by.push((call, language));
    }

    /// The language the running call has set, `None` when it has set none: what an `asserterror` block in it goes back to.
    pub(crate) fn language_set_by_call(&self) -> Option<i32> {
        let call = self.call_stack.last()?.serial;
        let set = self.global_language.set_by.iter().rev().find(|(s, _)| *s == call);
        set.map(|(_, language)| *language)
    }

    /// The error of an `asserterror` block takes back what the block set in the running call; `GlobalLanguage()` keeps its
    /// value (corpus-pr2818:"LT HtT Test Messages"/TestResponse_SetStatus_RefusedCodes_LanguageSetInACalledProcedure `set in an
    /// asserterror block`).
    pub(crate) fn restore_language_set_by_call(&mut self, before: Option<i32>) {
        let Some(call) = self.call_stack.last().map(|f| f.serial) else {
            return;
        };
        self.global_language.set_by.retain(|(serial, _)| *serial != call);
        if let Some(language) = before {
            self.global_language.set_by.push((call, language));
        }
    }

    /// The language of the text of a refused mocked HTTP status and of the captions of system fields in a query (another text
    /// needs its own probe): what `GlobalLanguage(n)` set in the running call or in one it runs under. A
    /// call that has returned or failed does not count, although `GlobalLanguage` keeps its value, and neither does an earlier
    /// test (assumption `http-mocked-status-refused`,
    /// corpus-pr2818:"LT HtT Test Messages"/TestResponse_SetStatus_RefusedCodes_LanguageSetInACalledProcedure,
    /// corpus-pr2818:"LT HtT Test Messages"/TestResponse_SetStatus_RefusedCodes_LanguageSetByASubscriberOrTrigger,
    /// corpus-pr2818:"LT AY Http Handler"/Handler_SetRefusedStatus_LanguageOfCallerAndHandler,
    /// corpus-pr2818:"LT HtT Test Messages"/TestResponse_SetStatus_RefusedCodes_LanguageSetByTheTestBefore;
    /// for the captions `query-flowfield-column-name`,
    /// corpus-pr2809:"LT QOJ Outer Flow Below Join"/GetFilters_SystemFieldCaptions_LanguageSetInACalledProcedure,
    /// corpus-pr2809:"LT QOJ Outer Flow Below Join"/GetFilters_SystemFieldCaptions_LanguageSetBeforeAnError).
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

    /// Whether `GlobalLanguage(n)` replaced the session language while the running report had `language` too.
    pub(crate) fn report_language_replaced(&self, language: i32) -> bool {
        self.global_language.replaced_in_report == Some(language)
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
