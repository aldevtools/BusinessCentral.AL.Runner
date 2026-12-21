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

use crate::install::{Closure, Opens, closure};
use al_sema::lower::Lowered;
use std::collections::{BTreeMap, BTreeSet};

/// A subscriber: object and routine.
pub(crate) type Key = (usize, usize);

/// What a step can touch, from its static reach, the subscribers it can set off included
/// ([`crate::runtime::subscribers_reached_from`], the one owner of that reach): the tables it can change and the ones it can
/// read, and the SingleInstance codeunits it reaches. `opaque`: some routine of the reach holds a value whose reach this
/// cannot name (a Variant, an Interface, a RecordRef, FieldRef or KeyRef), so what it reads is not known.
struct Footprint {
    changes: BTreeSet<u32>,
    reads: BTreeSet<u32>,
    singles: BTreeSet<usize>,
    opaque: bool,
}

/// What a step did while it ran, as far as the run followed it (a trigger or a subscriber its writes raised is not in the
/// static reach): the tables it changed and the SingleInstance codeunits whose globals it changed.
#[derive(Clone, Copy)]
pub(crate) struct Ran<'a> {
    pub tables: &'a BTreeSet<u32>,
    pub singles: &'a BTreeSet<usize>,
}

/// Whether a routine holds a value through which its reach cannot be named statically (recurring-findings item 12: such a
/// reach counts as a conflict).
fn holds_unknown_reach(lowered: &Lowered, (o, r): Key) -> bool {
    use al_builtins::library_kind::LibraryKind;
    use al_builtins::value::RtType;
    let obj = &lowered.program.objects[o];
    let rt = &obj.routines[r];
    (rt.locals.iter().chain(&obj.globals).map(|s| &s.ty).chain(&rt.ret)).any(|ty| {
        matches!(
            ty,
            RtType::Variant
                | RtType::Interface(_)
                | RtType::Library(LibraryKind::RecordRef | LibraryKind::FieldRef | LibraryKind::KeyRef)
        )
    })
}

impl Footprint {
    fn of(lowered: &Lowered, engine: &al_vm::Engine, root: Key) -> Self {
        let reach = std::iter::once(root).chain(crate::runtime::subscribers_reached_from(engine, lowered, &[root]));
        let mut out = Self {
            changes: BTreeSet::new(),
            reads: BTreeSet::new(),
            singles: BTreeSet::new(),
            opaque: false,
        };
        for (o, r) in reach {
            let Closure {
                read,
                singles,
                routines,
                ..
            } = closure(lowered, o, r);
            out.changes
                .extend(crate::baseline::tables_changed_or_loaded(lowered, o, r));
            out.reads.extend(read);
            out.singles.extend(singles);
            out.opaque |= routines.into_iter().any(|k| holds_unknown_reach(lowered, k));
        }
        out
    }

    /// One writes what the other reads or writes, or they reach one SingleInstance codeunit (or change the globals of one
    /// each, as the run saw), or the reach of one is not known: their order can change what either leaves.
    fn conflicts(&self, a: Ran, other: &Self, b: Ran) -> bool {
        let writes = |f: &Self, w: Ran| f.changes.union(w.tables).copied().collect::<BTreeSet<u32>>();
        let (aw, bw) = (writes(self, a), writes(other, b));
        let touches = |f: &Self, w: &BTreeSet<u32>| f.reads.union(w).copied().collect::<BTreeSet<u32>>();
        let singles = |f: &Self, w: Ran| f.singles.union(w.singles).copied().collect::<BTreeSet<usize>>();
        self.opaque
            || other.opaque
            || !aw.is_disjoint(&touches(other, &bw))
            || !bw.is_disjoint(&touches(self, &aw))
            || !singles(self, a).is_disjoint(&singles(other, b))
    }
}

/// The steps whose order the dependency order changed: the pairs of steps whose order it reversed. Every step of such a
/// pair is followed, also one that kept its place (a step crossed by two that moved still saw the order change).
#[derive(Default)]
pub(crate) struct Moves {
    /// Pairs of steps that run in the other order than by codeunit id; `None`: a step that is not a subscriber (the raise of
    /// System Application's login), whose reach is not known.
    crossed: Vec<(Option<Key>, Option<Key>)>,
    footprints: BTreeMap<Key, Footprint>,
}

impl Moves {
    /// Adds the moves of another event's steps.
    pub fn absorb(&mut self, other: Moves) {
        self.crossed.extend(other.crossed);
        self.footprints.extend(other.footprints);
    }

    /// The run of step `key` is followed ([`crate::company_open_marks::Followed`]).
    pub fn follows(&self, key: Key) -> bool {
        self.footprints.contains_key(&key)
    }

    /// The steps of a crossed pair whose order can matter, given what each did while it ran (`wrote`; a step that was not
    /// followed did nothing). A pair with a step that is not a subscriber, or whose reach is not known, counts.
    pub fn conflicting<'a>(&self, wrote: impl Fn(Key) -> Option<Ran<'a>>) -> BTreeSet<Key> {
        let (no_tables, no_singles) = (BTreeSet::new(), BTreeSet::new());
        let none = Ran {
            tables: &no_tables,
            singles: &no_singles,
        };
        let mut out = BTreeSet::new();
        for pair in &self.crossed {
            let (a, b) = match pair {
                (Some(a), Some(b)) => (a, b),
                (a, b) => {
                    out.extend(a.iter().chain(b));
                    continue;
                }
            };
            let (fa, fb) = (&self.footprints[a], &self.footprints[b]);
            if fa.conflicts(wrote(*a).unwrap_or(none), fb, wrote(*b).unwrap_or(none)) {
                out.extend([*a, *b]);
            }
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
    let key = |s: Opens| match s {
        Opens::Subscriber(o, r) => Some((o, r)),
        _ => None,
    };
    let mut moves = Moves::default();
    for (i, &a) in before.iter().enumerate() {
        for (j, &b) in before.iter().enumerate().skip(i + 1) {
            if now[i] > now[j] {
                moves.crossed.push((key(a), key(b)));
            }
        }
    }
    for k in moves.crossed.iter().flat_map(|&(a, b)| [a, b]).flatten() {
        moves
            .footprints
            .entry(k)
            .or_insert_with(|| Footprint::of(lowered, engine, k));
    }
    moves
}
