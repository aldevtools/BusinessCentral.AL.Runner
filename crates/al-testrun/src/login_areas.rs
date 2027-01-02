//! The step of Base Application's login code that sets the session's application areas: `LogInManagement.LogInStart` ends
//! with `Application Area Mgmt. Facade`.SetupApplicationArea() (codeunit 9179), right after it sets WorkDate
//! (`install::login_work_date`). Run only for a test codeunit under Disabled isolation on BC's TestRunnerHub, the one
//! runner that does not empty the areas again (al-vm `login_areas.rs`, assumption `disabled-login-application-areas`);
//! in every other run the step is left out. Entry point: [`set_up`], called by `install::test_session_company_open`
//! after the company-open subscribers.

use crate::runtime::{Assumed, watching_skipped_installs};
use al_sema::check::demand::{AREA_FACADE, LOGIN_AREAS};
use al_sema::lower::Lowered;
use al_vm::Session;

/// The one event the step raises: `Application Area Mgmt.`.GetApplicationAreas asks it for the list.
const LIST_EVENT: (u32, &str, &str) = (9178, "Application Area Mgmt.", "onbeforegetapplicationareas");

/// Runs the step in `session`, which opens the company. The login refuses nothing for it (CLAUDE.md, hard rule 4, shared
/// setup code): the areas stay empty, as before the step existed, when its code does not end, when it reads a table that a
/// `skipped` install leaves unknown, and when a subscriber of [`LIST_EVENT`] would run: a static one, or a `Manual` one that
/// is bound at this step. BC runs a static one once per run and serves the list it gives (measured on a standalone app); here
/// it would run again in each codeunit with a login of its own. A bound `Manual` one is not measured.
pub(crate) fn set_up(lowered: &Lowered, session: &mut Session, skipped: &[al_vm::SkippedInstall]) {
    if !(session.hub_disabled && session.isolation_from_hub && session.has_interactive_client())
        || session.areas_set_at_open()
    {
        return;
    }
    let objs = &lowered.program.objects;
    let facade = objs.heads().iter().position(|o| {
        o.is_kind(al_ir::ObjKind::Codeunit) && o.id == Some(AREA_FACADE.0) && o.name.eq_ignore_ascii_case(AREA_FACADE.1)
    });
    let Some((object, routine)) = facade.and_then(|object| {
        let named = |r: &al_ir::Routine| !r.is_trigger && r.params == 0 && r.name.eq_ignore_ascii_case(LOGIN_AREAS);
        Some((object, objs[object].routines.iter().position(named)?))
    }) else {
        return;
    };
    let engine = session.engine.clone();
    let before = al_builtins::assumptions::take_hit_bits();
    if crate::login::event_subscribers(lowered, &engine.events, LIST_EVENT)
        .any(|s| s.can_run(|object| session.is_bound_object(object)))
    {
        // Main's answer, so nothing read to find the subscriber is relied on.
        al_builtins::assumptions::take_hit_bits();
        al_builtins::assumptions::add_hit_bits(before);
        return session.login_left_no_areas();
    }
    let (called, unknown) = watching_skipped_installs(lowered, session, skipped, Assumed::Refused, |s| {
        let instance = s.codeunit_instance(object);
        s.call(object, routine, instance, Vec::new())
    });
    // Only a reader of the areas relies on what this code relied on.
    let marks = al_builtins::assumptions::take_hit_bits();
    al_builtins::assumptions::add_hit_bits(before);
    match (called, unknown) {
        (Ok(_), None) => session.login_set_areas(marks),
        _ => session.login_left_no_areas(),
    }
}
