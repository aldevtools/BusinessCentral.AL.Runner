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
    /// It read the whole store, or the last used row version, which every write to any table moves: every table counts as
    /// accessed.
    pub whole_store: bool,
    /// The SingleInstance codeunits (object index) whose globals it changed, and the ones it called into.
    pub singles_changed: BTreeSet<usize>,
    pub singles_touched: BTreeSet<usize>,
    /// It changed rows. Every row written draws from the session's one row version counter (al-vm `Session::
    /// next_row_version`), so the order of two steps that both write shows in the `SystemRowVersion` of their rows, also
    /// across two tables.
    pub rows: bool,
    /// It wrote the session's last error (al-vm `Session::last_error_written`), and it read it (`Ctx::last_error`).
    pub error_written: bool,
    pub error_read: bool,
    /// It changed state no reader is recorded for: the session language, WorkDate, the manual event bindings (every raise of
    /// an event reads them), a number sequence, isolated storage, `Random`, a session field the login image
    /// writes, the count of rollbacks. Any code reads those.
    pub state: bool,
}

impl Step {
    /// The order of the two can change what either did or left: one changes what the other accessed (the whole store counts
    /// as everything), one writes the last error the other reads or writes too, or both draw row versions.
    fn meets(&self, other: &Self) -> bool {
        let sees = |changed: &Self, seen: &Self| {
            (seen.whole_store && !changed.changed.is_empty())
                || !changed.changed.is_disjoint(&seen.accessed)
                || !changed.singles_changed.is_disjoint(&seen.singles_touched)
                || (changed.error_written && (seen.error_read || seen.error_written))
        };
        (self.rows && other.rows) || sees(self, other) || sees(other, self)
    }
}

/// The steps whose order the dependency order changed: the pairs of steps whose order it reversed, by their place in the
/// order the steps run (every step of an open, the two events one after the other). Every step is recorded while it runs once
/// a pair crossed ([`Moves::follows`]).
///
/// Why the sets of the one order that ran decide whether the order shows at all: two crossed steps A and B commute when
/// neither's accessed tables and called SingleInstance codeunits meet the other's changes. If B accessed nothing A changed, B
/// does the same in the order where it runs first (its reads see what they saw before, as A's changes are not among them),
/// and A then runs on what B left, which B's changes did not touch, as A accessed nothing B changed. So everything the two
/// leave is the same in either order, and the order by codeunit id is reached from the order that ran by swapping two
/// neighbors of a crossed pair at a time, each swap between two steps that commute. The session's last error is one more
/// such value: two steps commute on it unless one writes it and the other reads or writes it. A step that changed state no reader is
/// recorded for ([`Step::state`]), two steps that both draw row versions ([`Step::rows`]), and a step that is not a
/// subscriber (the raise of System Application's login, whose run may be a replay), count as a conflict: never silence.
///
/// Why they do not decide what a conflict can show: a step of a conflicting pair can do in the other order what it did not
/// do in this one (write another table, bind a subscriber a later step's event reaches), and no set recorded here holds that.
/// So one conflicting pair marks every test ([`Moves::conflict`]), and nothing lists what a conflict reaches.
#[derive(Default)]
pub(crate) struct Moves {
    /// Pairs of places, in run order, whose steps run in the other order than by codeunit id.
    crossed: Vec<(usize, usize)>,
    /// The places of steps that are not subscribers.
    unknown: BTreeSet<usize>,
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

    /// Whether the order of a crossed pair can show, given what each step did while it ran (`steps`, by place; a place
    /// without a step did nothing): then every test rests on the order.
    pub fn conflict(&self, steps: &[Step]) -> bool {
        let none = Step::default();
        let at = |i: usize| steps.get(i).unwrap_or(&none);
        let alone = |i: usize| self.unknown.contains(&i) || at(i).state;
        (self.crossed.iter()).any(|&(a, b)| alone(a) || alone(b) || at(a).meets(at(b)))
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
    for i in 0..slots.len() {
        for j in i + 1..slots.len() {
            if now[i] > now[j] {
                moves.crossed.push((now[j], now[i]));
            }
        }
    }
    moves
}
