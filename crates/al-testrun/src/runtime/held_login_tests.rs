//! The refusals around the run's one login a Disabled codeunit on the hub holds (held_login.rs `login_once_on_hub`,
//! assumption `hub-disabled-login-once`): which later codeunits are not measured, the carry refusal a session that
//! starts from what another codeunit left keeps, and what a test of a held session may not read (`held_reads`), and how each session logs in (`login_plan`). The
//! neighbor apps `disabled-login-writes*` of runner PR 9334 run the same shapes end to end.
use super::held_login::{
    HeldOpened, LoginPlan, carried_company_open, first_login, held_reads, login_changed_tables, login_plan,
    own_session_id, runner_login_data, runs_own_login,
};
use super::*;
use crate::install::CompanyOpenWrites;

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

fn held(l: &al_sema::lower::Lowered) -> al_vm::HeldLogin {
    let (_, engine) = super::tests::engine_for(SRC);
    held_in(l, &mut Session::new(engine))
}

/// The login held in `session`, whose data is what the login left.
fn held_in(l: &al_sema::lower::Lowered, session: &mut Session) -> al_vm::HeldLogin {
    let opened = HeldOpened::of(session, login_wrote(l), al_builtins::assumptions::HitBits::default());
    al_vm::HeldLogin {
        image: Err("none".into()),
        singles: vec![object(l, "Memo")],
        opened: Box::new(opened),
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
        .map(|r| wrote.refuses(&written::test_reach_facts(&engine.events, l, &index, (t, r), false), l))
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
    assert_eq!(
        carried_company_open(true, true, TestIsolation::Disabled, false, &wrote),
        Ok(true)
    );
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
    let mut runner = held_in(&l, &mut session);
    for (thawed, changed) in [(true, false), (false, false), (true, true), (false, true)] {
        let changed: std::collections::BTreeSet<u32> =
            changed.then(|| object(&l, "Login Row") as u32).into_iter().collect();
        for kept in [false, true] {
            runner.ran_on = kept.then(|| data.freeze().expect("plain rows"));
            let wrote = CompanyOpenWrites {
                held: held_reads(&runner, true, thawed, &changed),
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
    let opened = HeldOpened::of(
        &mut session,
        login_wrote(&l),
        al_builtins::assumptions::HitBits::default(),
    );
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
    let opened = HeldOpened::of(
        &mut session,
        login_wrote(&l),
        al_builtins::assumptions::HitBits::default(),
    );
    session.hold_login(Err("none".into()), Box::new(opened));
    assert!(matches!(
        login_plan(&session, false, true, TestIsolation::Codeunit),
        LoginPlan::Shared { runner: false, .. }
    ));
}

// On the hub under Codeunit isolation without the held image only the reader of the SingleInstance codeunit is not
// run (its own login set it again); with the image thawed nothing is refused.
#[test]
fn a_hub_codeunit_without_the_held_image_refuses_only_the_single_instance_reader() {
    let (l, engine) = super::tests::engine_for(SRC);
    let wrote = CompanyOpenWrites {
        held: held_reads(&held(&l), false, false, &Default::default()),
        ..Default::default()
    };
    let r = refusals(&l, &engine, &wrote);
    assert_eq!((&r[0], &r[1]), (&None, &None));
    assert!(r[2].as_ref().is_some_and(|w| w.contains("could not be kept")), "{r:?}");
    assert!(held_reads(&held(&l), false, true, &Default::default()).is_none());
}

// On the hub a Codeunit or Function codeunit whose login rows are as the held login left them is measured
// (LgnDisabledLoginWrites.al:546; corpus PR 1644, LgnHeldLoginRunners.al:491, :528); after a Disabled codeunit changed
// them its readers of the login's tables are not run, whether the image was thawed or not. A Disabled codeunit is
// measured either way (LgnDisabledLoginWrites.al:471, :636).
#[test]
fn a_hub_codeunit_after_a_disabled_codeunit_changed_the_login_rows_refuses_their_readers() {
    let (l, engine) = super::tests::engine_for(SRC);
    let mut left = with_login_row(&l, &engine);
    let held = held_in(&l, &mut left);
    for isolation in [
        TestIsolation::Codeunit,
        TestIsolation::Function,
        TestIsolation::Disabled,
    ] {
        assert!(
            login_changed_tables(&held, isolation, &mut left).is_empty(),
            "{isolation:?}: rows as left"
        );
    }
    let mut deleted = Session::new(engine.clone());
    let changed = login_changed_tables(&held, TestIsolation::Codeunit, &mut deleted);
    assert_eq!(changed, [object(&l, "Login Row") as u32].into());
    assert_eq!(
        login_changed_tables(&held, TestIsolation::Function, &mut deleted),
        changed
    );
    assert!(login_changed_tables(&held, TestIsolation::Disabled, &mut deleted).is_empty());
    let mut wrote = CompanyOpenWrites::default();
    assert!(held_reads(&held, false, true, &Default::default()).is_none());
    for thawed in [true, false] {
        wrote.held = held_reads(&held, false, thawed, &changed);
        let r = refusals(&l, &engine, &wrote);
        let login_row = r[0].as_deref().unwrap_or_default();
        assert!(
            login_row.contains("changed the rows the run's one login wrote"),
            "{r:?}"
        );
        assert!(login_row.ends_with("this test can read table Login Row"), "{r:?}");
        assert_eq!(r[1], None);
        assert_eq!(r[2].is_some(), !thawed, "{r:?}");
    }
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
        let opened = HeldOpened::of(&mut session, login_wrote(&l), Default::default());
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
    use al_builtins::assumptions::{Assumption, HitBits};
    let (l, engine) = super::tests::engine_for(MARKS_SRC);
    let held = held_in(&l, &mut Session::new(engine.clone()));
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
    let (wrote, left) = super::held_login::carried_marks(&mut session, false, wrote, left);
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
    use al_builtins::assumptions::{Assumption, HitBits};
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
    use al_builtins::assumptions::{Assumption, HitBits};
    let (l, engine) = super::tests::engine_for(MARKS_SRC);
    let held = held_in(&l, &mut Session::new(engine));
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
    use al_builtins::assumptions::{Assumption, HitBits};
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

// corpus:"LGN DLW Anchor"/DLW_Anchor_Session (LgnDisabledLoginWrites.al:348): the holder the corpus CI script runs on the
// hub gets no carry mark. A holder the script does not run there, one that moved SingleInstance state in and a codeunit
// that took the held login keep it.
#[test]
fn only_the_holder_in_the_measured_shape_gets_no_carry_mark() {
    let (l, _) = super::tests::engine_for(
        "codeunit 50100 Anchor { Subtype = Test; TestPermissions = Disabled; }
         codeunit 50101 Restricted { Subtype = Test; }
         codeunit 50102 Handled { Subtype = Test; TestPermissions = Disabled;
             [Test] [HandlerFunctions('H')] procedure T() begin end;
             [MessageHandler] procedure H(M: Text) begin end; }",
    );
    let marked = |name: &str, wrote: &CompanyOpenWrites, moved_in: bool| {
        super::held_login::mark_carried(true, wrote, (&l, object(&l, name)), moved_in)
    };
    let holder = CompanyOpenWrites::default();
    assert!(!marked("Anchor", &holder, false));
    assert!(marked("Anchor", &holder, true));
    assert!(marked("Restricted", &holder, false));
    assert!(marked("Handled", &holder, false));
    let taker = CompanyOpenWrites {
        held_marks: Some(crate::install::HeldMarks {
            tables: Default::default(),
            session: false,
            setups: Default::default(),
            singles: None,
            marks: al_builtins::assumptions::HitBits::EMPTY,
        }),
        ..Default::default()
    };
    assert!(marked("Anchor", &taker, false));
}

// A Disabled codeunit that carries the held login: with held marks, the carry mark joins them (only a test that can see the
// login carries it); the codeunit that holds the login it ran (no held marks) marks every test.
#[test]
fn a_disabled_codeunit_after_the_holder_marks_only_tests_that_see_the_login() {
    use al_builtins::assumptions::{Assumption, HitBits};
    let mark = Assumption::HubDisabledLoginOnce;
    let (_, every) = super::held_login::carried_mark(CompanyOpenWrites::default(), HitBits::EMPTY);
    assert_eq!(every, HitBits::EMPTY.with(mark));
    let with_held = CompanyOpenWrites {
        held_marks: Some(crate::install::HeldMarks {
            tables: Default::default(),
            session: false,
            setups: Default::default(),
            singles: None,
            marks: HitBits::EMPTY,
        }),
        ..Default::default()
    };
    let (wrote, hits) = super::held_login::carried_mark(with_held, HitBits::EMPTY);
    assert_eq!(hits, HitBits::EMPTY);
    assert_eq!(wrote.held_marks.map(|m| m.marks), Some(HitBits::EMPTY.with(mark)));
}

// Compared with a fresh login (runner issue 10078): only the tables and singles that differ mark a test; where it is not
// known what differs, the session keeps the marks for every test.
#[test]
fn against_a_fresh_login_only_what_differs_marks() {
    use super::held_login::AgainstFresh;
    use al_builtins::assumptions::{Assumption, HitBits};
    let (l, engine) = super::tests::engine_for(MARKS_SRC);
    let held = held_in(&l, &mut Session::new(engine.clone()));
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
    use al_builtins::assumptions::{Assumption, HitBits};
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

// A table of the held login whose committed rows equal what the login left is read as left under Codeunit isolation, whatever
// an earlier Disabled codeunit did to another table of that login (LgnDisabledLoginWrites.al:546: the login's rows stay; the
// probe's own tables change meanwhile); only the changed table keeps main's refusal. Found by the nightly run of the whole
// corpus in BC's order: Guided Experience Item readers refused after LgnDisabledLoginWrites.al:612's delete of another table.
#[test]
fn a_hub_codeunit_refuses_only_the_readers_of_the_login_tables_a_disabled_codeunit_changed() {
    let (l, engine) = super::tests::engine_for(SRC);
    let mut wrote = login_wrote(&l);
    wrote.login_tables.insert(object(&l, "Other") as u32);
    let mut left = with_rows(&l, &engine, &["Login Row", "Other"]);
    let opened = HeldOpened::of(&mut left, wrote, al_builtins::assumptions::HitBits::default());
    let mut held = held(&l);
    held.opened = Box::new(opened);
    assert!(login_changed_tables(&held, TestIsolation::Codeunit, &mut left).is_empty());
    let mut later = with_rows(&l, &engine, &["Other"]);
    let changed = login_changed_tables(&held, TestIsolation::Codeunit, &mut later);
    assert_eq!(changed, [object(&l, "Login Row") as u32].into());
    let r = refusals(
        &l,
        &engine,
        &CompanyOpenWrites {
            held: held_reads(&held, false, true, &changed),
            ..Default::default()
        },
    );
    assert!(r[0].as_deref().is_some_and(|w| w.ends_with("Login Row")), "{r:?}");
    assert_eq!((&r[1], &r[2]), (&None, &None), "{r:?}");
}
