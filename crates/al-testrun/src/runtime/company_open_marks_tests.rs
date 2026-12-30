//! The marks the test session's company-open step carries (`company_open_marks.rs`): a step that read an install table whose
//! rows rest on an assumption gives its marks to the tests that see what the step wrote, not to every test. The corpus pins the
//! run of the step, not which test carries the mark, so these tests drive `Followed` on a session by hand.
use super::*;
use crate::company_open_marks::{Followed, OtherOpens};
use crate::install::CompanyOpenWrites;
use al_builtins::assumptions::{Assumption, HitBits, clear_hits, take_hit_bits};
use al_vm::InstallFacts;

const SRC: &str = "table 50100 Marked { fields { field(1; K; Integer) { } } keys { key(PK; K) { } } }
    table 50101 Written { fields { field(1; K; Integer) { } } keys { key(PK; K) { } } }
    table 50102 Other { fields { field(1; K; Integer) { } } keys { key(PK; K) { } } }
    codeunit 50110 Memo { SingleInstance = true; var N: Integer; procedure Bump() begin N += 1; end; procedure Get(): Integer begin exit(N); end; }
    codeunit 50111 Pub { [IntegrationEvent(false, false)] procedure Raise() begin end; }
    codeunit 50112 Sub { EventSubscriberInstance = Manual;
        [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'Raise', '', false, false)] local procedure OnRaise() begin end; }
    codeunit 50113 Step { var Sub: Codeunit Sub;
        procedure ReadMarkedWritesTableAndSingle() var M: Record Marked; W: Record Written; Mem: Codeunit Memo;
            begin if M.FindFirst() then; W.K := 1; W.Insert(); Mem.Bump(); end;
        procedure WritesWithoutReadingMarked() var W: Record Written; Mem: Codeunit Memo; begin W.K := 2; W.Insert(); Mem.Bump(); end;
        procedure ReadMarkedBinds() var M: Record Marked; begin if M.FindFirst() then; BindSubscription(Sub); end;
        procedure ReadMarkedSetsLanguage() var M: Record Marked; begin if M.FindFirst() then; GlobalLanguage(1031); end; }
    codeunit 50114 T { Subtype = Test;
        [Test] procedure ReadsMemo() var Mem: Codeunit Memo; begin if Mem.Get() = 0 then; end;
        [Test] procedure RaisesTheEvent() var P: Codeunit Pub; begin P.Raise(); end;
        [Test] procedure ReadsNothing() begin end; }";

const MARK: Assumption = Assumption::InstallCompanyTriggersAllApps;

fn object(l: &al_sema::lower::Lowered, name: &str) -> usize {
    (l.program.objects.iter()).position(|o| o.name == name).expect(name)
}

/// A session whose program carries `MARK` on table `Marked`'s install rows, and `wrote`: what `Followed::finish` made of
/// the one step `step`, run as the code the test session runs when it opens the company.
fn after_step(step: &str) -> (al_sema::lower::Lowered, Session, CompanyOpenWrites, HitBits) {
    let (l, mut engine) = super::tests::engine_for(SRC);
    let marked = object(&l, "Marked");
    let facts = InstallFacts {
        assumed: [(marked, [MARK].into())].into(),
        ..Default::default()
    };
    assert!(
        std::sync::Arc::get_mut(&mut engine)
            .unwrap()
            .install_facts
            .set(facts)
            .is_ok()
    );
    let mut session = Session::new(engine);
    clear_hits();
    let mut followed = Followed::default();
    let start = Followed::begin(&mut session, HitBits::EMPTY);
    assert!(
        start.is_some(),
        "a program with a marked install table follows its steps"
    );
    session.opening_company = true;
    let o = object(&l, "Step");
    let r = (l.program.objects[o].routines.iter())
        .position(|r| r.name == step)
        .expect(step);
    let inst = session.instance(o);
    assert!(session.call(o, r, inst.clone(), Vec::new()).is_ok(), "{step}");
    session.opening_company = false;
    followed.end(&mut session, start);
    drop(inst);
    let mut wrote = CompanyOpenWrites::default();
    followed.finish(&mut wrote);
    // The step read the table while opening the company: no test carries the mark for it.
    let global = take_hit_bits();
    (l, session, wrote, global)
}

