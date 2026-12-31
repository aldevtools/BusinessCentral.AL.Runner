//! The run's one login on the TestRunnerHub that a codeunit with RequiredTestIsolation = Disabled holds
//! (LgnDisabledLoginWrites.al; later runners: LgnHeldLoginRunners.al): which codeunit
//! holds it (`login_once_on_hub`, `first_login`), how each session logs in (`login_plan`: a later session takes a held
//! login with `thaw_held`), which later codeunits run their own login (`runs_own_login`), in the one session runner
//! 130450 runs them in (`own_session_id`; corpus PR 1657), what their tests
//! may not read (`held_reads`), the data its login runs again on without an image (`runner_login_data`), and how a
//! Disabled codeunit's login writes meet what it carries (`carried_company_open`). Called by run.rs `open_company` and
//! `run_codeunit_inner`. Entry points: `login_plan`, `HeldOpened`, `held_reads`.

use super::*;
use al_builtins::assumptions::HitBits;

/// A codeunit with RequiredTestIsolation = Disabled on the TestRunnerHub (`hub`, BC 28 and later), whose session's login a
/// dependency app's login code raised and wrote (`CompanyOpenWrites::login`), with no Company Triggers subscriber of the
/// apps under test that wrote (`who`): the hub runs every codeunit in one session and the login once, and rows committed
/// before a codeunit starts survive it, so what the codeunit leaves is where the later codeunits start, the login
/// rows as it left them (LgnDisabledLoginWrites.al:348, :471, :546, :612, :636).
pub(super) fn login_once_on_hub(
    hub: bool,
    isolation: TestIsolation,
    execute: bool,
    company_open: &crate::install::CompanyOpenWrites,
) -> bool {
    hub && isolation == TestIsolation::Disabled
        && !execute
        && company_open.who.is_none()
        && company_open.login.is_some()
}

/// The session of a codeunit that `login_once_on_hub` would hold starts the run's login (LgnDisabledLoginWrites.al:348:
/// one session, one login before the first codeunit): its data is the suite's install baseline, not what a test codeunit
/// left (`Session::starts_from_what_a_codeunit_left`), and holds no login yet. A session that starts from data that
/// holds the login keeps it (`Session::hold_login`); one that starts from what another codeunit left keeps main's
/// refusal (`carried_company_open`).
pub(super) fn first_login(hub: bool, isolation: TestIsolation, session: &Session) -> bool {
    hub && isolation == TestIsolation::Disabled
        && session.login_held().is_none()
        && !session.starts_from_what_a_codeunit_left()
}

/// A session that starts from data holding a login it shares (`held`: the run's one login, or the login of the session
/// runner 130450 runs its codeunits in, al-vm `Session::runner_login`) takes that login's session state from its image in
/// place of a second login, and what the runner noted of it, marked (LgnDisabledLoginWrites.al:471, :546: no second
/// login; SingleInstance state lasts for the session, corpus:"CU P7 B Reader"/P7B_ReadsWhatThePreviousTestCodeunitLeft; runner 130450: corpus PR 1657,
/// LgnRunnerSessions.al:424, :426). `None`: no image, or the session is not a thaw target; nothing of it changed.
pub(super) fn thaw_held(
    session: &mut Session,
    held: &al_vm::HeldLogin,
) -> Option<(crate::install::CompanyOpenWrites, al_builtins::assumptions::HitBits)> {
    let opened = held_opened(held)?;
    session.thaw_held_login(held).ok()?;
    Some(opened.taken())
}

/// What the runner noted when the held login's session opened the company (`open_company`, `Session::hold_login`).
fn held_opened(held: &al_vm::HeldLogin) -> Option<&HeldOpened> {
    held.opened.downcast_ref()
}

/// What the runner noted when the run's one login opened the company, as `Session::hold_login` keeps it.
pub(super) struct HeldOpened {
    pub(super) wrote: crate::install::CompanyOpenWrites,
    pub(super) hits: al_builtins::assumptions::HitBits,
}

impl HeldOpened {
    /// What a session that takes this login in place of a second one notes of it: its writes, and the marks of the code
    /// it ran.
    fn taken(&self) -> (crate::install::CompanyOpenWrites, al_builtins::assumptions::HitBits) {
        (self.wrote.clone(), self.hits)
    }
}

