//! A codeunit that comes after a carry-chain member: what it watches, when what it found is refused, and where it
//! starts again. One owner for the walk (`chain_walk.rs`) and the re-run after the parallel part (`corpus.rs`).
//!
//! A later codeunit sees what a codeunit under Disabled isolation committed (QuCommitIsolation.al:711-760
//! QU_D11_NextCodeunitSees, corpus:"LT RQ Disabled B" RQ_D11_NextCodeunitSees). What a member left when a test of it
//! did not pass or was not run, or when it changed isolated storage or a number sequence, is not known or not followed
//! (`run.rs` `carry_disabled`, [`Carried::unfinished`], [`Carried::storage_why`]): a later codeunit that reads it is
//! refused. It reads a table whose rows are not known when its run read or wrote it (`Scratch::leak_hits`,
//! [`Carried::unknown`]), and number sequences and isolated storage when its run made a NumberSequence or IsolatedStorage
//! call ([`After::read_storage`]). What a member left after a test of it ran after a refused step is not BC's
//! ([`Carried::after_refused`]): a later codeunit that reads it runs flagged (ADR-083 decision 7, `After::mark`).
//!
//! A codeunit that comes after a carry-chain member, one rule for the walk (`chain_walk.rs`) and the re-run after the
//! parallel part (`corpus.rs`): `After` (whether a run read what the carry left, `read`; the refusal when that is not
//! known or not followed, `refusal`, and for a codeunit outside the chain `outside_refusal`, with handlers after a hub
//! member, `handlers_unpinned`), `leak` (the tables to watch, `Unit::leak`), `has_handlers`, and `place_unpinned`: the
//! refusal text of a runner 130450 codeunit of the `--strict-order` walk that read what a hub-leg writer of unknown
//! place left, naming that writer (`strict_walk.rs` `Unpinned`, `HubLeft`). Entry points: `After::new`,
//! `place_unpinned`.

use super::run::Carried;
use super::*;
use std::collections::BTreeSet;

/// The tables a carry left rows in, for `Unit::leak`.
pub(super) type Leak = Option<Arc<BTreeSet<u32>>>;

/// A codeunit that comes after the chain member that left a carry (with what the members before it left): what of the
/// carry its run looks at and why that can be refused.
pub(super) struct After<'c> {
    /// The stores the carry changed, number sequences and isolated storage apart: a run that made a call of one of these
    /// kinds counts as reading what the carry left ([`After::read_storage`]). The two stores are separate in the runner and
    /// a call reads only its own, so a run of the other kind reads nothing of the carry (`al_vm::StorageKinds`).
    storage: al_vm::StorageKinds,
    /// A discovery pass that did not run to its end left the carry, and the codeunit's static reach can touch number
    /// sequences or isolated storage (`Carried::storage_by_reach`): it counts as reading them whatever its run called.
    storage_by_reach: bool,
    /// The tables of the carry whose rows are not known (`Carried::unknown`; all of them when it is unbounded,
    /// `Carried::unbounded`).
    unknown: &'c BTreeSet<u32>,
    storage_why: Option<String>,
    unfinished: Option<String>,
    after_refused: Option<super::after_refused::Step>,
    /// A codeunit outside the chain with handlers after a member on the TestRunnerHub ([`handlers_unpinned`]).
    handlers: Option<String>,
}

impl<'c> After<'c> {
    /// Codeunit `oi` after `carry`, which a member of hub leg `leg` left.
    pub(super) fn new(engine: &Arc<al_vm::Engine>, lowered: &Lowered, carry: &'c Carried, oi: usize, leg: u8) -> Self {
        After {
            storage: carry.storage,
            storage_by_reach: carry.storage_by_reach && super::discovery::reach_reads_storage(engine, lowered, oi),
            unknown: if carry.unbounded { &carry.tables } else { &carry.unknown },
            storage_why: carry.storage_why.clone(),
            unfinished: carry.unfinished.clone(),
            after_refused: carry.after_refused.clone(),
            handlers: handlers_unpinned(lowered, oi, leg),
        }
    }

