//! The refusals around the run's one login a Disabled codeunit on the hub holds (held_login.rs `login_once_on_hub`): which later codeunits are not measured, the carry refusal a session that
//! starts from what another codeunit left keeps, and what a test of a held session may not read (`held_reads`), and how each session logs in (`login_plan`). The
//! neighbor apps `disabled-login-writes*` of runner PR 9334 run the same shapes end to end.
use super::held_login::{
    HeldOpened, LoginPlan, before_onrun, carried_company_open, first_login, held_reads, login_plan,
    onrun_rows_rolled_back, own_session_id, runner_login_data, runner_login_marks, runs_own_login,
};
use super::run::Carried;
use super::*;
use crate::install::CompanyOpenWrites;
use al_builtins::assumptions::Assumption;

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

/// What an OnRun of runner 130450 after the held login leaves that ran `change` on a session with one row of `Login Row`,
/// next to the state before it.
fn onrun_leaves(change: impl FnOnce(&al_sema::lower::Lowered, &mut Session)) -> (Carried, al_vm::Baseline, u32) {
    let (l, engine) = super::tests::engine_for(SRC);
    let mut session = with_login_row(&l, &engine);
    let start = session.capture_baseline();
    let from = session.store_mut().change_counter();
    change(&l, &mut session);
    session.commit_transaction();
    let left = super::numbers_taken::onrun_left(&mut session, &start, None, &[], from);
    let left = onrun_rows_rolled_back(Some(&held(&l)), false, TestIsolation::Codeunit, left, &start);
    (left, start, object(&l, "Login Row") as u32)
}

/// Inserts a row of default values into the table `name`, or deletes the one `with_login_row` inserted.
fn write_row(l: &al_sema::lower::Lowered, session: &mut Session, name: &str, delete: bool) {
    use al_data::Store;
    let table = session.engine.tables[object(l, name)].clone().expect("a table");
    let cx = al_data::AccessContext {
        company: session.access_company().into(),
        user: session.user_id().into(),
    };
    let row: Vec<_> = (table.fields.iter())
        .map(|f| al_builtins::value::Value::default_for(&f.ty))
        .collect();
    match delete {
        true => assert!(session.store_mut().delete(&cx, &table, &row[..1]).is_ok()),
        false => assert!(session.store_mut().insert(&cx, &table, row).is_ok()),
    }
}

// A Delete is rolled back as an Insert is, without a mark (corpus:"LGN RF R After"/RF_ReadAfter_Rows); a row that holds
// other values under its key is rolled back and its table noted for the readers (`runner-onrun-login-rows`).
#[test]
fn an_onrun_change_of_login_rows_is_rolled_back_and_only_a_modify_is_noted() {
    let (left, start, _) = onrun_leaves(|l, s| write_row(l, s, "Login Row", true));
    let b = left.baseline.expect("a baseline");
    assert!(left.tables.is_empty());
    assert_eq!(b.nonempty_tables(), start.nonempty_tables(), "the deleted row is back");
    assert!(b.held_logins.onrun_changed.is_empty());
    // The same key with another entry counts as a Modify.
    let (left, _, login_row) = onrun_leaves(|l, s| {
        write_row(l, s, "Login Row", true);
        write_row(l, s, "Login Row", false);
    });
    assert!(left.tables.is_empty());
    // A later codeunit outside the carry chain that reads the table runs from the carry, where it gets the mark.
    assert_eq!(
        super::carry_after::leak(Some(&left)).as_deref(),
        Some(&[login_row].into())
    );
    let changed = left.baseline.expect("a baseline").held_logins.onrun_changed;
    assert_eq!(*changed, [login_row].into());
}

