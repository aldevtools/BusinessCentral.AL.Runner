//! Raising an event to some of its subscribers only (al-testrun `login.rs`: the login events raised to the apps under
//! test's own subscribers). The event code runs them, so what holds for the event holds for them: an isolated event
//! rolls back a subscriber's error and goes on (corpus:"Test Isolated Event Sub Error").
//!
//! `Session::raise_to`, an event raised to some of its subscribers only, through the event code (al-
//! testrun `login.rs`: the login events to the apps under test's own subscribers; an isolated event
//! stays isolated). The filter is `EventState::only_targets`, taken by the first `event_targets`.

use crate::Session;
use al_builtins::native::Signal;
use al_builtins::value::Instance;

impl Session {
    /// Calls the parameterless publisher routine `routine` of `object`, its event reaching only `subscribers`
    /// (object, routine); the events raised inside them reach every subscriber.
    pub fn raise_to(&mut self, object: usize, routine: usize, subscribers: &[(usize, usize)]) -> Result<(), Signal> {
        self.enter();
        let r = &self.engine.program.objects[object].routines[routine];
        if r.params != 0 {
            return Err(Signal::unsupported(format!("event {} declares parameters", r.name)));
        }
        let fresh = al_builtins::instance_cycles::shared(Instance {
            object: object as u32,
            ..Default::default()
        });
        let inst = self.shared_instance(fresh);
        self.events.only_targets = Some(subscribers.to_vec());
        let raised = self.call(object, routine, inst, Vec::new()).map(|_| ());
        self.events.only_targets = None;
        raised
    }

    /// Of `subscribers` (object, routine) of event `event` (lower case) of `object`, the ones the event reaches now, in the
    /// order a raise to them runs them (the event code's order, `dispatch.rs`).
    pub fn subscriber_order(
        &mut self,
        object: usize,
        event: &str,
        subscribers: &[(usize, usize)],
    ) -> Result<Vec<(usize, usize)>, Signal> {
        self.events.only_targets = Some(subscribers.to_vec());
        let order = self.event_subscribers(object, event);
        self.events.only_targets = None;
        Ok(order?.into_iter().map(|s| (s.object, s.routine)).collect())
    }
}
