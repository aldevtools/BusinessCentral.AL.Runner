//! The manual bindings a partner dependency app's login subscriber leaves in the test session (al-runner issue 10624).
//!
//! One rule: a binding whose instance a SingleInstance codeunit reaches, or is, is an ordinary binding of the session. Every
//! live one is called once per raise in binding order, its instance keeps its globals, and `UnbindSubscription` ends it. The
//! shape of the holder, the app of the holder and of the subscriber, and the subscriber's globals decide nothing. Pinned for
//! one shape (corpus:"LT LW Login Wrapper A"/ManualWrappers_AfterLogin); a call through any other one carries assumption
//! `partner-login-through-microsoft`. They are kept apart from the bindings of Base Application's login binder
//! (`EventState::login_bindings`), whose pins had no partner subscriber.
//!
//! No pin has a call during the login: a call of a kept binding made while the partner login steps and the session open
//! run carries the assumption in every shape, so does a `BindSubscription` or `UnbindSubscription` of one.
//!
//! Entry points: [`Session::watch_login_calls`] and [`Session::keep_partner_bindings`] (al-testrun `partner_login::raise`),
//! [`Session::partner_bindings_left`] (`PartnerLogin::after_open`), [`Session::note_login_end`],
//! [`Session::partner_binding_ran`] and [`Session::partner_binding_asked`] (`dispatch.rs`).

use crate::Session;
use crate::page_held_bindings::codeunits_in;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::value::Instance;
use std::cell::RefCell;
use std::collections::HashSet;
use std::rc::{Rc, Weak};

type Inst = Rc<RefCell<Instance>>;

/// One such binding, by its bound instance.
#[derive(Clone)]
pub(crate) struct PartnerBinding {
    instance: Weak<RefCell<Instance>>,
    /// The shape of corpus:"LT LW Login Wrapper A"/ManualWrappers_AfterLogin.
    pinned: bool,
}

/// The partner bindings of a session.
#[derive(Default)]
pub(crate) struct PartnerBindings {
    bound: Vec<PartnerBinding>,
    /// From the first partner login step to the end of the login: the instances a raise called before they were kept.
    login_calls: Option<Vec<Weak<RefCell<Instance>>>>,
}

/// A partner binding at the end of the login: its place among the live bindings, and whether its shape is the pinned one.
/// A held login image keeps the live bindings in order, so the place names the same binding in every session it opens.
pub type PartnerBindingPlace = (usize, bool);

/// The identity of an instance: its address, as `Session::bound_subscriptions` gives it.
fn address(inst: &Inst) -> usize {
    Rc::as_ptr(inst) as *const () as usize
}

/// The codeunit instances the globals of `inst` hold, also as cells of an array.
fn held_directly(inst: &Inst) -> Vec<Inst> {
    let mut held = Vec::new();
    if let Ok(i) = inst.try_borrow() {
        i.globals.iter().for_each(|v| codeunits_in(v, &mut held));
    }
    held
}

impl Session {
    /// The single instances and every codeunit instance their globals reach, at any depth: what the session keeps alive.
    pub(crate) fn kept_by_singles(&self) -> HashSet<usize> {
        let mut todo: Vec<Inst> = self.singletons.values().cloned().collect();
        let mut seen = HashSet::new();
        while let Some(inst) = todo.pop() {
            if seen.insert(address(&inst)) {
                todo.extend(held_directly(&inst));
            }
        }
        seen
    }

    /// The instances whose bindings go on with the single instances to the next session: a single instance, what its
    /// Codeunit global holds directly (corpus:"Test SI Bind Boundary Check"/BindingsASingleInstanceKeepsAliveCrossTheCodeunitBoundary),
    /// and a partner binding at any depth. A binding a test made in an array or deeper does not go on: unmeasured.
    pub(crate) fn carried_by_singles(&self) -> HashSet<usize> {
        let reached = self.kept_by_singles();
        let mut carried: HashSet<usize> = (self.events.partner_bindings.bound.iter())
            .filter_map(|b| b.instance.upgrade())
            .map(|i| address(&i))
            .filter(|i| reached.contains(i))
            .collect();
        for inst in self.singletons.values() {
            carried.insert(address(inst));
            if let Ok(i) = inst.try_borrow() {
                for v in &i.globals {
                    if let al_builtins::value::Value::Codeunit(c) = v {
                        carried.insert(address(c));
                    }
                }
            }
        }
        carried
    }

    /// Whether the only change of the manual bindings since `before` is new ones, each of an instance the session keeps
    /// ([`Session::kept_by_singles`]). Then they are partner bindings from here on.
    pub fn keep_partner_bindings(&mut self, before: &crate::state_stamp::LeftStamp) -> bool {
        let live = self.bound_subscriptions();
        let kept = self.kept_by_singles();
        let Some(new) = live.strip_prefix(before.bindings.as_slice()) else {
            return false;
        };
        if !new.iter().all(|i| kept.contains(i)) {
            return false;
        }
        let new: Vec<_> = self
            .live_binding_instances()
            .skip(before.bindings.len())
            .cloned()
            .collect();
        let calls = self.events.partner_bindings.login_calls.iter().flatten();
        if calls.into_iter().any(|c| new.iter().any(|n| Weak::ptr_eq(c, n))) {
            assume(Assumption::PartnerLoginThroughMicrosoft);
        }
        // The login still runs: a use of one is flagged until its end says which shape it has.
        let new = new.into_iter().map(|instance| PartnerBinding {
            instance,
            pinned: false,
        });
        self.events.partner_bindings.bound.extend(new);
        true
    }