/// The data the login of the session runner 130450 runs its codeunits in after the held login ran on, for a later codeunit
/// of that session (`runner`) when that login left no image to thaw: the login runs again on it, so its SingleInstance
/// codeunits hold what the session's one login set (LgnRunnerSessions.al:790 one login row at the session's first login, where a login on the current data counts 2; :791 the
/// SecretText it set is kept; :789 one login call). `None`: not that session, or the login left an image.
pub(super) fn runner_login_data(held: &al_vm::HeldLogin, runner: bool) -> Option<&al_vm::SharedBaseline> {
    held.ran_on.as_ref().filter(|_| runner)
}

/// The tables a login wrote: those its dependency apps' login code wrote, and those the apps under test's own login
/// subscribers wrote where they are watched.
fn written(w: &crate::install::CompanyOpenWrites) -> std::collections::BTreeSet<u32> {
    let mut out = w.login_tables.clone();
    out.extend(w.watched());
    out
}

/// The tables the run's one held login wrote (`held`, the session's), empty without one: the tables of the login rows
/// the probe read after a hub Disabled codeunit (corpus:"LGN RS After Writers Handler"/RS_ReadH_Rows 'LOGIN rows of the
/// hub session' 1).
pub(super) fn login_tables(held: Option<&al_vm::HeldLogin>) -> std::collections::BTreeSet<u32> {
    held.and_then(held_opened)
        .map(|opened| written(&opened.wrote))
        .unwrap_or_default()
}

/// How the session of a test codeunit logs in when it opens the company (run.rs `open_company`), the one owner of which
/// login a session holds and whether what it writes is undone ([`login_plan`]).
pub(super) enum LoginPlan {
    /// The session's data holds a login it shares with the codeunits before it in its session ([`shared_login`]): it
    /// takes that login's session state from its image ([`thaw_held`]); with no image it runs the login and undoes its
    /// writes, since BC runs no second login in a session (LgnDisabledLoginWrites.al:471, :546; corpus PR 1657,
    /// LgnRunnerSessions.al:424). `runner`: the session runner 130450 runs its codeunits in after the held login, where
    /// that login runs on the data the session's one login ran on ([`runner_login_data`]).
    Shared {
        held: std::sync::Arc<al_vm::HeldLogin>,
        runner: bool,
    },
    /// The first codeunit runner 130450 runs after the held login: it runs the login of that session on the rows the hub
    /// codeunits committed, not undone, and the session holds it for the later ones (al-vm `Session::hold_runner_login`;
    /// corpus PR 1657, LgnRunnerSessions.al:424, :426, :433).
    HoldRunner,
    /// The run's first login on the hub ([`first_login`]): it runs, and the session holds it where
    /// [`login_once_on_hub`] holds (al-vm `Session::hold_login`).
    HoldHub,
    /// The session runs its login.
    Run,
}

/// The [`LoginPlan`] of a session (`own_login`: runner 130450 runs it after the held login, [`own_session_id`]).
pub(super) fn login_plan(session: &Session, own_login: bool, hub: bool, isolation: TestIsolation) -> LoginPlan {
    match (shared_login(session, own_login), own_login) {
        (Some(held), runner) => LoginPlan::Shared { held, runner },
        (None, true) => LoginPlan::HoldRunner,
        (None, false) => match first_login(hub, isolation, session) {
            true => LoginPlan::HoldHub,
            false => LoginPlan::Run,
        },
    }
}

/// The login a session shares with the codeunits before it in its session, when its data holds it: on the hub the run's
/// one login (al-vm `Session::login_held`); in the session runner 130450 runs its codeunits in after the held login
/// (`own_login`) the login of that session, which its first codeunit ran (al-vm `Session::runner_login`; corpus PR 1657,
/// LgnRunnerSessions.al:424, :426: one login in that session, :433 one login row of it after the hub's). `None`: the
/// session runs a login of its own (the first codeunit runner 130450 runs after the held login, or no login is held).
fn shared_login(session: &Session, own_login: bool) -> Option<std::sync::Arc<al_vm::HeldLogin>> {
    match own_login {
        true => session.runner_login(),
        false => session.login_held(),
    }
}

