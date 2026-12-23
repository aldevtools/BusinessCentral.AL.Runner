//! `InstallFacts::created_at`: whether a test may read SystemCreatedAt of the install rows of an app with two or more install
//! routines in one part (assumption `install-row-created-at`). Entry: [`add`].

use crate::baseline::other_inserts;
use crate::install::{Closure, Order, label, order_of};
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
