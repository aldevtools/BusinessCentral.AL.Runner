//! What a session `StartSession` starts opens its company with (al-vm `started_open.rs` runs it): the Company Triggers and
//! `OnAfterLogin` subscribers of the apps under test and of the partner dependency apps, in the order
//! [`crate::install::open_order`] owns (corpus-pr2501:"LT COS Tests", assumption `started-session-company-open`). Not
//! measured, so not raised: `OnAfterInitialization`, `OnRegisterAssistedSetup` and Microsoft's own subscribers. Entry point:
//! [`plan`].

use crate::install::Opens;
use al_sema::lower::Lowered;
use al_vm::started_open::OpenStep;

/// The steps, none when a subscriber cannot run: the session then goes on as if none had run.
pub(crate) fn plan(lowered: &Lowered, events: &al_vm::events::Registry) -> Vec<OpenStep> {
    let taken = |o: usize| {
        !lowered.dependency[o] || crate::install_orders::is_partner(lowered, lowered.program.objects[o].app)
    };
    let subscribers: Vec<(usize, usize)> = (crate::login::after_login_subscribers(lowered, events).iter().copied())
        .filter(|&(o, _)| taken(o))
        .collect();
    let login = crate::login::after_login_publisher(lowered, events).filter(|_| !subscribers.is_empty());
    let order = crate::install::open_order(
        lowered,
        events,
        |o, _| taken(o),
        (false, login.is_some()),
        Some(&|_| true),
    );
    let completed = events
        .subscribers
        .get(&(al_vm::events::COMPANY_TRIGGERS, "oncompanyopencompleted".to_string()));
    let is_completed = |s: (usize, usize)| completed.into_iter().flatten().any(|c| (c.object, c.routine) == s);
    let blocked = |&(o, r): &(usize, usize)| crate::runtime::blocked_reason(lowered, o, r).is_some();
    let steps: Vec<OpenStep> = (order.into_iter())
        .filter_map(|slot| match slot {
            Opens::Subscriber(o, r) if is_completed((o, r)) => Some(OpenStep::Completed(o, r)),
            Opens::Subscriber(o, r) => Some(OpenStep::Open(o, r)),
            Opens::Initialization => None,
            Opens::Login => login.map(|publisher| OpenStep::Login {
                publisher,
                subscribers: subscribers.clone(),
            }),
        })
        .collect();
    let refused = steps.iter().any(|step| match step {
        OpenStep::Open(o, r) | OpenStep::Completed(o, r) => blocked(&(*o, *r)),
        OpenStep::Login { subscribers, .. } => subscribers.iter().any(blocked),
    });
    if refused { Vec::new() } else { steps }
}
