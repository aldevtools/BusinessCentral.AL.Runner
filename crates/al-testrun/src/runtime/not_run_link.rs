//! What a chain codeunit that was not run as a whole leaves for the later codeunits (`chain_walk.rs`): a codeunit refused
//! before it started (`Link::Refused`), or one that stopped before its tests ran (refused at the company open or the
//! login, in or before its OnRun trigger, a failed OnRun). BC ran it, so what it left there is not known; a later
//! codeunit that can read what it can leave is not run, and every other one runs as if it had left nothing.
//!
//! What it can leave is what the run path would carry had it run (`run.rs`, `numbers_taken.rs`):
//!
//! - Its OnRun trigger's writes, under every isolation: runner 130450 runs OnRun outside the codeunit isolation
//!   (corpus:"LT RQ Codeunit B"/RQ_C11_NextCodeunitSees, the `#else` branches the BC 27 legs run), and Disabled carries
//!   it with the rest. So do the isolated storage and number sequences its reach changes (corpus:"LT Y35 B1 Reads OnRun"/C301_B1_OnRunCommittedStorage,
//!   corpus:"LT Y35 B1 Reads OnRun"/C301_B1_OnRunSequences).
//! - Under Disabled isolation its tests' writes too (QuCommitIsolation.al:695-718), and the session state they change.
//! - Under Codeunit isolation (runner 130450) not its tests' rows, which are rolled back with the codeunit
//!   (corpus:"LT RQ Function A"), but the numbers they took from an older number sequence (the file header of corpus:"LT Y35 A0 Prepare",
//!   C302_B2_TestWritesStorage corpus:"LT Y35 B2 Reads Test"/C302_B2_TestWritesStorage), counted through the tests' own calls: a later codeunit that reaches number
//!   sequences or isolated storage is not run.
//! - Not what the session wrote when it opened the company (the Company Triggers subscribers of the apps under test and
//!   the login, `install::test_session_company_open`, `login.rs`): the run path commits it before it starts counting
//!   what the codeunit leaves, and every later codeunit's session opens the company on its own. So a codeunit refused
//!   inside Microsoft's login code (the BC 27.5 corpus run of corpus:"LGN Login Checklist Tests", al-runner issue 7343) holds
//!   back nothing for its login. (Counting what the login subscribers write through their own calls, Guided
//!   Experience, Translation and more, held back about 2,100 BC 27.5 corpus cases that pass on BC.)
//!
//! The writes are those of the routine's static reach. Where that reach is not fully known or writes a table not known
//! statically, every table the routine and its calls name counts as well; its session state counts only through what it
//! is known to change, as for the chain's members (`chain.rs` `onrun_writes`). A codeunit that can leave nothing of
//! these leaves the state it was given.
//!
//! The static reach of a write includes the subscribers of the `Global Triggers` database events. BC raises them when
//! `GetDatabaseTableTriggerSetup` enabled them for the table (record/TestTriggerDispatchOrder.al:125-165), and not
//! when it did not (events/W4GlobalTriggers.al:322-349; al-vm `globaltriggers.rs`). So for a codeunit that ran
//! ([`note_stopped`]), the writes are those of its own reach without those subscribers when a scratch session, started
//! from the codeunit's start state as its session was, answers for each of them that the write raises no `Global
//! Triggers` event, and that answer is the one BC's write would get: the ask changed no row, hit no assumption, read or
//! wrote none of these tables and none a test of the run session is watched for (the login's and the Company Triggers
//! subscribers' tables, those of install code that could not run), took no answer again made from one of them, read or
//! wrote no marked SingleInstance state, wrote no global of an object that is not SingleInstance (al-vm
//! `write_raises_no_global_event`, which accepts the SingleInstance caches the ask fills in the dropped session) and
//! made no NumberSequence or IsolatedStorage call; the own reach is known ([`own_reach_known`]: it writes no table not
//! known statically, no global the ask can read and no session state other than number sequences and isolated
//! storage); the run changed no table outside it but the Test Runner's rows al-runner writes for its runner. Any other
//! shape, a codeunit that ran in part (`run.rs` `carry_disabled`) and one refused before it started (no session) keep the
//! full reach.
//! What the company opens of the sessions of a codeunit that was not run, ran in part or had an open undone can have
//! changed counts only where the chain holds the readers back for another codeunit ([`OpenGuard`], `Carried::changeable`);
//! the other readers keep their answer. What a codeunit that ran in part and can start a session names counts too when a
//! company open can change it ([`open_changes`]). What only the open names keeps main's answer (issue 12163).
//!
//! A link whose reach may write a table it does not name leaves a carry those tables do not bound
//! ([`CanLeave::unbounded`], `Carried::unbounded`).
//!
//! What a chain codeunit that was not run as a whole leaves for the later codeunits (`not_run_link`):
//! its OnRun's writes, under Disabled its tests' writes, under runner 130450 the numbers its tests
//! took through their own calls (tests and their handler functions, `handlers::unit_roots`), not what
//! its session wrote when it opened the company (the login); a codeunit that can leave none of these
//! leaves the state it was given. Entry points: `not_run_link`, `note_stopped`.

