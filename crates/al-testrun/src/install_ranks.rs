//! Each app's place in the install order (ADR-082). [`install_ranks`] is the declared order, BcContainerHelper's sort of
//! the run's list (decision 1); [`arranged_ranks`] is the order of the stability dimension `order.installs` (decision 3):
//! the partner apps of the declared order in another order where dependency order allows, every other app in its place.
//! Owner of both: `install::InstallView`, which reads them.

use crate::stability::MethodOrder;

/// Each app's place in the install order (ADR-082 decision 1), as BcContainerHelper's `Sort-AppFilesByDependencies`
/// sorts a publish list (6.1.20, `Sort-AppFilesByDependencies.ps1`): the apps named `Application` first (`:156`), then
/// the apps of `list` (indexes into `direct`) in list order (`:157`); an app already added is skipped (`:85`), else its
/// dependencies are added first, in app.json order, depth-first (`:87`, `:113-118`), then the app (`:88`).
pub(crate) fn install_ranks(direct: &[Vec<u32>], names: &[&str], list: &[usize]) -> Vec<usize> {
    fn add(a: usize, direct: &[Vec<u32>], rank: &mut [usize], visiting: &mut [bool], next: &mut usize) {
        if rank[a] != usize::MAX || visiting[a] {
            return;
        }
        visiting[a] = true;
        for &d in &direct[a] {
            add(d as usize, direct, rank, visiting, next);
        }
        rank[a] = *next;
        *next += 1;
    }
    let mut rank = vec![usize::MAX; direct.len()];
    let mut visiting = vec![false; direct.len()];
    let mut next = 0;
    let application = list.iter().filter(|&&a| names[a].eq_ignore_ascii_case("Application"));
    for &a in application.chain(list) {
        add(a, direct, &mut rank, &mut visiting, &mut next);
    }
    rank
}

/// The install order of `order` (ADR-082 decision 3) from the declared ranks `declared` ([`install_ranks`]): Kahn's
/// algorithm over the declared order that always takes, of the apps it may take next, the one `order` puts first
/// (`reverse`: the highest declared rank; `shuffle`: a seeded draw). An app may come next when every app it depends on
/// directly (`direct`) is placed, and, when it or the other app is `fixed` (Microsoft's apps and the test-toolkit apps,
/// which a partner pipeline does not order), every app before it in the declared order is placed: so only two partner
/// apps change places, and only where dependency order allows. A dependency that points against the declared order (a
/// cycle the declared sort broke) does not count. `declared` is returned for `Declared`.
pub(crate) fn arranged_ranks(
    direct: &[Vec<u32>],
    declared: &[usize],
    fixed: &[bool],
    order: MethodOrder,
) -> Vec<usize> {
    if order == MethodOrder::Declared {
        return declared.to_vec();
    }
    let n = declared.len();
    // The place `order` gives each declared rank: smaller comes first.
    let mut first = vec![0usize; n];
    for (place, r) in order.arrange(n).into_iter().enumerate() {
        first[r] = place;
    }
    let before =
        |a: usize, b: usize| declared[a] < declared[b] && (fixed[a] || fixed[b] || direct[b].contains(&(a as u32)));
    let mut waits: Vec<usize> = (0..n).map(|b| (0..n).filter(|&a| before(a, b)).count()).collect();
    let mut rank = vec![usize::MAX; n];
    for next in 0..n {
        let Some(b) = (0..n)
            .filter(|&b| rank[b] == usize::MAX && waits[b] == 0)
            .min_by_key(|&b| first[declared[b]])
        else {
            break; // Not reached: the edges follow the declared order, so one app is always free.
        };
        rank[b] = next;
        for (c, w) in waits.iter_mut().enumerate() {
            if before(b, c) {
                *w -= 1;
            }
        }
    }
    rank
}

#[cfg(test)]
#[path = "install_ranks_tests.rs"]
mod tests;
