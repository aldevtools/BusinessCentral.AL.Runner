//! Which app's code changed a SingleInstance codeunit while one partner login subscriber runs: the part of the raise watch
//! (`raise_watch.rs`) that ADR-046 amendment 12 decides on (al-testrun `partner_login.rs`, `By::own_app_only`).
//!
//! It is given the codeunits of the subscriber's app and the apps that depend on that app: only those can name the
//! codeunits, and only their code is told apart here. The outermost frame of such an app is a stretch of its own, whatever
//! way the code was reached (a subscriber of any event, an interface, `Codeunit.Run` by id), and all that runs inside it
//! belongs to it. The codeunits are stamped where such a stretch begins and ends, so the cost grows with those stretches
//! and not with the calls of the login.
//!
//! Entry points: `Session::watch_holders`; `Session::call_inner` calls `frame_watch_enter` and `frame_watch_leave`.

use crate::Session;
use crate::raise_watch::RaiseWatch;
use crate::state_stamp::{FreshGlobals, Single, singles_changed};
use std::collections::{BTreeMap, BTreeSet};

/// Whose code changed a codeunit.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
pub enum Changer {
    /// Code outside every frame of the other apps.
    Own,
    /// A `GetDatabaseTableTriggerSetup` subscriber of another app, with what it called.
    OtherSetupSubscriber,
    /// Any other code of another app.
    Other,
}

#[derive(Default)]
pub(crate) struct HolderWatch {
    /// The codeunits (object index) it stamps, with all their globals (index).
    holders: BTreeMap<usize, BTreeSet<usize>>,
    others: BTreeSet<u32>,
    last: BTreeMap<usize, Single>,
    fresh: FreshGlobals,
    /// Whose code runs in the stretch that began last.
    running: Option<Changer>,
}

impl Session {
    /// Tells the running watch ([`Session::watch_global_trigger_changes`]) to note whose code changes the SingleInstance
    /// codeunits `holders` ([`crate::WatchNotes::changers`]); `others`: the other apps whose code can name them.
    pub fn watch_holders(&mut self, holders: BTreeMap<usize, BTreeSet<usize>>, others: BTreeSet<u32>) {
        let mut fresh = FreshGlobals::new();
        let last = self.singles_of(Some(&holders), &mut fresh);
        if let Some(w) = self.events.raise_watch.as_mut() {
            w.holders = HolderWatch {
                holders,
                others,
                last,
                fresh,
                running: None,
            };
        }
    }

    /// The frame of a call of `object` begins: the profiler's frame, and the holder watch when a watch runs. The result
    /// goes to [`Session::frame_watch_leave`] when the frame ends.
    #[inline(always)]
    pub(crate) fn frame_watch_enter(&mut self, object: usize, routine: usize) -> bool {
        self.profile_enter(object, routine, false);
        self.events.raise_watch.is_some() && self.holder_frame_enter(object, routine)
    }

    /// The frame [`Session::frame_watch_enter`] began ends, normally or by an error.
    #[inline(always)]
    pub(crate) fn frame_watch_leave(&mut self, other_app: bool) {
        self.profile_leave();
        if other_app {
            self.holder_frame_leave();
        }
    }

    /// A frame of `object` begins while a watch runs. Whether it opens a stretch of another app.
    #[cold]
    #[inline(never)]
    fn holder_frame_enter(&mut self, object: usize, routine: usize) -> bool {
        let app = self.engine.program.objects[object].app;
        let opens = |w: &RaiseWatch| w.holders.running.is_none() && w.holders.others.contains(&app);
        let Some(mut w) = self.events.raise_watch.take_if(|w| opens(w)) else {
            return false;
        };
        self.note_holders(&mut w);
        w.holders.running = Some(match w.asks((object, routine)) {
            true => Changer::OtherSetupSubscriber,
            false => Changer::Other,
        });
        self.events.raise_watch = Some(w);
        true
    }

    /// The frame that opened the stretch ends.
    #[cold]
    #[inline(never)]
    fn holder_frame_leave(&mut self) {
        if let Some(mut w) = self.events.raise_watch.take() {
            self.note_holders(&mut w);
            w.holders.running = None;
            self.events.raise_watch = Some(w);
        }
    }

    /// Notes what changed since the last stamp under the code that ran since then.
    pub(crate) fn note_holders(&mut self, w: &mut RaiseWatch) {
        let watch = &mut w.holders;
        let now = self.singles_of(Some(&watch.holders), &mut watch.fresh);
        let who = watch.running.unwrap_or(Changer::Own);
        for (o, _) in singles_changed(&watch.last, &now, Some(&watch.holders)) {
            w.noted.changers.entry(o).or_default().insert(who);
        }
        watch.last = now;
    }
}