/// What BC sets back in the session between the login and a test codeunit's OnRun. Two parts, each with the cells that
/// measured it (HeldStateMoreTests.al, corpus PR 2801):
///
/// - Language: in the session runner 130450 runs its codeunits in after the held login (`own_login`), each codeunit starts
///   with the language the session began with, not the one the login set (HLSM_RunAnchor_First, the first codeunit of
///   that session; HLSM_RunAfterSet_Second, after an earlier codeunit set another). With no hub session before, BC keeps
///   the login's (al-testrun runtime/login_tests.rs L1_TheLanguageTheLoginSet). A language the session had before the
///   login (install code's, `before_login`) is not measured and stays. The WorkDate stays the login's.
/// - Last error: on the hub, when the run's one login is held, OnRun reads none, although the login left one, under
///   Disabled (HLSM_HubAnchor_First, HLSM_AreaNext_First) and Codeunit isolation (HLSM_HubAfterSetCodeunit_First). No cell
///   reads it in the OnRun of a Function codeunit, which keeps main's answer. Under runner 130450 the first codeunit's OnRun
///   reads the login's (HLSM_RunAnchor_First). Each test starts with no last error either way (run.rs), so without an OnRun
///   trigger (`has_onrun`) no code can read it and nothing is marked.
///
/// The mark of the assumption `login-state-before-onrun` when the login had changed what is set back.
pub(super) fn before_onrun(
    session: &mut Session,
    hub_leg: bool,
    isolation: TestIsolation,
    own_login: bool,
    before_login: i32,
    has_onrun: bool,
) -> HitBits {
    let changed = match (hub_leg, isolation) {
        (false, _) => own_login && session.set_back_login_language(before_login),
        (true, TestIsolation::Disabled | TestIsolation::Codeunit) => {
            session.login_held().is_some() && {
                let had_error = *session.last_error != Default::default();
                session.reset_test_errors();
                had_error && has_onrun
            }
        }
        (true, TestIsolation::Function) => false,
    };
    match changed {
        true => HitBits::EMPTY.with(Assumption::LoginStateBeforeOnRun),
        false => HitBits::EMPTY,
    }
}

/// What a test of a session that starts from a login it shares (`held`, see [`thaw_held`]) may not read: on the hub, without
/// the held image (`thawed` false), the SingleInstance codeunits the held login left, whose state this session's own
/// login set again. No table: a later codeunit under Codeunit or Function isolation reads the current rows of the tables
/// the login wrote, whatever an earlier Disabled codeunit did to them (corpus commit ae228e042, LgnLoginSecondTable.al:445,
/// :476 rows deleted; :525, :556 a row modified; :606, :637 a row inserted; :693, :727 a row of Microsoft's table 1990
/// modified). In the session runner 130450 runs its
/// codeunits in after the held login (`own_login`) nothing: a later codeunit sees the committed rows as the codeunits before it left them, with no
/// second login row (corpus PR 1657, LgnRunnerSessions.al:429-:434, :792-:794; what an earlier codeunit's OnRun wrote
/// there is rolled back, `onrun_rows_rolled_back`), and without the image the SingleInstance codeunits as the login,
/// run again on the data the session's one login ran on, filled them ([`runner_login_data`], :789-:791); where that data
/// was not kept (that login left an image this codeunit cannot thaw, or a row with no bytes form), main's answer: the
/// login runs again on the current data, undone, and the tests that see what it wrote are marked ([`runner_login_marks`]).
/// `None`: nothing.
pub(super) fn held_reads(held: &al_vm::HeldLogin, own_login: bool, thawed: bool) -> Option<crate::install::HeldReads> {
    (!own_login && !thawed && !held.singles.is_empty()).then(|| crate::install::HeldReads {
        singles: held.singles.iter().copied().collect(),
        singles_why: "an earlier codeunit with RequiredTestIsolation = Disabled on the TestRunnerHub left what the run's \
                      one login wrote, and the session state that login set could not be kept for this codeunit: what \
                      its SingleInstance codeunits hold is not pinned",
    })
}

/// The marks of a later codeunit of the session runner 130450 runs its codeunits in after the held login, which takes that
/// session's one login `held` (`wrote`: what the login wrote; `thawed`: from its image), each with its readers:
///
/// - `runner-login-data-not-kept`: with no image to thaw and without the data that login ran on ([`runner_login_data`]) the
///   login runs again on the current data. A test that touches a table the login wrote or reads one of its SingleInstance
///   codeunits rests on it.
/// - `runner-onrun-login-rows`: a test that touches a table whose rows an earlier codeunit of the session changed in OnRun, as
///   [`onrun_rows_rolled_back`] noted it.
///
/// The marks of a read of that session's id: [`runner_identity_marks`].
pub(super) fn runner_login_marks(
    session: &Session,
    held: &al_vm::HeldLogin,
    thawed: bool,
    wrote: &crate::install::CompanyOpenWrites,
) -> Vec<crate::install::StepMarks> {
    let mut out = Vec::new();
    if !thawed && runner_login_data(held, true).is_none() {
        out.push(crate::install::StepMarks {
            tables: written(wrote),
            singles: held.singles.iter().copied().collect(),
            marks: HitBits::EMPTY.with(Assumption::RunnerLoginDataNotKept),
        });
    }
    let changed = session.tables_onrun_changed();
    if !changed.is_empty() {
        out.push(crate::install::StepMarks {
            tables: changed.clone(),
            singles: Default::default(),
            marks: HitBits::EMPTY.with(Assumption::RunnerOnRunLoginRows),
        });
    }
    out
}