/// The hit bits of test `name` of codeunit T, run in `session`.
fn run_test(l: &al_sema::lower::Lowered, session: &mut Session, name: &str) -> HitBits {
    let t = object(l, "T");
    let r = (l.program.objects[t].routines.iter())
        .position(|r| r.name == name)
        .expect(name);
    clear_hits();
    let inst = session.instance(t);
    assert!(session.call(t, r, inst, Vec::new()).is_ok(), "{name}");
    take_hit_bits()
}

#[test]
fn a_program_without_a_marked_install_table_follows_nothing() {
    let (_, engine) = super::tests::engine_for(SRC);
    let mut session = Session::new(engine);
    assert!(Followed::begin(&mut session, HitBits::EMPTY).is_none());
}

/// A step that read a marked table gives its marks to what it wrote: the table, the SingleInstance codeunit it changed.
#[test]
fn a_step_that_read_a_marked_table_marks_what_it_wrote() {
    let (l, mut session, wrote, global) = after_step("ReadMarkedWritesTableAndSingle");
    assert_eq!(global, HitBits::EMPTY, "no test carries it for the step's own read");
    let m = wrote.company_open_marks.clone().expect("marks to follow");
    assert_eq!(m.tables, [object(&l, "Written") as u32].into());
    assert_eq!(m.singles, Some([object(&l, "Memo")].into()));
    assert_eq!(m.marks, HitBits::EMPTY.with(MARK));
    assert_eq!(wrote.company_open_bindings, HitBits::EMPTY);
    // A test that touched the table the step wrote carries the mark; one that touched another table does not.
    clear_hits();
    wrote.held_hit(&m.tables, &Default::default());
    assert_eq!(take_hit_bits(), m.marks);
    wrote.held_hit(&[object(&l, "Other") as u32].into(), &Default::default());
    assert_eq!(take_hit_bits(), HitBits::EMPTY);
    // A read of the SingleInstance codeunit's global carries it; a test that reads no such codeunit does not.
    assert_eq!(
        super::held_login::mark_held_singles(&mut session, &wrote, HitBits::EMPTY),
        HitBits::EMPTY
    );
    assert_eq!(run_test(&l, &mut session, "ReadsMemo"), m.marks);
    assert_eq!(run_test(&l, &mut session, "ReadsNothing"), HitBits::EMPTY);
    assert_eq!(run_test(&l, &mut session, "RaisesTheEvent"), HitBits::EMPTY);
}

/// A step that wrote but read no marked table carries nothing.
#[test]
fn a_step_that_read_no_marked_table_marks_nothing() {
    let (_, _, wrote, global) = after_step("WritesWithoutReadingMarked");
    assert_eq!(global, HitBits::EMPTY);
    assert!(wrote.company_open_marks.is_none());
    assert_eq!(wrote.company_open_bindings, HitBits::EMPTY);
}

/// A step that read a marked table and bound a manual subscriber: an event raised to a manual subscriber reads the bindings.
#[test]
fn a_changed_manual_binding_marks_the_events_raised_to_manual_subscribers() {
    let (l, mut session, wrote, global) = after_step("ReadMarkedBinds");
    assert_eq!(global, HitBits::EMPTY);
    let marks = HitBits::EMPTY.with(MARK);
    assert_eq!(wrote.company_open_bindings, marks);
    let (_, _) = super::held_login::carried_marks(&mut session, false, wrote, HitBits::EMPTY);
    assert_eq!(run_test(&l, &mut session, "RaisesTheEvent"), marks);
    assert_eq!(run_test(&l, &mut session, "ReadsNothing"), HitBits::EMPTY);
}

