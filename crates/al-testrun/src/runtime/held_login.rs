//! The run's one login on the TestRunnerHub that a codeunit with RequiredTestIsolation = Disabled holds (assumption
//! `hub-disabled-login-once`, corpus PR 1642; later runners: `hub-login-later-runners`, corpus PR 1644): which codeunit
//! holds it (`login_once_on_hub`, `first_login`), how each session logs in (`login_plan`: a later session takes a held
//! login with `thaw_held`), which later codeunits run their own login (`runs_own_login`), in the one session runner
//! 130450 runs them in (`own_session_id`; corpus PR 1657), or see other rows (`login_changed_tables`) and what their tests
//! may not read (`held_reads`), the data its login runs again on without an image (`runner_login_data`), and how a
//! Disabled codeunit's login writes meet what it carries (`carried_company_open`). Called by run.rs `open_company` and
//! `run_codeunit_inner`. Entry points: `login_plan`, `HeldOpened::of`, `held_reads`.

use super::written::{ReachIndex, test_reach_facts};
use super::*;

/// A codeunit with RequiredTestIsolation = Disabled on the TestRunnerHub (`hub`, BC 28 and later), whose session's login a
/// dependency app's login code raised and wrote (`CompanyOpenWrites::login`), with no Company Triggers subscriber of the
/// apps under test that wrote (`who`): the hub runs every codeunit in one session and the login once, and rows committed
/// before a codeunit starts survive it, so what the codeunit leaves is where the later codeunits start, the login
/// rows as it left them (assumption `hub-disabled-login-once`, corpus PR 1642: probe-disabled-isolation-login-writes,
/// LgnDisabledLoginWrites.al:348, :471, :546, :612, :636).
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
    /// Per (company, table), the digest of the committed rows of the tables the login wrote (`written`), right after it;
    /// `None`: a row with no byte form.
    rows: Option<RowsDigest>,
}

type RowsDigest = std::collections::BTreeMap<(String, u32), crate::login_replay::LinesDigest>;

impl HeldOpened {
    /// What a session that takes this login in place of a second one notes of it: its writes, and its marks with
    /// `hub-disabled-login-once`.
    fn taken(&self) -> (crate::install::CompanyOpenWrites, al_builtins::assumptions::HitBits) {
        (
            self.wrote.clone(),
            self.hits
                .with(al_builtins::assumptions::Assumption::HubDisabledLoginOnce),
        )
    }

    /// What `open_company` noted of the login that `session` just ran, and the rows it left.
    pub(super) fn of(
        session: &mut Session,
        wrote: crate::install::CompanyOpenWrites,
        hits: al_builtins::assumptions::HitBits,
    ) -> HeldOpened {
        let rows = crate::login_replay::committed_tables_digest(session.store_mut(), &written(&wrote)).ok();
        HeldOpened { wrote, hits, rows }
    }
}

/// The data the login of the session runner 130450 runs its codeunits in after the held login ran on, for a later codeunit
/// of that session (`runner`) when that login left no image to thaw: the login runs again on it, so its SingleInstance
/// codeunits hold what the session's one login set (assumption `hub-login-later-runners`; corpus PR 1657,
/// LgnRunnerSessions.al:790 one login row at the session's first login, where a login on the current data counts 2; :791 the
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

