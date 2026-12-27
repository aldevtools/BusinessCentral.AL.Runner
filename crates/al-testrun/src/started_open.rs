//! What a session `StartSession` starts opens its company with (al-vm `started_open.rs` runs it): the Company Triggers,
//! `OnAfterInitialization` and `OnAfterLogin` subscribers of the apps under test and of the partner dependency apps, in the order
//! [`crate::install::open_order`] owns (corpus-pr2655:"LT COS Tests", assumption `started-session-company-open`). Not
//! measured, so not raised: `OnRegisterAssistedSetup` and Microsoft's own subscribers.
//!
//! `OnAfterInitialization` comes first, as in the test session (corpus-pr2935:"LT CO App Order Ses Tests"/StartedSessionRunsTheSameOrder):
//! System Application's OnCompanyOpen subscriber (codeunit 151, `Init`) raises it for every client type, without isolation,
//! and its OnCompanyOpenCompleted subscriber raises `OnAfterLogin`; codeunit 151 is the same in 27.5, 28.1, 29.0 and 29.1.
//! Entry point: [`plan`].

use crate::install::Opens;
use al_sema::lower::Lowered;
use al_vm::started_open::OpenStep;

/// The steps; [`OpenStep::Refused`] alone when a subscriber cannot run.
pub(crate) fn plan(lowered: &Lowered, events: &al_vm::events::Registry) -> Vec<OpenStep> {
    let taken = |o: usize| crate::install_orders::of_tested_or_partner_app(lowered, o);
    let raised = crate::login::events_raised_to(lowered, events, taken);
    let event = |name: &str| raised.iter().find(|e| e.event == name);
    let (initialization, login) = (event(crate::login::INITIALIZATION), event("onafterlogin"));
    let raises = (initialization.is_some(), login.is_some());
    let order = crate::install::open_order(lowered, events, |o, _| taken(o), raises, true).steps;
    let completed = events
        .subscribers
        .get(&(al_vm::events::COMPANY_TRIGGERS, "oncompanyopencompleted".to_string()));
    let is_completed = |s: (usize, usize)| completed.into_iter().flatten().any(|c| (c.object, c.routine) == s);
    let blocked = |&(o, r): &(usize, usize)| crate::runtime::blocked_reason(lowered, o, r);
    let steps: Vec<OpenStep> = (order.into_iter())
        .filter_map(|slot| match slot {
            Opens::Subscriber(o, r) if is_completed((o, r)) => Some(OpenStep::Completed(o, r)),
            Opens::Subscriber(o, r) => Some(OpenStep::Open(o, r)),
            Opens::Initialization => initialization.map(|e| OpenStep::Initialization {
                publisher: e.publisher,
                subscribers: e.subscribers.clone(),
            }),
            Opens::Login => login.map(|e| OpenStep::Login {
                publisher: e.publisher,
                subscribers: e.subscribers.clone(),
            }),
        })
        .collect();
    let refused = steps.iter().find_map(|step| match step {
        OpenStep::Open(o, r) | OpenStep::Completed(o, r) => blocked(&(*o, *r)),
        OpenStep::Initialization { subscribers, .. } | OpenStep::Login { subscribers, .. } => {
            subscribers.iter().find_map(blocked)
        }
        OpenStep::Refused(why) => Some(why.clone()),
    });
    refused.map_or(steps, |why| vec![OpenStep::Refused(why)])
}