    /// The partner login steps start: from here to [`Session::note_login_end`] the calls of bound instances are noted.
    pub fn watch_login_calls(&mut self) {
        self.events.partner_bindings.login_calls.get_or_insert_default();
    }

    /// The partner bindings live now. `pinned_holders`: the single instances (codeunit object) in the pinned shape; a
    /// binding of an instance one of them holds is pinned when no other live binding is of the same codeunit.
    pub fn partner_bindings_left(&self, pinned_holders: &[usize]) -> Vec<PartnerBindingPlace> {
        let of_pinned: HashSet<usize> = (pinned_holders.iter())
            .filter_map(|o| self.singletons.get(o))
            .flat_map(held_directly)
            .map(|i| address(&i))
            .collect();
        let live: Vec<Inst> = self.live_binding_instances().filter_map(Weak::upgrade).collect();
        let object = |i: &Inst| i.try_borrow().ok().map(|i| i.object);
        let alone = |i: &Inst| live.iter().filter(|other| object(other) == object(i)).count() == 1;
        (live.iter().enumerate())
            .filter(|(_, i)| self.partner_binding(i).is_some())
            .map(|(place, i)| (place, of_pinned.contains(&address(i)) && alone(i)))
            .collect()
    }

    /// The test session's login ended (al-testrun `open_company`, on every path: run, replayed or taken from a held image):
    /// the manual bindings live now are the ones the login left, those at `partner` by a partner app's subscriber and the
    /// others by Microsoft's code ([`Session::only_login_bindings`]).
    pub fn note_login_end(&mut self, partner: &[PartnerBindingPlace]) {
        self.end_login_touched();
        let live: Vec<_> = self.live_binding_instances().cloned().collect();
        (self.events.login_bindings, self.events.partner_bindings) = Default::default();
        for (place, instance) in live.into_iter().enumerate() {
            match partner.iter().find(|(at, _)| *at == place) {
                Some(&(_, pinned)) => (self.events.partner_bindings.bound).push(PartnerBinding { instance, pinned }),
                None => self.events.login_bindings.push(instance),
            }
        }
    }

    fn partner_binding(&self, inst: &Inst) -> Option<&PartnerBinding> {
        let of = |b: &&PartnerBinding| std::ptr::eq(b.instance.as_ptr(), Rc::as_ptr(inst));
        self.events.partner_bindings.bound.iter().find(of)
    }

    /// A raise calls the bound instance `inst`, or a bind or unbind sees its binding ([`Session::partner_binding_asked`]).
    /// During the login one not yet kept is noted: its subscriber step keeps it only when it ends.
    pub(crate) fn partner_binding_ran(&mut self, inst: &Inst) {
        if self.partner_binding(inst).is_none()
            && let Some(calls) = &mut self.events.partner_bindings.login_calls
        {
            calls.push(Rc::downgrade(inst));
        }
        self.partner_binding_used(inst);
    }

    /// `BindSubscription` or `UnbindSubscription` of `inst`. `binds` is the bind of an instance that is not bound: that
    /// makes the binding. Every other one sees a binding, during the login also one its subscriber step has not kept yet.
    pub(crate) fn partner_binding_asked(&mut self, inst: &Inst, binds: bool) {
        match binds {
            true => self.partner_binding_used(inst),
            false => self.partner_binding_ran(inst),
        }
    }

    /// The run sees the binding of `inst` (a raise, `BindSubscription`, `UnbindSubscription`): it passes through the
    /// assumption when that is a partner binding of another shape than the pinned one.
    pub(crate) fn partner_binding_used(&self, inst: &Inst) {
        if self.partner_binding(inst).is_some_and(|b| !b.pinned) {
            assume(Assumption::PartnerLoginThroughMicrosoft);
        }
    }

    /// Whether the single instance of codeunit `object` holds a live bound instance directly, not a single instance, and
    /// each of its Booleans is true: the state a login leaves in corpus:"LT LW XA Kept Holder".
    pub fn single_holds_binding(&self, object: usize) -> bool {
        use al_builtins::value::Value;
        let live = self.bound_subscriptions();
        let singles: HashSet<usize> = self.singletons.values().map(address).collect();
        self.singletons.get(&object).is_some_and(|inst| {
            (held_directly(inst).iter().map(address)).any(|i| live.contains(&i) && !singles.contains(&i))
                && inst
                    .try_borrow()
                    .is_ok_and(|i| !i.globals.iter().any(|v| matches!(v, Value::Boolean(false))))
        })
    }
}

/// The partner bindings among `moved`, the bindings that go on with the single instances to the next session.
pub(crate) fn moving(all: &PartnerBindings, moved: &[crate::dispatch::Binding]) -> Vec<PartnerBinding> {
    let moves = |b: &&PartnerBinding| moved.iter().any(|m| Weak::ptr_eq(&m.instance, &b.instance));
    all.bound.iter().filter(moves).cloned().collect()
}

/// `own`, the partner bindings of a session, after it took over `moved`: those of its own login whose single instance the
/// moved one replaced are gone.
pub(crate) fn adopt(own: &mut PartnerBindings, moved: Vec<PartnerBinding>) {
    own.bound.retain(|b| b.instance.strong_count() > 0);
    own.bound.splice(0..0, moved);
}