/// The tables of the run's one login (`held`) whose rows a codeunit on the hub does not see as the login left them, as
/// the probe measured: under Disabled isolation none, whether or not an earlier Disabled codeunit changed them
/// (LgnDisabledLoginWrites.al:471, :636); under Codeunit or Function isolation each table whose committed rows equal the
/// ones the login left is seen as left (LgnDisabledLoginWrites.al:546; corpus PR 1644, LgnHeldLoginRunners.al:491, :528).
/// A table that equals what the login left, read after an earlier Disabled codeunit changed ANOTHER login table, is
/// served: after a Disabled codeunit deleted the rows of one login table, modified a row of a second, inserted a row into
/// a third or modified a row of Microsoft's table 1990 Guided Experience Item, a later Codeunit and a later Function
/// codeunit see the login's table B as the login wrote it, with no further login run, and the changed table with its
/// changed rows (corpus branch probe-login-second-table, commit 9ae6697d46, no pull request yet,
/// LgnLoginSecondTable.al:364, :379, :396 delete; :414, :431, :448 modify; :466, :484, :501 insert; :520, :543, :561 Guided
/// Experience Item; local BC 28.5 and 29.0, the same on both; assumptions `hub-disabled-login-once`,
/// `hub-login-later-runners`). Not measured: Business Central 27 (no hub), a delete or an insert on a Microsoft table.
/// A Codeunit or Function codeunit after a Disabled codeunit changed a table: that table is in the set, and its tests may
/// not read it (`held_reads`), as main refused them; the probe measures only a delete of every login row
/// (LgnDisabledLoginWrites.al:663, :694, :720), not yet served here.
/// Rows with no byte form: every table the login wrote.
pub(super) fn login_changed_tables(
    held: &al_vm::HeldLogin,
    isolation: TestIsolation,
    session: &mut Session,
) -> std::collections::BTreeSet<u32> {
    let Some(opened) = held_opened(held).filter(|_| isolation != TestIsolation::Disabled) else {
        return Default::default();
    };
    let tables = written(&opened.wrote);
    let now = crate::login_replay::committed_tables_digest(session.store_mut(), &tables);
    let (Ok(now), Some(left)) = (now, &opened.rows) else {
        return tables;
    };
    fn rows_of(digests: &RowsDigest, table: u32) -> Vec<(&(String, u32), &crate::login_replay::LinesDigest)> {
        (digests.iter()).filter(|((_, object), _)| *object == table).collect()
    }
    tables
        .into_iter()
        .filter(|t| rows_of(&now, *t) != rows_of(left, *t))
        .collect()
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

/// What a test of a session that starts from a login it shares (`held`, see [`thaw_held`]) may not read: on the hub, the
/// tables the held login wrote whose rows are not as the probe measured them (`changed`,
/// `login_changed_tables`), and without the held image (`thawed` false) the SingleInstance codeunits the held login left,
/// whose state this session's own login set again. In the session runner 130450 runs its codeunits in after the held
/// login (`own_login`) nothing: a later codeunit sees the committed rows as the codeunits before it left them, with no
/// second login row (corpus PR 1657, LgnRunnerSessions.al:429-:434, :792-:794; what an earlier codeunit's OnRun wrote
/// there is rolled back, `onrun_rows_rolled_back`), and without the image the SingleInstance codeunits as the login,
/// run again on the data the session's one login ran on, filled them ([`runner_login_data`], :789-:791); where that data
/// was not kept (that login left an image this codeunit cannot thaw, or a row with no bytes form), main's answer: the
/// login runs again on the current data, undone (not measured). `None`: nothing.
pub(super) fn held_reads(
    held: &al_vm::HeldLogin,
    own_login: bool,
    thawed: bool,
    changed: &std::collections::BTreeSet<u32>,
) -> Option<crate::install::HeldReads> {
    if own_login {
        return None;
    }
    let reads = crate::install::HeldReads {
        tables: changed.clone(),
        tables_why: "an earlier codeunit with RequiredTestIsolation = Disabled on the TestRunnerHub changed the rows \
                     the run's one login wrote, and what a codeunit with Codeunit or Function isolation sees of them \
                     then is not pinned",
        singles: match thawed {
            true => Default::default(),
            false => held.singles.iter().copied().collect(),
        },
        singles_why: "an earlier codeunit with RequiredTestIsolation = Disabled on the TestRunnerHub left what the run's \
                      one login wrote, and the session state that login set could not be kept for this codeunit: what \
                      its SingleInstance codeunits hold is not pinned",
    };
    (!reads.tables.is_empty() || !reads.singles.is_empty()).then_some(reads)
}

/// Why `test` (object, routine: a test or the OnRun) is not run, before it starts (`CompanyOpenWrites::refuses`).
pub(super) fn refuses_before(
    engine: &al_vm::Engine,
    lowered: &Lowered,
    wrote: &crate::install::CompanyOpenWrites,
    test: (usize, usize),
) -> Option<String> {
    wrote.can_refuse().then_some(())?;
    let index = engine.derived(|| ReachIndex::new(&engine.events, lowered));
    wrote.refuses(&test_reach_facts(&engine.events, lowered, &index, test, false), lowered)
}

/// Why test `test` (object, routine), which ran and raised an event with a subscriber served during a test method only, is
/// not run: its reach through that subscriber can read a global of a SingleInstance codeunit of [`held_reads`]. The check
/// before the test does not know the subscriber (al-vm `events/during_test.rs`); the tables are watched while it runs.
pub(super) fn raised_to_reader(
    engine: &al_vm::Engine,
    lowered: &Lowered,
    wrote: &crate::install::CompanyOpenWrites,
    test: (usize, usize),
) -> Option<String> {
    let held = wrote.held.as_ref().filter(|held| !held.singles.is_empty())?;
    let index = engine.derived(|| ReachIndex::new(&engine.events, lowered));
    held.refuses_single(&test_reach_facts(&engine.events, lowered, &index, test, true), lowered)
}

/// The marks of the run's one login that a later codeunit takes (`HubDisabledLoginOnce`, from [`HeldOpened::taken`] or a
/// login run again; `HubLoginLaterRunners`, [`later_runner_marks`]), moved from the session, whose every test carried
/// them, into `wrote.held_marks` (install.rs `HeldMarks`): only a test that sees what the logins did while it runs carries
/// them (runner issue 10078). That is a test that touched a table the held login or this session's login wrote (the store
/// watch, install.rs `CompanyOpenWrites::held_hit`), or read a global of a SingleInstance codeunit the session holds after
/// it opened the company ([`mark_held_singles`]), each only where it differs from what a login of the session's own leaves
/// (`against`, [`against_fresh`]; `AgainstFresh::Whole`: the session keeps the marks for every test), and in the session
/// runner 130450 runs its codeunits in (`own_login`) one
/// that reads the session's identity while it runs ([`carried_marks`]: that session's id is its own, al-vm held_login.rs
/// `OwnLogin`). A test that sees none of it sees what main, with a login of its own per codeunit,
/// gave it: the rows an earlier Disabled codeunit committed, which a later codeunit sees whatever the login
/// (QuCommitIsolation.al:711-760, corpus:"LT QU Disabled B"/QU_D11_NextCodeunitSees), and session state that lasts for
/// the session (TestCuP7BReader.al:24-37). Not moved, the session keeps them: a login of which the runner noted nothing
/// (`held_opened` `None`). A later codeunit under Disabled isolation adds its carry mark here ([`carried_mark`]).
pub(super) fn held_marks(
    held: Option<&al_vm::HeldLogin>,
    own_login: bool,
    hits: al_builtins::assumptions::HitBits,
    wrote: &mut crate::install::CompanyOpenWrites,
    against: AgainstFresh,
) -> al_builtins::assumptions::HitBits {
    use al_builtins::assumptions::HitBits;
    let Some(opened) = held.and_then(held_opened) else {
        return hits;
    };
    let marks = (al_vm::HELD_LOGIN_MARKS.into_iter())
        .filter(|a| hits.has(*a))
        .fold(HitBits::EMPTY, HitBits::with);
    let (tables, singles, setups) = match against {
        _ if marks == HitBits::EMPTY => return hits,
        AgainstFresh::Whole => return hits,
        AgainstFresh::Differs {
            tables,
            singles,
            setups,
        } => (tables, Some(singles), setups),
        AgainstFresh::NotCompared | AgainstFresh::OwnLogin => {
            let mut tables = written(&opened.wrote);
            tables.extend(written(wrote));
            // The session ran its login itself on the data it starts from: the SingleInstance codeunits hold what a
            // login of the codeunit's own leaves, so a read of one differs from nothing.
            let singles = matches!(against, AgainstFresh::OwnLogin).then(Default::default);
            (tables, singles, Default::default())
        }
    };
    wrote.held_marks = Some(crate::install::HeldMarks {
        tables,
        session: own_login,
        singles,
        setups,
        marks,
    });
    hits.without(marks)
}

/// What the held login left in a session that took it in place of a second login ([`thaw_held`]), against what a login
/// of its own on the same data would leave (run.rs `fresh_login`; runner issue 10078). Only where the two differ can a
/// test see whether BC ran the login again: where they agree, a test reads what either gives.
pub(super) enum AgainstFresh {
    /// Not compared: the session did not take the held login's session state from its image.
    NotCompared,
    /// The session ran its login itself ([`LoginPlan::HoldRunner`]), on the data it starts from: what that login left in
    /// the SingleInstance codeunits is what a login of the codeunit's own leaves (nothing to compare), the tables it
    /// wrote are as the held login's.
    OwnLogin,
    /// The tables whose committed rows differ, the SingleInstance codeunits (object index) whose instance differs or
    /// has no comparable form, and the tables (object index) whose Global Triggers setup the session took from the image
    /// and the fresh login answers otherwise or did not ask (al-vm `Session::setups_differing_from`).
    Differs {
        tables: std::collections::BTreeSet<u32>,
        singles: std::collections::BTreeSet<usize>,
        setups: std::collections::BTreeSet<usize>,
    },
    /// Not known where they differ: the fresh login did not end, a row has no byte form, the fresh login left an
    /// instance of a codeunit the session holds none of (a read there makes a new one, unmarked), or the session state a
    /// test reads apart from the tables and the singles (al-vm `Session::left_lines_but_singles`) differs or has no
    /// comparable form. Every test carries the marks.
    Whole,
}

/// [`AgainstFresh`] of `session`, which thawed the held login `held` and noted `wrote` of it, and `fresh`, a session on the
/// same data that ran the login itself, with what it noted (`None`: its login did not end). The tables compared are
/// those either login wrote ([`written`]); the singles every codeunit either session holds an instance of; the rest of
/// the session state a test reads by al-vm `Session::left_lines_but_singles`, which must be equal.
pub(super) fn against_fresh(
    session: &mut Session,
    held: &al_vm::HeldLogin,
    wrote: &crate::install::CompanyOpenWrites,
    fresh: Option<(Session, crate::install::CompanyOpenWrites)>,
) -> AgainstFresh {
    let (Some(opened), Some((mut fresh, fresh_wrote))) = (held_opened(held), fresh) else {
        return AgainstFresh::Whole;
    };
    let mut tables = written(&opened.wrote);
    tables.extend(written(wrote));
    tables.extend(written(&fresh_wrote));
    let digests = (
        crate::login_replay::committed_tables_digest(session.store_mut(), &tables),
        crate::login_replay::committed_tables_digest(fresh.store_mut(), &tables),
    );
    let (Ok(now), Ok(again)) = digests else {
        return AgainstFresh::Whole;
    };
    // The rest of the session state a test reads (the session language, WorkDate, the manual bindings, ...): one
    // difference, or a value with no comparable form, and every test carries the marks.
    let (here, there) = (session.left_lines_but_singles(), fresh.left_lines_but_singles());
    if here != there || !here.opaque.is_empty() {
        return AgainstFresh::Whole;
    }
    let (kept, left) = (session.single_states(), fresh.single_states());
    let Some(singles) = differing_singles(&kept, &left, |o| fresh.single_new_state(o)) else {
        return AgainstFresh::Whole;
    };
    // A table whose rows differ, or whose AutoIncrement counter does (the next insert there takes another value).
    let mut differ: std::collections::BTreeSet<u32> = (crate::login_replay::differing(&now, &again).into_iter())
        .map(|(_, t)| *t)
        .collect();
    differ.extend(session.auto_increment_tables_differing(&fresh));
    AgainstFresh::Differs {
        tables: differ,
        singles,
        setups: session.setups_differing_from(&fresh),
    }
}

/// Per SingleInstance codeunit (object index), what the held session holds (`kept`) and what a fresh login left (`left`),
/// as al-vm `Session::single_states` gives them: the codeunits whose instance differs or has no comparable form. A side
/// that holds no instance of a codeunit reads a new one (`new`, al-vm `Session::single_new_state`), so only the holder's
/// state against that one tells (runner issue 10078: "Language", held only, holds what a new instance holds). `None`: not
/// known, as the fresh login left an instance the held session holds none of and that differs from a new one (the held
/// session's read makes a new instance, which carries no mark).
pub(super) fn differing_singles(
    kept: &SingleStates,
    left: &SingleStates,
    mut new: impl FnMut(usize) -> Result<Vec<String>, String>,
) -> Option<std::collections::BTreeSet<usize>> {
    let objects: std::collections::BTreeSet<usize> = kept.keys().chain(left.keys()).copied().collect();
    let mut singles = std::collections::BTreeSet::new();
    for o in objects {
        let mut state = |side: &SingleStates| side.get(&o).cloned().unwrap_or_else(|| new(o));
        if matches!((state(kept), state(left)), (Ok(a), Ok(b)) if a == b) {
            continue;
        }
        if !kept.contains_key(&o) {
            return None;
        }
        singles.insert(o);
    }
    Some(singles)
}

/// What al-vm `Session::single_states` gives.
pub(super) type SingleStates = std::collections::BTreeMap<usize, Result<Vec<String>, String>>;

/// The marks a codeunit's session carries once it opened the company: of a Disabled codeunit that carries the run's one
/// login (`carried`, [`carried_company_open`] `Ok(true)`), with the carry mark ([`carried_mark`]); then the held login's
/// SingleInstance instances marked for their reads ([`mark_held_singles`]), the Global Triggers setups the image carried
/// that a login of the session's own answers otherwise marked for their takes (`HeldMarks::setups`, al-vm
/// `Session::mark_setups_held`), and in the session runner 130450 runs its
/// codeunits in after the held login (`HeldMarks::session`) every read of the session's identity (al-vm
/// `Session::mark_identity_reads`): that session's id is its own (al-vm held_login.rs `OwnLogin`).
pub(super) fn carried_marks(
    session: &mut al_vm::Session,
    carried: bool,
    wrote: crate::install::CompanyOpenWrites,
    hits: al_builtins::assumptions::HitBits,
) -> (crate::install::CompanyOpenWrites, al_builtins::assumptions::HitBits) {
    let (wrote, hits) = if carried {
        carried_mark(wrote, hits)
    } else {
        (wrote, hits)
    };
    let hits = mark_held_singles(session, &wrote, hits);
    session.mark_binding_reads(wrote.company_open_bindings);
    if let Some(m) = &wrote.held_marks {
        session.mark_setups_held(&m.setups, m.marks);
        if m.session {
            session.mark_identity_reads(m.marks);
        }
    }
    (wrote, hits)
}

/// Whether a codeunit that carries the run's one login (`carried`) gets the carry mark ([`carried_mark`]). Not the one
/// that ran that login itself and holds it (`wrote` has no held marks) in the measured shape, corpus:"LGN DLW Anchor"/DLW_Anchor_Session
/// (LgnDisabledLoginWrites.al:348: one session, one login): codeunit `oi` has no handlers and TestPermissions = Disabled
/// (`hub_leg::plain_hub_codeunit`), under RequiredTestIsolation = Disabled (what `carried` holds), and no SingleInstance
/// codeunit of an earlier codeunit moved into its session (`moved_in`). Its data is the install baseline
/// ([`first_login`]). A session that took a login of which the runner noted nothing has no held marks either; it has
/// the mark in its hits already.
pub(super) fn mark_carried(
    carried: bool,
    wrote: &crate::install::CompanyOpenWrites,
    (lowered, oi): (&Lowered, usize),
    moved_in: bool,
) -> bool {
    let measured = wrote.held_marks.is_none() && !moved_in && super::hub_leg::plain_hub_codeunit(lowered, oi);
    carried && !measured
}

/// The mark of a Disabled codeunit that carries the run's one login (`carried_company_open` `Ok(true)`): with the marks
/// of a held login it took ([`held_marks`]), only its tests that see that login carry it, as there; a codeunit that
/// holds the login it ran (`LoginPlan::HoldHub`) marks every test, unless [`mark_carried`] leaves it unmarked.
pub(super) fn carried_mark(
    mut wrote: crate::install::CompanyOpenWrites,
    hits: al_builtins::assumptions::HitBits,
) -> (crate::install::CompanyOpenWrites, al_builtins::assumptions::HitBits) {
    let mark = al_builtins::assumptions::Assumption::HubDisabledLoginOnce;
    match wrote.held_marks.as_mut() {
        Some(held) => {
            held.marks = held.marks.with(mark);
            (wrote, hits)
        }
        None => (wrote, hits.with(mark)),
    }
}

/// Before the codeunit's code runs, once its held marks are final ([`carried_mark`]): every SingleInstance codeunit the
/// session holds (the held login's, its own login's, those an earlier codeunit left) marks those entries at each read of
/// a global, and those the company-open step wrote mark the entries of its install facts (`CompanyOpenWrites::
/// company_open_marks`; al-vm `Session::mark_singles_held`). Where one already carries another mark, every test carries
/// them, as on main: the marks come back for the whole codeunit.
pub(super) fn mark_held_singles(
    session: &mut al_vm::Session,
    wrote: &crate::install::CompanyOpenWrites,
    hits: al_builtins::assumptions::HitBits,
) -> al_builtins::assumptions::HitBits {
    let sources: Vec<_> = wrote.held_sources().map(|m| (m.marks, m.singles.as_ref())).collect();
    hits | session.mark_singles_held(&sources)
}

/// How what the session wrote when it opened the company meets what a Disabled codeunit carries: `Ok(true)` when the
/// run's one login on the hub is held (`login_once_on_hub`, `open_company`), `Ok(false)` when nothing is carried or the
/// session opened without writes, `Err` for the shapes not pinned: among them a session that starts from what another
/// codeunit left (`first_login`).
pub(super) fn carried_company_open(
    held: bool,
    hub: bool,
    isolation: TestIsolation,
    execute: bool,
    company_open: &crate::install::CompanyOpenWrites,
) -> Result<bool, &'static str> {
    if held && login_once_on_hub(hub, isolation, execute, company_open) {
        return Ok(true);
    }
    let carries = isolation == TestIsolation::Disabled && !execute;
    match carries && (company_open.who.is_some() || company_open.login.is_some()) {
        true => Err(
            "Disabled test isolation with a Company Triggers subscriber that writes when the test session opens \
             the company: how its writes meet what an earlier codeunit left is not pinned",
        ),
        false => Ok(false),
    }
}