/// State no read can be followed to (the session language here): the marks go to every test, none to follow.
#[test]
fn state_a_read_cannot_be_followed_to_marks_every_test() {
    let (_, _, wrote, global) = after_step("ReadMarkedSetsLanguage");
    assert_eq!(global, HitBits::EMPTY.with(MARK));
    assert!(wrote.company_open_marks.is_none());
}

/// The install session's subscribers of other apps (`OtherOpens`): a session whose installing app is `installing` (the
/// program's objects belong to app 0), the facts marking table `Marked` statically.
fn install_session(installing: u32) -> (al_sema::lower::Lowered, Session) {
    let (l, mut engine) = super::tests::engine_for(SRC);
    let facts = InstallFacts {
        assumed: [(object(&l, "Marked"), [MARK].into())].into(),
        ..Default::default()
    };
    assert!(
        std::sync::Arc::get_mut(&mut engine)
            .unwrap()
            .install_facts
            .set(facts)
            .is_ok()
    );
    let mut session = Session::new(engine);
    session.set_installing_app(Some(installing));
    (l, session)
}

/// Runs routine `step` of `Step` as a subscriber of the install session and records it as `ran` says.
fn record_step(l: &al_sema::lower::Lowered, session: &mut Session, step: &str, ran: bool) {
    let o = object(l, "Step");
    let watch = OtherOpens::watch(l, session, o);
    let r = (l.program.objects[o].routines.iter())
        .position(|r| r.name == step)
        .expect(step);
    let inst = session.instance(o);
    assert!(session.call(o, r, inst, Vec::new()).is_ok(), "{step}");
    OtherOpens::record(session, watch, ran);
}

fn seen(session: &Session) -> al_vm::OpenedByOthers {
    (session
        .engine
        .install_facts
        .get()
        .unwrap()
        .opened_by_others
        .lock()
        .unwrap())
    .clone()
}

/// What another app's subscriber changed in the install session of an app is what it marks there: the tables it wrote.
#[test]
fn a_subscriber_of_another_app_is_followed_to_the_tables_it_changed() {
    let (l, mut session) = install_session(1);
    record_step(&l, &mut session, "WritesWithoutReadingMarked", true);
    let seen = seen(&session);
    assert_eq!(seen.followed(1), Some(&[object(&l, "Written") as u32].into()));
    assert_eq!(seen.followed(2), None, "another installing app saw no subscriber run");
}

/// The installing app's own subscriber is pinned: nothing follows it.
#[test]
fn the_installing_apps_own_subscriber_is_not_followed() {
    let (l, mut session) = install_session(0);
    record_step(&l, &mut session, "WritesWithoutReadingMarked", true);
    assert_eq!(seen(&session).followed(0), None);
}

/// A subscriber that did not run to its end: what the app's subscribers wrote cannot be followed.
#[test]
fn a_subscriber_that_did_not_run_to_its_end_cannot_be_followed() {
    let (l, mut session) = install_session(1);
    record_step(&l, &mut session, "WritesWithoutReadingMarked", false);
    assert_eq!(seen(&session).followed(1), None);
}

/// Before the install run ended the marks are the static ones; after it, the ones it followed. Other assumptions stay.
#[test]
fn the_followed_marks_replace_the_static_ones_once_the_install_run_ended() {
    let (l, session) = install_session(1);
    let (marked, written) = (object(&l, "Marked") as u32, object(&l, "Written") as u32);
    let facts = session.engine.install_facts.get().unwrap();
    assert_eq!(facts.assumed_for(marked).collect::<Vec<_>>(), [MARK]);
    assert_eq!(facts.assumed_for(written).count(), 0);
    facts.company_triggers_marks.set([written].into()).unwrap();
    assert_eq!(facts.assumed_for(marked).count(), 0, "the subscribers did not write it");
    assert_eq!(facts.assumed_for(written).collect::<Vec<_>>(), [MARK]);
}
