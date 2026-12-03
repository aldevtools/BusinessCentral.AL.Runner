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
//! The static reach of a write includes the subscribers of the `Global Triggers` database events. BC raises them only
//! when `GetDatabaseTableTriggerSetup` enabled them for the table (record/TestTriggerDispatchOrder.al:125-165, al-vm
//! `globaltriggers.rs`). So for a codeunit that ran in a session ([`note_stopped`]), the writes are those of its own
//! reach without those subscribers ([`StoppedSession::own_writes`]) when its session answers that no write of any of
//! them raises a `Global Triggers` event. The answer holds for BC's run only when nothing the codeunit does can change
//! it: the reach of the setup subscribers is known, writes nothing and reads no table and no global the codeunit's reach
//! or its run writes. Any other shape, and a codeunit refused before it started (no session), keeps the full reach.
//!
//! What a chain codeunit that was not run as a whole leaves for the later codeunits (`not_run_link`):
//! its OnRun's writes, under Disabled its tests' writes, under runner 130450 the numbers its tests
//! took through their own calls (tests and their handler functions, `handlers::unit_roots`), not what
//! its session wrote when it opened the company (the login); a codeunit that can leave none of these
//! leaves the state it was given. Entry points: `not_run_link`, `note_stopped`.

use super::blocked::tables_touched;
use super::run::Carried;
use super::written::{
    ReachFacts, ReachIndex, call_reach_facts, reach_facts, state, union_reach_facts_without_database_events,
};
use al_builtins::assumptions::{HitBits, add_hit_bits, take_hit_bits};
use al_sema::lower::Lowered;
use std::cell::RefCell;
use std::collections::BTreeSet;
use std::sync::Arc;

thread_local! {
    /// What the session of the last run link answered ([`note_stopped`]). The chain walk sets it to `Some(None)` before
    /// a run link and takes it after (`chain_walk.rs`); `None`: no chain walk asks.
    pub(crate) static STOPPED: RefCell<Option<Option<StoppedSession>>> = const { RefCell::new(None) };
}

/// What the session of a chain codeunit that left nothing known (`Carried`) answered at its end, for [`not_run_link`].
#[derive(Debug, Default)]
pub(crate) struct StoppedSession {
    /// The tables its reach writes whose write raises no `Global Triggers` event (al-vm
    /// `Session::write_raises_no_global_event`), asked with no row changed and no assumption reached.
    quiet: BTreeSet<u32>,
    /// The tables whose rows its run changed.
    changed: BTreeSet<u32>,
}

/// The reach of the subscribers of `Global Triggers` `GetDatabaseTableTriggerSetup` and `GetGlobalTableTriggerMask`:
/// the code a session's first write of a table runs to ask its setup. Kept per engine.
struct SetupAskReach(ReachFacts);

impl SetupAskReach {
    fn new(engine: &al_vm::Engine, lowered: &Lowered, index: &ReachIndex) -> SetupAskReach {
        let events = &engine.events;
        let roots: Vec<(usize, usize)> = ["getdatabasetabletriggersetup", "getglobaltabletriggermask"]
            .iter()
            .filter_map(|e| events.subscribers.get(&(events.global_key, e.to_string())))
            .flatten()
            .map(|s| (s.object, s.routine))
            .collect();
        SetupAskReach(union_reach_facts_without_database_events(
            events,
            lowered,
            index,
            &roots,
            &[],
        ))
    }
}

impl StoppedSession {
    /// What the roots `roots` write, and whether they change isolated storage or a number sequence, without the
    /// `Global Triggers` database events: when the own reach is known, the session answered for each table it writes
    /// that the write raises no event, and nothing the codeunit does can change that answer (the module header).
    /// `None`: the full reach counts.
    fn own_writes(
        &self,
        engine: &al_vm::Engine,
        lowered: &Lowered,
        index: &ReachIndex,
        roots: &[(usize, usize)],
    ) -> Option<(BTreeSet<u32>, bool)> {
        let own = union_reach_facts_without_database_events(&engine.events, lowered, index, roots, &[]);
        let ask = &engine.derived(|| SetupAskReach::new(engine, lowered, index)).0;
        let own_known = own.unknown.is_none() && !own.writes_any && own.writes.is_subset(&self.quiet);
        let ask_writes_nothing = ask.unknown.is_none()
            && !ask.writes_any
            && ask.writes.is_empty()
            && ask.state_writes == 0
            && ask.globals_written.is_empty();
        let ask_unchanged = !ask.reads_any
            && ask.touched.is_disjoint(&own.writes)
            && ask.touched.is_disjoint(&self.changed)
            && ask.globals_read.is_disjoint(&own.globals_written);
        (own_known && ask_writes_nothing && ask_unchanged).then(|| {
            let storage = own.state_writes & (state::ISOLATED_STORAGE | state::NUMBER_SEQUENCE) != 0;
            (own.writes, storage)
        })
    }
}

