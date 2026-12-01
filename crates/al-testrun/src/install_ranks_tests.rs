//! The install order of `install_ranks` (ADR-082 decision 1): BcContainerHelper's `Sort-AppFilesByDependencies`.

use super::install_ranks;
use crate::stability::MethodOrder;

/// The apps of `direct` in install order.
fn order(direct: &[Vec<u32>], names: &[&str], list: &[usize]) -> Vec<usize> {
    let rank = install_ranks(direct, names, list);
    let mut apps: Vec<usize> = (0..direct.len()).collect();
    apps.sort_by_key(|&a| rank[a]);
    apps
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

/// `order.installs=reverse` reverses the list: every independent pair swaps, dependency order stays.
#[test]
fn the_reversed_list_swaps_independent_apps_and_keeps_dependency_order() {
    // 2 depends on 0; 1 is independent of both.
    let direct = vec![vec![], vec![], vec![0]];
    let names = ["a", "b", "c"];
    assert_eq!(order(&direct, &names, &MethodOrder::Declared.arrange(3)), [0, 1, 2]);
    assert_eq!(order(&direct, &names, &MethodOrder::Reverse.arrange(3)), [0, 2, 1]);
}

/// More apps than ADR-079 allowed in one unit (20 independent apps, 6924's shape): each gets a rank, in list order.
#[test]
fn many_independent_apps_each_get_one_rank() {
    let direct = vec![Vec::new(); 20];
    let names = vec!["p"; 20];
    let list: Vec<usize> = (0..20).collect();
    assert_eq!(order(&direct, &names, &list), list);
}