use super::blocked::tables_touched;
use super::run::Carried;
use super::written::{
    ReachFacts, ReachIndex, call_reach_facts, reach_facts, reach_with_related_rows, state,
    union_reach_facts_without_database_events,
};
use al_builtins::assumptions::{HitBits, add_hit_bits, take_hit_bits};
use al_sema::lower::Lowered;
use al_vm::{StorageKind, StorageKinds};
use std::cell::RefCell;
use std::collections::BTreeSet;
use std::sync::Arc;

thread_local! {
    /// What the last run link left without its database events ([`note_stopped`]). The chain walk sets it to
    /// `Some(None)` before a run link and takes it after (`chain_walk.rs`); `None`: no chain walk asks.
    pub(crate) static STOPPED: RefCell<Option<Option<StoppedSession>>> = const { RefCell::new(None) };
}

/// What a chain codeunit that left nothing known (`Carried`) wrote, measured at its end ([`note_stopped`]).
#[derive(Debug)]
pub(crate) struct StoppedSession {
    /// The roots it was measured for ([`link_roots`]).
    onrun_only: bool,
    /// The tables its own reach writes, none of whose writes raises a `Global Triggers` event.
    writes: BTreeSet<u32>,
    /// The stores its own reach changes, isolated storage and number sequences apart.
    storage: StorageKinds,
}

/// The routines whose writes chain codeunit `oi` leaves: its OnRun trigger when `onrun_only`, else its tests and the
/// handler functions they name too.
fn link_roots(lowered: &Lowered, oi: usize, onrun_only: bool) -> Vec<(usize, usize)> {
    match onrun_only {
        true => (lowered.program.objects[oi].routines.iter())
            .position(|r| r.is_trigger && r.name.eq_ignore_ascii_case("OnRun"))
            .map(|r| (oi, r))
            .into_iter()
            .collect(),
        false => super::handlers::unit_roots(lowered, oi, true),
    }
}

/// Isolated storage and number sequences: what a codeunit leaves there counts as `Carried::everything`, and they are the
/// session state other than the database that an own reach may change and still be measured by the scratch ask (what
/// the ask reads of them is seen by its storage calls, [`asks_all_off`]).
const STORAGE: u16 = state::ISOLATED_STORAGE | state::NUMBER_SEQUENCE;

/// The stores the known part of reach `f` changes.
fn storage_changed(f: &ReachFacts) -> StorageKinds {
    storage_of(f.state_writes)
}

/// The stores among the session state `bits`.
fn storage_of(bits: u16) -> StorageKinds {
    let mut kinds = StorageKinds::NONE;
    if bits & state::ISOLATED_STORAGE != 0 {
        kinds = kinds.with(StorageKind::IsolatedStorage);
    }
    if bits & state::NUMBER_SEQUENCE != 0 {
        kinds = kinds.with(StorageKind::Sequences);
    }
    kinds
}

