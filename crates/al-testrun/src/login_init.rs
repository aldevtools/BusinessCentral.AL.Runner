//! "System Initialization".`OnAfterInitialization` in the test session (al-runner issue 9910). System Application's
//! "System Initialization Impl." (codeunit 151, [`crate::login::LOGIN_RAISER`]) raises it from its Company Triggers
//! `OnCompanyOpen` subscriber, so BC raises it once per test session, before the first test codeunit's OnRun, in the order
//! OnAfterInitialization, OnCompanyOpen, OnAfterLogin, OnCompanyOpenCompleted (corpus master
//! install-upgrade/IsInstallSessionTests.al:164; corpus PR 1803, events/platform-triggers/SiInitEventTests.al, merged,
//! not pinned yet).
//!
//! The runner raises it to the automatic subscribers of the apps under test only, where codeunit 151's `OnCompanyOpen`
//! subscriber runs among the apps under test's own (`install::open_test_session_company`, codeunit id order), through
//! assumption `test-session-after-initialization`. [`step`] raises it only for the shapes corpus PR 1803 measures
//! ([`measured`]); every other shape keeps main's result (not raised). Corpus PR 1803 measures what the subscribers leave
//! in SingleInstance codeunits: those are marked, and every read of them is a flagged pass. Rows they write go through the
//! Company Triggers rule (`CompanyOpenWrites`). For the raise only, 151's `InitializationInProgress` holds true on a
//! marked instance, so `IsInProgress()` reads true there and false after it (SiInitEventTests.al:51-59); that read flags
//! nothing by itself ([`raise`]).
//!
//! The raise is an allow-list, checked twice: before it, the subscribers' full static reach (a dependency app's events
//! and their subscribers included) holds only SingleInstance globals and rows of known tables, and calls only pure
//! builtins and the ones the probe calls inside the raise ([`only_measured_kinds`]);
//! after it, the session holds no change other than those ([`left_other_than_singles`]: a filter in filter group 1 is not
//! a fact of the static reach). A subscriber that fails, or a raise that left anything else, opens the codeunit again on
//! a new session that does not raise the event; every shape outside the allow-list keeps main's result (not raised).
//! Entry points: [`step`], [`raise`].

use crate::install::{NotOpened, call_before_first_test};
use crate::login::{LOGIN_RAISER, OwnEvent, own_event};
use crate::runtime::written::{
    ReachFacts, ReachIndex, login_subscriber_reach_facts, state, union_reach_facts_skipping,
};
use al_builtins::assumptions::{Assumption, add_hit_bits, take_hit_bits};
use al_builtins::value::{RtType, Value};
use al_ir::{AFTER_INITIALIZATION, SYSTEM_APPLICATION_APP_ID};
use al_sema::lower::Lowered;
use al_vm::{Engine, LeftChange, Session};

/// The global of "System Initialization Impl." that `IsInProgress()` returns (System Application's code).
const IN_PROGRESS: &str = "InitializationInProgress";

/// The Company Triggers event whose subscriber in codeunit 151 raises `OnAfterInitialization`.
const COMPANY_OPEN: &str = "oncompanyopen";

/// The builtins outside the pure ones (`ReachFacts::impure_builtins`) that the probe calls inside the raise: `Format` of
/// a value, with or without a length and a format number (corpus PR 1803, SiInitEventObjects.al, "LT IE9 Static Subs"
/// `Facts`: `Format(SysInit.IsInProgress())` reads `Yes` inside OnAfterInitialization, SiInitEventTests.al:51). The
/// probe's other reads there (the execution context, the company name) are not in it: the review of PR 9925 asks for
/// main's result for them.
const MEASURED_IN_RAISE: &[al_ir::BuiltinId] = &[al_builtins::builtin_id::ids::SYSTEM_FORMAT_1];

/// The test session's `OnAfterInitialization` raise ([`step`]): the apps under test's subscribers, and the global of
/// codeunit 151 that `IsInProgress()` returns (object, global).
pub(crate) struct InitRaise {
    pub event: OwnEvent,
    in_progress: (usize, usize),
}

/// The raise of the test session, when an app under test subscribes to `OnAfterInitialization` automatically, the
/// session has a client and the shape is one corpus PR 1803 measures ([`measured`]): placed at [`LOGIN_RAISER`] among the
/// `OnCompanyOpen` subscribers. `None` keeps main's result (not raised).
pub(crate) fn step(lowered: &Lowered, session: &Session) -> Option<InitRaise> {
    if session.is_clientless_session() {
        return None;
    }
    let event = own_event(lowered, &session.engine.events, AFTER_INITIALIZATION)
        .into_iter()
        .next()?;
    let in_progress = measured(lowered, &session.engine, &event)?;
    Some(InitRaise { event, in_progress })
}

