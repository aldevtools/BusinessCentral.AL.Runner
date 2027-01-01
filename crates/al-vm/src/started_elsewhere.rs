//! A session `StartSession` starts in another company (al-runner issue 12177, assumption `started-session-other-company`). It
//! runs as one in the company of the test does (`bgsession.rs`, `started_open.rs`): the company-open subscribers in the same
//! order (corpus-pr2935:"LT CO App Order Other Co Tests"/StartedSessionOfAnotherCompanyRunsTheSameOrder), then the codeunit,
//! with the host values of any started session (corpus-pr2924:"LT SHV Tests", the OTHERCOMP and VARCOMP cells). Its
//! `CompanyName` and its records are those of the named company.
//!
//! Served: a call without a Record or a Timeout from the test session, into a company the run declares. Every other start
//! into or from another company, and such a session that fails or whose company open is not served, is refused.
//!
//! Entry points: `Session::start_session`, `Session::works_elsewhere`.

use crate::Session;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_builtins::value::Value;

/// What the session of the test keeps aside while one in another company runs.
struct Left {
    company: String,
    /// BC asks for the trigger setup of a table per company
    /// (corpus:"LT UG Install Tests"/TriggerSetup_AskedPerCompanyInInstall_NeverInPerDatabasePart).
    asked: crate::globaltriggers::Asked,
}

fn refuse<T>(why: &str) -> Result<T, Signal> {
    Err(Signal::unsupported(format!(
        "StartSession under Disabled test isolation: {why} (not pinned)"
    )))
}

impl Session {
    /// `StartSession`: in the company of the running session, or in the one it names.
    pub(crate) fn start_session(
        &mut self,
        codeunit: i32,
        company: Option<String>,
        record: Option<Value>,
        timeout_ms: Option<i64>,
    ) -> Result<i32, Signal> {
        if self.works_elsewhere() {
            return refuse("a session started from a session in another company");
        }
        let Some(company) = company.filter(|c| c != &*self.cx.company) else {
            return self.start_background_session(codeunit, record, timeout_ms);
        };
        // No cell starts a session in a company that Database.CopyCompany made from the one of the test.
        let declared = self.companies.contains(&company)
            && !self.full_copies.contains(&company)
            && self.find_company(&company)?.is_some();
        let plain_call = record.is_none() && timeout_ms.is_none();
        if self.background_session || !plain_call || !declared {
            return refuse("a session in another company");
        }
        if let Some(what) = self.started_open.wrong_read.get() {
            return refuse(&format!("a session in another company after {what}"));
        }
        // A declared company that AL code deleted and inserted again takes the session too: BC was measured on a company
        // that existed, was deleted and inserted again by AL (corpus-pr3187:"LT OC Remade Company Tests"/RemadeCompany_IsEmptyAndTakesASession).
        assume(Assumption::StartedSessionOtherCompany);
        let left = self.enter_company(&company);
        let started = self.start_background_session(codeunit, None, None);
        let did_not_open = self.started_open.failed;
        self.leave_company(left);
        match did_not_open && !matches!(started, Err(Signal::Unsupported(_))) {
            true => refuse("a session in another company that does not open it"),
            false => started,
        }
    }

    /// Whether the running session is one [`Session::start_session`] started in another company than the test's.
    pub(crate) fn works_elsewhere(&self) -> bool {
        self.started_open.elsewhere
    }

    /// The running code gets a value (`what`) of which a cell shows that BC answers another one. Main answers it in the company of
    /// the test and does not run a session in another company, so a test that gets it there, or before it starts such a session, is
    /// not run.
    pub(crate) fn known_wrong_read(&self, what: &'static str) -> Result<(), Signal> {
        if self.works_elsewhere() {
            return refuse(&format!("a session in another company in which {what}"));
        }
        if self.in_test_codeunit && self.hub_disabled {
            self.started_open.wrong_read.set(Some(what));
        }
        Ok(())
    }

    fn enter_company(&mut self, company: &str) -> Left {
        let asked = self.trigger_setups_asked();
        self.started_open.elsewhere = true;
        Left {
            company: self.set_company(company),
            asked,
        }
    }

    fn leave_company(&mut self, left: Left) {
        self.set_company(&left.company);
        self.put_back_trigger_setups(left.asked);
        self.started_open.elsewhere = false;
    }
}
