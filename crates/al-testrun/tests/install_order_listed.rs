//! Two apps under test with no dependency path between them install in the order the run lists them (ADR-082 decision
//! 2; the corpus run: corpus `.github/workflows/ci.yml` `app_dirs` publishes the apps one after the other in that order).

mod install_order_apps;

use al_testrun::Outcome;

#[test]
fn an_unrelated_app_listed_later_is_not_installed_yet() {
    let got = install_order_apps::outcome(install_order_apps::with_c(), "UnrelatedAppListedLaterIsNotInstalled");
    assert_eq!(got, Outcome::Pass);
}
