//! Bare-id subscribers whose shape is served only while a `[Test]` method runs (`by_id_codeunit::served_during_a_test_only`).
//! Raised anywhere else (install code, the code that opens the company and sets WorkDate, the test runner's own code and
//! triggers, the test codeunit's OnRun), no cell measures the shape: the raise refuses, as for a shape that is not measured at
//! all (al-runner issue 12978). `Session::event_targets` asks both questions.

use super::{Missing, Registry, Subscriber};
use crate::Session;

impl Registry {
    /// The refusal of subscriber `s` outside a test method, for one of the shapes served during a test only.
    pub(crate) fn outside_test_refusal(&self, s: &Subscriber) -> Option<&Missing> {
        self.during_a_test_only.get(&(s.object, s.routine))
    }
}

impl Session {
    /// Runs `call`, the call of a `[Test]` method (al-testrun `run.rs`). Nothing else sets the state.
    pub fn calling_test_method<T>(&mut self, call: impl FnOnce(&mut Self) -> T) -> T {
        let before = std::mem::replace(&mut self.in_test_method, true);
        let result = call(self);
        self.in_test_method = before;
        result
    }

    /// The call of a `[Test]` method runs, and no step of the test runner inside it.
    pub(crate) fn runs_a_test_method(&self) -> bool {
        self.in_test_method && self.runner_steps == 0
    }
}
