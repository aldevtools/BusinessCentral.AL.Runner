//! The live subscriber list of the printer events of a run: who a raise still reaches after a subscriber bound or unbound
//! another one (assumption `report-run-without-output`). `Session::raise` owns the list and asks here; every other event
//! keeps the list it starts with.

use crate::Session;
use crate::Signal;
use crate::dispatch::BoundAt;
use crate::events::Subscriber;
use al_builtins::value::Instance;
use std::cell::RefCell;
use std::rc::Rc;

type Inst = Rc<RefCell<Instance>>;
type Target = (Subscriber, Inst);

/// What a raise does with a subscriber bound while it runs.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Late {
    /// Called when it stands behind the subscriber that bound it (GetPrinterName and its forward, measured).
    Called,
    /// Not called and counted (GetPaperTrayForReport and its forward, not measured).
    Counted,
}

/// The state of one raise of a printer event. `None` in [`Session::live_raise`]: the event keeps the list it starts with.
pub(crate) struct LiveRaise {
    late: Late,
    at: BoundAt,
    called: Vec<Target>,
}

fn same(a: &Target, b: &Target) -> bool {
    a.0.object == b.0.object && a.0.routine == b.0.routine && Rc::ptr_eq(&a.1, &b.1)
}

impl Session {
    /// The live list of the raise of `event`, for the printer events of a run.
    pub(crate) fn live_raise(&self, object: usize, event: &str) -> Option<LiveRaise> {
        let late = match event {
            "getprintername" | "getpapertrayforreport" if object != crate::events::REPORTING_TRIGGERS => return None,
            "getprintername" => Late::Called,
            "getpapertrayforreport" => Late::Counted,
            "onaftergetprintername" | "onaftergetpapertrayforreport"
                if self.report_management_object() != Some(object) =>
            {
                return None;
            }
            "onaftergetprintername" => Late::Called,
            "onaftergetpapertrayforreport" => Late::Counted,
            _ => return None,
        };
        Some(LiveRaise {
            late,
            at: self.bound_at(),
            called: Vec::new(),
        })
    }

    /// Brings `waiting`, the subscribers the raise has still to call, up to date when the one that ran last changed the
    /// bindings. In the name events one bound behind the caller is called, unless it is of the caller's codeunit, and one
    /// the caller unbound is not. A change no cell measures leaves its subscriber out and is counted
    /// (`late_targets_left`): one bound that stands before the caller, a change to another instance of the caller's
    /// codeunit other than that binding, and every change in the tray events.
    pub(crate) fn live_targets(
        &mut self,
        live: &mut LiveRaise,
        waiting: &mut std::collections::VecDeque<Target>,
        (object, event, element): (usize, &str, Option<&str>),
        self_unbound: &[Inst],
    ) -> Result<(), Signal> {
        if self.bound_at() == live.at {
            return Ok(());
        }
        live.at = self.bound_at();
        let now = self.event_targets(object, event, element)?;
        let last = live.called.last();
        let behind = last.and_then(|l| now.iter().position(|t| same(t, l)));
        // The name events are measured, the tray events are not.
        let name = live.late == Late::Called;
        let of_caller = |t: &Target| last.is_some_and(|l| l.0.object == t.0.object);
        let mut left = 0;
        waiting.retain(|w| {
            let there = now.iter().any(|t| same(t, w));
            let measured = name && !of_caller(w);
            left += u64::from(!there && !measured && !self_unbound.iter().any(|i| Rc::ptr_eq(i, &w.1)));
            there
        });
        let mut next = std::collections::VecDeque::new();
        for (at, target) in now.into_iter().enumerate() {
            if live.called.iter().any(|c| same(c, &target)) {
                continue;
            }
            let behind = name && behind.is_some_and(|b| at > b);
            if waiting.iter().any(|w| same(w, &target)) || behind && !of_caller(&target) {
                next.push_back(target);
            } else {
                // A second instance the caller bound of its own codeunit is not called (measured).
                left += u64::from(!behind);
            }
        }
        *waiting = next;
        self.events.late_targets_left += left;
        Ok(())
    }
}

impl LiveRaise {
    /// `target` is the one the raise calls next.
    pub(crate) fn note_called(&mut self, target: Target) {
        self.called.push(target);
    }
}
