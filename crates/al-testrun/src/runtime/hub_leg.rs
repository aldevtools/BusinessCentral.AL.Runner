//! Which test codeunits run on BC's TestRunnerHub and which under runner 130450 (ADR-074). Two rules choose it: al-runner's
//! own (`--isolation required`: handlers and `TestPermissions`), and the corpus CI script's, which also reads the source
//! text of the test methods (`RunOptions::hub_by_ci_script`).

use al_builtins::assumptions::{Assumption, HitBits};

use super::Lowered;

/// Test codeunit `oi` without handlers and with TestPermissions = Disabled (the file header of
/// corpus:"LT RQ Codeunit A", lines 10-16). `held_login::mark_carried` asks it for the measured holder of the run's one
/// login.
pub(super) fn plain_hub_codeunit(lowered: &Lowered, oi: usize) -> bool {
    !super::carry_after::has_handlers(lowered, oi) && has_property(lowered, oi, "TestPermissions", "Disabled")
}

/// Which leg runs test codeunit `oi`: the hub one if it is a [`plain_hub_codeunit`] and, on the CI script's route
/// (`by_ci_script`), neither of the script's two text rules moves it: a test method that names a test runner codeunit
/// (al-sema `lower/ci_script_leg.rs`) or has a `TestPermissions` attribute. The script's other rules (modal calls,
/// `Unhandled UI`, NumberSequence with asserterror, API test pages) are not followed here.
pub(super) fn takes_hub(lowered: &Lowered, oi: usize, by_ci_script: bool) -> bool {
    plain_hub_codeunit(lowered, oi) && !(by_ci_script && (names_runner(lowered, oi) || own_permissions(lowered, oi)))
}

/// Where test codeunit `oi` runs.
pub(super) struct Leg {
    /// It runs under its `RequiredTestIsolation` on the hub (`Scratch::hub`).
    pub hub: bool,
    /// The hub runs it (`Scratch::hub_leg`): `hub`, or on the hub path under Codeunit isolation. Whether the hub runs its
    /// codeunits before runner 130450 runs the others is not pinned (corpus issue #1559; `strict_walk.rs` `Unpinned`).
    pub on_hub: bool,
    /// What every test of the codeunit carries because of the leg it got.
    pub marks: HitBits,
}

impl Leg {
    pub(super) fn of(lowered: &Lowered, oi: usize, hub: bool, hub_path: bool, by_ci_script: bool) -> Leg {
        // Only the attribute moves it: the name rule is pinned (corpus:"RecRef Get Caller Classic").
        let by_attribute = hub_path
            && by_ci_script
            && plain_hub_codeunit(lowered, oi)
            && !names_runner(lowered, oi)
            && own_permissions(lowered, oi);
        let marks = match by_attribute {
            true => HitBits::EMPTY.with(Assumption::HubMethodPermissionsLeg),
            false => HitBits::EMPTY,
        };
        Leg {
            hub,
            on_hub: hub || (hub_path && takes_hub(lowered, oi, by_ci_script)),
            marks,
        }
    }
}

fn has_property(lowered: &Lowered, oi: usize, name: &str, value: &str) -> bool {
    let properties = &lowered.program.objects[oi].properties;
    properties
        .iter()
        .any(|(k, v)| k.eq_ignore_ascii_case(name) && v.trim().eq_ignore_ascii_case(value))
}

fn names_runner(lowered: &Lowered, oi: usize) -> bool {
    has_property(lowered, oi, al_ir::CI_SCRIPT_NAMES_TEST_RUNNER, "Yes")
}

/// A test method with a `TestPermissions` attribute. The script reads its argument as written, so every qualified value
/// counts, `TestPermissions::Disabled` too (corpus PR 3251; assumption `hub-method-permissions-leg`).
fn own_permissions(lowered: &Lowered, oi: usize) -> bool {
    let named = |r: &al_ir::Routine, name: &str| r.attributes.iter().any(|a| a.name.eq_ignore_ascii_case(name));
    let routines = &lowered.program.objects[oi].routines;
    routines
        .iter()
        .any(|r| named(r, "Test") && named(r, "TestPermissions"))
}