/// What the company open of a started session can change on BC: the reach, with the database events, of every automatic
/// Company Triggers and `OnAfterLogin` subscriber, Microsoft's own too. Made once per engine.
struct OpenChanges {
    /// The tables; `None` when it may write one that its reach does not name.
    tables: Option<BTreeSet<u32>>,
    /// The stores, as bits of [`state`].
    storage: u16,
}

/// The tables that count as changed only when two links of a chain meet in them: one names the table and has no complete
/// result, but can not have changed it ([`tables_changeable`]), and the company open of a session that the other, a link
/// that was not run, can start can have changed it ([`OpenChanges`]). BC's run of that link may have started a session that the
/// run here did not, or whose open it undid. What only one of the two holds stays known.
#[derive(Debug, Clone, Default)]
pub(crate) struct OpenGuard {
    /// The tables the links without a complete result name.
    pub named: BTreeSet<u32>,
    /// Those of `named` whose rows would not be known (as `Carried::unknown`), not only flagged.
    pub unknown: BTreeSet<u32>,
    /// What the opens can have changed.
    opened: BTreeSet<u32>,
    /// They can have changed any table.
    any_opened: bool,
}

impl OpenGuard {
    /// Carries on what the links before left. `not_known`: nor are the rows of what this link names.
    pub(super) fn follow(&mut self, before: &OpenGuard, not_known: bool) {
        if not_known {
            self.unknown.extend(&self.named);
        }
        self.named.extend(&before.named);
        self.unknown.extend(&before.unknown);
        self.opened.extend(&before.opened);
        self.any_opened |= before.any_opened;
    }

    /// Those of `tables` that an open can have changed.
    pub(super) fn met<'a>(&'a self, tables: &'a BTreeSet<u32>) -> impl Iterator<Item = u32> + 'a {
        (tables.iter().copied()).filter(|t| self.any_opened || self.opened.contains(t))
    }
}

/// The [`OpenChanges`] that count for a codeunit of reach `f`: a session it can start opens the company, and BC's run of the
/// codeunit may have started one that the run here did not, or its open took another branch here. What `f` names itself is
/// then not known when the open can change it. What only the open names is main's answer (issue 12163). A part of `f` that is
/// not known can start one too: a codeunit id known only at run time (measured on the 28 series,
/// tests/neighbors/bump-partial-bound-stopped-calls).
fn open_changes(engine: &Arc<al_vm::Engine>, lowered: &Lowered, f: &ReachFacts) -> Option<Arc<OpenChanges>> {
    let index = engine.derived(|| ReachIndex::new(&engine.events, lowered));
    (f.starts_session || f.unknown.is_some()).then(|| {
        engine.derived(|| {
            let mut roots = crate::install::company_open_subscribers(lowered, &engine.events, |_| true);
            roots.extend(crate::login::after_login_subscribers(lowered, &engine.events).iter());
            let open = reach_with_related_rows(&engine.events, lowered, &index, &roots);
            OpenChanges {
                tables: writes_bounded(&open).then(|| index.changed_tables(lowered, &open)),
                storage: match leaves_unfollowed(&open) {
                    true => STORAGE,
                    false => open.state_writes & STORAGE,
                },
            }
        })
    })
}

/// What the opens of the sessions a codeunit of reach `f` can start can have changed ([`open_changes`]): the tables, as a
/// guard that names none, and the stores.
pub(super) fn opens_of(engine: &Arc<al_vm::Engine>, lowered: &Lowered, f: &ReachFacts) -> (OpenGuard, StorageKinds) {
    let Some(open) = open_changes(engine, lowered, f) else {
        return Default::default();
    };
    let guard = OpenGuard {
        any_opened: open.tables.is_none(),
        opened: open.tables.clone().unwrap_or_default(),
        ..Default::default()
    };
    (guard, storage_of(open.storage))
}

/// Whether reach `f` can change session state that is not known or not followed (`state::MAY_LEAVE`).
fn leaves_unfollowed(f: &ReachFacts) -> bool {
    f.unknown.is_some() || f.state_writes & state::MAY_LEAVE != 0
}

