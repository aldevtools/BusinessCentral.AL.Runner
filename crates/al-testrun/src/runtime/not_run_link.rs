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
//! The writes are those of the routine's static reach, with the tables that a Rename in it rewrites
//! (`ReachIndex::changed_tables`). Where that reach is not fully known or writes a table not known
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
//! storage); the run changed no table outside it but the Test Runner's rows al-runner writes for its runner and the
//! tables the company opens of its started sessions changed. Any other shape, and a codeunit refused before it started
//! (no session), keeps the full reach.
//! A SingleInstance instance an earlier codeunit handed on is not in the scratch session, so an ask that reads a global
//! of one does not count ([`AtStart::moved`]).
//! What the company opens of the started sessions changed counts by name, however far the codeunit ran ([`note_opened`]).
//! What a codeunit that ran in part and can start a session names counts too when a company open can change it
//! ([`open_changes`]). One that stopped before its tests starts none outside Disabled isolation, and under it keeps the
//! full reach.
//!
//! A link whose reach may write a table it does not name leaves a carry those tables do not bound
//! ([`writes_unbounded`], `Carried::unnamed`). The own reach of a codeunit, when it is measured, bounds it: a table that
//! only a company open names, and that a whole earlier codeunit wrote, then keeps main's answer (issue 12163).
//!
//! What a chain codeunit that was not run as a whole leaves for the later codeunits (`not_run_link`):
//! its OnRun's writes, under Disabled its tests' writes, under runner 130450 the numbers its tests
//! took through their own calls (tests and their handler functions, `handlers::unit_roots`), not what
//! its session wrote when it opened the company (the login); a codeunit that can leave none of these
//! leaves the state it was given. Entry points: `not_run_link`, `note_stopped`, `note_opened`.

use super::blocked::tables_touched;
use super::carry_after::Unnamed;
use super::carry_after::uncertain::Uncertain;
use super::run::Carried;
use super::written::{
    ReachFacts, ReachIndex, call_reach_facts, reach_facts, reach_with_related_rows, state,
    union_reach_facts_without_database_events,
};
use al_builtins::assumptions::{HitBits, add_hit_bits, take_hit_bits};
use al_sema::lower::Lowered;
use al_vm::session_settings::SessionSettings;
use al_vm::{StorageKind, StorageKinds};
use std::cell::RefCell;
use std::collections::BTreeSet;
use std::sync::Arc;

thread_local! {
    /// What the last run link left without its database events ([`note_stopped`]). The chain walk sets it to
    /// the default before a run link and takes it after (`chain_walk.rs`); `None`: no chain walk asks.
    pub(crate) static STOPPED: RefCell<Option<StoppedSession>> = const { RefCell::new(None) };
}

/// What a run link that left nothing known (`Carried`) changed.
#[derive(Debug, Default)]
pub(crate) struct StoppedSession {
    /// What the company opens of the sessions it started changed, by name, however far it ran ([`note_opened`]).
    opened: al_vm::started_open::UnknownState,
    own: Option<OwnWrites>,
}

