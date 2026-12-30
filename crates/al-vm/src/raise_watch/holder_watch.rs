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
use crate::state_render::held::Declared;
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

/// All that a codeunit's globals hold (`state_render/held.rs`). `None`: something they hold has no comparable form, so the
/// codeunit never counts as unchanged.
type Form = Option<Vec<String>>;

#[derive(Default)]
pub(crate) struct HolderWatch {
    /// The codeunits (object index) it stamps.
    holders: BTreeSet<usize>,
    /// The apps whose code is told apart.
    apps: BTreeSet<u32>,
    /// What each codeunit held at the last stamp; no entry for one that had no instance.
    last: BTreeMap<usize, Form>,
    declared: Declared,
    /// The stretches open now, outermost first: the app, and what its code is to a codeunit of another app.
    open: Vec<(u32, Changer)>,
}

impl Session {
    /// Tells the running watch ([`Session::watch_global_trigger_changes`]) to note whose code changes the SingleInstance
    /// codeunits `holders` ([`crate::WatchNotes::changers`]); `apps`: the apps whose code is told apart.
    pub fn watch_holders(&mut self, holders: BTreeSet<usize>, apps: BTreeSet<u32>) {
        let mut declared = Declared::new();
        let used: Vec<usize> = (holders.iter().copied())
            .filter(|o| self.singletons.contains_key(o))
            .collect();
        let last = (used.into_iter())
            .map(|o| (o, self.holder_form(o, &mut declared)))
            .collect();
        if let Some(w) = self.events.raise_watch.as_mut() {
            w.holders = HolderWatch {
                holders,
                apps,
                last,
                declared,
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
        for &o in &watch.holders {
            // No instance now and none before: nobody used it, so nobody changed it.
            if !self.singletons.contains_key(&o) && !watch.last.contains_key(&o) {
                continue;
            }
            let now = self.holder_form(o, &mut watch.declared);
            let before = match watch.last.insert(o, now.clone()) {
                Some(before) => before,
                None => self.declared_form(o, &mut watch.declared),
            };
            if now.is_some() && before == now {
                continue;
            }
            let own = self.engine.program.objects[o].app;
            let other = watch.open.iter().find(|&&(app, _)| app != own);
            let who = other.map_or(Changer::Own, |&(_, changer)| changer);
            w.noted.changers.entry(o).or_default().insert(who);
        }
    }

    /// What holder `o` holds now: its instance's globals, or its declared values without an instance.
    fn holder_form(&mut self, o: usize, declared: &mut Declared) -> Form {
        match self.singletons.get(&o).cloned() {
            Some(inst) => {
                let inst = inst.try_borrow().ok()?;
                self.held_form(&inst.globals, declared)
            }
            None => self.declared_form(o, declared),
        }
    }

    /// What a new instance of `o` holds. The values leave `declared` while it is read, because it can gain others.
    fn declared_form(&mut self, o: usize, declared: &mut Declared) -> Form {
        self.declare(o, declared);
        let globals = declared.remove(&o)?;
        let form = self.held_form(&globals, declared);
        declared.insert(o, globals);
        form
    }
}
