//! The application areas the login set ([`LoginAreas`]), for a test codeunit under Disabled isolation on BC's
//! TestRunnerHub: that runner never empties them, so OnRun and every test start with the login's list (assumption
//! `disabled-login-application-areas`). A value OnRun set reaches the first test only; a test that set, emptied or
//! failed does not change the next one. In every other run the test runner empties the areas before each test
//! (corpus:"Test AppArea Test Runner Reset"/C_NextTest_StartsWithEveryAreaEnabled).
//! Entry points: [`Session::login_set_areas`] (al-testrun login_areas.rs, after the login code ran),
//! [`Session::login_left_no_areas`] (there too: the first login made no list, and that stays so for the run),
//! [`Session::keep_login_areas`] (the next Disabled codeunit, which starts from the `Baseline` of the one before),
//! [`Session::test_method_begins`] and [`Session::start_test_areas`] (the runner, for each test method and once before each
//! test that runs), [`Session::served_areas`] (the readers).

use crate::Session;
use al_builtins::assumptions::{self, Assumption, HitBits};

/// What the login left in `ApplicationArea()`, and where the value in force comes from.
#[derive(Clone, Debug)]
pub struct LoginAreas {
    from: From,
    /// The login's list, kept as it was: later changes of the setup tables do not reach it. Empty unless `from` is
    /// [`From::Login`].
    list: String,
    /// The assumption marks of the login code that made it.
    marks: HitBits,
    first_test: FirstTest,
    /// The value in force is the one the codeunit or the test started with, not one it set itself.
    started_with: bool,
}

/// Who decided the areas of the run.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum From {
    /// The login made a list.
    Login,
    /// The login made none: every test starts with no area, as in every other run.
    NoList,
    /// A company-open subscriber set the areas: every test starts with no area.
    Subscriber,
}

/// Whether what OnRun left still reaches a test: it reaches the codeunit's first test method only.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum FirstTest {
    NotBegun,
    Begun,
    Over,
}

impl LoginAreas {
    fn without_list(from: From) -> LoginAreas {
        LoginAreas {
            from,
            list: String::new(),
            marks: HitBits::default(),
            first_test: FirstTest::Over,
            started_with: false,
        }
    }
}

impl Session {
    /// The login code has set the session's areas, relying on `marks`. An empty text is no list.
    pub fn login_set_areas(&mut self, marks: HitBits) {
        if self.application_areas.is_empty() {
            return self.login_left_no_areas();
        }
        self.login_areas = Some(LoginAreas {
            from: From::Login,
            list: self.application_areas.clone(),
            marks,
            first_test: FirstTest::NotBegun,
            started_with: true,
        });
    }

    /// The login left no list, or the runner knows none: the areas are empty, in the later Disabled codeunits of the run too.
    pub fn login_left_no_areas(&mut self) {
        self.application_areas.clear();
        self.login_areas = Some(LoginAreas::without_list(From::NoList));
    }

    /// A company-open subscriber of this session set the areas ([`Session::set_areas`]). BC gives its value to the tests too
    /// (issue 12938); until that is served the login's list stays out, and OnRun and the tests read what every other run gives.
    pub fn areas_set_at_open(&self) -> bool {
        self.login_areas.as_ref().is_some_and(|l| l.from == From::Subscriber)
    }

    /// The tests start with a list the login made.
    pub(crate) fn has_login_list(&self) -> bool {
        self.login_areas.as_ref().is_some_and(|l| l.from == From::Login)
    }

    /// What the login of an earlier Disabled codeunit left (`Baseline`), taken out before this session's own login runs.
    pub fn take_login_areas(&mut self) -> Option<LoginAreas> {
        self.login_areas.take()
    }

    /// After this session's login: the Disabled codeunits of a run share one login in BC, so what the first one left
    /// (`earlier`: its list, or that it made none) stays in force, also when a codeunit changed the setup rows since. It
    /// replaces what this session's own login made of the rows as they are now. A codeunit under another isolation takes
    /// nothing.
    pub fn keep_login_areas(&mut self, earlier: Option<LoginAreas>) {
        let takes = self.hub_disabled && self.isolation_from_hub && !self.areas_set_at_open();
        if let (true, Some(earlier)) = (takes, earlier) {
            self.application_areas.clone_from(&earlier.list);
            self.login_areas = Some(LoginAreas {
                first_test: FirstTest::NotBegun,
                started_with: true,
                ..earlier
            });
        }
    }

    /// A session took the held login of a Disabled codeunit on the hub from its image (al-testrun `runtime/run.rs`). If it is
    /// not such a codeunit's session itself, it drops the login's list the image holds: it starts with no area, as in every
    /// other run. What a company-open subscriber set stays (an empty list).
    pub fn drop_foreign_login_areas(&mut self) {
        if self.hub_disabled && self.isolation_from_hub {
            return;
        }
        if self.login_areas.take().is_some_and(|l| l.from == From::Login) {
            self.application_areas.clear();
        }
    }

    /// A test method of the codeunit has its turn, also one that is then not run: what OnRun left reaches the first one only
    /// (corpus-pr3225:"LT LAA Values Next"/T2_SecondReadsTheList).
    pub fn test_method_begins(&mut self) {
        if let Some(login) = &mut self.login_areas {
            login.first_test = match login.first_test {
                FirstTest::NotBegun => FirstTest::Begun,
                FirstTest::Begun | FirstTest::Over => FirstTest::Over,
            };
        }
    }

    /// OnRun was refused: what it set does not reach the tests, like the language and the WorkDate it set.
    pub fn refused_on_run_areas(&mut self) {
        if let Some(login) = &mut self.login_areas {
            login.first_test = FirstTest::Over;
        }
        self.start_test_areas();
    }

    /// The areas a test starts with. The runner calls it once before each test that runs.
    pub fn start_test_areas(&mut self) {
        let Some(login) = &mut self.login_areas else {
            self.application_areas.clear();
            return;
        };
        login.started_with = true;
        let first = std::mem::replace(&mut login.first_test, FirstTest::Over) != FirstTest::Over;
        if !(first && login.from == From::Login) {
            self.application_areas.clone_from(&login.list);
        }
    }

    /// `ApplicationArea(areas)`: from here on the value in force is the code's own.
    pub(crate) fn set_areas(&mut self, areas: String) {
        self.application_areas = areas;
        let at_open = self.opening_company && !self.background_session && self.hub_disabled && self.isolation_from_hub;
        if at_open && !self.has_login_list() {
            self.login_areas = Some(LoginAreas::without_list(From::Subscriber));
        } else if let Some(login) = &mut self.login_areas {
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

#[cfg(test)]
mod tests;
