//! The application areas the login set ([`LoginAreas`]), for a test codeunit under Disabled isolation on BC's
//! TestRunnerHub: that runner never empties them, so OnRun and every test start with the login's list (assumption
//! `disabled-login-application-areas`). A value OnRun set reaches the first test only; a test that set, emptied or
//! failed does not change the next one. In every other run the test runner empties the areas before each test
//! (corpus:"Test AppArea Test Runner Reset"/C_NextTest_StartsWithEveryAreaEnabled).
//! Entry points: [`Session::login_set_areas`] (al-testrun login_areas.rs, after the login code ran),
//! [`Session::keep_login_areas`] (the next Disabled codeunit, which starts from the `Baseline` of the one before),
//! [`Session::start_test_areas`] (the runner, once before each test), [`Session::served_areas`] (the readers).

use crate::Session;
use al_builtins::assumptions::{self, Assumption, HitBits};

/// What the login left in `ApplicationArea()`, and where the value in force comes from.
#[derive(Clone, Debug)]
pub struct LoginAreas {
    /// The login's list, kept as it was: later changes of the setup tables do not reach it. Empty: a company-open subscriber
    /// set the areas ([`Session::areas_set_at_open`]).
    list: String,
    /// The assumption marks of the login code that made it.
    marks: HitBits,
    /// No test of the codeunit has started: the first one keeps what OnRun left.
    before_first_test: bool,
    /// The value in force is the one the codeunit or the test started with, not one it set itself.
    started_with: bool,
}

impl Session {
    /// The login code has set the session's areas, relying on `marks`. Without a list nothing is kept: the runner empties
    /// the areas as in every other run.
    pub fn login_set_areas(&mut self, marks: HitBits) {
        self.login_areas = (!self.application_areas.is_empty()).then(|| LoginAreas {
            list: self.application_areas.clone(),
            marks,
            before_first_test: true,
            started_with: true,
        });
    }

    /// Runs `step`, the login code that makes the list. The empty text it reads is no wrong value: no list exists yet.
    pub fn make_login_areas<T>(&mut self, step: impl FnOnce(&mut Self) -> T) -> T {
        self.started_open.making_areas = true;
        let made = step(self);
        self.started_open.making_areas = false;
        made
    }

    /// `ApplicationArea()` would answer the empty text where BC answers the list the login set
    /// (corpus-pr2924:"LT SHV Tests"/StartedSession_OTHERCOMP_TEST, issue 12841).
    pub(crate) fn lacks_login_areas(&self) -> bool {
        self.application_areas.is_empty()
            && !self.started_open.making_areas
            && (self.login_areas.is_none() || self.areas_set_at_open())
    }

    /// A company-open subscriber of this session set the areas ([`Session::set_areas`]). BC gives its value to the tests too
    /// (issue 12938); until that is served the login's list stays out, and OnRun and the tests read what every other run gives.
    pub fn areas_set_at_open(&self) -> bool {
        self.login_areas.as_ref().is_some_and(|l| l.list.is_empty())
    }

    /// What the login of an earlier Disabled codeunit left (`Baseline`), taken out before this session's own login runs.
    pub fn take_login_areas(&mut self) -> Option<LoginAreas> {
        self.login_areas.take()
    }

    /// After this session's login: the Disabled codeunits of a run share one login in BC, so the list of the first one
    /// (`earlier`) stays in force, also when a codeunit changed the setup rows since. It replaces what this session's own
    /// login made of the rows as they are now. A codeunit under another isolation takes nothing.
    pub fn keep_login_areas(&mut self, earlier: Option<LoginAreas>) {
        let takes = self.hub_disabled && self.isolation_from_hub && !self.areas_set_at_open();
        if let (true, Some(earlier)) = (takes, earlier) {
            self.application_areas.clone_from(&earlier.list);
            self.login_areas = Some(LoginAreas {
                before_first_test: !earlier.list.is_empty(),
                started_with: true,
                ..earlier
            });
        }
    }

    /// The areas a test starts with. The runner calls it once before each test.
    pub fn start_test_areas(&mut self) {
        let Some(login) = &mut self.login_areas else {
            self.application_areas.clear();
            return;
        };
        login.started_with = true;
        if !std::mem::replace(&mut login.before_first_test, false) {
            self.application_areas.clone_from(&login.list);
        }
    }

    /// `ApplicationArea(areas)`: from here on the value in force is the code's own.
    pub(crate) fn set_areas(&mut self, areas: String) {
        self.application_areas = areas;
        if let Some(login) = &mut self.login_areas {
            login.started_with = false;
        } else if self.opening_company && !self.background_session && self.hub_disabled && self.isolation_from_hub {
            self.login_areas = Some(LoginAreas {
                list: String::new(),
                marks: HitBits::default(),
                before_first_test: false,
                started_with: false,
            });
        }
    }

    /// The marks a reader of the value in force takes: those of the login's list while the codeunit or the test did not set
    /// the value itself. The empty text has none, as it is what every other run starts with.
    pub(crate) fn served_areas(&self) -> Option<HitBits> {
        let login = self.login_areas.as_ref().filter(|l| l.started_with)?;
        (!self.application_areas.is_empty()).then_some(login.marks)
    }
}

/// A result rests on areas that [`Session::served_areas`] served.
pub(crate) fn mark_served(marks: HitBits) {
    assumptions::assume(Assumption::DisabledLoginApplicationAreas);
    assumptions::add_hit_bits(marks);
}

#[cfg(test)]
mod tests;