// An OnRun that changed another table too has the rows of both rolled back, and both tables noted for the readers
// (corpus-pr2801:"HLSR R Tables"/HLSR_Tables_Next_Login, HLSR_Tables_Next_Other); one that changed no login table leaves its
// rows, main's answer, and notes its table for that answer's mark (issue 11837).
#[test]
fn an_onrun_change_beside_another_table_is_rolled_back_in_both_and_notes_both() {
    let other = |l: &al_sema::lower::Lowered| object(l, "Other") as u32;
    let mut other_table = 0;
    let (left, start, login_row) = onrun_leaves(|l, s| {
        other_table = other(l);
        write_row(l, s, "Login Row", true);
        write_row(l, s, "Other", false);
    });
    assert!(left.tables.is_empty());
    let b = left.baseline.expect("a baseline");
    assert_eq!(
        b.nonempty_tables(),
        start.nonempty_tables(),
        "the rows of both are the ones before OnRun"
    );
    assert_eq!(*b.held_logins.onrun_changed, [login_row, other_table].into());
    let (left, _, _) = onrun_leaves(|l, s| write_row(l, s, "Other", false));
    assert_eq!(left.tables, [other_table].into());
    let b = left.baseline.expect("a baseline");
    assert!(b.nonempty_tables().contains(&other_table));
    assert!(b.held_logins.onrun_changed.is_empty());
    assert_eq!(*b.held_logins.onrun_kept, [other_table].into());
}

// Without an image and without the data the login ran on, the readers of what the login set carry
// `runner-login-data-not-kept`; with the image, or with that data kept, none does. The tables an OnRun changed are marked
// either way, each kind with its own id.
#[test]
fn only_a_runner_login_without_its_data_marks_its_readers() {
    let (l, engine) = super::tests::engine_for(SRC);
    let mut session = with_login_row(&l, &engine);
    let wrote = login_wrote(&l);
    let marks = runner_login_marks(&session, &held(&l), false, &wrote);
    assert_eq!(marks.len(), 1);
    assert!(marks[0].tables.contains(&(object(&l, "Login Row") as u32)));
    assert_eq!(marks[0].singles, [object(&l, "Memo")].into());
    assert!(marks[0].marks.has(Assumption::RunnerLoginDataNotKept));
    assert!(runner_login_marks(&session, &held(&l), true, &wrote).is_empty());
    let kept = al_vm::HeldLogin {
        ran_on: Some(session.capture_baseline().freeze().expect("a bytes form")),
        ..held(&l)
    };
    assert!(runner_login_marks(&session, &kept, false, &wrote).is_empty());
    let mut left = session.capture_baseline();
    left.held_logins.onrun_changed = std::sync::Arc::new([7].into());
    session.restore_baseline(&left);
    let marks = runner_login_marks(&session, &kept, false, &wrote);
    assert_eq!((marks.len(), &marks[0].tables), (1, &[7].into()));
    assert!(marks[0].marks.has(Assumption::RunnerOnRunLoginRows));
    assert!(!marks[0].marks.has(Assumption::HubLoginLaterRunners));
    left.held_logins.onrun_changed = Default::default();
    left.held_logins.onrun_kept = std::sync::Arc::new([8].into());
    session.restore_baseline(&left);
    let marks = runner_login_marks(&session, &kept, false, &wrote);
    assert_eq!((marks.len(), &marks[0].tables), (1, &[8].into()));
    assert!(marks[0].marks.has(Assumption::HubLoginLaterRunners));
    assert!(!marks[0].marks.has(Assumption::RunnerOnRunLoginRows));
    // The touch of such a table marks only with a read of the session's id, each by the test or by OnRun of its codeunit
    // (issue 11837); a table an OnRun changed marks without.
    let marked = |marks: &[crate::install::StepMarks], touched: u32, again: &[u32], identity: bool| {
        let wrote = crate::install::CompanyOpenWrites {
            company_open_marks: marks.to_vec(),
            ..Default::default()
        };
        al_builtins::assumptions::clear_hits();
        wrote.step_hit(&[touched].into(), &again.iter().copied().collect(), identity);
        al_builtins::assumptions::take_hit_bits() != al_builtins::assumptions::HitBits::EMPTY
    };
    assert!(marked(&marks, 8, &[], true));
    assert!(marked(&marks, 9, &[8], true));
    assert!(!marked(&marks, 8, &[8], false));
    assert!(!marked(&marks, 9, &[], true));
    left.held_logins.onrun_kept = Default::default();
    left.held_logins.onrun_changed = std::sync::Arc::new([7].into());
    session.restore_baseline(&left);
    assert!(marked(
        &runner_login_marks(&session, &kept, false, &wrote),
        7,
        &[],
        false
    ));
}