    /// Whether run `r` read the storage or numbers the carry changed: its OnRun, tests or their handlers made a
    /// NumberSequence or IsolatedStorage call of a kind the carry changed (`Scratch::storage_calls`), the only calls that read what a number sequence
    /// or isolated storage holds (al-vm `Session::storage_calls`). The other runner steps are left out, as main's static
    /// reach left them out.
    pub(super) fn read_storage(&self, r: &UnitResult) -> bool {
        !self.storage.is_empty()
            && (self.storage_by_reach
                || r.result
                    .as_ref()
                    .is_ok_and(|done| self.storage.intersects(done.5.storage_calls)))
    }

    /// Whether run `r` read what the carry left: a table it left rows in, or the storage it changed.
    pub(super) fn read(&self, r: &UnitResult) -> bool {
        self.read_storage(r) || r.result.as_ref().is_ok_and(|done| !done.5.leak_hits.is_empty())
    }

    /// Why what run `r` of a chain member found is refused: the storage the carry changed is not followed (when the run
    /// read it), or what the carry left is not known (when the run read that storage or a table whose rows are not
    /// known).
    pub(super) fn refusal(&self, r: &UnitResult) -> Option<&String> {
        if self.read_storage(r) {
            return self.storage_why.as_ref().or(self.unfinished.as_ref());
        }
        let read_unknown = r
            .result
            .as_ref()
            .is_ok_and(|done| done.5.leak_hits.iter().any(|t| self.unknown.contains(t)));
        if read_unknown { self.unfinished.as_ref() } else { None }
    }

    /// Marks the tests of run `r` when it read what the carry left ([`After::read`]) and a test of a member ran after a
    /// refused step (ADR-083): each runs flagged with that step. Call it for a run that is not refused.
    pub(super) fn mark(&self, r: &mut UnitResult) {
        if self.read(r) {
            self.mark_read(r);
        }
    }

    /// [`After::mark`] for run `r` of a codeunit an earlier run of which read what the carry left: the run again from
    /// the carry (`corpus.rs`) watches no table, so its own `read` is not known.
    pub(super) fn mark_read(&self, r: &mut UnitResult) {
        if let Some(step) = &self.after_refused {
            super::after_refused::mark_unit(r, step);
        }
    }

    /// [`After::refusal`] for a codeunit outside the chain whose run `r` read what the carry left; such a codeunit with
    /// handlers is refused after a hub member too ([`handlers_unpinned`]).
    pub(super) fn outside_refusal(&self, r: &UnitResult) -> Option<&String> {
        self.refusal(r).or(self.handlers.as_ref())
    }
}

/// What a link that left `left` carries on to the later links after `before`, what the links before it in its suite
/// left. `known_run`: it ran to a result and read nothing `before` left unknown ([`After::refusal`]). What it changed
/// after links whose rows are not known (`Carried::unfinished`) is not known either, unless it is a known run; what the
/// links before them left stays known (`Carried::unknown`). An unbounded carry stays unbounded (`Carried::unbounded`):
/// every table it names counts as not known ([`After::new`]).
pub(super) fn follow(left: &mut Carried, before: &Carried, known_run: bool) {
    if before.unfinished.is_some() && !known_run {
        left.unknown.extend(left.tables.iter().copied());
    }
    left.unknown.extend(before.unknown.iter().copied());
    left.tables.extend(before.tables.iter().copied());
    left.unbounded |= before.unbounded;
    left.unfinished = left.unfinished.take().or_else(|| before.unfinished.clone());
    left.after_refused = left.after_refused.take().or_else(|| before.after_refused.clone());
    left.storage_why = left.storage_why.take().or_else(|| before.storage_why.clone());
    // After the merge: a partial link anywhere in the chain, the earlier one included, widens what the chain changed.
    let partial = left.unfinished.is_some() || left.after_refused.is_some();
    left.storage = widen_if_partial(partial, left.storage | before.storage);
    left.storage_by_reach |= before.storage_by_reach;
    if left.baseline.is_none() {
        left.baseline = before.baseline.clone();
    }
}