/// The stores codeunit `oi` can have changed on BC when its run here has no complete result (`Carried::changeable`): those its
/// static reach (tests, handler functions, OnRun, with the subscribers of the database events when it writes a table) can
/// change, both when a part of that reach is not known or not followed (`state::MAY_LEAVE`).
pub(super) fn changeable_storage(engine: &Arc<al_vm::Engine>, lowered: &Lowered, oi: usize) -> StorageKinds {
    storage_changeable(engine, lowered, &full_reach(engine, lowered, oi))
}

/// The full static reach of codeunit `oi`: its tests, the handler functions they name and its OnRun, with the subscribers of
/// the database events and of the related rows of a Rename ([`reach_with_related_rows`]). Only for answers that take tables
/// and stores off what the codeunit may have changed: a reach that is too wide then keeps main's answer.
pub(super) fn full_reach(engine: &Arc<al_vm::Engine>, lowered: &Lowered, oi: usize) -> ReachFacts {
    related_rows_reach(engine, lowered, &link_roots(lowered, oi, false))
}

/// [`full_reach`] of the routines `roots` only.
pub(super) fn related_rows_reach(
    engine: &Arc<al_vm::Engine>,
    lowered: &Lowered,
    roots: &[(usize, usize)],
) -> ReachFacts {
    let index = engine.derived(|| ReachIndex::new(&engine.events, lowered));
    reach_with_related_rows(&engine.events, lowered, &index, roots)
}

/// [`changeable_storage`] of reach `f`, with the stores it only reads that a company open can change ([`open_changes`]).
pub(super) fn storage_changeable(engine: &Arc<al_vm::Engine>, lowered: &Lowered, f: &ReachFacts) -> StorageKinds {
    if leaves_unfollowed(f) {
        return StorageKinds::ALL;
    }
    let opened = open_changes(engine, lowered, f).map_or(0, |open| open.storage & f.state_reads);
    storage_of(f.state_writes | opened)
}

/// The tables a codeunit of reach `f` can have changed, among those it names: what `f` changes ([`ReachIndex::changed_tables`])
/// and what a company open can change ([`open_changes`]); `None` when either may write one it does not name
/// ([`writes_bounded`]): any table then.
pub(super) fn tables_changeable(
    engine: &Arc<al_vm::Engine>,
    lowered: &Lowered,
    f: &ReachFacts,
) -> Option<BTreeSet<u32>> {
    let index = engine.derived(|| ReachIndex::new(&engine.events, lowered));
    let mut tables = writes_bounded(f).then(|| index.changed_tables(lowered, f))?;
    if let Some(open) = open_changes(engine, lowered, f) {
        tables.extend(open.tables.as_ref()?);
    }
    Some(tables)
}

/// The tables that the triggers of test runner codeunit `runner` change around the tests, as far as their reach names them.
/// BC commits those writes and no isolation takes them back (ADR-066 probe P4, corpus:"LT RP Reader").
pub(super) fn runner_changes(engine: &Arc<al_vm::Engine>, lowered: &Lowered, runner: usize) -> BTreeSet<u32> {
    let index = engine.derived(|| ReachIndex::new(&engine.events, lowered));
    let triggers: Vec<_> = super::written::trigger_routines(&lowered.program.objects[runner], None)
        .map(|r| (runner, r))
        .collect();
    let f = super::written::union_reach_facts_skipping(&engine.events, lowered, &index, &triggers, &[]);
    index.changed_tables(lowered, &f)
}

/// Widens `left`, what codeunit `oi` left under Disabled isolation when it ran in part, from the rest (`run.rs`
/// `carry_disabled`) to the whole codeunit: its run read something not known or flagged, so BC's run of a routine that
/// ran to its end here can have written otherwise too. The stores follow in `chain_walk.rs` (`can_change`).
pub(super) fn count_whole(engine: &Arc<al_vm::Engine>, lowered: &Lowered, oi: usize, left: &mut Carried) {
    let whole = tables_changeable(engine, lowered, &full_reach(engine, lowered, oi));
    let named = (left.guard.named.iter().copied()).filter(|t| whole.as_ref().is_none_or(|w| w.contains(t)));
    left.tables.extend(named);
    if left.unfinished.is_some() {
        left.unbounded |= can_leave(engine, lowered, oi, &link_roots(lowered, oi, false)).unbounded;
        left.unknown.extend(&left.tables);
    }
}

