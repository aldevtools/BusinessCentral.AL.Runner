//! `InstallFacts::created_at`: whether a test may read SystemCreatedAt of the install rows of an app with two or more install
//! routines in one part (assumption `install-row-created-at`). Entries: [`add`], then [`refuse_company_open_tables`].

use crate::baseline::other_inserts;
use crate::install::{Closure, Order, closure, company_open_subscribers, label, order_of};
use al_sema::lower::Lowered;
use al_vm::InstallFacts;

/// Adds the facts of one app and part: its install `routines` with their `closures`. Called for every part, also one with a
/// single routine: a plain `Insert()` there refuses the table too. A table is served when every routine that writes it adds
/// its rows with `if Record.Insert() then` (the form of every row the three cases of the entry read)
/// and stands in a known order to every other routine of the part. A plain `Insert()` is not: whether BC stamps it before
/// a later checked insert is not measured (docs/probes-needed.md). `unordered` says why two routines have no known order.
pub(crate) fn add(
    lowered: &Lowered,
    routines: &[(usize, usize)],
    closures: &[Closure],
    unordered: &dyn Fn(usize, usize) -> String,
    out: &mut InstallFacts,
) {
    for (i, c) in closures.iter().enumerate() {
        let mut assumed = std::collections::BTreeSet::new();
        let mut refused = None;
        for j in (0..routines.len()).filter(|&j| j != i) {
            match order_of(lowered, routines[i], routines[j]) {
                Order::Pinned => {}
                Order::Assumed(a) => {
                    assumed.insert(a);
                }
                Order::Unknown => refused = refused.or_else(|| Some(unordered(i, j))),
            }
        }
        let others = other_inserts(lowered, routines[i].0, routines[i].1);
        for &t in c.written.union(&others) {
            let why = refused.clone().or_else(|| {
                others.contains(&t).then(|| {
                    format!(
                        "{} adds rows to it in another way than `if Insert() then`, and when BC stamps such a row is not pinned (issue 11009)",
                        label(lowered, routines[i].0, routines[i].1)
                    )
                })
            });
            let fact = out
                .created_at
                .entry(t as usize)
                .or_insert_with(|| Ok(Default::default()));
            match (why, &mut *fact) {
                (_, Err(_)) => {}
                (Some(why), fact) => *fact = Err(why),
                (None, Ok(ids)) => ids.extend(&assumed),
            }
        }
    }
}

/// Refuses every table a Company Triggers or login subscriber of an app under test writes. The install session of every
/// app installed later runs those subscribers too, so the table can hold rows of several install sessions, and which apps
/// are installed later is a fact of the environment (issue 11009:
/// corpus-pr2395:"LT IC Install CCT Tests"/InstallSession_CanCreateTask_InSubscribers reads rows of one session).
pub(crate) fn refuse_company_open_tables(lowered: &Lowered, events: &al_vm::events::Registry, out: &mut InstallFacts) {
    let opens = company_open_subscribers(lowered, events, |o| !lowered.dependency[o]);
    let logins = crate::login::install_events(lowered, events)
        .into_iter()
        .flat_map(|e| e.subscribers);
    for (o, r) in opens.into_iter().chain(logins) {
        for t in closure(lowered, o, r).written {
            if let Some(fact @ Ok(_)) = out.created_at.get_mut(&(t as usize)) {
                *fact = Err(format!(
                    "{} writes it whenever a company opens, so other install sessions can have added rows (issue 11009)",
                    label(lowered, o, r)
                ));
            }
        }
    }
}
