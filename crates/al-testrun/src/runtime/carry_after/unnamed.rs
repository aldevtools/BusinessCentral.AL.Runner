//! Which tables of a carry hold rows that are not known ([`unknown_tables`]), and what a codeunit that did not run to its
//! end may have written beside the tables it names ([`Unnamed`]).
//!
//! The one rule: what is measured of such a codeunit only takes tables off the list, it never adds one. The list is the
//! tables of the carry (what the links changed, and what a partial one names). Without a measurement every table of it
//! counts as not known, and with one those the codeunit names or can have written. So a table that only the measured
//! reach names refuses no reader, unless a link changed it. [`unknown_tables`] picks from `Carried::tables`, which makes
//! the rule hold for every measured reach.
//!
//! The `Global Triggers` setup ask of a later partial codeunit is no reader: main has none, and its answer takes tables off.
//! It counts only when it read no table that BC's run of an earlier link can have written otherwise, in the carry or not
//! ([`not_for_the_ask`], `Carried::may_write`).

use super::super::run::Carried;
use std::collections::BTreeSet;

/// What the links of a carry that did not run as BC's run of them may have written: beside the tables they name
/// (`Carried::unnamed`), or in all (`Carried::may_write`).
#[derive(Debug, Clone, PartialEq)]
pub(crate) enum Unnamed {
    /// These tables and no other. Empty in `Carried::unnamed`: the named tables bound what was left.
    Only(BTreeSet<u32>),
    /// Any table: a part of a reach is not known or writes a table not known statically, such as through a RecordRef
    /// (`not_run_link::writes_unbounded`), or a discovery pass did not run to its end.
    Any,
}

impl Default for Unnamed {
    fn default() -> Self {
        Unnamed::Only(BTreeSet::new())
    }
}

impl Unnamed {
    /// [`Unnamed::Any`] when `any`, else nothing beside the named tables.
    pub(crate) fn any_if(any: bool) -> Self {
        if any { Unnamed::Any } else { Unnamed::default() }
    }

    /// `tables`, or any when there is no bound (`not_run_link::tables_changeable`).
    pub(crate) fn bounded_by(tables: Option<BTreeSet<u32>>) -> Self {
        tables.map_or(Unnamed::Any, Unnamed::Only)
    }

    /// Adds what another reach or the links before may have written.
    pub(crate) fn merge(&mut self, before: &Unnamed) {
        match (&mut *self, before) {
            (Unnamed::Only(own), Unnamed::Only(earlier)) => own.extend(earlier),
            (_, Unnamed::Any) => *self = Unnamed::Any,
            (Unnamed::Any, _) => {}
        }
    }
}

/// The tables of `carry` whose rows are not known: never one that is not in `Carried::tables`.
pub(super) fn unknown_tables(carry: &Carried) -> BTreeSet<u32> {
    let unknown = |t: &u32| match &carry.unnamed {
        Unnamed::Any => true,
        Unnamed::Only(written) => carry.unknown.contains(t) || written.contains(t),
    };
    carry.tables.iter().copied().filter(unknown).collect()
}

/// The tables the trigger setup ask of a codeunit after `carry` may not read (`run.rs` `Start::scratch`).
pub(super) fn not_for_the_ask(carry: &Carried) -> Unnamed {
    let mut tables = Unnamed::Only(unknown_tables(carry));
    tables.merge(&carry.may_write);
    tables
}

#[cfg(test)]
mod tests {
    use super::super::{Ran, follow};
    use super::*;

    fn sets() -> impl Iterator<Item = BTreeSet<u32>> + Clone {
        (0..8u32).map(|bits| (0..3).filter(|t| bits & (1 << t) != 0).collect())
    }

    fn carry(tables: &BTreeSet<u32>, unnamed: Unnamed) -> Carried {
        Carried {
            tables: tables.clone(),
            unfinished: Some("a test of it failed".into()),
            unnamed,
            ..Carried::nothing()
        }
    }

    /// A measured reach never adds a table to those that are not known without it, whatever it holds and whichever link
    /// of the chain it belongs to: over every carry of three tables after every other one. Runner bookkeeping, no AL
    /// semantic.
    #[test]
    fn a_measured_reach_only_takes_tables_off_those_not_known_without_it() {
        for (left, before) in sets().flat_map(|l| sets().map(move |b| (l.clone(), b))) {
            for (own, earlier) in sets().flat_map(|o| sets().map(move |e| (o.clone(), e))) {
                let unknown = |own: Unnamed, earlier: Unnamed| {
                    let mut c = carry(&left, own);
                    follow(&mut c, &carry(&before, earlier), Ran::Known);
                    unknown_tables(&c)
                };
                let (own, earlier) = (Unnamed::Only(own), Unnamed::Only(earlier));
                let measured = unknown(own.clone(), earlier.clone());
                for not_measured in [
                    unknown(Unnamed::Any, earlier.clone()),
                    unknown(own.clone(), Unnamed::Any),
                    unknown(Unnamed::Any, Unnamed::Any),
                ] {
                    assert_eq!(not_measured, &left | &before);
                    assert!(
                        measured.is_subset(&not_measured),
                        "{left:?} {before:?} {own:?} {earlier:?}"
                    );
                }
            }
        }
    }

    /// A table the measured reach can have written is not known once any link changed it, a later one included.
    #[test]
    fn a_table_a_measured_reach_can_write_is_not_known_when_a_link_changed_it() {
        let (own, other) = (BTreeSet::from([1]), BTreeSet::from([1, 2]));
        let partial = || carry(&BTreeSet::new(), Unnamed::Only(own.clone()));
        let mut whole = carry(&other, Unnamed::default());
        follow(&mut whole, &partial(), Ran::Known);
        assert_eq!(unknown_tables(&whole), own);
        let mut after = partial();
        follow(&mut after, &carry(&other, Unnamed::default()), Ran::Known);
        assert_eq!(unknown_tables(&after), own);
        assert!(unknown_tables(&partial()).is_empty());
    }

    /// After a discovery pass that did not run to its end the ask may read no table, whatever ran between. No AL case shows
    /// it: an OnRun's writes after the pass are taken back, so no later link writes a table the pass left known.
    #[test]
    fn after_a_discovery_pass_that_did_not_end_the_ask_may_read_no_table() {
        let mut whole = carry(&BTreeSet::from([1]), Unnamed::default());
        assert_eq!(not_for_the_ask(&whole), Unnamed::Only(BTreeSet::new()));
        follow(
            &mut whole,
            &super::super::super::discovery::not_known("a panic"),
            Ran::Known,
        );
        assert_eq!(not_for_the_ask(&whole), Unnamed::Any);
    }
}