/// Codeunit 151's global `IsInProgress()` returns, when the raise of `event` has the shape corpus PR 1803 measures
/// (SiInitEventObjects.al: subscribers that count calls and keep what they saw in a SingleInstance codeunit, apps whose
/// codeunit ids are above 151):
/// - the publisher (codeunit 150) and codeunit 151 are System Application's ([`is_system_application`]), and 151 has
///   System Application's shape: a Boolean global `InitializationInProgress` and one automatic Company Triggers
///   `OnCompanyOpen` subscriber, the code that raises the event;
/// - every Company Triggers `OnCompanyOpen` subscriber of the apps under test is in a codeunit whose id is above 151 (the
///   order the probe measures);
/// - no subscriber is refused at lowering, and their full static reach holds only what the entry names
///   ([`only_measured_kinds`]).
fn measured(lowered: &Lowered, engine: &Engine, event: &OwnEvent) -> Option<(usize, usize)> {
    let objects = &lowered.program.objects;
    let raiser = (0..objects.len()).find(|&i| {
        lowered.dependency.get(i).copied().unwrap_or(false)
            && objects[i].is_kind(al_ir::ObjKind::Codeunit)
            && objects[i].id == Some(LOGIN_RAISER)
            && is_system_application(lowered, i)
    })?;
    if !is_system_application(lowered, event.publisher.0) {
        return None;
    }
    let is_flag = |s: &al_ir::Slot| s.name.eq_ignore_ascii_case(IN_PROGRESS) && s.ty == RtType::Boolean;
    let global = objects[raiser].globals.iter().position(is_flag)?;
    let events = &engine.events;
    let company_open = events
        .subscribers
        .get(&(al_vm::events::COMPANY_TRIGGERS, COMPANY_OPEN.to_string()))?;
    let own_above_151 = company_open
        .iter()
        .filter(|s| !s.manual && !lowered.dependency[s.object])
        .all(|s| objects[s.object].id.is_some_and(|id| id > LOGIN_RAISER));
    let mut init = company_open.iter().filter(|s| !s.manual && s.object == raiser);
    let (Some(init), None) = (init.next(), init.next()) else {
        return None;
    };
    if !own_above_151
        || (event.subscribers.iter()).any(|&(o, r)| crate::runtime::blocked_reason(lowered, o, r).is_some())
    {
        return None;
    }
    let index = engine.derived(|| ReachIndex::new(events, lowered));
    let left = union_reach_facts_skipping(events, lowered, &index, &event.subscribers, &[]);
    let before = login_subscriber_reach_facts(events, lowered, &index, init.object, init.routine);
    only_measured_kinds(&left, &before).then_some((raiser, global))
}

/// Whether object `o` belongs to System Application (its app id, [`al_ir::SYSTEM_APPLICATION_APP_ID`]): a dependency
/// app's own codeunits 150 and 151 may never raise the event (review of PR 9925, merge train 9939).
fn is_system_application(lowered: &Lowered, o: usize) -> bool {
    let app = lowered.program.objects.get(o).map(|h| h.app as usize);
    (app.and_then(|a| lowered.program.apps.get(a)))
        .is_some_and(|a| a.id.eq_ignore_ascii_case(SYSTEM_APPLICATION_APP_ID))
}

