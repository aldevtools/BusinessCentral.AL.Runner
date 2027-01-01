//! Bare-id subscribers whose shape is served only while a test runs (`by_id_codeunit::served_during_a_test_only`). Raised from
//! install code or from the code that opens the company, no cell measures the shape: the raise refuses, as for a shape that is
//! not measured at all (al-runner issue 12978). `Session::event_targets` asks both questions.

use super::{Missing, Registry, Subscriber};
use crate::Session;

impl Registry {
    /// The refusal of subscriber `s` outside a test, for one of the shapes served during a test only.
    pub(crate) fn outside_test_refusal(&self, s: &Subscriber) -> Option<&Missing> {
        self.during_a_test_only.get(&(s.object, s.routine))
    }
}

impl Session {
    /// A test codeunit runs: neither install code nor the code that opens the company.
    pub(crate) fn runs_a_test(&self) -> bool {
        self.in_test_codeunit && !self.install_scope && !self.opening_company
    }
}
