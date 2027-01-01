//! Which test codeunits run on BC's TestRunnerHub and which under runner 130450 (ADR-074). Two rules choose it: al-runner's
//! own (`--isolation required`: handlers and `TestPermissions`), and the corpus CI script's, which also reads the source
//! lines of the test methods (`RunOptions::hub_by_ci_script`).
//!
//! The script is not a BC behavior but the route that made the corpus results, so its rules are cited from it: bc-linux
//! `scripts/classify-handler-codeunits.py` at 89312e88f044 (`bc_linux_ref` of the pinned corpus's workflow).

use super::Lowered;

/// Test codeunit `oi` without handlers and with TestPermissions = Disabled (the file header of
/// corpus:"LT RQ Codeunit A", lines 10-16). `held_login::mark_carried` asks it for the measured holder of the run's one
/// login.
pub(super) fn plain_hub_codeunit(lowered: &Lowered, oi: usize) -> bool {
    !super::carry_after::has_handlers(lowered, oi) && has_property(lowered, oi, "TestPermissions", "Disabled")
}

/// Which leg runs test codeunit `oi`: the hub one if it is a [`plain_hub_codeunit`] and, on the CI script's route
/// (`by_ci_script`), no source rule of the script moves it (al-sema `lower/ci_script_leg.rs`: a test runner codeunit's
/// name, a `TestPermissions` attribute). The script's other rules (modal calls, `Unhandled UI`, NumberSequence with
/// asserterror, API test pages) are not followed here.
pub(super) fn takes_hub(lowered: &Lowered, oi: usize, by_ci_script: bool) -> bool {
    plain_hub_codeunit(lowered, oi)
        && !(by_ci_script && has_property(lowered, oi, al_ir::CI_SCRIPT_CLASSIC_RUNNER, "Yes"))
}

/// Where test codeunit `oi` runs.
pub(super) struct Leg {
    /// It runs under its `RequiredTestIsolation` on the hub (`Scratch::hub`).
    pub hub: bool,
    /// The hub runs it (`Scratch::hub_leg`): `hub`, or on the hub path under Codeunit isolation. Whether the hub runs its
    /// codeunits before runner 130450 runs the others is not pinned (corpus issue #1559; `strict_walk.rs` `Unpinned`).
    pub on_hub: bool,
}

impl Leg {
    pub(super) fn of(lowered: &Lowered, oi: usize, hub: bool, hub_path: bool, by_ci_script: bool) -> Leg {
        Leg {
            hub,
            on_hub: hub || (hub_path && takes_hub(lowered, oi, by_ci_script)),
        }
    }
}

fn has_property(lowered: &Lowered, oi: usize, name: &str, value: &str) -> bool {
    let properties = &lowered.program.objects[oi].properties;
    properties
        .iter()
        .any(|(k, v)| k.eq_ignore_ascii_case(name) && v.trim().eq_ignore_ascii_case(value))
}