// The last error the login left is taken back on the hub either way; only a codeunit with an OnRun trigger can read it.
#[test]
fn the_last_error_of_the_held_login_marks_only_a_codeunit_with_an_onrun() {
    let (l, engine) = super::tests::engine_for(SRC);
    for has_onrun in [true, false] {
        let mut session = with_login_row(&l, &engine);
        session.hold_login(Err("none".into()), Box::new(login_opened(&l)));
        session.last_error = al_builtins::native::AlError {
            message: "left by the login".into(),
            ..Default::default()
        };
        let language = session.global_language();
        let hits = before_onrun(&mut session, true, TestIsolation::Disabled, false, language, has_onrun);
        assert_eq!(hits.has(Assumption::LoginStateBeforeOnRun), has_onrun);
        assert!(session.last_error == Default::default());
    }
}

const SECOND_ASK_SRC: &str = "table 50100 A { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
    table 50101 B { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
    table 50102 \"By Work Date\" { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
    table 50103 Logged { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
    table 50104 Log { fields { field(1; No; Integer) { } } keys { key(PK; No) { } } }
    codeunit 50105 Counter { SingleInstance = true; var N: Integer;
        procedure Add() begin N += 1; end; procedure Get(): Integer begin exit(N); end; }
    codeunit 50109 Raised { SingleInstance = true; var N: Integer;
        procedure Add() begin N += 1; end; procedure None() begin if N <> 0 then Error('raised'); end; }
    codeunit 50106 Subs {
        [EventSubscriber(ObjectType::Codeunit, Codeunit::\"Global Triggers\", 'OnDatabaseInsert', '', false, false)]
        local procedure Inserted(RecRef: RecordRef) var R: Codeunit Raised; begin if RecRef.Number = Database::\"By Work Date\" then R.Add(); end;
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
        procedure RaisedNoInsert() var R: Codeunit Raised; begin R.None(); end;
        procedure ReadsCount() begin C.Get(); end; }";

/// Runs the calls `first` in the hub codeunit that holds the login and `then` in the next one, which starts from what that
/// one left: each ends without an error.
fn calls_across_the_held_login(first: &[&str], then: &[&str]) {
    let (l, engine) = super::tests::engine_for(SECOND_ASK_SRC);
    let calls = object(&l, "Calls");
    let call = |s: &mut Session, name: &str| {
        let at = (l.program.objects[calls].routines.iter()).position(|r| r.name == name);
        let inst = s.instance(calls);
        let ran = s.call(calls, at.expect(name), inst, Vec::new());
        assert!(ran.is_ok(), "{name}: {:?}", ran.err());
        s.commit_transaction();
    };
    let mut holder = Session::new(engine.clone());
    let opened = HeldOpened {
        wrote: CompanyOpenWrites::default(),
        hits: Default::default(),
    };
    holder.hold_login(Err("none".into()), Box::new(opened));
    first.iter().for_each(|name| call(&mut holder, name));
    let mut later = Session::new(engine.clone());
    later.restore_baseline(&holder.capture_baseline());
    then.iter().for_each(|name| call(&mut later, name));
}

// BC keeps the first answer of the session (corpus pull request 2755, LgnHeldLoginAfterChange.al:586, :641, :696): the ask
// of the later codeunit would answer that the insert event is on, where the first one answered off, and the insert raises
// none.
#[test]
fn a_second_ask_that_answers_otherwise_leaves_the_first_answer() {
    calls_across_the_held_login(
        &["WritesByWorkDate"],
        &["SetsWorkDate", "WritesByWorkDate", "RaisedNoInsert"],
    );
}
