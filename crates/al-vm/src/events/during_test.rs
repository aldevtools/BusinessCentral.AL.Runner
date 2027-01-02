//! Bare-id subscribers whose shape is served only while a `[Test]` method runs (`by_id_codeunit::served_during_a_test_only`).
//! Raised anywhere else (install code, the code that opens the company and sets WorkDate, the test runner's own code and
//! triggers, the test codeunit's OnRun, a data source), no cell measures the shape: the raise refuses, as for a shape that is
//! not measured at all (al-runner issue 12997).
//!
//! They stand apart. `Registry::subscribers` and every index made of it leave them out, and `Registry::missing` lists them as
//! not measured, so code that does not ask this module sees an event that refuses. A static walk never asks: the event may not
//! be raised. Code that runs because a walk let it through (a CaptionClass of a table field, a DataCaptionExpression, the
//! refresh of an empty new-row line, the OnDelete of a DeleteAll with the media rule) refuses at the raise
//! (`Session::run_walked_code`), and so does a page control's CaptionClass (`pages.rs` `expression_prop_value`). Who asks: the
//! raise (`Session::event_targets`), the checks of the code a raise runs (`Registry::subscribers_now`,
//! `Session::frame_subscriptions`), al-testrun's checks after a test that made such a raise (`Session::take_raised_in_test_method`,
//! `Registry::served_in_a_test`) and test selection (`Registry::every_subscriber`).

use super::{Missing, Registry, Subscriber};
use crate::Session;
use al_builtins::assumptions::{Assumption, assume};
use al_ir as ir;

impl Registry {
    /// Keeps `s`, a subscriber to `event` of `object` served during a test method only, with its refusal anywhere else.
    pub(super) fn serve_during_a_test(&mut self, (object, event): (usize, &str), s: Subscriber, refusal: Missing) {
        let key = (object, event.to_string());
        self.during_a_test.entry(key.clone()).or_default().push(s);
        self.missing.entry(key).or_default().push(Missing {
            in_a_test: true,
            ..refusal
        });
    }

    /// Completes the lists of [`Registry::serve_during_a_test`] with the other subscribers of their events, in raise order.
    pub(super) fn complete_during_a_test(&mut self, heads: &[ir::ObjectHead]) {
        for (key, list) in &mut self.during_a_test {
            list.extend(self.subscribers.get(key).into_iter().flatten().cloned());
            super::in_raise_order(heads, list);
        }
    }

    /// The subscribers of `event` of `object` a raise calls now; `in_a_test`: [`Session::runs_a_test_method`].
    pub(crate) fn subscribers_now(&self, in_a_test: bool, object: usize, event: &str) -> Option<&Vec<Subscriber>> {
        let key = (object, event.to_string());
        (self.during_a_test.get(&key).filter(|_| in_a_test)).or_else(|| self.subscribers.get(&key))
    }

    /// [`Registry::subscribers_now`], marking the entries a raise of `event` of `object` rests on.
    pub(crate) fn raised_to(&self, in_a_test: bool, object: usize, event: &str) -> Option<&Vec<Subscriber>> {
        self.note_assumed_event(object, event);
        if in_a_test && self.during_a_test.contains_key(&(object, event.to_string())) {
            assume(Assumption::ByIdBaseApplicationCodeunit);
        }
        self.subscribers_now(in_a_test, object, event)
    }

    /// Every subscriber a test method's raise of `event` of `object` calls, when one of them is served there only; else none.
    pub fn called_in_a_test(&self, object: usize, event: &str) -> &[Subscriber] {
        if self.during_a_test.is_empty() {
            return &[];
        }
        (self.during_a_test.get(&(object, event.to_string()))).map_or(&[], Vec::as_slice)
    }

    /// Every subscriber any raise of `event` of `object` can call, for test selection.
    pub fn every_subscriber(&self, object: usize, event: &str) -> impl Iterator<Item = &Subscriber> {
        self.subscribers_now(true, object, event).into_iter().flatten()
    }

    /// Every event (publisher, lowercase name) that has a subscriber, with [`Registry::every_subscriber`] of it, in no order.
    pub fn every_event(&self) -> impl Iterator<Item = (&(usize, String), &Vec<Subscriber>)> {
        let others = self
            .subscribers
            .iter()
            .filter(|(key, _)| !self.during_a_test.contains_key(key));
        self.during_a_test.iter().chain(others)
    }

    /// [`Registry::called_in_a_test`] of the event that routine `publisher` (object, routine) publishes.
    pub fn served_in_a_test(&self, publisher: (usize, usize)) -> &[Subscriber] {
        if self.during_a_test.is_empty() {
            return &[];
        }
        (self.publishers.get(&publisher)).map_or(&[], |p| self.called_in_a_test(p.object, &p.event))
    }
}

/// What the session knows of the `[Test]` method of the running test.
#[derive(Default, PartialEq)]
pub(crate) struct TestMethodState {
    /// Its call runs, and no code that only a static walk checked ([`Session::run_walked_code`]).
    pub(crate) runs: bool,
    /// It raised an event with a subscriber served there only ([`Session::take_raised_in_test_method`]).
    pub(crate) raised: bool,
}

impl Session {
    /// Runs `call`, the call of a `[Test]` method (al-testrun `data_driven.rs`). Nothing else sets the state.
    pub fn calling_test_method<T>(&mut self, call: impl FnOnce(&mut Self) -> T) -> T {
        self.with_in_test_method(true, call)
    }

    /// Whether the test that ended raised, from its `[Test]` method, an event with a subscriber served there only. Asked once
    /// after each test: the next one starts without it.
    pub fn take_raised_in_test_method(&mut self) -> bool {
        std::mem::take(&mut self.test_method.raised)
    }

    /// Runs `call`, code that only a static walk checked (`effects.rs`). The walk does not know the subscribers served during
    /// a test method only, so an event that has one refuses here: what the subscriber does was not checked.
    pub(crate) fn run_walked_code<T>(&mut self, call: impl FnOnce(&mut Self) -> T) -> T {
        self.with_in_test_method(false, call)
    }

    fn with_in_test_method<T>(&mut self, value: bool, call: impl FnOnce(&mut Self) -> T) -> T {
        let before = std::mem::replace(&mut self.test_method.runs, value);
        let result = call(self);
        self.test_method.runs = before;
        result
    }

    /// The call of a `[Test]` method runs, and no step of the test runner inside it.
    pub(crate) fn runs_a_test_method(&self) -> bool {
        self.test_method.runs && self.runner_steps == 0
    }

    /// [`Registry::subscriptions_of`] of the routine of frame `i`, and the event right below it on the stack when that event
    /// called it as a subscriber served during a test method only. Called directly, such a routine has no subscription here.
    pub(crate) fn frame_subscriptions(&self, i: usize) -> Vec<(usize, &str)> {
        let events = &self.engine.events;
        let (object, routine) = (self.frames[i], self.call_stack[i].routine);
        let mut found = events.subscriptions_of(object, routine);
        if let Some(below) = i.checked_sub(1).filter(|&b| self.call_stack[b].event) {
            let publisher = (self.frames[below], self.call_stack[below].routine);
            let served = events.served_in_a_test(publisher);
            if found.is_empty() && served.iter().any(|s| (s.object, s.routine) == (object, routine)) {
                found.extend(events.publishers.get(&publisher).map(|p| (p.object, p.event.as_str())));
            }
        }
        found
    }
}
