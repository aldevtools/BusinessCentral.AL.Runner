//! The application areas the login set ([`LoginAreas`]), for a test codeunit under Disabled isolation on BC's
//! TestRunnerHub: that runner never empties them, so OnRun and every test start with the login's list (assumption
//! `disabled-login-application-areas`). A value OnRun set reaches the first test only; a test that set, emptied or
//! failed does not change the next one. In every other run the test runner empties the areas before each test
//! (corpus:"Test AppArea Test Runner Reset"/C_NextTest_StartsWithEveryAreaEnabled).
//! Entry points: [`Session::login_set_areas`] (al-testrun login_areas.rs, after the login code ran),
//! [`Session::start_test_areas`] (the runner, once before each test), [`Session::served_areas`] (the readers).

use crate::Session;
use al_builtins::assumptions::{self, Assumption, HitBits};

/// What the login left in `ApplicationArea()`, and where the value in force comes from.
#[derive(Clone, Debug)]
pub struct LoginAreas {
    /// The login's list, kept as it was: later changes of the setup tables do not reach it.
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