/// Whether a codeunit that starts from what a Disabled codeunit on the hub left after the run's one login
/// (`login_once_on_hub`) runs a login of its own: `true` when runner 130450 runs it, in another session than the hub's after every
/// hub codeunit, whose login runs on what the hub codeunits committed (assumption `hub-login-later-runners`, corpus PR
/// 1644, LgnHeldLoginRunners.al:608, :656, :697). `false`: a codeunit on the hub (`Scratch::hub_leg`), under Disabled,
/// Codeunit or Function isolation, which takes the held login's session state (LgnDisabledLoginWrites.al:471, :546;
/// LgnHeldLoginRunners.al:452, :491, :528).
pub(super) fn runs_own_login(hub_leg: bool, isolation: TestIsolation) -> bool {
    match (hub_leg, isolation) {
        (true, TestIsolation::Disabled | TestIsolation::Codeunit | TestIsolation::Function) => false,
        (false, TestIsolation::Disabled | TestIsolation::Codeunit | TestIsolation::Function) => true,
    }
}

/// The session of a codeunit that runs a login of its own on the run's one login (`held`; `runs_own_login`, not a
/// scratch run: `execute`): runner 130450 runs every such codeunit in one session, another than the hub's (assumption
/// `hub-login-later-runners`; corpus PR 1657, LgnRunnerSessions.al:423 not the hub's; :436 every earlier such codeunit had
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
/// (run.rs `session_from`, al-vm `Session::set_own_login`), so `Session.StopSession` of the hub session refuses.
pub(super) fn in_own_session(host: al_host::Host, own: Option<al_vm::OwnLogin>) -> al_host::Host {
    match own {
        Some(own) => host.with_identity_overrides(al_host::IdentityOverrides {
            session_id: Some(own.id),
            ..Default::default()
        }),
        None => host,
    }
}