/// The allow-list of the raise: `left`, the full static reach of the subscribers (their calls, the objects they run, the
/// triggers and the subscribers of every event that reach raises, a dependency app's included), holds only the kinds of
/// state the entry names, and `before`, the reach of 151's `OnCompanyOpen` subscriber, is known:
/// - the reach is fully known (no refused routine, no run by an id known only at run time);
/// - it changes no session state and reads none (language, WorkDate, bindings, number sequences, isolated storage,
///   Random, files, HTTP, code the analysis does not follow), but the transaction type, which every row write reads
///   (a write the transaction type does not allow fails, and a failing subscriber keeps main's result, [`raise`]);
/// - every builtin it calls is pure (`ReachFacts::impure_builtins` is empty) or one of [`MEASURED_IN_RAISE`]: a read of
///   WorkDate, the language, the clock, the user, the client or the execution context is not measured inside the raise;
/// - it opens no `RecordRef`, `FieldRef` or `KeyRef` (it may read or write any table) and writes no table that is known
///   only at run time;
/// - the tables it reads or writes are known, and 151's subscriber writes none of them before the raise (System
///   Application's Signup Context Values and login-time rows, review of PR 9925, H3).
///
/// Codeunit globals and rows of known tables are what the entry names: SingleInstance globals are marked (`raise`), rows
/// go through the Company Triggers rule (`install::CompanyOpenWrites`). Every field of [`ReachFacts`] is named here, so a
/// new kind of fact fails to compile until it is judged.
fn only_measured_kinds(left: &ReachFacts, before: &ReachFacts) -> bool {
    let ReachFacts {
        touched,
        writes: _,
        inserts: _,
        writes_any,
        persistent_writes: _,
        recordref_writes,
        reads_any,
        globals_read: _,
        globals_written: _,
        state_reads,
        state_writes,
        unknown,
        report_cannot_run,
        impure_builtins,
    } = left;
    unknown.is_none()
        && report_cannot_run.is_none()
        && impure_builtins.iter().all(|id| MEASURED_IN_RAISE.contains(id))
        && (*state_reads == 0 || *state_reads == state::TRANSACTION_TYPE)
        && *state_writes == 0
        && !reads_any
        && !writes_any
        && !recordref_writes
        && before.unknown.is_none()
        && touched.is_disjoint(&before.writes)
}

/// Raises `OnAfterInitialization` to the apps under test's own subscribers ([`step`]). Returns the tables they changed
/// (the caller applies the Company Triggers rule to them).
pub(crate) fn raise(
    lowered: &Lowered,
    session: &mut Session,
    init: &InitRaise,
) -> Result<std::collections::BTreeSet<u32>, NotOpened> {
    let event = &init.event;
    let since = session.store_mut().change_counter();
    let at = session.left_stamp();
    let (po, pr) = event.publisher;
    let what = "OnAfterInitialization raised to the subscribers of the apps under test";
    // Inside BC's raise "System Initialization Impl." holds InitializationInProgress true, so IsInProgress() reads true
    // there (corpus PR 1803, SiInitEventTests.al:51-59): the runner serves that global for the raise. A read of it marks
    // the entry; what the subscribers leave from it is marked on its own (the singles below, the rows by the caller), so
    // the read's mark is not kept for the session (review of PR 9925, H2).
    let outside = take_hit_bits();
    let ran = session.with_single_global_assumed(
        init.in_progress,
        Value::Boolean(true),
        Assumption::TestSessionAfterInitialization,
        |s| call_before_first_test(lowered, s, what, |s| s.raise_to(po, pr, &event.subscribers)),
    );
    add_hit_bits(outside | take_hit_bits().without(Assumption::TestSessionAfterInitialization));
    let after = session.left_stamp();
    let change = at.changed(&after);
    let why = match &ran {
        Err(failed) => Some(format!("{what} failed: {}", failed.why)),
        Ok(()) => left_other_than_singles(&change, !at.group1_changed(&after).is_empty())
            .map(|state| format!("{what} changed {state}, which its static reach did not show")),
    };
    if let Some(why) = why {
        return Err(NotOpened {
            why,
            retry_without_init: true,
            ..NotOpened::default()
        });
    }
    session.mark_declared_form(&change);
    for &o in change.singles.keys() {
        session.mark_single_assumed(o, Assumption::TestSessionAfterInitialization);
    }
    Ok(session.store_mut().tables_changed_since(since))
}

/// The run-time allow-list of the raise: what it left (`change`, and `group1`: a filter in filter group 1 changed) other
/// than the globals of SingleInstance codeunits (and rows, which the caller takes), named for the reason text; `None`
/// when nothing else.
/// Anything else keeps main's result, by the codeunit opening again on a new session that does not raise the event
/// (`install::Reopen::without_init`): every test reads WorkDate, the language and the bindings (`state::READ_BY_ALL`), and
/// a filter in filter group 1 holds on every record of its table, so refusing the readers would refuse tests main runs.
/// The static allow-list ([`only_measured_kinds`]) keeps these out already; this catches what the static reach does not
/// show (a filter in filter group 1 is not a fact of the reach).
fn left_other_than_singles(change: &LeftChange, group1: bool) -> Option<&'static str> {
    let LeftChange {
        session,
        number_sequences,
        isolated_storage,
        random,
        singles: _,
        declared_form: _,
    } = change;
    let other = [
        (*number_sequences, "a number sequence"),
        (*isolated_storage, "isolated storage"),
        (*random, "Random"),
        (group1, "a filter in filter group 1"),
    ];
    session.or_else(|| other.iter().find(|(c, _)| *c).map(|&(_, what)| what))
}