/// What BC's run of routines can have changed when they did not run here, or not to their end ([`can_leave`]).
#[derive(Default)]
pub(super) struct CanLeave {
    /// The tables their reach changes ([`ReachIndex::changed_tables`]), named by the codeunit or not, and every table the
    /// routines and their calls name when `unbounded`.
    pub tables: BTreeSet<u32>,
    /// One of them may write a table that its reach does not name ([`writes_bounded`], `Carried::unbounded`).
    pub unbounded: bool,
    /// The stores the known part of their reach changes.
    pub storage: StorageKinds,
    /// `storage`, or both stores when a part of their reach is not known ([`storage_changeable`]).
    pub changeable: StorageKinds,
}

/// What the routines `roots` of codeunit `oi` can have changed on BC: the one rule for a codeunit that was not run
/// ([`not_run_link`]) and for one under Disabled isolation that stopped here before its end (`run.rs` `carry_disabled`).
pub(super) fn can_leave(
    engine: &Arc<al_vm::Engine>,
    lowered: &Lowered,
    oi: usize,
    roots: &[(usize, usize)],
) -> CanLeave {
    let index = engine.derived(|| ReachIndex::new(&engine.events, lowered));
    let mut left = CanLeave::default();
    for &(_, r) in roots {
        let f = reach_facts(&engine.events, lowered, &index, oi, r);
        left.tables.extend(index.changed_tables(lowered, &f));
        left.unbounded |= !writes_bounded(&f);
        left.storage |= storage_changed(&f);
        left.changeable |= storage_changeable(engine, lowered, &f);
    }
    if left.unbounded {
        let named = roots.iter().flat_map(|&(_, r)| tables_touched(lowered, oi, r));
        left.tables.extend(named);
    }
    left
}

/// The stores the calls of `roots` can change ([`call_reach_facts`]). Not the event fan-out of a walk: it
/// reaches both stores from almost any record of Microsoft's apps, and so does the run of many later codeunits
/// (`carry_after.rs` `After::read_storage`), so counting it would hold back much of a run for a codeunit whose tests take
/// no number (the BC 27.5 corpus run, corpus:"LGN Login Checklist Tests"), as `login.rs` does for the login.
pub(super) fn stores_by_calls(
    engine: &Arc<al_vm::Engine>,
    lowered: &Lowered,
    oi: usize,
    roots: &[(usize, usize)],
) -> StorageKinds {
    let index = engine.derived(|| ReachIndex::new(&engine.events, lowered));
    let mut kinds = StorageKinds::NONE;
    for &(_, r) in roots {
        let f = call_reach_facts(&engine.events, lowered, &index, oi, r);
        kinds |= storage_changed(&f);
    }
    kinds
}

/// Whether reach `f` writes only tables known statically: no part of it is unknown, and it writes through no RecordRef,
/// xmlport import or media (`ReachFacts::writes_any`).
fn writes_bounded(f: &ReachFacts) -> bool {
    f.unknown.is_none() && !f.writes_any
}

/// Whether an own reach (without the database events) is known: no unknown part, every write on a table known
/// statically ([`writes_bounded`]), its session state changes number sequences and isolated storage only, and no
/// global it writes can be one the setup ask reads. A setup subscriber reads a global of another instance than its own
/// fresh one only through a SingleInstance codeunit or a bound manual subscriber: so every global it writes is one of a
/// codeunit that is neither SingleInstance nor `EventSubscriberInstance = Manual`, and when it writes one it reads no
/// global of a SingleInstance codeunit (which could hand it an instance that codeunit holds).
fn own_reach_known(own: &ReachFacts, lowered: &Lowered) -> bool {
    let facts = |o: usize| al_ir::ObjectFacts::of_properties(&lowered.program.objects[o].properties);
    let held = |o: usize| {
        let f = facts(o);
        f.single_instance || f.manual_subscriber
    };
    let reads_single = own.globals_read.iter().any(|&(o, _)| facts(o).single_instance);
    writes_bounded(own)
        && own.globals_written.iter().all(|&(o, _)| !held(o))
        && (own.globals_written.is_empty() || !reads_single)
        && own.state_writes & !STORAGE == 0
}

