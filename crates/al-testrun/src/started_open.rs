//! What a session `StartSession` starts opens its company with (al-vm `started_open.rs` runs it): the Company Triggers and
//! `OnAfterLogin` subscribers of the apps under test and of the partner dependency apps, in the order
//! [`crate::install::open_order`] owns (corpus-pr2655:"LT COS Tests", assumption `started-session-company-open`). Not
//! measured, so not raised: `OnAfterInitialization`, `OnRegisterAssistedSetup` and Microsoft's own subscribers. Entry points:
//! [`plan`], [`can_run`].

use crate::install::Opens;
use al_ir::{BinOp, Const, Expr, Stmt};
use al_sema::lower::Lowered;
use al_vm::started_open::OpenStep;

/// The steps, none when a subscriber cannot run: the session then goes on as if none had run.
pub(crate) fn plan(lowered: &Lowered, events: &al_vm::events::Registry) -> Vec<OpenStep> {
    let taken = |o: usize| crate::install_orders::of_tested_or_partner_app(lowered, o);
    let subscribers: Vec<(usize, usize)> = (crate::login::after_login_subscribers(lowered, events).iter().copied())
        .filter(|&(o, _)| taken(o))
        .collect();
    let login = crate::login::after_login_publisher(lowered, events).filter(|_| !subscribers.is_empty());
    let order = crate::install::open_order(lowered, events, |o, _| taken(o), (false, login.is_some()), true).steps;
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

/// The subscribers of the apps [`plan`] takes to every event of the company open and of the login that a session BC started
/// raises, whether the plan raises them or not (`runtime/not_run_link.rs`). The login events of "Guided Experience" are not
/// among them: Base Application's "Checklist Events" raises them for a Web, Windows or Desktop client only, and a started
/// session is a Background one. Nor is a subscriber that does nothing in a started session ([`leaves_at_once`]).
pub(crate) fn can_run(lowered: &Lowered, events: &al_vm::events::Registry) -> Vec<(usize, usize)> {
    let taken = |o: usize| crate::install_orders::of_tested_or_partner_app(lowered, o);
    let mut subscribers = crate::install::company_open_subscribers(lowered, events, taken);
    subscribers.extend(crate::login::system_initialization_subscribers(lowered, events, taken));
    subscribers.retain(|&(o, r)| !leaves_at_once(&lowered.program.objects[o].routines[r].body));
    subscribers
}

/// Whether `body` starts with `if Session.GetExecutionContext() <> C then exit;` for a context C other than Normal. The
/// company open of a session outside install and upgrade code has the context Normal (corpus:"LT BF Company Open Tests",
/// events/platform-triggers/BfCompanyOpenTests.al:30), and the VM gives a started session the same one.
fn leaves_at_once(body: &[Stmt]) -> bool {
    use al_builtins::builtin_id::ids::SESSION_GETEXECUTIONCONTEXT_1;
    let first = body.iter().find(|s| !matches!(s, Stmt::Pos(_)));
    let Some(Stmt::If(Expr::Binary(BinOp::Ne, context, other), leave, otherwise)) = first else {
        return false;
    };
    let normal = al_builtins::sysenum::members("ExecutionContext").and_then(|m| m.iter().position(|m| *m == "Normal"));
    let not_normal = matches!(&**other, Expr::Const(Const::Option(c, _)) if normal.is_some_and(|n| *c != n as i32));
    matches!(
        &**context,
        Expr::Builtin {
            id: SESSION_GETEXECUTIONCONTEXT_1,
            ..
        }
    ) && not_normal
        && otherwise.is_empty()
        && matches!(
            leave.iter().find(|s| !matches!(s, Stmt::Pos(_))),
            Some(Stmt::Exit(None))
        )
}
