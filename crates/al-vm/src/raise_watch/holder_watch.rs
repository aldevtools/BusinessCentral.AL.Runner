//! Which app's code changed a SingleInstance codeunit during a login: the part of the raise watch (`raise_watch.rs`) that
//! ADR-046 amendment 12 decides on (al-testrun `partner_login.rs`, `PartnerLogin::refuse_again`).
//!
//! It is given the codeunits and the apps whose code is told apart. The first open frame of such an app is a stretch of its
//! own, whatever way the code was reached (a subscriber of any event, an interface, `Codeunit.Run` by id), and all that
//! runs inside it belongs to it: a change of a codeunit is by the outermost open stretch of another app than the
//! codeunit's own. The codeunits are stamped where a stretch begins and ends, so the cost grows with those stretches and
//! not with the calls of the login.
//!
//! Entry points: `Session::watch_holders`; `Session::call_inner` calls `frame_watch_enter` and `frame_watch_leave`.

use crate::Session;
use crate::raise_watch::RaiseWatch;
use crate::state_stamp::{FreshGlobals, Single, singles_changed};
use std::collections::{BTreeMap, BTreeSet};

/// Whose code changed a codeunit.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
pub enum Changer {
    /// Code outside every stretch of another app: of the codeunit's own app, or of an app that is not told apart.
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
    /// The apps whose code is told apart.
    apps: BTreeSet<u32>,
    last: BTreeMap<usize, Single>,
    /// [`Session::held_whole`] at the last stamp.
    whole: BTreeMap<usize, Option<Vec<String>>>,
    fresh: FreshGlobals,
    /// The stretches open now, outermost first: the app, and what its code is to a codeunit of another app.
    open: Vec<(u32, Changer)>,
}

impl Session {
    /// Tells the running watch ([`Session::watch_global_trigger_changes`]) to note whose code changes the SingleInstance
    /// codeunits `holders` ([`crate::WatchNotes::changers`]); `apps`: the apps whose code is told apart.
    pub fn watch_holders(&mut self, holders: BTreeMap<usize, BTreeSet<usize>>, apps: BTreeSet<u32>) {
        let mut fresh = FreshGlobals::new();
        let last = self.singles_of(Some(&holders), &mut fresh);
        let whole = self.held_whole(&holders);
        if let Some(w) = self.events.raise_watch.as_mut() {
            w.holders = HolderWatch {
                whole,
                holders,
                apps,
                last,
                fresh,
                open: Vec::new(),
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
    pub(crate) fn frame_watch_leave(&mut self, stretch: bool) {
        self.profile_leave();
        if stretch {
            self.holder_frame_leave();
        }
    }

    /// A frame of `object` begins while a watch runs. Whether it opens a stretch of its app.
    #[cold]
    #[inline(never)]
    fn holder_frame_enter(&mut self, object: usize, routine: usize) -> bool {
        let app = self.engine.program.objects[object].app;
        let opens = |w: &RaiseWatch| w.holders.apps.contains(&app) && w.holders.open.iter().all(|&(a, _)| a != app);
        let Some(mut w) = self.events.raise_watch.take_if(|w| opens(w)) else {
            return false;
        };
        self.note_holders(&mut w);
        let changer = match w.asks((object, routine)) {
            true => Changer::OtherSetupSubscriber,
            false => Changer::Other,
        };
        w.holders.open.push((app, changer));
        self.events.raise_watch = Some(w);
        true
    }

    /// The frame that opened the innermost stretch ends.
    #[cold]
    #[inline(never)]
    fn holder_frame_leave(&mut self) {
        if let Some(mut w) = self.events.raise_watch.take() {
            self.note_holders(&mut w);
            w.holders.open.pop();
            self.events.raise_watch = Some(w);
        }
    }

    /// Notes what changed since the last stamp under the code that ran since then.
    pub(crate) fn note_holders(&mut self, w: &mut RaiseWatch) {
        let watch = &mut w.holders;
        let now = self.singles_of(Some(&watch.holders), &mut watch.fresh);
        let whole = self.held_whole(&watch.holders);
        let mut changed: BTreeSet<usize> = singles_changed(&watch.last, &now, Some(&watch.holders))
            .into_keys()
            .collect();
        // An instance the last stamp did not have is the fingerprints' to judge (a fresh one is no change).
        let differs = |(o, now): (&usize, &Option<Vec<String>>)| {
            let before = watch.whole.get(o)?;
            (now.is_none() || before != now).then_some(*o)
        };
        changed.extend(whole.iter().filter_map(differs));
        watch.whole = whole;
        for o in changed {
            let own = self.engine.program.objects[o].app;
            let other = watch.open.iter().find(|&&(app, _)| app != own);
            let who = other.map_or(Changer::Own, |&(_, changer)| changer);
            w.noted.changers.entry(o).or_default().insert(who);
        }
        watch.last = now;
    }

    /// All that each of `holders` holds (`single_states`' form), for those with a global whose fingerprint leaves content
    /// out (`single_track::fp_omits`): another app can change a filter, key, sort order or mark and keep the fingerprint.
    /// None: it holds something with no comparable form, so it never counts as unchanged.
    fn held_whole(&self, holders: &BTreeMap<usize, BTreeSet<usize>>) -> BTreeMap<usize, Option<Vec<String>>> {
        (holders.keys())
            .filter_map(|&o| {
                let inst = self.singletons.get(&o)?;
                let omits = inst
                    .borrow()
                    .globals
                    .iter()
                    .any(|v| crate::single_track::fp_omits(v, 0));
                omits.then(|| (o, self.single_state(inst.clone()).ok()))
            })
            .collect()
    }
}
