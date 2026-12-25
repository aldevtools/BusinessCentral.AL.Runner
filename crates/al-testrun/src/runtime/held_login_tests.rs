//! The refusals around the run's one login a Disabled codeunit on the hub holds (held_login.rs `login_once_on_hub`,
//! assumption `hub-disabled-login-once`): which later codeunits are not measured, the carry refusal a session that
//! starts from what another codeunit left keeps, and what a test of a held session may not read (`held_reads`), and how each session logs in (`login_plan`). The
//! neighbor apps `disabled-login-writes*` of runner PR 9334 run the same shapes end to end.
use super::held_login::{
    HeldOpened, LoginPlan, carried_company_open, first_login, held_reads, login_plan, own_session_id,
    runner_login_data, runs_own_login,
};
use super::*;
use crate::install::CompanyOpenWrites;
use al_builtins::assumptions::{Assumption, HitBits};

const SRC: &str = "table 50100 \"Login Row\" { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
    table 50101 Other { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
    codeunit 50102 Memo { SingleInstance = true; var N: Integer; procedure Get(): Integer begin exit(N); end; }
    codeunit 50104 Reader { trigger OnRun() var N: Integer; begin N := SessionId(); end; }
    codeunit 50103 T { Subtype = Test;
        [Test] procedure ReadsLoginRow() var R: Record \"Login Row\"; begin R.FindFirst(); end;
        [Test] procedure ReadsOther() var R: Record Other; begin R.FindFirst(); end;
        [Test] procedure ReadsMemo() var M: Codeunit Memo; begin M.Get(); end; }";

fn object(l: &al_sema::lower::Lowered, name: &str) -> usize {
    (l.program.objects.iter()).position(|o| o.name == name).expect(name)
}

/// The login wrote `Login Row`: what `open_company` noted of it.
fn login_wrote(l: &al_sema::lower::Lowered) -> CompanyOpenWrites {
    CompanyOpenWrites {
        login: Some("Login Subs".into()),
        login_tables: [object(l, "Login Row") as u32].into(),
        raised: true,
        ..Default::default()
    }
}

fn login_opened(l: &al_sema::lower::Lowered) -> HeldOpened {
    HeldOpened {
        wrote: login_wrote(l),
        hits: Default::default(),
        rows: Some(Default::default()),
    }
}

fn held(l: &al_sema::lower::Lowered) -> al_vm::HeldLogin {
    al_vm::HeldLogin {
        image: Err("none".into()),
        singles: vec![object(l, "Memo")],
        opened: Box::new(login_opened(l)),
        own_session_starts: Default::default(),
        ran_on: None,
    }
}

/// A session of `engine` whose committed data holds one row of `Login Row`, as the login left it.
fn with_login_row(l: &al_sema::lower::Lowered, engine: &std::sync::Arc<al_vm::Engine>) -> Session {
    with_rows(l, engine, &["Login Row"])
}

/// A session of `engine` whose committed data holds one row of each of the tables `names`.
fn with_rows(l: &al_sema::lower::Lowered, engine: &std::sync::Arc<al_vm::Engine>, names: &[&str]) -> Session {
    use al_data::Store;
    let mut session = Session::new(engine.clone());
    for name in names {
        let table = engine.tables[object(l, name)].clone().expect("a table");
        let cx = al_data::AccessContext {
            company: session.access_company().into(),
            user: session.user_id().into(),
        };
        let row: Vec<al_builtins::value::Value> = (table.fields.iter())
            .map(|f| al_builtins::value::Value::default_for(&f.ty))
            .collect();
        assert!(session.store_mut().insert(&cx, &table, row).is_ok());
    }
    session.commit_transaction();
    session
}

/// Why each test of codeunit T is not run in a session with `wrote` (`None`: it runs).
fn refusals(l: &al_sema::lower::Lowered, engine: &al_vm::Engine, wrote: &CompanyOpenWrites) -> Vec<Option<String>> {
    let index = written::ReachIndex::new(&engine.events, l);
    let t = object(l, "T");
    (0..l.program.objects[t].routines.len())
        .map(|r| wrote.refuses(&written::test_reach_facts(&engine.events, l, &index, t, r), l))
        .collect()
}

// Runner 130450 is the one start after the held login that runs a login of its own (corpus PR 1644,
// LgnHeldLoginRunners.al:608, :656, :697); every hub isolation thaws the held login (:452, :491, :528).
#[test]
fn only_runner_130450_codeunits_after_the_held_login_run_their_own_login() {
    assert!(runs_own_login(false, TestIsolation::Codeunit));
    assert!(!runs_own_login(true, TestIsolation::Function));
    assert!(!runs_own_login(true, TestIsolation::Disabled));
    assert!(!runs_own_login(true, TestIsolation::Codeunit));
}

// A Disabled codeunit whose login wrote and whose session holds no login (it starts from what another codeunit left)
// keeps main's refusal; one whose session holds the login carries it.
#[test]
fn a_disabled_codeunit_whose_login_wrote_carries_only_from_a_held_login() {
    let (l, _) = super::tests::engine_for(SRC);
    let wrote = login_wrote(&l);
    let not_held = carried_company_open(false, true, TestIsolation::Disabled, false, &wrote);
    assert!(not_held.is_err_and(|why| why.starts_with("Disabled test isolation with a Company Triggers subscriber")));
    assert!(carried_company_open(true, true, TestIsolation::Disabled, false, &wrote).is_ok());
    // Not on the hub: main's refusal, held or not.
    assert!(carried_company_open(true, false, TestIsolation::Disabled, false, &wrote).is_err());
}

#[test]
fn only_a_session_from_the_install_baseline_starts_the_runs_login() {
    let (_, engine) = super::tests::engine_for(SRC);
    let mut session = Session::new(engine);
    assert!(first_login(true, TestIsolation::Disabled, &session));
    assert!(!first_login(false, TestIsolation::Disabled, &session));
    assert!(!first_login(true, TestIsolation::Codeunit, &session));
    // A session that starts from what a test codeunit left.
    session.in_test_codeunit = true;
    let left = session.capture_baseline();
    let mut later = Session::new(session.engine.clone());
    later.restore_baseline(&left);
    assert!(!first_login(true, TestIsolation::Disabled, &later));
}

// Runner 130450 runs every codeunit after the held login in one session, not the hub's (corpus PR 1657,
// LgnRunnerSessions.al:423 not the hub's; :436 every earlier such codeunit had the same id): each answers the same
// SessionId, not the hub session's. A hub codeunit, a session without a held login and a scratch run keep the host's.
#[test]
fn every_runner_130450_codeunit_after_the_held_login_answers_one_session_id() {
    let (l, _) = super::tests::engine_for(SRC);
    let held = held(&l);
    let hub = 1;
    let first = own_session_id(Some(&held), false, TestIsolation::Codeunit, false, hub).map(|o| o.id);
    let second = own_session_id(Some(&held), false, TestIsolation::Function, false, hub).map(|o| o.id);
    assert!(first.is_some_and(|id| id != hub), "{first:?}");
    assert_eq!(first, second);
    assert_eq!(
        own_session_id(Some(&held), true, TestIsolation::Codeunit, false, hub),
        None
    );
    assert_eq!(own_session_id(None, false, TestIsolation::Codeunit, false, hub), None);
    assert_eq!(
        own_session_id(Some(&held), false, TestIsolation::Codeunit, true, hub),
        None
    );
}

// A later codeunit of the session runner 130450 runs its codeunits in after the held login, whose login an earlier one
// ran (corpus PR 1657, LgnRunnerSessions.al:424, :433), refuses no reader of the login rows or of the SingleInstance
// codeunits: with the image thawed or not, with the login rows as that login left them or changed by an earlier codeunit
// of the session, and with or without the data that login ran on kept to run it again on (`ran_on`). Without the image
// and without that data (a row with no bytes form) the login runs again on the current data, main's answer (main ran
// these shapes too; not measured, :790 measures the kept shape).
#[test]
fn a_later_runner_130450_codeunit_refuses_no_reader_of_its_login() {
    let (l, engine) = super::tests::engine_for(SRC);
    let mut session = with_login_row(&l, &engine);
    let data = session.capture_baseline();
    let mut runner = held(&l);
    for thawed in [true, false] {
        for kept in [false, true] {
            runner.ran_on = kept.then(|| data.freeze().expect("plain rows"));
            let wrote = CompanyOpenWrites {
                held: held_reads(&runner, true, thawed),
                ..Default::default()
            };
            let r = refusals(&l, &engine, &wrote);
            assert_eq!(
                (&r[0], &r[1], &r[2]),
                (&None, &None, &None),
                "thawed {thawed}, kept {kept}: {r:?}"
            );
        }
    }
}

// Which login a session holds: the first codeunit runner 130450 runs after the held login runs and holds the login of
// its session; a later one shares it, whatever moved into it (review of PR 9426, round 1, finding H1); on the hub a
// session from the install baseline holds the run's login, one with a held login shares it.
#[test]
fn each_session_takes_the_login_plan_of_its_place_in_the_run() {
    let (l, engine) = super::tests::engine_for(SRC);
    let mut session = Session::new(engine.clone());
    assert!(matches!(
        login_plan(&session, true, true, TestIsolation::Codeunit),
        LoginPlan::HoldRunner
    ));
    assert!(matches!(
        login_plan(&session, false, true, TestIsolation::Disabled),
        LoginPlan::HoldHub
    ));
    assert!(matches!(
        login_plan(&session, false, true, TestIsolation::Codeunit),
        LoginPlan::Run
    ));
    assert!(matches!(
        login_plan(&session, false, false, TestIsolation::Disabled),
        LoginPlan::Run
    ));
    let opened = login_opened(&l);
    let base = session.login_base();
    session.hold_runner_login(Err("none".into()), Box::new(opened), &base);
    assert!(matches!(
        login_plan(&session, true, true, TestIsolation::Function),
        LoginPlan::Shared { runner: true, .. }
    ));
    assert!(matches!(
        login_plan(&session, false, true, TestIsolation::Codeunit),
        LoginPlan::Run
    ));
    let opened = login_opened(&l);
    session.hold_login(Err("none".into()), Box::new(opened));
    assert!(matches!(
        login_plan(&session, false, true, TestIsolation::Codeunit),
        LoginPlan::Shared { runner: false, .. }
    ));
}

// On the hub under Codeunit isolation without the held image only the reader of the SingleInstance codeunit is not
// run (its own login set it again); with the image thawed nothing is refused. No reader of the login's tables is refused,
// whatever an earlier Disabled codeunit did to their rows (corpus commit ae228e042, LgnLoginSecondTable.al:445, :476
// deleted; :525, :556 modified; :606, :637 inserted; :693, :727 modified in Microsoft's table 1990).
#[test]
fn a_hub_codeunit_without_the_held_image_refuses_only_the_single_instance_reader() {
    let (l, engine) = super::tests::engine_for(SRC);
    let wrote = CompanyOpenWrites {
        held: held_reads(&held(&l), false, false),
        ..Default::default()
    };
    let r = refusals(&l, &engine, &wrote);
    assert_eq!((&r[0], &r[1]), (&None, &None));
    assert!(r[2].as_ref().is_some_and(|w| w.contains("could not be kept")), "{r:?}");
    assert!(held_reads(&held(&l), false, true).is_none());
}

// Corpus PR 1657, LgnRunnerSessions.al:790: without an image, a later codeunit of the runner session runs the login again on
// the data that session's one login ran on; outside that session, or with an image, no data is taken. The data comes from
// the session before its login (`Session::login_base`), so keeping it commits nothing (review of PR 9531, round 1, M1).
#[test]
fn only_the_runner_login_without_an_image_keeps_its_data() {
    let (l, engine) = super::tests::engine_for(SRC);
    let held_runner = |image: Result<al_vm::LoginImage, String>| {
        let mut session = with_login_row(&l, &engine);
        let commits = session.commits;
        let base = session.login_base();
        let opened = login_opened(&l);
        session.hold_runner_login(image, Box::new(opened), &base);
        assert_eq!(session.commits, commits, "no Commit");
        session.runner_login().expect("held")
    };
    let none = held_runner(Err("none".into()));
    assert!(runner_login_data(&none, true).is_some());
    assert!(runner_login_data(&none, false).is_none());
    let session = with_login_row(&l, &engine);
    let image = session.login_image(&session.login_base()).expect("an image");
    assert!(runner_login_data(&held_runner(Ok(image)), true).is_none());
}

const MARKS_SRC: &str = "table 50100 \"Login Row\" { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
    table 50101 Other { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
    codeunit 50102 Memo { SingleInstance = true; var N: Integer; procedure Get(): Integer begin exit(N); end; }
    codeunit 50104 Reader { trigger OnRun() var N: Integer; begin N := SessionId(); end; }
    codeunit 50103 T { Subtype = Test;
        [Test] procedure ReadsNothing() var N: Integer; begin N := 1 + 2; end;
        [Test] procedure ReadsOther() var R: Record Other; begin R.FindFirst(); end;
        [Test] procedure ReadsLoginRow() var R: Record \"Login Row\"; begin R.FindFirst(); end;
        [Test] procedure ReadsMemo() var M: Codeunit Memo; begin M.Get(); end;
        [Test] procedure UsesRecordRef() var R: RecordRef; begin R.Open(50101); end;
        [Test] procedure RunsByRuntimeId() var Id: Integer; begin Id := 50102; Codeunit.Run(Id); end;
        [Test] procedure RunsByRuntimeIdReadsSessionId() var Id: Integer; begin Id := 50104; Codeunit.Run(Id); end;
        [Test] procedure ReadsSessionId() var N: Integer; begin N := SessionId(); end;
        [Test] procedure AsksIsSessionActive() begin if Session.IsSessionActive(1) then; end; }";

/// The marks `held_marks` moves into `HeldMarks`, and which tests of codeunit T carry them while they run, in a session
/// that is (`own`) or is not the one runner 130450 runs its codeunits in, once `carried_marks` set the session up.
fn marked_tests(own: bool) -> Vec<(String, bool)> {
    let (l, engine) = super::tests::engine_for(MARKS_SRC);
    let held = held(&l);
    let hits = HitBits::EMPTY
        .with(Assumption::HubDisabledLoginOnce)
        .with(Assumption::HubLoginLaterRunners)
        .with(Assumption::TestCodeunitOnRunRows);
    let mut wrote = CompanyOpenWrites::default();
    let not = super::held_login::AgainstFresh::NotCompared;
    let left = super::held_login::held_marks(Some(&held), own, hits, &mut wrote, not);
    // The session keeps every other mark; the two of the held login move.
    assert_eq!(left, HitBits::EMPTY.with(Assumption::TestCodeunitOnRunRows));
    let mut session = Session::new(engine.clone());
    let (wrote, left) = super::held_login::carried_marks(&mut session, wrote, left);
    assert_eq!(left, HitBits::EMPTY.with(Assumption::TestCodeunitOnRunRows));
    let marks = wrote.held_marks.expect("held marks").marks;
    let t = object(&l, "T");
    let o = &l.program.objects[t];
    (0..o.routines.len())
        .map(|r| {
            al_builtins::assumptions::clear_hits();
            let inst = session.instance(t);
            let ran = session.call(t, r, inst, Vec::new());
            // An AL error (a read of an empty table) still ran the test; a refusal did not.
            let refused = matches!(ran, Err(al_builtins::native::Signal::Unsupported(_)));
            assert!(!refused, "{}: {:?}", o.routines[r].name, ran.err());
            let got = al_builtins::assumptions::take_hit_bits();
            assert!(got == HitBits::EMPTY || got == marks, "{got:?}");
            (o.routines[r].name.clone(), got != HitBits::EMPTY)
        })
        .collect()
}

// Runner issue 10078: only in the session runner 130450 runs its codeunits in does a test carry the held login's marks
// for a read of the session's identity (its id is its own), and only when it reads it while it runs: a RecordRef of
// another table or a run by an id known only at run time of code that reads none of it carries none. A read of the
// login's table or SingleInstance state marks a test through the store watch and the single marks (`held_hit`,
// `mark_held_singles`).
#[test]
fn only_the_runner_session_marks_a_test_that_reads_its_identity_while_it_runs() {
    let marked = |own| {
        let mut out: Vec<String> = marked_tests(own)
            .into_iter()
            .filter(|(_, m)| *m)
            .map(|(n, _)| n)
            .collect();
        out.sort();
        out
    };
    assert!(marked(false).is_empty());
    assert_eq!(
        marked(true),
        ["AsksIsSessionActive", "ReadsSessionId", "RunsByRuntimeIdReadsSessionId"]
    );
}

// A read of a global of a SingleInstance codeunit the session held when the held marks were set marks them; a session
// with an instance that carries another mark keeps the marks for every test.
#[test]
fn a_read_of_a_single_the_session_held_marks_the_held_entries() {
    let (l, engine) = super::tests::engine_for(MARKS_SRC);
    let mut session = Session::new(engine.clone());
    let t = object(&l, "T");
    let routine = |name: &str| {
        (l.program.objects[t].routines.iter())
            .position(|r| r.name == name)
            .expect(name)
    };
    let run = |session: &mut Session, name: &str| {
        al_builtins::assumptions::clear_hits();
        let inst = session.instance(t);
        assert!(session.call(t, routine(name), inst, Vec::new()).is_ok());
        al_builtins::assumptions::take_hit_bits()
    };
    run(&mut session, "ReadsMemo");
    let marks = HitBits::EMPTY.with(Assumption::HubDisabledLoginOnce);
    let wrote = CompanyOpenWrites {
        held_marks: Some(crate::install::HeldMarks {
            tables: Default::default(),
            session: false,
            setups: Default::default(),
            singles: None,
            asked: false,
            marks,
        }),
        ..Default::default()
    };
    assert_eq!(
        super::held_login::mark_held_singles(&mut session, &wrote, HitBits::EMPTY),
        HitBits::EMPTY
    );
    assert_eq!(run(&mut session, "ReadsMemo"), marks);
    assert_eq!(run(&mut session, "ReadsNothing"), HitBits::EMPTY);
    let memo = object(&l, "Memo");
    let mut other = Session::new(engine.clone());
    run(&mut other, "ReadsMemo");
    other.mark_single_assumed(memo, Assumption::TestCodeunitOnRunRows);
    assert_eq!(
        super::held_login::mark_held_singles(&mut other, &wrote, HitBits::EMPTY),
        marks
    );
}

// The session runner 130450 runs its codeunits in ran its login itself (`LoginPlan::HoldRunner`): its SingleInstance
// codeunits hold what a login of its own leaves, so a read of one carries no mark; a session that did not take the held
// login from its image and did not run its own (`NotCompared`) marks every one.
#[test]
fn a_session_that_ran_its_own_login_marks_no_single_and_one_not_compared_marks_every_one() {
    use super::held_login::AgainstFresh::{NotCompared, OwnLogin};
    let (l, _) = super::tests::engine_for(MARKS_SRC);
    let held = held(&l);
    let hits = HitBits::EMPTY.with(Assumption::HubLoginLaterRunners);
    let singles = |against| {
        let mut wrote = CompanyOpenWrites::default();
        super::held_login::held_marks(Some(&held), true, hits, &mut wrote, against);
        wrote.held_marks.expect("held marks").singles
    };
    assert_eq!(singles(OwnLogin), Some(Default::default()));
    assert_eq!(singles(NotCompared), None);
}

// A session whose held login the runner noted nothing of, or that holds no login, keeps its marks as they are.
#[test]
fn without_a_noted_held_login_the_session_keeps_its_marks() {
    use super::held_login::AgainstFresh::NotCompared;
    let hits = HitBits::EMPTY.with(Assumption::HubDisabledLoginOnce);
    let mut wrote = CompanyOpenWrites::default();
    assert_eq!(
        super::held_login::held_marks(None, false, hits, &mut wrote, NotCompared),
        hits
    );
    let unnoted = al_vm::HeldLogin {
        image: Err("none".into()),
        singles: Vec::new(),
        opened: Box::new(()),
        own_session_starts: Default::default(),
        ran_on: None,
    };
    assert_eq!(
        super::held_login::held_marks(Some(&unnoted), true, hits, &mut wrote, NotCompared),
        hits
    );
    assert!(wrote.held_marks.is_none());
}

/// What a hub codeunit under `isolation` marks after the held login, which left no row of `Login Row` (`row`: an earlier
/// Disabled codeunit added one since), whose session is as the procedure `kept` of `Calls` left it and a login of its own
/// on the same data as `fresh` leaves it: the marks of every test, and those of a test that touches one of the tables or
/// reads one of the singles.
type HeldMarked = Option<(
    HitBits,
    std::collections::BTreeSet<u32>,
    Option<std::collections::BTreeSet<usize>>,
)>;
fn held_marked(isolation: TestIsolation, row: bool, kept: &str, fresh: &str) -> (HitBits, HeldMarked) {
    use super::held_login::{against_fresh, held_hits, held_marks, later_runner, later_runner_marks};
    let (l, engine) = super::tests::engine_for(STATE_SRC);
    let (held, calls) = (held(&l), object(&l, "Calls"));
    let after = |call: &str| {
        let mut s = with_rows(&l, &engine, if row { &["Login Row"] } else { &[] });
        let at = (l.program.objects[calls].routines.iter()).position(|r| r.name == call);
        let inst = s.instance(calls);
        assert!(s.call(calls, at.expect(call), inst, Vec::new()).is_ok(), "{call}");
        s.commit_transaction();
        s
    };
    let mut wrote = CompanyOpenWrites::default();
    let (mut session, mut again) = (after(kept), (after(fresh), CompanyOpenWrites::default()));
    let against = against_fresh(&mut session, &held, &wrote, Some(&mut again), (true, isolation));
    let hits = held_hits(later_runner(true, isolation), HitBits::EMPTY, &against);
    let hits = later_runner_marks(true, true, isolation, hits);
    let every = held_marks(Some(&held), false, hits, &mut wrote, against);
    let marks = wrote.held_marks.map(|m| {
        assert!(m.marks.is_lasting(), "a direct read is handed on");
        (m.marks.passing(), m.tables, m.singles)
    });
    (every, marks)
}

const STATE_SRC: &str = "table 50100 \"Login Row\" { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
    codeunit 50102 Memo { SingleInstance = true; var N: Integer; procedure Add() begin N += 1; end; }
    codeunit 50103 Calls { var R: Record \"Login Row\"; procedure Nothing() begin end;
        procedure SetsMemo() var M: Codeunit Memo; begin M.Add(); end;
        procedure AddsRow() begin R.No := 7; R.Insert(); end;
        procedure SetsWorkDate() begin WorkDate(20300102D); end;
        procedure SetsLanguage() begin GlobalLanguage(1031); end; }";

// The rows of the held login and its SingleInstance state are pinned for a later hub codeunit under Disabled or Codeunit
// isolation (LgnDisabledLoginWrites.al:471, :546, :636; LgnHeldLoginRunners.al:452): a test that reads a SingleInstance codeunit
// whose state a login of its own would leave otherwise carries nothing, nor does one that reads a login table no codeunit
// changed.
#[test]
fn a_hub_codeunit_with_the_held_image_marks_no_unchanged_login_table_and_no_single() {
    for isolation in [TestIsolation::Codeunit, TestIsolation::Disabled] {
        for fresh in ["Nothing", "AddsRow"] {
            let marked = held_marked(isolation, false, "SetsMemo", fresh);
            assert_eq!(marked, (HitBits::EMPTY, None), "{fresh}");
        }
    }
}

// A login table an earlier Disabled codeunit changed marks its readers only where a login of the codeunit's own would leave
// other rows: where it leaves the same ones, a test reads what either gives. The same for Function isolation, whose other
// differences mark too.
#[test]
fn a_changed_login_table_marks_its_readers_only_where_a_login_of_its_own_leaves_other_rows() {
    let (l, _) = super::tests::engine_for(STATE_SRC);
    let (row, memo) = (object(&l, "Login Row") as u32, object(&l, "Memo"));
    let once = HitBits::EMPTY.with(Assumption::HubDisabledLoginOnce);
    let later = HitBits::EMPTY.with(Assumption::HubLoginLaterRunners);
    let codeunit = |fresh| held_marked(TestIsolation::Codeunit, true, "SetsMemo", fresh);
    let function = |fresh| held_marked(TestIsolation::Function, true, "SetsMemo", fresh);
    assert_eq!(codeunit("Nothing"), (HitBits::EMPTY, None));
    assert_eq!(
        codeunit("AddsRow"),
        (HitBits::EMPTY, Some((once, [row].into(), Some(Default::default()))))
    );
    assert_eq!(
        function("Nothing"),
        (HitBits::EMPTY, Some((later, Default::default(), Some([memo].into()))))
    );
    assert_eq!(
        function("AddsRow"),
        (HitBits::EMPTY, Some((later, [row].into(), Some([memo].into()))))
    );
}

// No test measured the rest of the session state across the held login (WorkDate, the session language): where a login of the
// codeunit's own leaves another one, every test keeps the mark.
#[test]
fn a_hub_codeunit_with_the_held_image_keeps_the_mark_of_state_no_test_measured() {
    let once = HitBits::EMPTY.with(Assumption::HubDisabledLoginOnce);
    for call in ["SetsWorkDate", "SetsLanguage"] {
        let marked = |kept, fresh| held_marked(TestIsolation::Codeunit, false, kept, fresh);
        assert_eq!(marked(call, call), (HitBits::EMPTY, None), "{call}");
        assert_eq!(marked("Nothing", call), (once, None), "{call}");
        assert_eq!(marked(call, "Nothing"), (once, None), "{call}");
    }
}

// Compared with a fresh login (runner issue 10078): only the tables and singles that differ mark a test; where it is not
// known what differs, the session keeps the marks for every test.
#[test]
fn against_a_fresh_login_only_what_differs_marks() {
    use super::held_login::AgainstFresh;
    let (l, _) = super::tests::engine_for(MARKS_SRC);
    let held = held(&l);
    let hits = HitBits::EMPTY.with(Assumption::HubDisabledLoginOnce);
    let mut wrote = CompanyOpenWrites::default();
    assert_eq!(
        super::held_login::held_marks(Some(&held), false, hits, &mut wrote, AgainstFresh::Whole),
        hits
    );
    assert!(wrote.held_marks.is_none());
    let differs = AgainstFresh::Differs {
        tables: [7].into(),
        singles: [3].into(),
        setups: [2].into(),
        asked: false,
    };
    let left = super::held_login::held_marks(Some(&held), false, hits, &mut wrote, differs);
    assert_eq!(left, HitBits::EMPTY);
    let marks = wrote.held_marks.expect("held marks");
    assert_eq!(marks.tables, [7].into());
    assert_eq!(marks.singles, Some([3].into()));
    assert_eq!(marks.setups, [2].into());
}

// A single the compare left out (`HeldMarks::singles`) marks no read of its globals.
#[test]
fn a_single_that_a_fresh_login_sets_alike_marks_no_read() {
    let (l, engine) = super::tests::engine_for(MARKS_SRC);
    let mut session = Session::new(engine.clone());
    let t = object(&l, "T");
    let reads = (l.program.objects[t].routines.iter())
        .position(|r| r.name == "ReadsMemo")
        .expect("ReadsMemo");
    let inst = session.instance(t);
    assert!(session.call(t, reads, inst.clone(), Vec::new()).is_ok());
    let wrote = CompanyOpenWrites {
        held_marks: Some(crate::install::HeldMarks {
            tables: Default::default(),
            session: false,
            setups: Default::default(),
            singles: Some(Default::default()),
            asked: false,
            marks: HitBits::EMPTY.with(Assumption::HubDisabledLoginOnce),
        }),
        ..Default::default()
    };
    assert_eq!(
        super::held_login::mark_held_singles(&mut session, &wrote, HitBits::EMPTY),
        HitBits::EMPTY
    );
    al_builtins::assumptions::clear_hits();
    assert!(session.call(t, reads, inst, Vec::new()).is_ok());
    assert_eq!(al_builtins::assumptions::take_hit_bits(), HitBits::EMPTY);
}

// A single only one side holds compares with a new instance, which a read there makes (runner issue 10078): held only and
// alike is no difference; held only and set is one; the fresh login's only and set is not known (every test keeps the
// marks).
#[test]
fn a_single_only_one_side_holds_compares_with_a_new_instance() {
    use super::held_login::{SingleStates, differing_singles};
    let st = |s: &str| Ok::<_, String>(vec![s.to_string()]);
    let new = |_: usize| st("N = 0");
    let kept: SingleStates = [
        (1, st("N = 0")),
        (2, st("N = 5")),
        (3, st("N = 1")),
        (4, Err("no form".into())),
    ]
    .into();
    let left: SingleStates = [(3, st("N = 2")), (5, st("N = 0"))].into();
    assert_eq!(differing_singles(&kept, &left, new), Some([2, 3, 4].into()));
    let left: SingleStates = [(5, st("N = 7"))].into();
    assert_eq!(differing_singles(&kept, &left, new), None);
}

const HANDS_ON_SRC: &str = "table 50100 Row { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
    codeunit 50101 Check { procedure Equal(A: Integer; B: Integer) begin if A <> B then Error('x'); end; }
    codeunit 50102 Keeper { var N: Integer; procedure Set(V: Integer) begin N := V; end; procedure Get(): Integer begin exit(N); end; }
    codeunit 50104 Outer { var K: Codeunit Keeper; procedure Set(V: Integer) begin K.Set(V); end; procedure Get(): Integer begin exit(K.Get()); end; }
    interface IKeep { procedure Set(V: Integer); }
    codeunit 50106 Two { var N: Integer; procedure Set(V: Integer) begin N := V; end; }
    codeunit 50107 Keeps implements IKeep { var N: Integer; procedure Set(V: Integer) begin N := V; end; }
    codeunit 50105 Memo { SingleInstance = true; var N: Integer; procedure Set(V: Integer) begin N := V; end; }
    codeunit 50103 T { Subtype = Test; var N: Integer; Check: Codeunit Check; Keeper: Codeunit Keeper; Outer: Codeunit Outer; Two: array[2] of Codeunit Two; Any: Interface IKeep;
        [Test] procedure Nothing() begin end;
        [Test] procedure CallsAGlobalWithoutState() begin Check.Equal(1, 1); end;
        [Test] procedure ReadsAGlobalThatKeeps() begin Check.Equal(Keeper.Get(), Outer.Get()); end;
        [Test] procedure SetsALocalThatKeeps() var K: Codeunit Keeper; begin K.Set(1); end;
        [Test] procedure SetsAGlobal() begin N := 1; end;
        [Test] procedure SetsAGlobalThatKeeps() begin Keeper.Set(1); end;
        [Test] procedure SetsAGlobalThatKeepsInItsOwn() begin Outer.Set(1); end;
        [Test] procedure SetsAnArrayElementThatKeeps() begin Two[1].Set(1); end;
        [Test] procedure SetsAnInterfaceThatKeeps() begin Any.Set(1); end;
        [Test] procedure SetsASingle() var M: Codeunit Memo; begin M.Set(1); end;
        [Test] procedure WritesARow() var R: Record Row; begin R.Insert(); end;
        [Test] procedure SetsTheWorkDate() begin WorkDate(20300102D); end; }";

// A test hands its held login mark to the later tests of its codeunit where it can keep a value it read: in a global, in
// a codeunit its global holds, in a SingleInstance codeunit, in a table or in the session. A call on a global codeunit that
// stores nothing keeps none.
#[test]
fn a_test_hands_its_held_mark_on_only_where_it_can_keep_a_value() {
    let (l, engine) = super::tests::engine_for(HANDS_ON_SRC);
    let t = object(&l, "T");
    let held = HitBits::EMPTY.with(Assumption::HubDisabledLoginOnce).lasting();
    let wrote = CompanyOpenWrites {
        held_marks: Some(crate::install::HeldMarks {
            tables: Default::default(),
            session: false,
            singles: None,
            setups: Default::default(),
            asked: false,
            marks: held,
        }),
        ..Default::default()
    };
    let read = |marks: HitBits, r: usize| {
        al_builtins::assumptions::clear_hits();
        al_builtins::assumptions::add_hit_bits(marks.with(Assumption::TestCodeunitOnRunRows));
        super::held_login::handed_on(&wrote, &l, &engine, (t, r))
    };
    let hands_on: Vec<&str> = (l.program.objects[t].routines.iter().enumerate())
        .filter(|(r, _)| {
            assert_eq!(read(held.passing(), *r), HitBits::EMPTY);
            let on = read(held, *r);
            assert!(on == HitBits::EMPTY || on == held);
            on == held
        })
        .map(|(_, r)| r.name.as_str())
        .collect();
    let keeps = "SetsAGlobal SetsAGlobalThatKeeps SetsAGlobalThatKeepsInItsOwn SetsAnArrayElementThatKeeps SetsAnInterfaceThatKeeps SetsASingle WritesARow SetsTheWorkDate";
    assert_eq!(hands_on.join(" "), keeps);
}

const SECOND_ASK_SRC: &str = "table 50100 A { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
    table 50101 B { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
    table 50102 \"By Work Date\" { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
    table 50103 Logged { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
    table 50104 Log { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
    codeunit 50105 Counter { SingleInstance = true; var N: Integer;
        procedure Add() begin N += 1; end; procedure Get(): Integer begin exit(N); end; }
    codeunit 50106 Subs {
        [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Global Triggers\", 'GetDatabaseTableTriggerSetup', '', false, false)]
        local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
        var C: Codeunit Counter; L: Record Log;
        begin
            case TableId of
                Database::A, Database::B: C.Add();
                Database::\"By Work Date\": OnDatabaseInsert := WorkDate() = 20300102D;
                Database::Logged: begin L.No := 1; if L.Insert() then; end;
            end;
        end;
        [EventSubscriber(ObjectType::Codeunit, Codeunit::Raises, 'OnWrite', '', false, false)]
        local procedure Write(Log: Boolean) var K: Codeunit Calls; begin if Log then K.WritesLogged() else K.WritesA(); end; }
    codeunit 50108 Raises {
        procedure Raise(Log: Boolean) begin OnWrite(Log); end;
        [IntegrationEvent(false, false)] local procedure OnWrite(Log: Boolean) begin end; }
    codeunit 50107 Calls { var C: Codeunit Counter;
        procedure RaisesAWrite() var R: Codeunit Raises; begin R.Raise(false); end;
        procedure RaisesALoggedWrite() var R: Codeunit Raises; begin R.Raise(true); end;
        procedure WritesA() var R: Record A; begin R.No := 7; if R.Insert() then; end;
        procedure QueuesAWrite() var R: Record A; begin R.No := 8; R.Insert(); end;
        procedure QueuesALoggedWrite() var R: Record Logged; begin R.No := 8; R.Insert(); end;
        procedure WritesB() var R: Record B; begin R.No := 7; if R.Insert() then; end;
        procedure WritesByWorkDate() var R: Record \"By Work Date\"; begin R.No := 7; if R.Insert() then; end;
        procedure WritesLogged() var R: Record Logged; begin R.No := 7; if R.Insert() then; end;
        procedure SetsWorkDate() begin WorkDate(20300102D); end;
        procedure ReadsCount() begin C.Get(); end; }";

/// The calls of `then` that carry the held login's mark in a hub codeunit under Disabled isolation that runs after one
/// (the login's holder) that ran the calls `first`.
fn marked_after_asks<'a>(first: &[&str], then: &[&'a str]) -> Vec<&'a str> {
    use super::held_login::{against_fresh, carried_marks, held_hits, held_marks};
    let (l, engine) = super::tests::engine_for(SECOND_ASK_SRC);
    let calls = object(&l, "Calls");
    let call = |s: &mut Session, name: &str| {
        let at = (l.program.objects[calls].routines.iter()).position(|r| r.name == name);
        let inst = s.instance(calls);
        al_builtins::assumptions::clear_hits();
        assert!(s.call(calls, at.expect(name), inst, Vec::new()).is_ok(), "{name}");
        s.commit_transaction();
        al_builtins::assumptions::take_hit_bits().has(Assumption::HubDisabledLoginOnce)
    };
    let opened = || HeldOpened {
        wrote: CompanyOpenWrites::default(),
        hits: Default::default(),
        rows: Some(Default::default()),
    };
    let mut holder = Session::new(engine.clone());
    holder.hold_login(Err("none".into()), Box::new(opened()));
    for name in first {
        assert!(!call(&mut holder, name), "{name} in the login's holder");
    }
    let left = holder.capture_baseline();
    let on = || {
        let mut s = Session::new(engine.clone());
        s.restore_baseline(&left);
        s
    };
    let (mut session, mut wrote) = (on(), CompanyOpenWrites::default());
    let held = session.login_held().expect("the login the holder left");
    let mut fresh = (on(), CompanyOpenWrites::default());
    let against = against_fresh(
        &mut session,
        &held,
        &wrote,
        Some(&mut fresh),
        (true, TestIsolation::Disabled),
    );
    session.compare_asks_with(fresh.0);
    let hits = held_hits(false, HitBits::EMPTY, &against);
    let hits = held_marks(Some(&held), false, hits, &mut wrote, against);
    let (_, every) = carried_marks(&mut session, wrote, hits);
    assert_eq!(every, HitBits::EMPTY, "a mark for every test");
    then.iter().copied().filter(|name| call(&mut session, name)).collect()
}

// BC asks the subscribers of Global Triggers for a table's setup once per session, and the hub runs every codeunit in one:
// where an earlier codeunit asked, the later one's ask is one BC does not make. What a test can read of it marks the test:
// the SingleInstance codeunit the subscriber counts in, an answer other than the first one, a row it wrote (the asking
// test, whose rows the later ones read). A write whose ask answers alike marks nothing, before or after such a count.
#[test]
fn a_setup_an_earlier_codeunit_asked_marks_only_the_reader_of_the_second_ask() {
    let marked = marked_after_asks(
        &["WritesA"],
        &["ReadsCount", "WritesA", "WritesA", "ReadsCount", "WritesA"],
    );
    assert_eq!(
        marked,
        ["ReadsCount"],
        "the count before the second ask is as BC leaves it"
    );
    assert_eq!(
        marked_after_asks(&["WritesLogged"], &["WritesLogged", "WritesLogged"]),
        ["WritesLogged"]
    );
    let otherwise = marked_after_asks(
        &["SetsWorkDate", "WritesByWorkDate"],
        &["WritesByWorkDate", "WritesByWorkDate"],
    );
    assert_eq!(otherwise, ["WritesByWorkDate", "WritesByWorkDate"]);
}

// An event subscriber that runs when the second ask comes runs after it too: that the session holds it is nothing the ask
// left. What the ask itself left there marks as anywhere else.
#[test]
fn a_second_ask_inside_an_event_subscriber_marks_only_what_it_left() {
    assert!(marked_after_asks(&["WritesA"], &["RaisesAWrite", "WritesA"]).is_empty());
    assert_eq!(
        marked_after_asks(&["WritesA"], &["RaisesAWrite", "ReadsCount"]),
        ["ReadsCount"]
    );
    assert_eq!(
        marked_after_asks(&["WritesLogged"], &["RaisesALoggedWrite", "WritesLogged"]),
        ["RaisesALoggedWrite"]
    );
}

// So does the Insert statement whose write is queued: it runs when its ask comes and after it.
#[test]
fn a_second_ask_of_a_queued_insert_marks_only_what_it_left() {
    assert!(marked_after_asks(&["WritesA"], &["QueuesAWrite", "WritesA"]).is_empty());
    assert_eq!(
        marked_after_asks(&["WritesLogged"], &["QueuesALoggedWrite", "WritesLogged"]),
        ["QueuesALoggedWrite"]
    );
}

// A codeunit that asks a setup for the first time in the held login's session asks as BC does.
#[test]
fn a_setup_no_earlier_codeunit_asked_marks_nothing() {
    let all = ["WritesA", "WritesLogged", "WritesByWorkDate", "ReadsCount"];
    assert!(marked_after_asks(&[], &all).is_empty());
    assert!(marked_after_asks(&["WritesB"], &["WritesA", "ReadsCount"]).is_empty());
}

const HAND_ON_SRC: &str = "table 50100 \"Login Row\" { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
    table 50101 Counted { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
    table 50102 \"By Flag\" { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
    table 50103 \"By Kept\" { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
    table 50104 \"By Setup\" { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
    table 50105 Setup { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
    table 50109 \"By Sequence\" { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
    table 50110 \"By Memo\" { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
    codeunit 50111 Memo { SingleInstance = true; var Row: Record Setup temporary;
        procedure Load() begin if Row.IsEmpty() then Add(1); end;
        procedure Add(No: Integer) begin Row.No := No; Row.Insert(); end; }
    codeunit 50106 Flag { SingleInstance = true; var On: Boolean; Asks: Integer; Kept: Boolean;
        procedure SetOn() begin On := true; end; procedure IsOn(): Boolean begin exit(On); end;
        procedure Count() begin Asks += 1; end;
        procedure Keep() begin Kept := true; end; procedure IsKept(): Boolean begin exit(Kept); end; }
    codeunit 50107 Subs {
        [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Global Triggers\", 'GetDatabaseTableTriggerSetup', '', false, false)]
        local procedure Setup(TableId: Integer; var OnDatabaseInsert: Boolean; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean; var OnDatabaseRename: Boolean)
        var F: Codeunit Flag; M: Codeunit Memo; S: Record Setup;
        begin
            case TableId of
                Database::Counted: F.Count();
                Database::\"By Flag\": OnDatabaseInsert := F.IsOn();
                Database::\"By Kept\": begin F.Count(); OnDatabaseInsert := F.IsKept(); end;
                Database::\"By Setup\": begin F.Count(); OnDatabaseInsert := F.IsOn() or S.IsEmpty(); end;
                Database::\"By Sequence\": begin F.Count(); OnDatabaseInsert := NumberSequence.Exists('Drawn'); end;
                Database::\"By Memo\": begin F.Count(); M.Load(); end;
            end;
        end; }
    codeunit 50108 Calls { var N: Integer;
        procedure LoginAsks() var F: Codeunit Flag; begin F.Count(); end;
        procedure LoginSetsOn() var F: Codeunit Flag; begin F.SetOn(); end;
        procedure KeepsTheLoginRows() var R: Record \"Login Row\"; begin N := R.Count(); end;
        procedure UsesWhatItKept() begin if N = 7 then Error('x'); end;
        procedure WritesCounted() var R: Record Counted; begin R.No += 1; if R.Insert() then; end;
        procedure DrawsAndWrites() var R: Record Counted; begin NumberSequence.Insert('Drawn'); if NumberSequence.Next('Drawn') = 0 then R.Insert(); end;
        procedure WritesBySequence() var R: Record \"By Sequence\"; begin if R.Insert() then; end;
        procedure LoginLoads() var M: Codeunit Memo; begin LoginAsks(); M.Load(); end;
        procedure WritesByMemo() var R: Record \"By Memo\"; begin if R.Insert() then; end;
        procedure FillsTheMemo() var M: Codeunit Memo; begin M.Add(7); end;
        procedure WritesByFlag() var R: Record \"By Flag\"; begin R.No := 7; if R.Insert() then; end;
        procedure KeepsAndWrites() var F: Codeunit Flag; R: Record \"By Kept\"; begin F.Keep(); if R.Insert() then; end;
        procedure SetsUpAndWrites() var S: Record Setup; R: Record \"By Setup\"; begin if S.Insert() then; if R.Insert() then; end; }";

/// The tests of `tests` (procedures of `Calls`, in this order in one codeunit) that carry the mark of the run's one login in
/// a codeunit that took its session state, which the calls `held` filled, where a login of its own makes the calls `own`.
/// The table `Login Row` holds a row more than such a login leaves.
fn flagged<'a>(held: &[&str], own: &[&str], tests: &[&'a str]) -> Vec<&'a str> {
    use super::held_login::{against_fresh, carried_marks, handed_on, held_marks};
    let (l, engine) = super::tests::engine_for(HAND_ON_SRC);
    let (calls, login) = (object(&l, "Calls"), login_opened(&l));
    let at = |name: &str| {
        (l.program.objects[calls].routines.iter())
            .position(|r| r.name == name)
            .expect(name)
    };
    let call = |s: &mut Session, name: &str| {
        let inst = s.instance(calls);
        assert!(s.call(calls, at(name), inst, Vec::new()).is_ok(), "{name}");
        s.commit_transaction();
    };
    let after = |calls: &[&str], rows: &[&str]| {
        let mut s = with_rows(&l, &engine, rows);
        calls.iter().for_each(|name| call(&mut s, name));
        s
    };
    let mut holder = Session::new(engine.clone());
    holder.hold_login(Err("none".into()), Box::new(login));
    let (image, mut wrote) = (holder.login_held().expect("the login it holds"), login_wrote(&l));
    let mut session = after(held, &["Login Row"]);
    let mut fresh = (after(own, &[]), CompanyOpenWrites::default());
    let against = against_fresh(
        &mut session,
        &image,
        &wrote,
        Some(&mut fresh),
        (true, TestIsolation::Function),
    );
    session.compare_asks_with(fresh.0);
    let hits = HitBits::EMPTY.with(Assumption::HubLoginLaterRunners);
    let hits = held_marks(Some(&image), false, hits, &mut wrote, against);
    let (wrote, mut every) = carried_marks(&mut session, wrote, hits);
    let tables = wrote.held_marks.as_ref().expect("marks per test").tables.clone();
    let mut test = |name: &str| {
        al_builtins::assumptions::clear_hits();
        al_builtins::assumptions::add_hit_bits(every);
        // As the runner starts every test method.
        session.seed_test_method(50108, name, true, true);
        session.store_mut().watch(tables.clone());
        call(&mut session, name);
        let (hit, again) = (session.store_mut().watch_hits(), session.store_mut().watch_again());
        wrote.held_hit(&hit, &again);
        every = every | handed_on(&wrote, &l, &engine, (calls, at(name)));
        let marks = al_builtins::assumptions::take_hits();
        marks.contains(&Assumption::HubLoginLaterRunners)
    };
    tests.iter().copied().filter(|name| test(name)).collect()
}

// A row the held login wrote reaches a later test through a global of the codeunit, a read no store watch sees.
#[test]
fn a_test_that_keeps_a_row_of_the_held_login_marks_the_later_tests() {
    let tests = ["UsesWhatItKept", "KeepsTheLoginRows", "UsesWhatItKept"];
    assert_eq!(flagged(&[], &[], &tests), ["KeepsTheLoginRows", "UsesWhatItKept"]);
}

// Of an ask of a table's setup only the answer reaches the test. Where a login of the codeunit's own answers alike, a later
// test reads nothing of the held login, whatever the subscriber counted.
#[test]
fn a_setup_that_a_login_of_its_own_answers_alike_marks_only_the_test_that_asks() {
    let held = ["LoginAsks", "LoginAsks"];
    let tests = ["WritesCounted", "UsesWhatItKept", "WritesCounted", "UsesWhatItKept"];
    assert_eq!(
        flagged(&held, &["LoginAsks"], &tests),
        ["WritesCounted", "WritesCounted"]
    );
}

// A number sequence a test drew from is the database's: a login of the codeunit's own holds it too when the ask comes.
#[test]
fn a_setup_asked_after_a_number_sequence_was_drawn_marks_only_the_test_that_asks() {
    let held = ["LoginAsks", "LoginAsks"];
    let tests = ["DrawsAndWrites", "UsesWhatItKept", "WritesBySequence", "UsesWhatItKept"];
    assert_eq!(
        flagged(&held, &["LoginAsks"], &tests),
        ["DrawsAndWrites", "WritesBySequence"]
    );
}

// A temporary record a login filled holds the same after the Commit of a test, unless a test wrote it.
#[test]
fn a_setup_that_reads_a_temporary_record_of_the_login_marks_only_the_test_that_asks() {
    let held = ["LoginLoads", "LoginLoads"];
    let tests = ["UsesWhatItKept", "WritesByMemo", "UsesWhatItKept"];
    assert_eq!(flagged(&held, &["LoginLoads"], &tests), ["WritesByMemo"]);
    let tests = ["FillsTheMemo", "WritesByMemo", "UsesWhatItKept"];
    let marked = flagged(&held, &["LoginLoads"], &tests);
    assert_eq!(marked[marked.len() - 2..], ["WritesByMemo", "UsesWhatItKept"]);
}

#[test]
fn a_setup_that_a_login_of_its_own_answers_otherwise_marks_the_later_tests() {
    let tests = ["UsesWhatItKept", "WritesByFlag", "UsesWhatItKept"];
    assert_eq!(
        flagged(&["LoginSetsOn"], &["LoginAsks"], &tests),
        ["WritesByFlag", "UsesWhatItKept"]
    );
}

// The login of its own is asked in a session where no test ran: where the ask reads a global or a row a test of the
// codeunit wrote, that session's answer tells nothing.
#[test]
fn a_setup_read_from_what_a_test_wrote_marks_the_later_tests() {
    for writes in ["KeepsAndWrites", "SetsUpAndWrites"] {
        let marked = flagged(&["LoginAsks", "LoginAsks"], &["LoginAsks"], &[writes, "UsesWhatItKept"]);
        assert_eq!(marked, [writes, "UsesWhatItKept"]);
    }
}
