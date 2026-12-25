//! The run's one login on the TestRunnerHub that a codeunit with RequiredTestIsolation = Disabled holds (assumption
//! `hub-disabled-login-once`, corpus PR 1642; later runners: `hub-login-later-runners`, corpus PR 1644): which codeunit
//! holds it (`login_once_on_hub`, `first_login`), how each session logs in (`login_plan`: a later session takes a held
//! login with `thaw_held`), which later codeunits run their own login (`runs_own_login`), in the one session runner
//! 130450 runs them in (`own_session_id`; corpus PR 1657), what their tests
//! may not read (`held_reads`), the data its login runs again on without an image (`runner_login_data`), and how a
//! Disabled codeunit's login writes meet what it carries (`carried_company_open`). Called by run.rs `open_company` and
//! `run_codeunit_inner`. Entry points: `login_plan`, `HeldOpened`, `held_reads`.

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
    pub(super) rows: Option<RowsDigest>,
}

type RowsDigest = std::collections::BTreeMap<(String, u32), crate::login_replay::LinesDigest>;

impl HeldOpened {
    /// What `open_company` noted of the login that `session` just ran, and the rows it left.
    pub(super) fn of(
        session: &mut Session,
        wrote: crate::install::CompanyOpenWrites,
        hits: al_builtins::assumptions::HitBits,
    ) -> HeldOpened {
        let rows = crate::login_replay::committed_tables_digest(session.store_mut(), &written(&wrote)).ok();
        HeldOpened { wrote, hits, rows }
    }