/// What a chain codeunit that left nothing known (`Carried`) wrote, measured at its end ([`note_stopped`]).
#[derive(Debug)]
struct OwnWrites {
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

/// The [`OpenChanges`] that count for a codeunit of reach `f`: a session it can start opens the company, and BC's run of the
/// codeunit may have started one that the run here did not, or its open took another branch here. What `f` names itself is
/// then not known when the open can change it. What only the open names is main's answer (issue 12163).
fn open_changes(engine: &Arc<al_vm::Engine>, lowered: &Lowered, f: &ReachFacts) -> Option<Arc<OpenChanges>> {
    let index = engine.derived(|| ReachIndex::new(&engine.events, lowered));
    f.starts_session.then(|| {
        engine.derived(|| {
            let mut roots = crate::install::company_open_subscribers(lowered, &engine.events, |_| true);
            roots.extend(crate::login::after_login_subscribers(lowered, &engine.events).iter());
            let open = reach_with_related_rows(&engine.events, lowered, &index, &roots, true);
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

/// Whether reach `f` can change session state that is not known or not followed (`state::MAY_LEAVE`).
fn leaves_unfollowed(f: &ReachFacts) -> bool {
    f.unknown.is_some() || f.state_writes & state::MAY_LEAVE != 0
}

/// The stores codeunit `oi` can have changed on BC when its run here has no complete result (`Carried::changeable`): those its
/// static reach (tests, handler functions, OnRun, with the subscribers of the database events when it writes a table) can
/// change, both when a part of that reach is not known or not followed (`state::MAY_LEAVE`).
pub(super) fn changeable_storage(engine: &Arc<al_vm::Engine>, lowered: &Lowered, oi: usize) -> StorageKinds {
    let index = engine.derived(|| ReachIndex::new(&engine.events, lowered));
    let reach = reach_with_related_rows(&engine.events, lowered, &index, &link_roots(lowered, oi, false), true);
    storage_changeable(engine, lowered, &reach)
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

/// What BC's run of the whole codeunit `oi` may write on any branch (`carry_after/uncertain.rs`): its full reach, with the
/// subscribers of the related rows of a Rename.
pub(super) fn may_write(engine: &Arc<al_vm::Engine>, lowered: &Lowered, oi: usize) -> Uncertain {
    roots_may_write(engine, lowered, &link_roots(lowered, oi, false), true)
}

/// [`may_write`] of the routines `roots`; `database_events` as for [`reach_with_related_rows`].
fn roots_may_write(
    engine: &Arc<al_vm::Engine>,
    lowered: &Lowered,
    roots: &[(usize, usize)],
    database_events: bool,
) -> Uncertain {
    let index = engine.derived(|| ReachIndex::new(&engine.events, lowered));
    let f = reach_with_related_rows(&engine.events, lowered, &index, roots, database_events);
    Uncertain {
        tables: Unnamed::bounded_by(tables_changeable(engine, lowered, &f)),
        storage: storage_changeable(engine, lowered, &f),
    }
}

/// The SingleInstance globals and the other session state the codeunits `earlier` can write (`carry_after/uncertain.rs`), or
/// any (`None`) when a part of their reach is not known.
pub(super) fn session_written(
    engine: &Arc<al_vm::Engine>,
    lowered: &Lowered,
    earlier: &[usize],
) -> Option<(BTreeSet<al_vm::single_track::GlobalKey>, SessionSettings)> {
    let index = engine.derived(|| ReachIndex::new(&engine.events, lowered));
    let roots: Vec<_> = (earlier.iter())
        .flat_map(|&oi| link_roots(lowered, oi, false))
        .collect();
    let f = reach_with_related_rows(&engine.events, lowered, &index, &roots, true);
    let single = |g: &(usize, usize)| object_facts(lowered, g.0).single_instance;
    let settings = [
        (SessionSettings::WORK_DATE, state::WORK_DATE),
        (SessionSettings::LANGUAGE, state::LANGUAGE),
        (SessionSettings::BINDINGS, state::BINDING),
        (SessionSettings::RANDOM, state::RANDOM),
        (SessionSettings::OUTSIDE, OUTSIDE),
    ]
    .into_iter()
    .fold(SessionSettings::default(), |all, (kind, bit)| {
        all.with_if(kind, f.state_writes & bit != 0)
    });
    (f.unknown.is_none()).then(|| (f.globals_written.into_iter().filter(single).collect(), settings))
}

/// The bits of [`state`] of what is kept outside the session's rows, stores and settings.
const OUTSIDE: u16 = state::FILES | state::HTTP | state::OTHER;

/// Whether the subscribers of the `Global Triggers` setup can touch [`OUTSIDE`]. Made once per engine.
struct SetupTouchesOutside(bool);

/// [`SessionSettings::OUTSIDE`] when [`SetupTouchesOutside`]: no run notes a read of it, so the setup's static reach says it.
fn setup_reads_outside(engine: &Arc<al_vm::Engine>, lowered: &Lowered) -> SessionSettings {
    let index = engine.derived(|| ReachIndex::new(&engine.events, lowered));
    let touches = engine.derived(|| {
        let ask = (engine.events.global_key, al_vm::SETUP_ASK.to_string());
        let subscribers = engine.events.subscribers.get(&ask).into_iter().flatten();
        let roots: Vec<_> = subscribers.map(|s| (s.object, s.routine)).collect();
        let f = reach_with_related_rows(&engine.events, lowered, &index, &roots, false);
        SetupTouchesOutside(f.unknown.is_some() || (f.state_reads | f.state_writes) & OUTSIDE != 0)
    });
    SessionSettings::default().with_if(SessionSettings::OUTSIDE, touches.0)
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

/// Whether reach `f` writes only tables known statically: no part of it is unknown, and it writes through no RecordRef,
/// xmlport import or media (`ReachFacts::writes_any`).
fn writes_bounded(f: &ReachFacts) -> bool {
    f.unknown.is_none() && !f.writes_any
}

/// Whether routine `r` of object `oi` may write a table that neither its reach nor its record slots name
/// ([`writes_bounded`]): the tables a carry names for it when it did not run to its end (`blocked::tables_touched`) do
/// not bound what it left (`Carried::unnamed`).
pub(super) fn writes_unbounded(engine: &Arc<al_vm::Engine>, lowered: &Lowered, oi: usize, r: usize) -> bool {
    let index = engine.derived(|| ReachIndex::new(&engine.events, lowered));
    !writes_bounded(&reach_facts(&engine.events, lowered, &index, oi, r))
}

/// Whether an own reach (without the database events) is known: no unknown part, every write on a table known
/// statically ([`writes_bounded`]), its session state changes number sequences and isolated storage only, and no
/// global it writes can be one the setup ask reads. A setup subscriber reads a global of another instance than its own
/// fresh one only through a SingleInstance codeunit or a bound manual subscriber: so every global it writes is one of a
/// codeunit that is neither SingleInstance nor `EventSubscriberInstance = Manual`, and when it writes one it reads no
/// global of a SingleInstance codeunit (which could hand it an instance that codeunit holds).
fn own_reach_known(own: &ReachFacts, lowered: &Lowered) -> bool {
    own_reach_followed(own, lowered)
        && held_globals(own, lowered).is_empty()
        && own.state_writes & state::TRANSACTION_TYPE == 0
}

/// Whether an own reach (without the database events) is known up to the state [`asks_all_off`] sees the ask read: as
/// [`own_reach_known`], but it may write SingleInstance globals ([`held_globals`]) and set the transaction type. A
/// global of a codeunit with `EventSubscriberInstance = Manual` is not seen: its bound instance runs without a read of one.
fn own_reach_followed(own: &ReachFacts, lowered: &Lowered) -> bool {
    writes_bounded(own)
        && (own.globals_written.iter()).all(|&(o, _)| !object_facts(lowered, o).manual_subscriber)
        && own.state_writes & !(STORAGE | state::TRANSACTION_TYPE) == 0
}

fn object_facts(lowered: &Lowered, o: usize) -> al_ir::ObjectFacts {
    al_ir::ObjectFacts::of_properties(&lowered.program.objects[o].properties)
}

/// The SingleInstance globals a setup subscriber has to read to see a global reach `own` wrote: those `own` writes, and
/// when it writes a global of a codeunit that is not SingleInstance those it reads (one could hold that instance).
fn held_globals(own: &ReachFacts, lowered: &Lowered) -> BTreeSet<al_vm::single_track::GlobalKey> {
    let single = |g: &&(usize, usize)| object_facts(lowered, g.0).single_instance;
    let mut held: BTreeSet<_> = own.globals_written.iter().filter(single).copied().collect();
    if held.len() < own.globals_written.len() {
        held.extend(own.globals_read.iter().filter(single));
    }
    held
}

/// A session at the start state of a codeunit (`run.rs` `Start::scratch`).
pub(super) struct AtStart {
    pub session: al_vm::Session,
    /// The tables whose rows are not known there, or whose read refuses or marks a test.
    pub watched: BTreeSet<u32>,
    /// The SingleInstance codeunits whose instances an earlier codeunit handed on: `session` does not hold them.
    pub moved: BTreeSet<usize>,
    /// What is uncertain there, for the SingleInstance globals an earlier codeunit can have written. `None` for a codeunit
    /// that stopped before its tests: main asks for it without this.
    pub before: super::carry_after::Leak,
}

/// Asks scratch session `s` the `Global Triggers` setup of each table that `own` writes: `true` when every write of them
/// raises no event (`write_raises_no_global_event`) and the asks changed no row, hit no assumption, made no
/// NumberSequence or IsolatedStorage call, neither read nor set the transaction type, read none of `held` before writing
/// it ([`held_globals`]) and no global of `moved`, read or wrote none of these tables and none of `watched` (the tables a test of the run session
/// is watched for, `run.rs` `Start::scratch`), and took no answer again that was made from one of them.
fn asks_all_off(
    AtStart {
        session: s,
        watched,
        moved,
        before,
    }: &mut AtStart,
    (engine, lowered): (&Arc<al_vm::Engine>, &Lowered),
    tables: &BTreeSet<u32>,
    held: &BTreeSet<al_vm::single_track::GlobalKey>,
) -> bool {
    s.store_mut().watch(tables.union(watched).copied().collect());
    s.start_counting_storage_calls();
    s.track_single_instances();
    s.note_settings_from_here();
    s.transaction_type_used();
    let from = s.store_mut().change_counter();
    take_hit_bits();
    let off = tables.iter().all(|&t| s.write_raises_no_global_event(t));
    off && s.store_mut().change_counter() == from
        && s.storage_calls().is_empty()
        && s.store_mut().watch_hits().is_empty()
        && s.store_mut().watch_again().is_empty()
        && !s.transaction_type_used()
        && (s.single_out()).is_some_and(|o| {
            !o.observed.keys().any(|g| held.contains(g) || moved.contains(&g.0))
                && !(before.as_ref()).is_some_and(|l| {
                    let outside = setup_reads_outside(engine, lowered);
                    let read = s.settings_read().with_if(outside, true);
                    l.before.may_hold(engine, lowered, o.observed.keys(), read)
                })
        })
        && take_hit_bits() == HitBits::EMPTY
}

/// `own`, the own reach (without the database events) of a codeunit that ran in `session`, when that is all it can
/// leave: `known` accepts the reach, the run changed no other table since `changes_from` than the Test Runner's tables
/// al-runner writes for its runner codeunit `runner` (`suite_rows::tables_of_runner`), and a session from `scratch` (the
/// codeunit's start state) answers that none of its writes raises a `Global Triggers` event ([`asks_all_off`]). Else
/// `None`: the full reach counts. The codeunit's own code, OnRun included, may not touch the runner's tables
/// (`al_runner.rs` `Steps::rows_touched`), and every codeunit gets its own rows.
///
/// A session the codeunit started opened the company first. Of the subscribers of that open only what they changed in this
/// run counts, not what their code names (issue 12163): the tables they changed count as written, and the setup may not
/// read them.
pub(super) fn own_reach_that_bounds(
    session: &mut al_vm::Session,
    (engine, lowered): (&Arc<al_vm::Engine>, &Lowered),
    mut own: ReachFacts,
    known: fn(&ReachFacts, &Lowered) -> bool,
    (changes_from, runner): (u64, Option<usize>),
    scratch: impl FnOnce() -> Option<AtStart>,
) -> Option<ReachFacts> {
    let index = engine.derived(|| ReachIndex::new(&engine.events, lowered));
    if !known(&own, lowered) {
        return None;
    }
    own.writes = index.changed_tables(lowered, &own);
    let changed = session.store_mut().tables_changed_since(changes_from);
    let runner_rows = super::suite_rows::tables_of_runner(&engine.program, runner);
    let opened = &session.changed_by_started_opens().tables;
    let counted = |t: &u32| own.writes.contains(t) || runner_rows.contains(t) || opened.contains(t);
    if !changed.iter().all(counted) {
        return None;
    }
    let held = held_globals(&own, lowered);
    let kept = take_hit_bits();
    let quiet = scratch().is_some_and(|mut at| {
        at.watched.extend(opened);
        asks_all_off(&mut at, (engine, lowered), &own.writes, &held)
    });
    take_hit_bits();
    add_hit_bits(kept);
    own.writes.extend(opened);
    quiet.then_some(own)
}

/// What a codeunit under Disabled isolation that ran in part can leave otherwise than BC's run of it did: its full static
/// reach when that is bounded and changes no other state, else what `own` measured of its own reach ([`own_reach_that_bounds`]), and
/// `true` with it; without that the full reach. Both with the subscribers of the related rows of a Rename
/// ([`reach_with_related_rows`]): the answer only takes tables and stores off what the codeunit may have changed, and a
/// table that only this reach names is not added (`carry_after/unnamed.rs`).
pub(super) fn partial_reach(
    (engine, lowered): (&Arc<al_vm::Engine>, &Lowered),
    oi: usize,
    own: impl FnOnce(ReachFacts, fn(&ReachFacts, &Lowered) -> bool) -> Option<ReachFacts>,
) -> (ReachFacts, bool) {
    let index = engine.derived(|| ReachIndex::new(&engine.events, lowered));
    let roots = link_roots(lowered, oi, false);
    let reach = |database_events| reach_with_related_rows(&engine.events, lowered, &index, &roots, database_events);
    let full = reach(true);
    if writes_bounded(&full) && full.state_writes & state::MAY_LEAVE == 0 {
        return (full, false);
    }
    match own(reach(false), own_reach_followed) {
        Some(own) => (own, true),
        None => (full, false),
    }
}

/// At the end of the run of chain codeunit `oi` that left nothing known (no [`Carried`]), while a chain walk asks
/// ([`STOPPED`]): notes the writes of its own reach ([`link_roots`] of `onrun_only`) when that is all it can leave
/// ([`own_reach_that_bounds`]). Else notes nothing: the full reach counts.
pub(crate) fn note_stopped(
    session: &mut al_vm::Session,
    engine: &Arc<al_vm::Engine>,
    lowered: &Lowered,
    (oi, onrun_only): (usize, bool),
    (changes_from, runner): (u64, Option<usize>),
    scratch: impl FnOnce() -> Option<AtStart>,
) {
    let asked = STOPPED.with(|s| s.borrow().is_some());
    if !asked || super::run::CARRIED.with(|c| c.borrow().is_some()) {
        return;
    }
    let roots = link_roots(lowered, oi, onrun_only);
    let index = engine.derived(|| ReachIndex::new(&engine.events, lowered));
    let own = union_reach_facts_without_database_events(&engine.events, lowered, &index, &roots, &[]);
    let ran = (changes_from, runner);
    if let Some(own) = own_reach_that_bounds(session, (engine, lowered), own, own_reach_known, ran, scratch) {
        let own = OwnWrites {
            onrun_only,
            storage: storage_changed(&own),
            writes: own.writes,
        };
        STOPPED.with(|s| s.borrow_mut().get_or_insert_default().own = Some(own));
    }
}

/// At the end of the run of a chain codeunit, also one that stopped before its tests, while a chain walk asks ([`STOPPED`]):
/// notes what the company opens of the sessions it started changed. BC committed that in those sessions.
pub(super) fn note_opened(session: &al_vm::Session) {
    STOPPED.with(|s| {
        if let Some(stopped) = s.borrow_mut().as_mut() {
            stopped.opened = session.changed_by_started_opens().clone();
        }
    });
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
    let index = engine.derived(|| ReachIndex::new(&engine.events, lowered));
    let roots = link_roots(lowered, oi, onrun_only);
    let own = stopped
        .and_then(|s| s.own.as_ref())
        .filter(|s| s.onrun_only == onrun_only);
    // No database event counts when its own reach was measured.
    let uncertain = roots_may_write(engine, lowered, &roots, own.is_none());
    let own = own.map(|s| (s.writes.clone(), s.storage, false));
    // What its run measured is bounded ([`own_reach_known`]); the reach of a routine that may write a table it does not
    // name is not (`Carried::unnamed`).
    let (mut tables, mut storage, unbounded) = own.unwrap_or_else(|| {
        let mut tables = BTreeSet::new();
        let (mut storage, mut unbounded) = (StorageKinds::NONE, false);
        for &(_, r) in &roots {
            let f = reach_facts(&engine.events, lowered, &index, oi, r);
            tables.extend(index.changed_tables(lowered, &f));
            if !writes_bounded(&f) {
                unbounded = true;
                tables.extend(tables_touched(lowered, oi, r));
            }
            storage |= storage_changed(&f);
        }
        (tables, storage, unbounded)
    });
    // The numbers its tests and the handler functions they name took: through their own calls ([`call_reach_facts`]). The event fan-out of a walk
    // reaches a number sequence from almost any record of Microsoft's apps, and so does the run of many later codeunits
    // (`carry_after.rs` `After::read_storage`): counting it would hold back much of the run for a codeunit
    // whose tests take no number (the BC 27.5 corpus run, corpus:"LGN Login Checklist Tests"), as `login.rs` does for the login.
    if onrun_only {
        for (_, r) in super::handlers::unit_roots(lowered, oi, false) {
            let f = call_reach_facts(&engine.events, lowered, &index, oi, r);
            storage |= storage_changed(&f).without(StorageKind::IsolatedStorage);
        }
    }
    let mut changed = al_vm::StorageSet::any_of(storage);
    if let Some(s) = stopped {
        tables.extend(&s.opened.tables);
        changed.merge(&s.opened.storage);
    }
    if tables.is_empty() && changed.is_empty() {
        return Carried {
            uncertain,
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
    let changeable = storage | changeable_storage(engine, lowered, oi);
    let left = super::carry_after::widen_changed(changeable, changed);
    Carried {
        baseline: None,
        unknown: tables.clone(),
        tables,
        unnamed: Unnamed::any_if(unbounded),
        uncertain,
        unfinished: Some(reason.clone()),
        unpinned: left.clone(),
        storage_why: (!left.is_empty()).then_some(reason),
        storage: left,
        changeable,
        storage_by_reach: false,
        after_refused: None,
        as_started: false,
        hub_disabled: false,
        followed: Default::default(),
        followed_keys: Default::default(),
    }
}
