//! The order of the apps under test among the Company Triggers subscribers of the company the test session opens: the
//! one owner of the rule that [`crate::install::open_order`] applies after its order by codeunit id.
//!
//! BC raises OnCompanyOpen and OnCompanyOpenCompleted to the subscribers of one app after the other, the apps in
//! dependency order, and to the subscribers of one app in ascending codeunit id
//! (corpus-pr2092:"LT SBC Codeunit Tests"/SystemInitialization_Login_Sequence and
//! SystemInitialization_Login_SameAfterTests: XApp A, B, C and the app under test
//! depend on each other in that order and subscribe with codeunit ids of B, A and the app under test below C's). Pinned
//! only for apps under test that depend on one another in a chain (assumption `company-open-order-across-apps`, corpus
//! PR 2092). Every other shape keeps main's order by codeunit id: apps that do not all depend on one another (BC's order
//! for them is not measured here), every subscriber of a dependency app (Microsoft's apps), which keep the places they
//! have, and every order in which a dependency app's subscriber sits among the places of the apps under test (main's order). Entry point: [`by_dependencies`].

use crate::install::Opens;
use al_sema::lower::Lowered;
use std::collections::BTreeSet;

/// What one step of a company open did while it ran, as recorded by the session (al-data `AccessLog`, `tables_changed_since`,
/// al-vm `LeftStamp`), not as its code could reach statically.
#[derive(Default, Clone)]
pub(crate) struct Step {
    /// The tables whose rows changed, and the tables of a filter group 1 it set.
    pub changed: BTreeSet<u32>,
    /// The tables it accessed (read or wrote), with `changed`.
    pub accessed: BTreeSet<u32>,
    /// It read the whole store: every table counts as accessed.
    pub whole_store: bool,
    /// The SingleInstance codeunits (object index) whose globals it changed, and the ones it called into.
    pub singles_changed: BTreeSet<usize>,
    pub singles_touched: BTreeSet<usize>,
    /// It changed state no reader is recorded for: the session language, WorkDate, a number sequence, isolated storage,
    /// `Random`, the last error, a session field the login image writes. Any code reads those.
    pub state: bool,
    /// It changed the manual event bindings.
    pub bindings: bool,
}

impl Step {
    /// One changes what the other accessed (the whole store counts as everything): then the order of the two can change
    /// what either did.
    fn meets(&self, other: &Self) -> bool {
        let sees = |changed: &Self, seen: &Self| {
            (seen.whole_store && !changed.changed.is_empty())
                || !changed.changed.is_disjoint(&seen.accessed)
                || !changed.singles_changed.is_disjoint(&seen.singles_touched)
        };
        sees(self, other) || sees(other, self)
    }

    /// It accessed a table or called a SingleInstance codeunit that `held` holds.
    fn touches(&self, held: &Held) -> bool {
        self.whole_store
            || !self.accessed.is_disjoint(&held.tables)
            || !self.singles_touched.is_disjoint(&held.singles)
    }
}

/// What the steps that conflict changed, in run order: the tables and SingleInstance codeunits a later step that touches them
/// can pass on.
#[derive(Default)]
struct Held {
    tables: BTreeSet<u32>,
    singles: BTreeSet<usize>,
}

/// The steps whose order the dependency order changed: the pairs of steps whose order it reversed, by their place in the
/// order the steps run (every step of an open, the two events one after the other). Every step is recorded while it runs once
/// a pair crossed ([`Moves::follows`]), also one that kept its place (a step crossed by two that moved still saw the order
/// change) and one that crossed nothing (it can read what a crossed step changed).
///
/// Why the sets of the one order that ran decide: two crossed steps A and B commute when neither's accessed tables and called
/// SingleInstance codeunits meet the other's changes. If B accessed nothing A changed, B does the same in the order where it
/// runs first (its reads see what they saw before, as A's changes are not among them), and A then runs on what B left, which
/// B's changes did not touch, as A accessed nothing B changed. So every table and SingleInstance codeunit the two leave is
/// the same in either order. A step that changed state no reader is recorded for ([`Step::state`]), and a step that is not
/// a subscriber (the raise of System Application's login, whose run may be a replay), count as a conflict: never silence.
/// What a later step read from a conflicting one differs too: it passes the difference on to what it changes, so from the
/// first conflicting step on, every step that touched what a conflicting step changed is conflicting (in run order, so
/// the difference travels through any number of steps).
#[derive(Default)]
pub(crate) struct Moves {
    /// Pairs of places, in run order, whose steps run in the other order than by codeunit id.
    crossed: Vec<(usize, usize)>,
    /// The places of steps that are not subscribers.
    unknown: BTreeSet<usize>,
}

/// The steps the order can show a difference in, and the state their change leaves that no reader is recorded for.
#[derive(Default)]
pub(crate) struct Conflicts {
    /// The places of the conflicting steps.
    pub steps: BTreeSet<usize>,
    /// A step of a crossed pair or a conflicting step changed [`Step::state`].
    pub state: bool,
    /// A step of a crossed pair or a conflicting step changed [`Step::bindings`].
    pub bindings: bool,
}

