//! The time the `Sleep` calls of one test asked for, and the limit on it (al-runner issue 5605).

use crate::Session;

impl Session {
    /// Starts the count of the time `Sleep` asks for in one test (al-runner issue 5605): `Sleep` does not wait, but when
    /// the sum of what it asked for in the test goes past `limit`, the test is stopped as the CPU limit stops it. `None`:
    /// no limit; the count still runs, for [`Session::slept_in_test_ms`].
    pub fn start_sleep_budget(&mut self, limit: Option<std::time::Duration>) {
        self.sleep_budget = limit.map(|l| i64::try_from(l.as_millis()).unwrap_or(i64::MAX));
        self.slept_in_test = 0;
    }

    /// The time `Sleep` has asked for since [`Session::start_sleep_budget`], in milliseconds.
    pub fn slept_in_test_ms(&self) -> i64 {
        self.slept_in_test
    }

    /// Whether the `Sleep` calls of the test went past its limit (the test was stopped for it).
    pub fn sleep_budget_passed(&self) -> bool {
        self.sleep_budget.is_some_and(|l| self.slept_in_test > l)
    }

    /// Ends the count of [`Session::start_sleep_budget`]: `Sleep` outside a test counts toward no limit.
    pub fn end_sleep_budget(&mut self) {
        self.sleep_budget = None;
    }
}