/// At the end of the run of chain codeunit `oi` that left nothing known (no [`Carried`]), while a chain walk asks
/// ([`STOPPED`]): asks `session` for each table the codeunit's reach writes whether a write of it raises a `Global
/// Triggers` event, and notes the tables its run changed since `changes_from`. The session ends after: what the asks run
/// reaches no test.
pub(crate) fn note_stopped(
    session: &mut al_vm::Session,
    engine: &Arc<al_vm::Engine>,
    lowered: &Lowered,
    oi: usize,
    changes_from: u64,
) {
    let asked = STOPPED.with(|s| matches!(*s.borrow(), Some(None)));
    if !asked || super::run::CARRIED.with(|c| c.borrow().is_some()) {
        return;
    }
    let index = engine.derived(|| ReachIndex::new(&engine.events, lowered));
    let roots = super::handlers::unit_roots(lowered, oi, true);
    let own = union_reach_facts_without_database_events(&engine.events, lowered, &index, &roots, &[]);
    let changed = session.store_mut().tables_changed_since(changes_from);
    let kept = take_hit_bits();
    let quiet = (own.writes.iter().copied())
        .filter(|&t| {
            let from = session.store_mut().change_counter();
            let off = session.write_raises_no_global_event(t);
            let unchanged = session.store_mut().change_counter() == from;
            off && unchanged && take_hit_bits() == HitBits::EMPTY
        })
        .collect();
    take_hit_bits();
    add_hit_bits(kept);
    STOPPED.with(|s| *s.borrow_mut() = Some(Some(StoppedSession { quiet, changed })));
}

/// What chain codeunit `oi`, which was not run (`why`), leaves for the later codeunits. `onrun_only`: it runs under
/// Codeunit or Function isolation, so its tests' rows do not carry. `stopped`: what its session answered
/// ([`note_stopped`]); `None` when it was refused before it started.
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
    let on_run = o
        .routines
        .iter()
        .position(|r| r.is_trigger && r.name.eq_ignore_ascii_case("OnRun"));
    let roots: Vec<(usize, usize)> = match onrun_only {
        true => on_run.map(|r| (oi, r)).into_iter().collect(),
        false => super::handlers::unit_roots(lowered, oi, true),
    };
    let own = stopped.and_then(|s| s.own_writes(engine, lowered, &index, &roots));
    let (tables, mut storage) = own.unwrap_or_else(|| {
        let mut tables = BTreeSet::new();
        let mut storage = false;
        for &(_, r) in &roots {
            let f = reach_facts(&engine.events, lowered, &index, oi, r);
            tables.extend(f.writes.iter().copied());
            if f.unknown.is_some() || f.writes_any {
                tables.extend(tables_touched(lowered, oi, r));
            }
            storage |= f.state_writes & (state::ISOLATED_STORAGE | state::NUMBER_SEQUENCE) != 0;
        }
        (tables, storage)
    });
    // The numbers its tests and the handler functions they name took: through their own calls ([`call_reach_facts`]). The event fan-out of a walk
    // reaches a number sequence from almost any record of Microsoft's apps, and so does the run of many later codeunits
    // (`carry_after.rs` `After::read_storage`): counting it would hold back much of the run for a codeunit
    // whose tests take no number (the BC 27.5 corpus run, corpus:"LGN Login Checklist Tests"), as `login.rs` does for the login.
    if onrun_only {
        storage |= super::handlers::unit_roots(lowered, oi, false).iter().any(|&(_, r)| {
            call_reach_facts(&engine.events, lowered, &index, oi, r).state_writes & state::NUMBER_SEQUENCE != 0
        });
    }
    if tables.is_empty() && !storage {
        return Carried::nothing();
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
    Carried {
        baseline: None,
        unknown: tables.clone(),
        tables,
        unfinished: Some(reason.clone()),
        everything: storage,
        storage_by_reach: false,
        storage_why: storage.then_some(reason),
        after_refused: None,
        as_started: false,
    }
}