/// The kinds of storage a link carries on: a link that did not run to its end (`Carried::unfinished`) or that ran after a
/// refused step (`Carried::after_refused`) may have made other store writes than BC's, as for its tables (`run.rs`
/// `carry_disabled`), so when any kind is changed (by it or by the links before it) a later reader of either store
/// is refused, as on main (`StorageKinds::ALL`).
pub(super) fn widen_if_partial(partial: bool, kinds: al_vm::StorageKinds) -> al_vm::StorageKinds {
    if partial && !kinds.is_empty() {
        al_vm::StorageKinds::ALL
    } else {
        kinds
    }
}

/// The tables `carry` left rows in, for `Unit::leak`: a run notes in `leak_hits` the ones it reads.
pub(super) fn leak(carry: Option<&Carried>) -> Leak {
    carry.map(|c| Arc::new(c.tables.clone()))
}

/// Why a codeunit outside the chain with handlers is refused after a member on the TestRunnerHub (`leg` 0): BC's CI
/// runs a codeunit with handlers through another runner than the TestRunnerHub (the file header of corpus:"LT QU Codeunit A"), so whether
/// it runs before or after the member is not pinned.
fn handlers_unpinned(lowered: &Lowered, oi: usize, leg: u8) -> Option<String> {
    (leg == 0 && has_handlers(lowered, oi)).then(|| HANDLERS_UNPINNED.to_string())
}

const HANDLERS_UNPINNED: &str = "an earlier codeunit with RequiredTestIsolation = Disabled wrote a table this test reads, \
     and whether BC runs this codeunit, which has handlers, before or after it is not pinned";

/// Whether codeunit `oi` has a method with handler functions: BC's CI runs it under runner 130450, not on the
/// TestRunnerHub (the file header of corpus:"LT QU Codeunit A").
pub(super) fn has_handlers(lowered: &Lowered, oi: usize) -> bool {
    lowered.program.objects[oi].routines.iter().any(|r| {
        r.attributes
            .iter()
            .any(|a| a.name.eq_ignore_ascii_case("HandlerFunctions"))
    })
}

