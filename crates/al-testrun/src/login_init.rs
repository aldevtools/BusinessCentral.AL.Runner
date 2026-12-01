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
//! nothing by itself ([`raise`]). A subscriber that fails while it runs leaves its codeunits' state refused to their
//! readers; a change of other session state that the static reach did not show opens the codeunit again on a new session
//! that does not raise the event (main's result).
//! Entry points: [`step`], [`raise`].

use crate::install::{NotOpened, call_before_first_test};
use crate::login::{LOGIN_RAISER, OwnEvent, own_event};
use crate::runtime::written::{ReachFacts, ReachIndex, login_subscriber_reach_facts};
use al_builtins::assumptions::{Assumption, add_hit_bits, take_hit_bits};
use al_builtins::value::{RtType, Value};
use al_ir::AFTER_INITIALIZATION;
use al_sema::lower::Lowered;
use al_vm::{Engine, Session};

/// The global of "System Initialization Impl." that `IsInProgress()` returns (System Application's code).
const IN_PROGRESS: &str = "InitializationInProgress";

/// The Company Triggers event whose subscriber in codeunit 151 raises `OnAfterInitialization`.
const COMPANY_OPEN: &str = "oncompanyopen";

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
/// - codeunit 151 is System Application's shape: a Boolean global `InitializationInProgress` and one automatic Company
///   Triggers `OnCompanyOpen` subscriber, the code that raises the event;
/// - every Company Triggers `OnCompanyOpen` subscriber of the apps under test is in a codeunit whose id is above 151 (the
///   order the probe measures);
/// - no subscriber is refused at lowering, and their static reach is fully known (`ReachFacts::unknown` none), changes no
///   session state (`state_writes` zero: WorkDate, language, bindings, number sequences, isolated storage, Random, files,
///   code the analysis does not follow) and touches no table that 151's subscriber writes before it raises the event
///   (System Application's Signup Context Values and login-time rows, review of PR 9925, H3).
fn measured(lowered: &Lowered, engine: &Engine, event: &OwnEvent) -> Option<(usize, usize)> {
    let objects = &lowered.program.objects;
    let raiser = (0..objects.len()).find(|&i| {
        lowered.dependency.get(i).copied().unwrap_or(false)
            && objects[i].is_kind(al_ir::ObjKind::Codeunit)
            && objects[i].id == Some(LOGIN_RAISER)
    })?;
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
    let mut left = ReachFacts::default();
    for &(o, r) in &event.subscribers {
        left.absorb(&login_subscriber_reach_facts(events, lowered, &index, o, r));
    }
    let before = login_subscriber_reach_facts(events, lowered, &index, init.object, init.routine);
    let reads_before = left.touched.iter().any(|t| before.writes.contains(t));
    (left.unknown.is_none() && left.state_writes == 0 && before.unknown.is_none() && !reads_before)
        .then_some((raiser, global))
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
    let change = at.changed(&session.left_stamp());
    // Static reach facts showed no change of session state ([`measured`]); the code they do not follow (the apps under
    // test's subscribers of a dependency app's event) still may. Every test reads WorkDate, the language and the bindings
    // (`state::READ_BY_ALL`), and a refusal of the readers of the other kinds would refuse tests main runs: the codeunit
    // opens again on a new session that does not raise the event, main's result (`install::Reopen::without_init`).
    let other = [
        (change.number_sequences, "a number sequence"),
        (change.isolated_storage, "isolated storage"),
        (change.random, "Random"),
    ];
    if let Some(state) = (change.session).or_else(|| other.iter().find(|(c, _)| *c).map(|&(_, what)| what)) {
        return Err(NotOpened {
            why: format!("{what} changed {state}, which its static reach did not show"),
            retry_without_init: true,
            ..NotOpened::default()
        });
    }
    session.mark_declared_form(&change);
    match ran {
        Ok(()) => {
            for &o in change.singles.keys() {
                session.mark_single_assumed(o, Assumption::TestSessionAfterInitialization);
            }
        }
        // What BC does after a subscriber fails here is not measured: what the raise changed is refused to its readers.
        Err(failed) => {
            let why: std::rc::Rc<str> = failed.why.into();
            for &o in change.singles.keys() {
                session.mark_single_unmeasured(o, why.clone());
            }
        }
    }
    Ok(session.store_mut().tables_changed_since(since))
}