/// Asks scratch session `s` the `Global Triggers` setup of each of `tables`: `true` when every write of them raises no
/// event (`write_raises_no_global_event`) and the asks changed no row, hit no assumption, made no NumberSequence or
/// IsolatedStorage call, read or wrote none of `tables` and none of `watched` (the tables a test of the run session is
/// watched for, `run.rs` `Start::scratch`), and took no answer again that was made from one of them.
fn asks_all_off(s: &mut al_vm::Session, tables: &BTreeSet<u32>, watched: BTreeSet<u32>) -> bool {
    s.store_mut().watch(tables.union(&watched).copied().collect());
    s.start_counting_storage_calls();
    let from = s.store_mut().change_counter();
    take_hit_bits();
    let off = tables.iter().all(|&t| s.write_raises_no_global_event(t));
    off && s.store_mut().change_counter() == from
        && s.storage_calls().is_empty()
        && s.store_mut().watch_hits().is_empty()
        && s.store_mut().watch_again().is_empty()
        && take_hit_bits() == HitBits::EMPTY
}

/// At the end of the run of chain codeunit `oi` that left nothing known (no [`Carried`]), while a chain walk asks
/// ([`STOPPED`]): notes the writes of its own reach ([`link_roots`] of `onrun_only`) when that reach is known, the run
/// changed no other table since `changes_from` than the Test Runner's tables al-runner writes for its runner codeunit
/// `runner` (`suite_rows::tables_of_runner`), and a session from `scratch` (the codeunit's start state) answers that none
/// of them raises a `Global Triggers` event ([`asks_all_off`]). Else notes nothing: the full reach counts. The codeunit's
/// own code, OnRun included, may not touch the runner's tables (`al_runner.rs` `Steps::rows_touched`), and every
/// codeunit gets its own rows.
pub(crate) fn note_stopped(
    session: &mut al_vm::Session,
    engine: &Arc<al_vm::Engine>,
    lowered: &Lowered,
    (oi, onrun_only): (usize, bool),
    (changes_from, runner): (u64, Option<usize>),
    scratch: impl FnOnce() -> Option<(al_vm::Session, BTreeSet<u32>)>,
) {
    let asked = STOPPED.with(|s| matches!(*s.borrow(), Some(None)));
    if !asked || super::run::CARRIED.with(|c| c.borrow().is_some()) {
        return;
    }
    let index = engine.derived(|| ReachIndex::new(&engine.events, lowered));
    let roots = link_roots(lowered, oi, onrun_only);
    let own = union_reach_facts_without_database_events(&engine.events, lowered, &index, &roots, &[]);
    let changed = session.store_mut().tables_changed_since(changes_from);
    let runner_rows = super::suite_rows::tables_of_runner(&engine.program, runner);
    let writes = index.changed_tables(lowered, &own);
    let other_changed = changed.difference(&runner_rows).any(|t| !writes.contains(t));
    if !own_reach_known(&own, lowered) || other_changed {
        return;
    }
    let kept = take_hit_bits();
    let quiet = scratch().is_some_and(|(mut s, watched)| asks_all_off(&mut s, &writes, watched));
    take_hit_bits();
    add_hit_bits(kept);
    if quiet {
        let stopped = StoppedSession {
            onrun_only,
            storage: storage_changed(&own),
            writes,
        };
        STOPPED.with(|s| *s.borrow_mut() = Some(Some(stopped)));
    }
}