/// The sequential strict walk (`strict_walk.rs` `Unpinned`): codeunit `oi` runs under runner 130450, hub-leg codeunit
/// `writer` left rows in a table its run read, and whether BC runs `oi` before or after `writer` is not pinned (corpus
/// issue #1559).
pub(super) fn place_unpinned(lowered: &Lowered, oi: usize, writer: usize) -> String {
    let name = &lowered.program.objects[writer].name;
    if has_handlers(lowered, oi) {
        format!(
            "\"{name}\", a codeunit on the TestRunnerHub, wrote a table this test reads, and whether BC runs this codeunit, \
             which has handlers, before or after it is not pinned"
        )
    } else {
        format!(
            "\"{name}\", a codeunit on the TestRunnerHub that comes after this codeunit in its suite, wrote a table this test \
             reads, and whether BC runs this codeunit before or after it is not pinned"
        )
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use al_vm::{StorageKind, StorageKinds};

    const SRC: &str = r#"
        table 50100 T { fields { field(1; K; Integer) { } } keys { key(PK; K) { } } }
        codeunit 50101 NamesASequence { Subtype = Test; [Test] procedure A() var Calls: Boolean; begin if Calls then if NumberSequence.Exists('S') then; end; }
        codeunit 50102 ReadsATable { Subtype = Test; [Test] procedure B() var R: Record T; begin if R.Get(1) then; end; }
        codeunit 50103 Nothing { Subtype = Test; [Test] procedure C() begin end; }"#;

    fn compiled() -> (Arc<al_vm::Engine>, Lowered) {
        let l = al_sema::lower::compile(
            vec![al_sema::workspace::AppSource {
                id: "a".into(),
                name: "a".into(),
                dependencies: vec![],
                files: vec![("f.al".into(), SRC.into())],
            }],
            &Default::default(),
        )
        .1;
        (al_vm::Engine::new(l.program.clone(), Vec::new()), l)
    }

    fn oi(l: &Lowered, name: &str) -> usize {
        l.program.objects.heads().iter().position(|o| o.name == name).unwrap()
    }

    /// A finished run of codeunit `oi` that made a call of the kinds `storage_calls` and read `read` among the tables
    /// a carry left.
    fn run(oi: usize, storage_calls: StorageKinds, read: Option<u32>) -> UnitResult {
        let mut s = Scratch::new(crate::host::RunClock::At(0));
        s.storage_calls = storage_calls;
        s.leak_hits.extend(read);
        UnitResult {
            si: 0,
            oi,
            id: 0,
            result: Ok((Vec::new(), Vec::new(), Vec::new(), Vec::new(), Vec::new(), s)),
            took: Default::default(),
            sidecar_start: Default::default(),
        }
    }

    /// A discovery pass that did not run to its end (`discovery::not_known`) keeps main's answer: a later codeunit is
    /// refused exactly when its static reach can touch number sequences or isolated storage, whatever its run called or
    /// read (main: `corpus.rs` `reaches_session_storage`, deleted by al-runner issue 9980 for every other carry).
    #[test]
    fn after_a_discovery_pass_that_did_not_end_the_refusal_is_mains_static_reach() {
        let (engine, l) = compiled();
        let carry = super::super::discovery::not_known("a panic");
        let table = oi(&l, "T") as u32;
        let refused = |name: &str, called: bool, read: bool| {
            let o = oi(&l, name);
            let calls = if called { StorageKinds::ALL } else { StorageKinds::NONE };
            After::new(&engine, &l, &carry, o, 1)
                .refusal(&run(o, calls, read.then_some(table)))
                .is_some()
        };
        // Main refused it (its reach names a sequence): refused also when its run made no call.
        assert!(refused("NamesASequence", false, false));
        // Main ran these (no storage in their reach): they run, also when they read a table.
        assert!(!refused("ReadsATable", false, true));
        assert!(!refused("Nothing", false, false));
    }

    /// After a discovery pass that did not run to its end, what it left is not bounded by any table (`not_known`,
    /// `Carried::unbounded`): a link that ran after it and read nothing of it still wrote from a state that is not
    /// known, so a later codeunit that reads what that link wrote is refused, as on main (review of al-runner PR 10241,
    /// finding H1). One that reads a table no link wrote runs.
    #[test]
    fn after_a_discovery_pass_that_did_not_end_what_a_known_run_wrote_is_not_known() {
        let (engine, l) = compiled();
        let table = oi(&l, "T") as u32;
        let mut left = Carried::nothing();
        left.tables.insert(table);
        follow(&mut left, &super::super::discovery::not_known("a panic"), true);
        let reader = oi(&l, "ReadsATable");
        let after = After::new(&engine, &l, &left, reader, 1);
        assert!(after.refusal(&run(reader, StorageKinds::NONE, Some(table))).is_some());
        assert!(after.refusal(&run(reader, StorageKinds::NONE, None)).is_none());
    }

    /// The carry changed one store: a later codeunit is refused only for a call of that kind. A carry of number sequences
    /// only (corpus SeqCompanyBoundaryFunction.al:4508 "SQFI Setup F P", which creates sequences and commits) does not
    /// refuse a codeunit that only calls IsolatedStorage, and the other way round; a carry of both refuses either. Runner
    /// bookkeeping of two separate stores (`al_vm::StorageKinds`), no AL semantic.
    #[test]
    fn a_carry_of_one_store_refuses_only_a_call_of_that_store() {
        let (engine, l) = compiled();
        let o = oi(&l, "Nothing");
        let (seq, iso) = (StorageKind::Sequences, StorageKind::IsolatedStorage);
        let refused = |changed: StorageKinds, called: StorageKinds| {
            let mut carry = Carried::nothing();
            carry.storage = changed;
            carry.storage_why = Some("why".into());
            After::new(&engine, &l, &carry, o, 1)
                .refusal(&run(o, called, None))
                .is_some()
        };
        let (only_seq, only_iso) = (StorageKinds::only(seq), StorageKinds::only(iso));
        assert!(!refused(only_seq, only_iso), "sequence carry, IsolatedStorage-only run");
        assert!(refused(only_seq, only_seq), "sequence carry, NumberSequence run");
        assert!(
            refused(only_seq, StorageKinds::ALL),
            "sequence carry, run of both kinds"
        );
        assert!(
            !refused(only_iso, only_seq),
            "isolated storage carry, NumberSequence-only run"
        );
        assert!(
            refused(only_iso, only_iso),
            "isolated storage carry, IsolatedStorage run"
        );
        assert!(
            refused(StorageKinds::ALL, only_iso),
            "carry of both, IsolatedStorage run"
        );
        assert!(
            refused(StorageKinds::ALL, only_seq),
            "carry of both, NumberSequence run"
        );
        assert!(!refused(StorageKinds::ALL, StorageKinds::NONE), "no call at all");
        assert!(!refused(StorageKinds::NONE, StorageKinds::ALL), "nothing changed");
    }

    /// `follow` keeps the kinds of the links before: two links that changed one store each carry both.
    #[test]
    fn follow_unites_the_stores_of_the_links() {
        let mut left = Carried::nothing();
        left.storage = StorageKinds::only(StorageKind::Sequences);
        let mut before = Carried::nothing();
        before.storage = StorageKinds::only(StorageKind::IsolatedStorage);
        follow(&mut left, &before, true);
        assert_eq!(left.storage, StorageKinds::ALL);
    }

    /// A link that did not run to its end, or ran after a refused step, may have made other store writes than BC's: what
    /// it changed (alone or with the links before it) counts as both kinds, so a later reader of either store is refused
    /// as on main (review of al-runner PR 10707, HIGH 1 and MED 1). A link that ran clean keeps its kind.
    #[test]
    fn a_link_that_may_have_made_other_writes_than_bc_carries_both_stores() {
        let (seq, iso) = (StorageKind::Sequences, StorageKind::IsolatedStorage);
        let (only_seq, only_iso) = (StorageKinds::only(seq), StorageKinds::only(iso));
        assert_eq!(widen_if_partial(true, only_seq), StorageKinds::ALL);
        assert_eq!(widen_if_partial(true, StorageKinds::NONE), StorageKinds::NONE);
        assert_eq!(widen_if_partial(false, only_seq), only_seq);
        // Across two links: the second stopped before its IsolatedStorage.Set and has an empty diff of its own.
        let mut before = Carried::nothing();
        before.storage = only_seq;
        let mut stopped = Carried::nothing();
        stopped.unfinished = Some("stopped".into());
        follow(&mut stopped, &before, false);
        assert_eq!(stopped.storage, StorageKinds::ALL);
        let mut after_refused = Carried::nothing();
        after_refused.after_refused = Some(super::super::after_refused::Step::new("refused install code", "why"));
        before.storage = only_iso;
        follow(&mut after_refused, &before, true);
        assert_eq!(after_refused.storage, StorageKinds::ALL);
        // A clean link after a clean link keeps the united kinds; a partial link with nothing before it changed nothing.
        let mut clean = Carried::nothing();
        follow(&mut clean, &before, true);
        assert_eq!(clean.storage, only_iso);
        let mut empty = Carried::nothing();
        empty.unfinished = Some("stopped".into());
        follow(&mut empty, &Carried::nothing(), false);
        assert_eq!(empty.storage, StorageKinds::NONE);
        // The partial link first, a clean link after it (round 2 HIGH 1): the first link's diff is empty, the second changes
        // one store, a later reader of the other store may not be served.
        let mut stopped_first = Carried::nothing();
        stopped_first.unfinished = Some("stopped".into());
        let mut clean_after = Carried::nothing();
        clean_after.storage = only_seq;
        follow(&mut clean_after, &stopped_first, true);
        assert_eq!(clean_after.storage, StorageKinds::ALL);
        let mut refused_first = Carried::nothing();
        refused_first.after_refused = Some(super::super::after_refused::Step::new("refused install code", "why"));
        let mut clean_after = Carried::nothing();
        clean_after.storage = only_iso;
        follow(&mut clean_after, &refused_first, true);
        assert_eq!(clean_after.storage, StorageKinds::ALL);
    }
}
