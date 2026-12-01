//! "System Initialization".`OnAfterInitialization` in the test session (al-runner issue 9910). System Application's
//! "System Initialization Impl." (codeunit 151, [`crate::login::LOGIN_RAISER`]) raises it from its Company Triggers
//! `OnCompanyOpen` subscriber, so BC raises it once per test session, before the first test codeunit's OnRun, in the order
//! OnAfterInitialization, OnCompanyOpen, OnAfterLogin, OnCompanyOpenCompleted (corpus master
//! install-upgrade/IsInstallSessionTests.al:164; corpus PR 1803, events/platform-triggers/SiInitEventTests.al, open).
//!
//! The runner raises it to the automatic subscribers of the apps under test only ([`step`]), where codeunit 151's
//! `OnCompanyOpen` subscriber runs among the apps under test's own (`install::open_test_session_company`, codeunit id
//! order), through assumption `test-session-after-initialization` (corpus PR 1803). Corpus PR 1803 measures only what the
//! subscribers leave in SingleInstance codeunits: those are marked, and every read of them is a flagged pass. Refused
//! ([`raise`]): rows the subscribers write a test can read (the Company Triggers rule, `CompanyOpenWrites`), other session
//! state they change, and a run of codeunit 151 inside them (`IsInProgress()` reads true there on BC; the runner does
//! not run 151's raise). Main's result (not raised): a session without a client, and the dependency apps' subscribers.
//! Entry points: [`step`], [`raise`].

use crate::install::{NotOpened, call_before_first_test};
use crate::login::{LOGIN_RAISER, OwnEvent, own_event};
use al_ir::AFTER_INITIALIZATION;
use al_builtins::assumptions::Assumption;
use al_sema::lower::Lowered;
use al_vm::Session;

/// The test session's `OnAfterInitialization` raise, when an app under test subscribes to it automatically and the session
/// has a client: placed at [`LOGIN_RAISER`] among the `OnCompanyOpen` subscribers.
pub(crate) fn step(lowered: &Lowered, session: &Session) -> Option<OwnEvent> {
    if session.is_clientless_session() {
        return None;
    }
    own_event(lowered, &session.engine.events, AFTER_INITIALIZATION).into_iter().next()
}

/// Raises `OnAfterInitialization` to the apps under test's own subscribers of `event` ([`step`]). Returns the tables
/// they changed (the caller applies the Company Triggers rule to them).
pub(crate) fn raise(
    lowered: &Lowered,
    session: &mut Session,
    event: &OwnEvent,
) -> Result<std::collections::BTreeSet<u32>, NotOpened> {
    for &(o, r) in &event.subscribers {
        if let Some(reason) = crate::runtime::blocked_reason(lowered, o, r) {
            let why = format!(
                "OnAfterInitialization subscriber {} before the first test: {reason}",
                crate::install::label(lowered, o, r)
            );
            return Err(NotOpened::refused_at_lowering(why, o, r));
        }
    }
    let objects = &lowered.program.objects;
    let raiser = (0..objects.len()).find(|&i| {
        lowered.dependency.get(i).copied().unwrap_or(false)
            && objects[i].is_kind(al_ir::ObjKind::Codeunit)
            && objects[i].id == Some(LOGIN_RAISER)
    });
    let since = session.store_mut().change_counter();
    let at = session.left_stamp();
    let (po, pr) = event.publisher;
    let what = "OnAfterInitialization raised to the subscribers of the apps under test";
    call_before_first_test(lowered, session, what, |s| s.raise_to(po, pr, &event.subscribers))?;
    let change = at.changed(&session.left_stamp());
    // Inside BC's raise "System Initialization Impl." holds IsInProgress() true (corpus PR 1803, SiInitEventTests.al,
    // LT IE9 Tests A); the runner does not run 151's raise, so a subscriber that ran 151 read another value.
    if raiser.is_some_and(|i| session.has_single_instance(i)) {
        return Err(format!("{what} ran \"System Initialization Impl.\" (IsInProgress() and the other state it holds while it raises OnAfterInitialization are not modelled)").into());
    }
    if let Some(state) = change.session {
        return Err(format!("{what} changed {state}: what BC leaves there is not measured (corpus PR 1803)").into());
    }
    if change.number_sequences || change.isolated_storage || change.random {
        return Err(format!(
            "{what} changed a number sequence, isolated storage or Random: what BC leaves there is not measured (corpus PR 1803)"
        )
        .into());
    }
    session.mark_declared_form(&change);
    for &o in change.singles.keys() {
        session.mark_single_assumed(o, Assumption::TestSessionAfterInitialization);
    }
    Ok(session.store_mut().tables_changed_since(since))
}