    /// What a session that takes this login in place of a second one notes of it: its writes, and the marks of the code
    /// it ran.
    fn taken(&self) -> (crate::install::CompanyOpenWrites, al_builtins::assumptions::HitBits) {
        (self.wrote.clone(), self.hits)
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

/// The tables of the run's one login (`held`) that an earlier Disabled codeunit changed and that still hold rows, as a
/// later hub codeunit under Disabled or Codeunit isolation meets them: it reads the current rows. Where a login of the
/// codeunit's own leaves other rows, their readers carry an entry ([`against_fresh`]). Not among them, as the pinned corpus
/// measures it: a table whose login rows were all deleted, which stays empty (LgnDisabledLoginWrites.al:636 a later
/// codeunit under Disabled, :663 under Codeunit, :694 and :720 under Function isolation). Of a row modified, a row inserted
/// and one of several rows deleted no pinned test measures a later codeunit; corpus commit ae228e042 does the first two
/// under Codeunit and Function isolation (LgnLoginSecondTable.al:525, :556, :606, :637, :693, :727).
/// Rows with no byte form: every table the login wrote.
fn login_changed_tables(held: &al_vm::HeldLogin, session: &mut Session) -> std::collections::BTreeSet<u32> {
    let Some(opened) = held_opened(held) else {
        return Default::default();
    };
    let tables = written(&opened.wrote);
    let now = crate::login_replay::committed_tables_digest(session.store_mut(), &tables);
    let (Ok(now), Some(left)) = (now, &opened.rows) else {
        return tables;
    };
    // A table without rows has no digest.
    (crate::login_replay::differing(left, &now).into_iter())
        .filter(|table| now.contains_key(*table))
        .map(|(_, t)| *t)
        .collect()
}

/// The tables whose rows `a` and `b` hold differently, in any company.
fn tables_apart(a: &RowsDigest, b: &RowsDigest) -> std::collections::BTreeSet<u32> {
    (crate::login_replay::differing(a, b).into_iter())
        .map(|(_, t)| *t)
        .collect()
}

/// The session's marks `hits` with `hub-disabled-login-once` where a test can see what the held login left in a session that
/// took it from its image ([`thaw_held`]; `against`, [`against_fresh`]). The codeunits of `hub-login-later-runners`
/// ([`later_runner`]) carry that entry in place of it ([`later_runner_marks`]).
pub(super) fn held_hits(
    later_runner: bool,
    hits: al_builtins::assumptions::HitBits,
    against: &AgainstFresh,
) -> al_builtins::assumptions::HitBits {
    match !later_runner && against.marks_a_test() {
        true => hits.with(al_builtins::assumptions::Assumption::HubDisabledLoginOnce),
        false => hits,
    }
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

/// What a test of a session that starts from a login it shares (`held`, see [`thaw_held`]) may not read: on the hub, without
/// the held image (`thawed` false), the SingleInstance codeunits the held login left, whose state this session's own
/// login set again. No table: a later codeunit under Codeunit or Function isolation reads the current rows of the tables
/// the login wrote, whatever an earlier Disabled codeunit did to them (corpus commit ae228e042, LgnLoginSecondTable.al:445,
/// :476 rows deleted; :525, :556 a row modified; :606, :637 a row inserted; :693, :727 a row of Microsoft's table 1990
/// modified; assumptions `hub-disabled-login-once`, `hub-login-later-runners`). In the session runner 130450 runs its
/// codeunits in after the held login (`own_login`) nothing: a later codeunit sees the committed rows as the codeunits before it left them, with no
/// second login row (corpus PR 1657, LgnRunnerSessions.al:429-:434, :792-:794; what an earlier codeunit's OnRun wrote
/// there is rolled back, `onrun_rows_rolled_back`), and without the image the SingleInstance codeunits as the login,
/// run again on the data the session's one login ran on, filled them ([`runner_login_data`], :789-:791); where that data
/// was not kept (that login left an image this codeunit cannot thaw, or a row with no bytes form), main's answer: the
/// login runs again on the current data, undone (not measured). `None`: nothing.
pub(super) fn held_reads(held: &al_vm::HeldLogin, own_login: bool, thawed: bool) -> Option<crate::install::HeldReads> {
    (!own_login && !thawed && !held.singles.is_empty()).then(|| crate::install::HeldReads {
        singles: held.singles.iter().copied().collect(),
        singles_why: "an earlier codeunit with RequiredTestIsolation = Disabled on the TestRunnerHub left what the run's \
                      one login wrote, and the session state that login set could not be kept for this codeunit: what \
                      its SingleInstance codeunits hold is not pinned",
    })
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
/// (`held_opened` `None`).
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
    let (tables, singles, setups, asked) = match against {
        _ if marks == HitBits::EMPTY => return hits,
        AgainstFresh::Whole => return hits,
        AgainstFresh::Differs {
            tables,
            singles,
            setups,
            asked,
        } => (tables, Some(singles), setups, asked),
        AgainstFresh::NotCompared | AgainstFresh::OwnLogin => {
            let mut tables = written(&opened.wrote);
            tables.extend(written(wrote));
            // The session ran its login itself on the data it starts from: the SingleInstance codeunits hold what a
            // login of the codeunit's own leaves, so a read of one differs from nothing.
            let singles = matches!(against, AgainstFresh::OwnLogin).then(Default::default);
            (tables, singles, Default::default(), !own_login)
        }
    };
    wrote.held_marks = Some(crate::install::HeldMarks {
        tables,
        session: own_login,
        singles,
        setups,
        asked,
        marks,
    });
    hits.without(marks)
}

/// The held login's marks among `marks`, those a test (`object`, `routine`) ended with, that every later test of its codeunit
/// carries too: a value the test read of the held login may be what a later test reads, without a read of the login's state
/// of its own. Nothing where the test can hand on no value: by its static reach, known to its end, it writes no table, no
/// session state, and no global of a codeunit instance that outlives the test ([`keeps_in_an_instance`]).
pub(super) fn handed_on(
    wrote: &crate::install::CompanyOpenWrites,
    marks: &[al_builtins::assumptions::Assumption],
    lowered: &super::Lowered,
    engine: &al_vm::Engine,
    (object, routine): (usize, usize),
) -> al_builtins::assumptions::HitBits {
    use al_builtins::assumptions::HitBits;
    let held = wrote.held_marks.as_ref().map_or(HitBits::EMPTY, |m| m.marks);
    let carried = (marks.iter().copied())
        .filter(|a| held.has(*a))
        .fold(HitBits::EMPTY, HitBits::with);
    if carried == HitBits::EMPTY {
        return carried;
    }
    let index = engine.derived(|| super::written::ReachIndex::new(&engine.events, lowered));
    let facts = super::written::test_reach_facts(&engine.events, lowered, &index, object, routine);
    let hands_on = facts.unknown.is_some()
        || facts.writes_any
        || !facts.writes.is_empty()
        || facts.state_writes != 0
        || keeps_in_an_instance(lowered, &facts, object);
    if hands_on { carried } else { HitBits::EMPTY }
}

/// Whether a routine of the reach `facts` writes a global of a codeunit instance that outlives the test: the one of its test
/// codeunit `object`, one of a SingleInstance codeunit, and one that a global of these holds, which the reach names
/// (`Keeper.Set(1)` on a global `Keeper`). An interface or a Variant may hold an instance of any codeunit. A call on a
/// global codeunit that writes none of its globals (an `Assert` without state) stores nothing.
fn keeps_in_an_instance(lowered: &super::Lowered, facts: &super::written::ReachFacts, object: usize) -> bool {
    let objects = &lowered.program.objects;
    let single = |o: usize| al_ir::ObjectFacts::of_properties(&objects[o].properties).single_instance;
    let held_by = |&(o, g): &(usize, usize)| instances_in(&objects[o].globals[g].ty);
    let mut lasts: std::collections::BTreeSet<usize> = (facts.globals_read.iter().chain(&facts.globals_written))
        .map(|(o, _)| *o)
        .filter(|o| *o == object || single(*o))
        .collect();
    loop {
        let named = facts.globals_read.iter().filter(|(o, _)| lasts.contains(o));
        let Some(held) = named.map(held_by).collect::<Option<Vec<_>>>() else {
            return !facts.globals_written.is_empty();
        };
        let known = lasts.len();
        lasts.extend(held.into_iter().flatten());
        if lasts.len() == known {
            return facts.globals_written.iter().any(|(o, _)| lasts.contains(o));
        }
    }
}

/// The codeunits a value of type `ty` can hold an instance of; `None`: any.
fn instances_in(ty: &al_builtins::value::RtType) -> Option<Vec<usize>> {
    use al_builtins::value::RtType;
    match ty {
        RtType::Codeunit(c) => Some(vec![*c as usize]),
        RtType::Interface(_) | RtType::Variant => None,
        RtType::List(item) | RtType::Array(_, item) => instances_in(item),
        RtType::Dictionary(key, value) => Some([instances_in(key)?, instances_in(value)?].concat()),
        _ => Some(Vec::new()),
    }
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
        /// An earlier codeunit of the hub's session asked a setup this session asks again (al-vm `Session::asks_again`).
        /// On the hub under every isolation; the codeunits of runner 130450 run in a session of their own.
        asked: bool,
    },
    /// Not known where they differ: the fresh login did not end, a row has no byte form, the fresh login left an
    /// instance of a codeunit the session holds none of (a read there makes a new one, unmarked), or the session state a
    /// test reads apart from the tables and the singles differs in a kind that is none of the rest kinds, or has no
    /// comparable form (al-vm `Session::rest_against`, `RestDiffers::other`). Every test carries the marks.
    Whole,
}

impl AgainstFresh {
    /// Whether a test can see a difference, or it is not known that none can.
    fn marks_a_test(&self) -> bool {
        match self {
            AgainstFresh::Differs {
                tables,
                singles,
                setups,
                asked,
            } => *asked || !(tables.is_empty() && singles.is_empty() && setups.is_empty()),
            _ => true,
        }
    }
}

/// [`AgainstFresh`] of `session`, which thawed the held login `held` and noted `wrote` of it, and `fresh`, a session on the
/// same data that ran the login itself, with what it noted (`None`: its login did not end). The tables compared are
/// those either login wrote ([`written`]); the singles every codeunit either session holds an instance of; the rest of
/// the session state a test reads by al-vm `Session::rest_against`, by kind. With it the mark every test of the codeunit
/// carries for that rest: `held-login-rest-state` where a kind no corpus test reads across a held login differs, or where
/// nothing was compared; any other difference is [`AgainstFresh::Whole`], and both can hold.
///
/// On the hub under Disabled or Codeunit isolation (not a [`later_runner`]) only that rest is compared, as no test measured
/// it across a held login, the setups' answers and the rows of the tables an earlier codeunit changed ([`login_changed_tables`]). What else the
/// held login left is pinned: no second login, and its rows as the codeunits before left them (LgnDisabledLoginWrites.al:377, :404, :471, :546, :612, :636), the AutoIncrement counters
/// (AutoIncrementAfterLogin.al:493), the SingleInstance globals it set (LgnHeldLoginRunners.al:452), and those its asks of a
/// Global Triggers setup changed (LmLoginAskCacheTests.al:289). The setups it asked are compared: whether a later codeunit
/// takes the login's answer where one of its own differs is not measured (TableTriggerSetupCalls.al:106 and :133 stay within
/// one codeunit).
pub(super) fn against_fresh(
    session: &mut Session,
    held: &al_vm::HeldLogin,
    wrote: &crate::install::CompanyOpenWrites,
    fresh: Option<(Session, crate::install::CompanyOpenWrites)>,
    route: (bool, TestIsolation),
) -> (AgainstFresh, al_builtins::assumptions::HitBits) {
    use al_builtins::assumptions::{Assumption, HitBits};
    let mark = HitBits::EMPTY.with(Assumption::HeldLoginRestState);
    let (Some(opened), Some((mut fresh, fresh_wrote))) = (held_opened(held), fresh) else {
        return (AgainstFresh::Whole, mark);
    };
    let differs = session.rest_against(&mut fresh);
    let against = match differs.other {
        true => AgainstFresh::Whole,
        false => rows_and_singles_against(session, held, &opened.wrote, wrote, (fresh, fresh_wrote), route),
    };
    (against, if differs.rest_kinds { mark } else { HitBits::EMPTY })
}

/// [`against_fresh`] of the rows, the singles and the setups, where the rest of the session state is none of its concern.
fn rows_and_singles_against(
    session: &mut Session,
    held: &al_vm::HeldLogin,
    held_wrote: &crate::install::CompanyOpenWrites,
    wrote: &crate::install::CompanyOpenWrites,
    (mut fresh, fresh_wrote): (Session, crate::install::CompanyOpenWrites),
    (hub_leg, isolation): (bool, TestIsolation),
) -> AgainstFresh {
    if !later_runner(hub_leg, isolation) {
        let changed = login_changed_tables(held, session);
        return AgainstFresh::Differs {
            // Rows with no byte form: every changed table.
            tables: differing_rows(session, &mut fresh, &changed).unwrap_or(changed),
            singles: Default::default(),
            setups: session.setups_differing_from(&fresh),
            asked: session.asks_again(),
        };
    }
    let mut tables = written(held_wrote);
    tables.extend(written(wrote));
    tables.extend(written(&fresh_wrote));
    // A table whose rows differ, or whose AutoIncrement counter does (the next insert there takes another value).
    let Some(mut differ) = differing_rows(session, &mut fresh, &tables) else {
        return AgainstFresh::Whole;
    };
    differ.extend(session.auto_increment_tables_differing(&fresh));
    let (kept, left) = (session.single_states(), fresh.single_states());
    let Some(singles) = differing_singles(&kept, &left, |o| fresh.single_new_state(o)) else {
        return AgainstFresh::Whole;
    };
    AgainstFresh::Differs {
        tables: differ,
        singles,
        setups: session.setups_differing_from(&fresh),
        asked: hub_leg && session.asks_again(),
    }
}

/// Those of `tables` whose committed rows differ between the two sessions; `None`: a row with no byte form.
fn differing_rows(
    a: &mut Session,
    b: &mut Session,
    tables: &std::collections::BTreeSet<u32>,
) -> Option<std::collections::BTreeSet<u32>> {
    let a = crate::login_replay::committed_tables_digest(a.store_mut(), tables).ok()?;
    let b = crate::login_replay::committed_tables_digest(b.store_mut(), tables).ok()?;
    Some(tables_apart(&a, &b))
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

/// The marks a codeunit's session carries once it opened the company: the held login's
/// SingleInstance instances marked for their reads ([`mark_held_singles`]), the Global Triggers setups the image carried
/// that a login of the session's own answers otherwise marked for their takes (`HeldMarks::setups`, al-vm
/// `Session::mark_setups_held`), and in the session runner 130450 runs its
/// codeunits in after the held login (`HeldMarks::session`) every read of the session's identity (al-vm
/// `Session::mark_identity_reads`): that session's id is its own (al-vm held_login.rs `OwnLogin`).
pub(super) fn carried_marks(
    session: &mut al_vm::Session,
    wrote: crate::install::CompanyOpenWrites,
    hits: al_builtins::assumptions::HitBits,
) -> (crate::install::CompanyOpenWrites, al_builtins::assumptions::HitBits) {
    let hits = mark_held_singles(session, &wrote, hits);
    session.mark_binding_reads(wrote.company_open_bindings);
    if let Some(m) = &wrote.held_marks {
        session.mark_setups_held(&m.setups, m.marks);
        if m.session {
            session.mark_identity_reads(m.marks);
        }
        if m.asked {
            session.mark_second_asks(m.marks);
        }
    }
    (wrote, hits)
}

/// Before the codeunit's code runs, once its held marks are final ([`held_marks`]): every SingleInstance codeunit the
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

/// Whether a codeunit after the run's one login is one the probe of later runners measured (`runs_own_login`): runner
/// 130450, and Function isolation on the hub.
pub(super) fn later_runner(hub_leg: bool, isolation: TestIsolation) -> bool {
    !hub_leg || isolation == TestIsolation::Function
}

/// The mark of a session that starts from the run's one login, of a codeunit of [`later_runner`].
pub(super) fn later_runner_marks(
    held: bool,
    hub_leg: bool,
    isolation: TestIsolation,
    hits: al_builtins::assumptions::HitBits,
) -> al_builtins::assumptions::HitBits {
    match held && later_runner(hub_leg, isolation) {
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
