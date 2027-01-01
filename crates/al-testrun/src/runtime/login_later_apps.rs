//! Whether a login met an app that is installed after the app whose login subscriber it runs (al-runner issue 12677,
//! assumption `partner-login-isolated-storage`). BC logs in at the publish of that app, before the later apps are there; the
//! logins that run aside (`login_settled.rs`) find them all, so they agree with each other and not with BC. Such a login is
//! not settled: the codeunit is not run (main's answer).
//!
//! Later is every app but Microsoft's that the login's app does not depend on ([`later_apps`]): of two independent apps the
//! tool decides which comes first. With login subscribers of several partner apps, each of them counts.
//!
//! A login meets a later app by ([`meets`]):
//! - its code: a subscriber of any event, a trigger of a table extension, an implementer, a codeunit run by number;
//! - its tables and fields, used or named by a number or a text (al-vm `login_routines.rs`);
//! - its install codeunits: their code changes a table the login used, or runs an object of the login's app, which could
//!   write that app's isolated storage;
//! - its declarations: a value it adds to an enum, a property it changes of a field (caption, relation), where the login
//!   calls a method that can tell (al-vm `login_touched.rs`, `names_declared`).

use crate::write_reach::{Bodies, tables_changed_or_loaded};
use al_ir::ObjKind;
use al_sema::lower::Lowered;
use al_vm::Session;
use std::collections::BTreeSet;

/// The apps that may be installed after one of `login`, the apps with a login subscriber.
fn later_apps(lowered: &Lowered, session: &Session, login: &BTreeSet<u32>) -> BTreeSet<u32> {
    let depends = |a: u32, b: u32| {
        let apps = &session.engine.events.apps;
        apps.answer(|graph| graph.depends(a as usize, b as usize))
    };
    (0..lowered.program.apps.len() as u32)
        .filter(|&app| {
            let after = |&of: &u32| {
                app != of && !depends(of, app) && (crate::install_orders::is_partner(lowered, app) || depends(app, of))
            };
            login.iter().any(after)
        })
        .collect()
}

/// Whether the login of `session`, which just ran, met an app installed later (module header).
pub(super) fn meets(lowered: &Lowered, session: &Session) -> bool {
    let objects = &lowered.program.objects;
    let login: BTreeSet<u32> = crate::partner_login::subscribers(lowered, &session.engine.events, false, None)
        .into_iter()
        .map(|(o, _)| objects[o].app)
        .collect();
    let later = later_apps(lowered, session, &login);
    if !session.login_apps().is_disjoint(&later) {
        return true;
    }
    let of_later = || (objects.heads().iter().enumerate()).filter(|(_, head)| later.contains(&head.app));
    if session.login_names_declared() && of_later().any(|(o, _)| changes_a_declaration(lowered, o)) {
        return true;
    }
    let installs: Vec<_> = of_later()
        .filter(|(_, head)| crate::install::is_install(head))
        .flat_map(|(o, _)| (0..objects[o].routines.len()).map(move |routine| (o, routine)))
        .collect();
    let bodies = session.engine.derived(Bodies::default);
    let runs_login_app = |&(o, routine): &(usize, usize)| {
        let code = crate::install::closure(lowered, o, routine);
        code.objects.iter().any(|&o| login.contains(&objects[o].app))
    };
    !tables_changed_or_loaded(lowered, &bodies, installs.iter().copied()).is_disjoint(&session.login_tables())
        || installs.iter().any(runs_login_app)
}

/// Whether extension `object` adds enum values or changes properties of a field.
fn changes_a_declaration(lowered: &Lowered, object: usize) -> bool {
    let object = &lowered.program.objects[object];
    object.is_kind(ObjKind::EnumExtension) || !object.modified_fields.is_empty()
}