impl Moves {
    /// Adds the moves of an event whose first step runs at place `offset`.
    pub fn absorb(&mut self, other: Moves, offset: usize) {
        self.crossed
            .extend(other.crossed.into_iter().map(|(a, b)| (a + offset, b + offset)));
    }

    /// Notes which of the steps `order` runs are no subscriber.
    pub fn note_steps(&mut self, order: &[Opens]) {
        self.unknown = (order.iter().enumerate())
            .filter(|(_, s)| !matches!(s, Opens::Subscriber(..)))
            .map(|(i, _)| i)
            .collect();
    }

    /// Whether the run records every step ([`Step`]): the order of some pair changed.
    pub fn follows(&self) -> bool {
        !self.crossed.is_empty()
    }

    /// The conflicting steps, given what each did while it ran (`steps`, by place; a place without a step did nothing).
    pub fn conflicting(&self, steps: &[Step]) -> Conflicts {
        let none = Step::default();
        let at = |i: usize| steps.get(i).unwrap_or(&none);
        let mut out = Conflicts::default();
        for &(a, b) in &self.crossed {
            let pair = self.unknown.contains(&a) || self.unknown.contains(&b) || at(a).meets(at(b));
            out.state |= at(a).state || at(b).state;
            out.bindings |= at(a).bindings || at(b).bindings;
            if pair {
                out.steps.extend([a, b]);
            }
        }
        let Some(&first) = out.steps.first() else {
            return out;
        };
        let mut held = Held::default();
        for i in first..steps.len() {
            let step = at(i);
            if !out.steps.contains(&i) && !(self.unknown.contains(&i) || step.touches(&held)) {
                continue;
            }
            out.steps.insert(i);
            out.state |= step.state;
            out.bindings |= step.bindings;
            held.tables.extend(&step.changed);
            held.singles.extend(&step.singles_changed);
        }
        out
    }
}

/// Puts the subscribers of apps under test in `slots` (by codeunit id) app by app in dependency order, when the apps
/// that hold them depend on one another in a chain. They take the places the apps under test's subscribers had, so
/// every other slot keeps its place. Returned are the steps that run in another order than by codeunit id.
pub(crate) fn by_dependencies(lowered: &Lowered, engine: &al_vm::Engine, slots: &mut [(u32, Opens)]) -> Moves {
    // The places of the apps under test's subscribers, each with its app.
    let places: Vec<(usize, u32)> = (slots.iter().enumerate())
        .filter_map(|(i, (_, slot))| match *slot {
            Opens::Subscriber(o, _) if !lowered.dependency[o] => Some((i, lowered.program.objects[o].app)),
            _ => None,
        })
        .collect();
    let apps: BTreeSet<u32> = places.iter().map(|&(_, app)| app).collect();
    if apps.len() < 2 {
        return Moves::default();
    }
    // A subscriber of a dependency app between the places keeps its order against the apps under test only where nothing
    // moves across it: BC's order of a dependency app's subscribers against theirs is not measured (the places of the
    // apps under test are the ones the permutation spans), so main's order stays.
    let span = places.first().map_or(0, |p| p.0)..=places.last().map_or(0, |p| p.0);
    if slots[span]
        .iter()
        .any(|&(_, s)| matches!(s, Opens::Subscriber(o, _) if lowered.dependency[o]))
    {
        return Moves::default();
    }
    // The answer rests on the dependencies only: it is marked where an implied dependency decides it (`AppGraph::answer`).
    let Some(chain) = engine.events.apps.answer(|graph| {
        let depends = |a: u32, b: u32| graph.depends(a as usize, b as usize);
        let all: Vec<u32> = apps.iter().copied().collect();
        let related = all
            .iter()
            .all(|&a| all.iter().all(|&b| a == b || depends(a, b) || depends(b, a)));
        related.then(|| {
            let mut chain = all;
            chain.sort_by(|&a, &b| depends(a, b).cmp(&depends(b, a)));
            chain
        })
    }) else {
        return Moves::default();
    };
    let before: Vec<Opens> = slots.iter().map(|&(_, s)| s).collect();
    // Stable: the subscribers of one app stay in codeunit id order.
    let mut ordered = places.clone();
    ordered.sort_by_key(|&(_, app)| chain.iter().position(|&a| a == app));
    let taken: Vec<(u32, Opens)> = ordered.iter().map(|&(i, _)| slots[i]).collect();
    // Where each step of the order by codeunit id runs now.
    let mut now: Vec<usize> = (0..slots.len()).collect();
    for ((&(place, _), &(_, slot)), &(from, _)) in places.iter().zip(&taken).zip(&ordered) {
        slots[place] = (slots[place].0, slot);
        now[from] = place;
    }
    let mut moves = Moves::default();
    for (i, _) in before.iter().enumerate() {
        for j in i + 1..before.len() {
            if now[i] > now[j] {
                moves.crossed.push((now[j], now[i]));
            }
        }
    }
    moves
}