/// Whether codeunit `oi` (its tests, the handler functions they name and its OnRun trigger) can change a number
/// sequence, or part of what it reaches is not known. The reach is the one of [`note_stopped`]: the calls, the table
/// triggers, the objects run and the subscribers of every event but the `Global Triggers` database events. When that
/// reach writes a table, those events fire, and what their subscribers lead to is not followed: instead, whether a
/// body behind any entry point of the code outside Microsoft's dependency apps can change one of the sequences
/// `followed` counts (`ReachIndex::own_entries_take`), since Microsoft's code gets to such code through an entry point
/// only. A number that Microsoft's own routines take on the way does not count: from almost any record they reach a
/// number sequence or a part that is not known, so they would hold back every reader (runner issue 11142 keeps that
/// case open).
pub(super) fn can_change_sequences(
    engine: &Arc<al_vm::Engine>,
    lowered: &Lowered,
    oi: usize,
    followed: &std::collections::BTreeSet<(String, String)>,
) -> bool {
    let index = engine.derived(|| ReachIndex::new(&engine.events, lowered));
    let roots = super::handlers::unit_roots(lowered, oi, true);
    let f = union_reach_facts_without_database_events(&engine.events, lowered, &index, &roots, &[]);
    let writes = f.writes_any || !f.writes.is_empty();
    f.unknown.is_some()
        || f.state_writes & state::NUMBER_SEQUENCE != 0
        || writes && index.own_entries_take(&engine.events, lowered, followed)
}

/// What chain codeunit `oi`, which was not run (`why`), leaves for the later codeunits. `onrun_only`: it runs under
/// Codeunit or Function isolation, so its tests' rows do not carry. `stopped`: what its run wrote without its
/// database events ([`note_stopped`]); `None` when it was refused before it started or that was not measured.
pub(super) fn not_run_link(
    engine: &Arc<al_vm::Engine>,
    lowered: &Lowered,
    oi: usize,
    onrun_only: bool,
    why: String,
    stopped: Option<&StoppedSession>,
) -> Carried {
    let o = &lowered.program.objects[oi];
    let roots = link_roots(lowered, oi, onrun_only);
    let own = stopped.filter(|s| s.onrun_only == onrun_only);
    // What its run measured is bounded ([`own_reach_known`]); the reach of a routine that may write a table it does not
    // name is not (`Carried::unbounded`).
    let (tables, mut storage, unbounded) = match own {
        Some(s) => (s.writes.clone(), s.storage, false),
        None => {
            let left = can_leave(engine, lowered, oi, &roots);
            (left.tables, left.storage, left.unbounded)
        }
    };
    // The numbers its tests and the handler functions they name took ([`stores_by_calls`]).
    if onrun_only {
        let tests = super::handlers::unit_roots(lowered, oi, false);
        storage |= stores_by_calls(engine, lowered, oi, &tests).without(StorageKind::IsolatedStorage);
    }
    // What the opens of the sessions it can start can change counts only together with another link of the chain
    // (`Carried::guard`, `Carried::changeable`).
    let reach = full_reach(engine, lowered, oi);
    let (guard, opened) = opens_of(engine, lowered, &reach);
    let changeable = storage | storage_changeable(engine, lowered, &reach) | opened;
    if tables.is_empty() && storage.is_empty() {
        return Carried {
            changeable,
            guard,
            ..Carried::nothing()
        };
    }
    let who = if onrun_only {
        format!(
            "an earlier test codeunit, {}, whose OnRun trigger or tests can leave state this test reads",
            o.name
        )
    } else {
        format!(
            "an earlier codeunit with RequiredTestIsolation = Disabled, {}, can write a table this test reads",
            o.name
        )
    };
    let reason = format!(
        "{who}, and it was not run ({}): what BC's run of it left is not known",
        why.chars().take(160).collect::<String>()
    );
    let left = super::carry_after::widen_changed(changeable, al_vm::StorageSet::any_of(storage));
    Carried {
        unknown: tables.clone(),
        tables,
        unbounded,
        unfinished: Some(reason.clone()),
        unpinned: left.clone(),
        storage_why: (!left.is_empty()).then_some(reason),
        storage: left,
        changeable,
        guard,
        ..Carried::nothing()
    }
}
