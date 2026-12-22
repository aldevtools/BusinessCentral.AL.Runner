//! The install orders of `install_ranks` (ADR-082 decision 1: BcContainerHelper's `Sort-AppFilesByDependencies`) and
//! `arranged_ranks` (decision 3: the stability dimension `order.installs`).

use super::{arranged_ranks, install_ranks};
use crate::stability::MethodOrder;

/// The apps in the order of `rank`.
fn in_rank_order(rank: &[usize]) -> Vec<usize> {
    let mut apps: Vec<usize> = (0..rank.len()).collect();
    apps.sort_by_key(|&a| rank[a]);
    apps
}

/// The apps of `direct` in install order.
fn order(direct: &[Vec<u32>], names: &[&str], list: &[usize]) -> Vec<usize> {
    in_rank_order(&install_ranks(direct, names, list))
}

/// The apps of `direct` (listed in index order, none named `Application`) in the order `arrange` gives; `fixed` apps
/// keep their place.
fn arranged(direct: &[Vec<u32>], fixed: &[bool], arrange: MethodOrder) -> Vec<usize> {
    let names = vec!["p"; direct.len()];
    let list: Vec<usize> = (0..direct.len()).collect();
    let declared = install_ranks(direct, &names, &list);
    in_rank_order(&arranged_ranks(direct, &declared, fixed, arrange))
}

/// Each app's dependencies come first, in app.json order and depth-first, whatever the list order.
#[test]
fn dependencies_install_first_in_app_json_order() {
    // 0 depends on 2 then 1; 1 depends on 3.
    let direct = vec![vec![2, 1], vec![3], vec![], vec![]];
    let names = ["main", "b", "c", "d"];
    assert_eq!(order(&direct, &names, &[0, 1, 2, 3]), [2, 3, 1, 0]);
}

/// Apps with no dependency path between them install in list order; an app named `Application` comes first.
#[test]
fn independent_apps_install_in_list_order_after_application() {
    let direct = vec![vec![], vec![], vec![]];
    let names = ["x", "Application", "y"];
    assert_eq!(order(&direct, &names, &[0, 1, 2]), [1, 0, 2]);
    assert_eq!(order(&direct, &names, &[2, 0, 1]), [1, 2, 0]);
}

/// `order.installs=reverse` takes the free app with the highest declared rank first. App 2 depends on app 0; app 1 depends
/// on neither. Declared: 0, 1, 2. Reverse: 1, 0, 2. The pair 0/1 flips; the pair 1/2 keeps its order, because flipping it
/// too would need 2 before 0. No order flips both.
#[test]
fn reverse_flips_each_independent_pair_dependency_order_allows() {
    let direct = vec![vec![], vec![], vec![0]];
    let none = [false; 3];
    assert_eq!(arranged(&direct, &none, MethodOrder::Declared), [0, 1, 2]);
    assert_eq!(arranged(&direct, &none, MethodOrder::Reverse), [1, 0, 2]);
}

/// Apps with no dependency path at all install in the reversed declared order.
#[test]
fn reverse_reverses_independent_apps() {
    let direct = vec![Vec::new(); 4];
    assert_eq!(arranged(&direct, &[false; 4], MethodOrder::Reverse), [3, 2, 1, 0]);
}

/// Microsoft's apps and the test-toolkit apps (`fixed`) keep the declared order, also against the partner apps; two
/// independent partner apps swap.
#[test]
fn reverse_moves_only_partner_apps() {
    // 0 and 1: Microsoft's apps; 2 and 3: partner apps; no dependencies.
    let direct = vec![Vec::new(); 4];
    let fixed = [true, true, false, false];
    assert_eq!(arranged(&direct, &fixed, MethodOrder::Reverse), [0, 1, 3, 2]);
    // A partner app listed between two Microsoft apps stays between them.
    let fixed = [true, false, true, false];
    assert_eq!(arranged(&direct, &fixed, MethodOrder::Reverse), [0, 1, 2, 3]);
}

/// Only Microsoft's apps, or a chain: reverse gives the declared ranks (a stability variant that cannot change anything).
#[test]
fn reverse_without_two_independent_partner_apps_is_the_declared_order() {
    let independent = vec![Vec::new(); 3];
    assert_eq!(arranged(&independent, &[true; 3], MethodOrder::Reverse), [0, 1, 2]);
    let chain = vec![vec![], vec![0], vec![1]];
    assert_eq!(arranged(&chain, &[false; 3], MethodOrder::Reverse), [0, 1, 2]);
}

/// A dependency cycle among the apps (the declared sort breaks it at the app it meets again) keeps the declared order.
#[test]
fn reverse_keeps_a_cycle_in_the_declared_order() {
    let cycle = vec![vec![1], vec![0]];
    assert_eq!(arranged(&cycle, &[false; 2], MethodOrder::Declared), [1, 0]);
    assert_eq!(arranged(&cycle, &[false; 2], MethodOrder::Reverse), [1, 0]);
}

/// `shuffle` keeps dependency order and the place of fixed apps too.
#[test]
fn shuffle_keeps_dependency_order_and_fixed_apps() {
    let direct = vec![vec![], vec![], vec![0], vec![], vec![]];
    let fixed = [false, true, false, false, false];
    for seed in 0..20 {
        let got = arranged(&direct, &fixed, MethodOrder::Shuffle(seed));
        let at = |a: usize| got.iter().position(|&x| x == a).unwrap();
        assert!(at(0) < at(2), "seed {seed}: {got:?}");
        assert_eq!(at(1), 1, "seed {seed}: {got:?}");
    }
}

/// More apps than ADR-079 allowed in one unit (20 independent apps, 6924's shape): each gets a rank, in list order.
#[test]
fn many_independent_apps_each_get_one_rank() {
    let direct = vec![Vec::new(); 20];
    let names = vec!["p"; 20];
    let list: Vec<usize> = (0..20).collect();
    assert_eq!(order(&direct, &names, &list), list);
}