/// The marks each read of the session's id carries in such a codeunit (`CompanyOpenWrites::identity_marks`):
/// `hub-login-later-runners` once the OnRun of an earlier codeunit of the session left rows in a table no login wrote,
/// or changed isolated storage or a number sequence ([`onrun_rows_rolled_back`]). After an Insert BC keeps the discovery session's row there, so the count of all rows is
/// BC's (corpus:"LGN RF R After"/RF_ReadAfter_Rows, 'GLOB rows' 1) and only the session id in the row differs. A read of the
/// row itself does not decide: an earlier test, or a SingleInstance codeunit, can hold what it read.
pub(super) fn runner_identity_marks(session: &Session) -> HitBits {
    match session.onrun_kept_rows() {
        true => HitBits::EMPTY.with(Assumption::HubLoginLaterRunners),
        false => HitBits::EMPTY,
    }
}

/// Whether what the session wrote when it opened the company meets what a Disabled codeunit carries as measured: `Ok` when
/// the run's one login on the hub is held (`login_once_on_hub`, `open_company`), when nothing is carried or the session
/// opened without writes, `Err` for the shapes not pinned: among them a session that starts from what another
/// codeunit left (`first_login`).
pub(super) fn carried_company_open(
    held: bool,
    hub: bool,
    isolation: TestIsolation,
    execute: bool,
    company_open: &crate::install::CompanyOpenWrites,
) -> Result<(), &'static str> {
    if held && login_once_on_hub(hub, isolation, execute, company_open) {
        return Ok(());
    }
    let carries = isolation == TestIsolation::Disabled && !execute;
    match carries && (company_open.who.is_some() || company_open.login.is_some()) {
        true => Err(
            "Disabled test isolation with a Company Triggers subscriber that writes when the test session opens \
             the company: how its writes meet what an earlier codeunit left is not pinned",
        ),
        false => Ok(()),
    }
}

/// Whether a codeunit that starts from what a Disabled codeunit on the hub left after the run's one login
/// (`login_once_on_hub`) runs a login of its own: `true` when runner 130450 runs it, in another session than the hub's after every
/// hub codeunit, whose login runs on what the hub codeunits committed (LgnHeldLoginRunners.al:608, :656, :697). `false`: a codeunit on the hub (`Scratch::hub_leg`), under Disabled,
/// Codeunit or Function isolation, which takes the held login's session state (LgnDisabledLoginWrites.al:471, :546;
/// LgnHeldLoginRunners.al:452, :491, :528).
pub(super) fn runs_own_login(hub_leg: bool, isolation: TestIsolation) -> bool {
    match (hub_leg, isolation) {
        (true, TestIsolation::Disabled | TestIsolation::Codeunit | TestIsolation::Function) => false,
        (false, TestIsolation::Disabled | TestIsolation::Codeunit | TestIsolation::Function) => true,
    }
}

/// The session of a codeunit that runs a login of its own on the run's one login (`held`; `runs_own_login`, not a
/// scratch run: `execute`): runner 130450 runs every such codeunit in one session, another than the hub's (LgnRunnerSessions.al:423 not the hub's; :436 every earlier such codeunit had
/// the same id; :428 the same id in OnRun), whose id is not the hub session's (`host_id`, al-vm `OwnLogin::after`). That
/// session logs in once, in the first of them; the later ones take that login (`open_company`, al-vm
/// `Session::runner_login`). `None`: the session answers the host's id.
pub(super) fn own_session_id(
    held: Option<&al_vm::HeldLogin>,
    hub_leg: bool,
    isolation: TestIsolation,
    execute: bool,
    host_id: i32,
) -> Option<al_vm::OwnLogin> {
    held.filter(|_| !execute && runs_own_login(hub_leg, isolation))?;
    Some(al_vm::OwnLogin::after(host_id))
}

