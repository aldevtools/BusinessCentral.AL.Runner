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
    /// The running test called `SessionSettings.RequestSessionUpdate`, here or in the session that started this one: what
    /// `SessionSettings.Init` reads after it is not measured (`Session::session_settings_locale`). Ends with the test: an
    /// Init in a later test is measured (corpus:"W5 SessSettings Tests"/SessionSettings_Init_FollowsGlobalLanguage).
    pub(crate) update_requested: bool,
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
            update_requested: false,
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
    language_fixed: bool,
    run_language: Option<i32>,
    region_after_language: bool,
    session: i32,
    replaced_in_report: Option<i32>,
}

impl Session {
    /// `CurrReport.Language := n` in a trigger of report `running`: the instance's `Language` is `n`. False when it does not
    /// change the running language: a run whose instance had a `Language` at its start keeps that one (corpus PR 3103
    /// "Test Report Language Shapes" SaveAsVariable1031_PreAssigns2057, ExecuteVariable1031_GetAssigns1036).
    pub(crate) fn set_report_language(&mut self, n: i32, running: &Rc<RefCell<Instance>>) -> bool {
        let start = self.report.report_preview_pinned.last();
        let initializing = matches!(start, Some(ReportStart::Init | ReportStart::FirstUse));
        // Outside a run and OnInitReport it is a procedure of a variable, which is not measured.
        if start.is_some() {
            let culture = self.culture_entry(running);
            culture.language = Some(n);
            culture.by_caller = false;
        }
        self.report.init_language_set |= initializing;
        let runs_in = self.report.curr_report_language.or(self.report.run_language);
        if !initializing && self.report.language_fixed && runs_in != Some(n) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ReportLanguageEveryStart);
            return false;
        }
        self.report.curr_report_language = Some(n);
        true
    }

    /// The run of report `inst` starts in the `Language` of the instance. Without one it starts in `around`, the language of
    /// the report around it. `caller_set` says that `around` is what the caller assigned to the variable. A `Language` a
    /// trigger left on the instance is assumed, also in a later test. What a SaveAs writes then: `reports/dataset_language.rs`.
    pub(crate) fn begin_report_language(
        &mut self,
        inst: &Rc<RefCell<Instance>>,
        around: Option<i32>,
        caller_set: bool,
    ) -> OuterReportLanguage {
        let assigned = self.language_of_instance(inst).filter(|_| !caller_set);
        let fixed = caller_set || assigned.is_some();
        if assigned.is_some() {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ReportLanguageEveryStart);
        }
        OuterReportLanguage {
            report: std::mem::replace(&mut self.report.curr_report_language, assigned),
            language_fixed: std::mem::replace(&mut self.report.language_fixed, fixed),
            run_language: std::mem::replace(&mut self.report.run_language, around),
            region_after_language: std::mem::take(&mut self.report.region_after_language),
            session: self.global_language(),
            replaced_in_report: self.global_language.replaced_in_report.take(),
        }
    }

    /// The report has ended: the report around it has its own languages again.
    pub(crate) fn end_report_language(&mut self, outer: OuterReportLanguage) {
        self.report.run_language = outer.run_language;
        self.report.curr_report_language = outer.report;
        self.report.language_fixed = outer.language_fixed;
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
        match self.background_session {
            true => None,
            false => Some(self.language_of_running_calls()),
        }
    }

    /// The language of the error of a `Get` without a row ([`Session::word_get_miss`]): the rule of
    /// [`Session::platform_text_language`], in a test codeunit under Disabled isolation on BC's TestRunnerHub and in a
    /// session started from one with a client. `None` in any other session, which is not measured.
    pub(crate) fn get_miss_language(&self) -> Option<i32> {
        let measured = match self.background_session {
            true => self.started_with_client(),
            false => self.in_test_codeunit && self.hub_disabled && self.isolation_from_hub,
        };
        measured.then(|| self.language_of_running_calls())
    }

    /// The codeunit of a session StartSession started begins in the language the company open left: a subscriber's
    /// `GlobalLanguage(n)` does not reach the texts of the later subscribers, but those of the codeunit
    /// (corpus-pr2924:"LT SHV Tests"/StartedSession_SETOPEN_LOGIN, corpus-pr2924:"LT SHV Tests"/StartedSession_SETOPEN_RUN).
    pub(crate) fn started_codeunit_language(&mut self) {
        self.global_language.started_with = Some(self.global_language());
    }

    fn language_of_running_calls(&self) -> i32 {
        let running = |serial: u64| self.call_stack.iter().any(|f| f.serial == serial);
        let set = self.global_language.set_by.iter().rev().find(|(s, _)| running(*s));
        let started_with = || {
            let host = || self.host.identity.global_language();
            self.global_language.started_with.unwrap_or_else(host)
        };
        set.map_or_else(started_with, |(_, language)| *language)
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