/// The mark of a session that starts from the run's one login the probe of later runners measured
/// (`runs_own_login`): runner 130450, and Function isolation on the hub.
pub(super) fn later_runner_marks(
    held: bool,
    hub_leg: bool,
    isolation: TestIsolation,
    hits: al_builtins::assumptions::HitBits,
) -> al_builtins::assumptions::HitBits {
    match held && (!hub_leg || isolation == TestIsolation::Function) {
        true => hits.with(al_builtins::assumptions::Assumption::HubLoginLaterRunners),
        false => hits,
    }
}

/// What the OnRun trigger of a codeunit that runs its own login on the run's one login (`held`, `runs_own_login`, runner
/// 130450) leaves for the later codeunits (`left`, as `numbers_taken::onrun_left` made it; `start` is the state before
/// OnRun): the rows it wrote into the tables that login wrote are rolled back when the codeunit ends, with or without a
/// Commit() in OnRun, so the next runner codeunit starts from `start`'s rows (assumption `hub-login-later-runners`,
/// corpus PR 1657, LgnRunnerSessions.al:839, :877, :917: the INSERT row 0 in 87456, 87457, 87458; :839 with the Commit()
/// of 87456 the same). The counters, isolated storage and number sequences stay as `left` has them: not measured here
/// (corpus:"LT Y35 B1 Reads OnRun"/C301_B1_OnRunCommittedStorage carries them under runner 130450 without a held login).
/// `left` as it is, main's answer, when OnRun changed a table the login did not write: not measured.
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
    let (Some(login_tables), Some(baseline)) = (login_tables, left.baseline.as_ref()) else {
        return left;
    };
    // Only Inserts are measured (LgnRunnerSessions.al:848, :887, :930 INSERT row 0; :888, :931 COMMIT row 0; an Insert of several
    // rows is that step again): a Modify or a Delete keeps main's answer.
    if left.tables.is_empty() || !left.tables.is_subset(&login_tables) || !baseline.only_adds_rows_to(start) {
        return left;
    }
    left.baseline = Some(baseline.with_rows_of(start));
    left.tables.clear();
    left.unknown.clear();
    left.as_started = false;
    left
}