/// `host` with the session id of [`own_session_id`]: `SessionId()`, the Session and Active Session rows and the ids of
/// the background sessions it starts all follow it. `None`: `host` as it is. The session made on it is told too
/// (run.rs `session_from`, al-vm `Session::set_own_login`), so `Session.StopSession` of the hub session answers false.
pub(super) fn in_own_session(host: al_host::Host, own: Option<al_vm::OwnLogin>) -> al_host::Host {
    match own {
        Some(own) => host.with_identity_overrides(al_host::IdentityOverrides {
            session_id: Some(own.id),
            ..Default::default()
        }),
        None => host,
    }
}

/// What the OnRun of the codeunit `name` leaves for the later codeunits (`left` and `start` as for
/// [`onrun_rows_rolled_back`]): under `run`, whose OnRun does not carry, as `discovery::run_onrun_left` has it.
pub(super) fn onrun_carried(
    scratch: &Scratch,
    session: &Session,
    isolation: TestIsolation,
    left: Carried,
    start: &al_vm::Baseline,
    name: &str,
) -> Carried {
    if !scratch.driver.run_onrun_carries() {
        return super::discovery::run_onrun_left(left, start, name);
    }
    onrun_rows_rolled_back(session.login_held().as_deref(), scratch.hub_leg, isolation, left, start)
}

/// What the OnRun trigger of a codeunit that runs its own login on the run's one login (`held`, `runs_own_login`, runner
/// 130450) leaves for the later codeunits (`left`, as `numbers_taken::onrun_left` made it; `start` is the state before
/// OnRun): what it did to rows of the tables that login wrote is rolled back when the codeunit ends, with or without a
/// Commit() in OnRun, so the next runner codeunit starts from `start`'s rows. An Insert: LgnRunnerSessions.al:839, :877,
/// :917 (the INSERT row 0 in 87456, 87457, 87458; :839 with the Commit() of 87456 the same). A Delete and a Rename:
/// corpus:"LGN RF R After"/RF_ReadAfter_Rows ('Delete table: rows of this session' 1, 'Rename table: rows with the renamed
/// key' 0). A Modify rests on the assumption `runner-onrun-login-rows`: its table is noted for the marks of the later
/// codeunits (al-vm `HeldLogins::onrun_changed`, [`runner_login_marks`]). An OnRun that changed a table the login did not
/// write too has the rows of both rolled back, on the same assumption: every table it changed is noted. The counters,
/// isolated storage and number sequences stay as `left` has them: not measured here
/// (corpus:"LT Y35 B1 Reads OnRun"/C301_B1_OnRunCommittedStorage carries them under runner 130450 without a held login), so
/// a change to one of them is noted for the marks too (al-vm `HeldLogins::onrun_kept`). An
/// OnRun that changed no table the login wrote keeps `left` as it is, main's answer, and that is noted for the marks (al-vm
/// `HeldLogins::onrun_kept`, [`runner_identity_marks`]): BC rolls an inserted row back too
/// (corpus:"LGN RF R After"/RF_ReadAfter_Rows, 'GLOB rows of this session' 0), but a row of the discovery session stays there
/// ('GLOB rows' 1), which this runner does not tell apart (issue 11837).
pub(super) fn onrun_rows_rolled_back(
    held: Option<&al_vm::HeldLogin>,
    hub_leg: bool,
    isolation: TestIsolation,
    mut left: Carried,
    start: &al_vm::Baseline,
) -> Carried {
    let login_tables = held
        .filter(|_| runs_own_login(hub_leg, isolation))
        .and_then(held_opened)
        .map(|opened| written(&opened.wrote));
    let (Some(login_tables), Some(baseline)) = (login_tables, left.baseline.as_mut()) else {
        return left;
    };
    let changed: std::collections::BTreeSet<u32> = left.tables.intersection(&login_tables).copied().collect();
    // Isolated storage and number sequences stay in both cases below, rolled back rows or not.
    baseline.held_logins.onrun_kept |= !left.storage.is_empty();
    if changed.is_empty() {
        baseline.held_logins.onrun_kept |= !left.tables.is_empty();
        return left;
    }
    let assumed = match changed.len() == left.tables.len() {
        // Stores that do not compare: any of the tables can hold a modified row.
        true => baseline.tables_with_modified_rows(start).unwrap_or(changed),
        // Beside another table, whatever the change (corpus-pr2801:"HLSR R Tables"/HLSR_Tables_Next_Login, _Next_Other).
        false => left.tables.clone(),
    };
    if !assumed.is_empty() {
        std::sync::Arc::make_mut(&mut baseline.held_logins.onrun_changed).extend(assumed);
    }
    *baseline = baseline.with_rows_of(start);
    left.tables.clear();
    left.unknown.clear();
    left.as_started = false;
    left
}
