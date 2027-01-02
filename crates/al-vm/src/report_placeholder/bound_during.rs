//! The live subscriber list of the printer events of a run: who a raise still reaches after a subscriber bound or unbound
//! another one (assumption `report-run-without-output`). `Session::raise` owns the list and asks here; every other event
//! keeps the list it starts with. The order is the one of every event (`Session::event_targets`).

use crate::Session;
use crate::Signal;
use crate::dispatch::BoundAt;
use crate::events::Subscriber;
use al_builtins::native::unsupported;
use al_builtins::value::Instance;
use std::cell::RefCell;
use std::collections::VecDeque;
use std::rc::Rc;

type Inst = Rc<RefCell<Instance>>;
type Target = (Subscriber, Inst);

/// The state of one raise of a printer event. `None` in [`Session::live_raise`]: the event keeps the list it starts with.
pub(crate) struct LiveRaise {
    at: BoundAt,
    called: Vec<Target>,
}

/// Whether two entries of the list are the same subscriber. A static one gets a new instance at every look
/// (`Session::event_targets`), so only a manual one is told by its instance.
fn same(a: &Target, b: &Target) -> bool {
    a.0.object == b.0.object && a.0.routine == b.0.routine && (!a.0.manual || Rc::ptr_eq(&a.1, &b.1))
}

impl Session {
    /// The live list of the raise of `event`, for the name and tray events of a run and their forwards, and for GetFilename
    /// (corpus-pr3196:"Test PNT Forward"/fileOF_pAll; its forward is not measured).
    pub(crate) fn live_raise(&self, object: usize, event: &str) -> Option<LiveRaise> {
        let live = match event {
            "getprintername" | "getpapertrayforreport" | "getfilename" => object == crate::events::REPORTING_TRIGGERS,
            "onaftergetprintername" | "onaftergetpapertrayforreport" => self.report_management_object() == Some(object),
            _ => false,
        };
        live.then(|| LiveRaise {
            at: self.bound_at(),
            called: Vec::new(),
        })
    }

    /// Brings `waiting`, the subscribers the raise has still to call, up to date when the one that ran last changed the
    /// bindings: one bound behind it is called, one bound before it or of its own codeunit is not, one unbound is not, and
    /// no other one is dropped (corpus-pr3196:"Test PNS Static").
    pub(crate) fn live_targets(
        &mut self,
        live: &mut LiveRaise,
        waiting: &mut VecDeque<Target>,
        (object, event, element): (usize, &str, Option<&str>),
    ) -> Result<(), Signal> {
        if self.bound_at() == live.at {
            return Ok(());
        }
        live.at = self.bound_at();
        let Some(last) = live.called.last() else {
            return Ok(());
        };
        let now = self.event_targets(object, event, element)?;
        let caller_at = now.iter().position(|t| same(t, last));
        let engine = self.engine.clone();
        let place = |t: &Target| {
            let o = &engine.program.objects[t.0.object];
            (o.app, o.id)
        };
        let mut next = VecDeque::new();
        for (at, target) in now.into_iter().enumerate() {
            if live.called.iter().any(|c| same(c, &target)) {
                continue;
            }
            let call = waiting.iter().any(|w| same(w, &target))
                || target.0.object != last.0.object
                    && match caller_at {
                        Some(caller) => at > caller,
                        // The caller unbound itself: its place is the one of its codeunit id.
                        None if place(&target).0 == place(last).0 => place(&target).1 > place(last).1,
                        None => {
                            return unsupported(format!(
                                "event {event}: a subscriber that unbound itself bound one of another app (not pinned)"
                            ));
                        }
                    };
            if call {
                next.push_back(target);
            }
        }
        *waiting = next;
        Ok(())
    }
}

impl LiveRaise {
    /// `target` is the one the raise calls next.
    pub(crate) fn note_called(&mut self, target: Target) {
        self.called.push(target);
    }
}
