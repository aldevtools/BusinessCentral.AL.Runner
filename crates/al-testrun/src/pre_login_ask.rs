//! The `Global Triggers` setup ask a test session makes before it opens the company (al-runner issue 9977).
//!
//! BC asks the setup of a table once per session, at the session's first write to it (al-vm `globaltriggers.rs`
//! `global_setup`), and the session start writes too: one platform write comes before `Company Triggers`.`OnCompanyOpen`,
//! with a company open and the Normal execution context, so a setup-ask subscriber that fills a cache fills it there,
//! before the login (corpus PR 1839, `PreLoginAskTests.al`: :274 one ask before OnCompanyOpen, :275 a company, :276 Normal
//! context, :277 each table once, :280-:281 no ask of the test runner's tables before the login; the file header, :15-:27,
//! names the platform write's table, User Personalization 2000000073, measured outside CI on the BcContainerHelper route).
//! The probe is not pinned: the ask runs through assumption `pre-login-setup-ask`.
//!
//! The runtime makes that one ask ([`ask`]) where the probe measured the shape this issue needs ([`applies`]); every
//! other session keeps main's order, where the first ask is the first write after the login. The ask goes through the one
//! owner of the setup cache (al-vm `Session::ask_database_triggers`), so a later write of the table asks nothing more.
//! Entry points: [`applies`], [`ask`].

use crate::install::NotOpened;
use crate::partner_login::PartnerLogin;
use al_builtins::assumptions::{Assumption, assume};
use al_sema::lower::Lowered;
use al_vm::Session;

/// The table the session start writes before OnCompanyOpen: User Personalization (the file header of corpus PR 1839
/// `PreLoginAskTests.al`, :15-:16, :22-:24).
const PRE_LOGIN_WRITE: u32 = 2000000073;

/// The object index of [`PRE_LOGIN_WRITE`] when the session start asks its setup before the login, else `None`. The shape
/// the probe measured, every fact by equality: a session with an interactive client (Web, the test session of the pin
/// corpus:"LGN Login Checklist Tests"/LoginChecklist_FirstTest_WhatTheSessionSaw), not watched (Codeunit isolation, a client;
/// `login::watched`), whose login is not raised through Microsoft's code (`login::raises`), in which a partner dependency
/// app's "System Initialization".`OnAfterLogin` subscriber runs (`partner_login::subscribers`; corpus PR 1839 :282-:283, a
/// login subscriber of the test app's side that writes its own table) and a setup-ask subscriber of a partner app answers
/// the ask (`login_ask_cache::setup_subscribers`), with the table compiled.
pub(crate) fn applies(
    lowered: &Lowered,
    session: &Session,
    watched: Option<&'static str>,
    raised: bool,
) -> Option<usize> {
    let engine = &session.engine;
    let objs = &lowered.program.objects;
    let shape = session.has_interactive_client()
        && watched.is_none()
        && !raised
        && !crate::partner_login::subscribers(lowered, &engine.events, raised, watched).is_empty()
        && (crate::login_ask_cache::setup_subscribers(lowered, &engine.events).iter())
            .any(|&(o, _)| crate::install_orders::is_partner(lowered, objs[o].app));
    shape.then(|| {
        (0..objs.len()).find(|&o| {
            objs[o].is_kind(al_ir::ObjKind::Table) && objs[o].id == Some(PRE_LOGIN_WRITE) && objs[o].table.is_some()
        })
    })?
}

/// Makes the setup ask of [`applies`], before the login code runs, and returns what it left as the first stretch of the
/// login's one watch window (`partner_login::Asked`): each SingleInstance codeunit it changed is judged once by the login's
/// keep rules, joined to the login's change of it (`partner_login::raise`), and carries assumption `pre-login-setup-ask`
/// until then (`Asked::guard`). Its answer is marked (al-vm `Session::mark_setup_assumed`: a later use of it marks the
/// entry). A codeunit it left holding a codeunit a call made is marked as after every step (`Session::mark_declared_form`).
/// Any other change it made (rows, a group 1 filter, the session state of al-vm `LeftChange`) marks the entry for every
/// test of the session. `Err` when the ask did not end (a refusal, an AL error of a subscriber: the probe measured none).
/// A read or write of a table of a skipped install (`skipped`) refuses it, as in the code after it
/// (`install::test_session_company_open`).
pub(crate) fn ask(
    lowered: &Lowered,
    session: &mut Session,
    skipped: &[al_vm::SkippedInstall],
    watched: Option<&'static str>,
    raised: bool,
) -> Result<PartnerLogin, NotOpened> {
    let Some(table) = applies(lowered, session, watched, raised) else {
        return Ok(PartnerLogin::default());
    };
    let who = "the Global Triggers setup ask of the platform's write before OnCompanyOpen";
    let assumed = crate::runtime::Assumed::Marked;
    let before = session.left_stamp();
    let since = session.store_mut().change_counter();
    let stamped = crate::partner_login::raise_watched(lowered, session);
    let mut notes = al_vm::WatchNotes::default();
    match crate::runtime::watching_skipped_installs(lowered, session, skipped, assumed, |s| {
        crate::install::call_before_first_test(lowered, s, who, |s| {
            s.watch_global_trigger_changes(stamped);
            let asked = s.ask_database_triggers(table);
            notes = s.take_global_trigger_changes();
            asked.map(|_| ())
        })
    }) {
        (Ok(()), Some(why)) => return Err(format!("{who} {why}").into()),
        (asked, _) => asked?,
    }
    session.mark_setup_assumed(table, Assumption::PreLoginSetupAsk);
    let after = session.left_stamp();
    let mut change = before.changed(&after);
    session.mark_declared_form(&change);
    let singles = std::mem::take(&mut change.singles);
    let store = session.store_mut();
    let rows = store.virtual_write_pending() || !store.tables_changed_since(since).is_empty();
    let filters = !before.group1_changed(&after).is_empty();
    if rows || filters || !change.is_empty() {
        assume(Assumption::PreLoginSetupAsk);
    }
    let asked = crate::partner_login::Asked { singles, notes };
    asked.guard(session);
    Ok(PartnerLogin::starting_with(asked))
}
