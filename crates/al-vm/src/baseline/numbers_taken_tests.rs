//! Which sequences `Session::carry_numbers_taken` leaves unfollowed: the ones the session changed otherwise (Delete after
//! numbers were taken, Restart), and no other (issue 11005). A later codeunit that names none of them finds what `b`
//! holds. The same name stays refused (`al-testrun` `numbers_taken.rs`; corpus SeqCarry.al:123-132, 206-211).

use super::Baseline;
use crate::{Engine, Session};

const SRC: &str = r#"
codeunit 50100 Seqs
{
    procedure Setup()
    begin
        NumberSequence.Insert('S1'); NumberSequence.Insert('S2'); NumberSequence.Insert('S3');
        Commit();
    end;
    procedure TakeAndDelete()
    begin
        NumberSequence.Next('S1'); NumberSequence.Next('S2'); NumberSequence.Delete('S1');
    end;
    procedure TakeOnly()
    begin
        NumberSequence.Next('S1');
    end;
    procedure TakeAndRestart()
    begin
        NumberSequence.Next('S1'); NumberSequence.Next('S2'); NumberSequence.Restart('S1', 100);
    end;
}
"#;

fn run(s: &mut Session, routine: &str) {
    let cu = s
        .engine
        .program
        .objects
        .iter()
        .position(|o| o.name == "Seqs")
        .expect("Seqs");
    let ri = (s.engine.program.objects[cu].routines.iter())
        .position(|r| r.name == routine)
        .expect("routine");
    let inst = s.codeunit_instance(cu);
    s.call(cu, ri, inst, vec![]).expect("runs");
}

/// The session after `routine`, started from the baseline `Setup` left, and that baseline.
fn after(routine: &str) -> (Session, Baseline) {
    let l = al_testkit::compile(SRC);
    let engine = Engine::new(l.program.clone(), al_testkit::blocked(&l));
    let mut first = Session::new(engine.clone());
    run(&mut first, "Setup");
    let b = first.capture_baseline();
    let mut s = Session::new(engine);
    s.restore_baseline(&b);
    run(&mut s, routine);
    (s, b)
}

// Red before the fix: the refusal named every sequence, so `S3` was in it.
#[test]
fn a_delete_after_numbers_were_taken_leaves_only_the_changed_names_unfollowed() {
    let (s, mut b) = after("TakeAndDelete");
    let Some(Err(names)) = s.carry_numbers_taken(&mut b, None) else {
        panic!("a Delete after numbers were taken is not followed");
    };
    let named = |n: &str| names.iter().any(|(_, name)| name == n);
    assert!(
        named("S1") && named("S2"),
        "the deleted and the advanced sequence: {names:?}"
    );
    assert!(!named("S3"), "an untouched sequence is `b`'s: {names:?}");
}

#[test]
fn numbers_taken_alone_are_followed() {
    let (s, mut b) = after("TakeOnly");
    assert!(matches!(s.carry_numbers_taken(&mut b, None), Some(Ok(()))));
}

/// `TakeAndRestart`, with a later test refused on the restarted `S1`.
fn restart_with_later_tests_refused() -> (Session, Baseline) {
    let (mut s, b) = after("TakeAndRestart");
    let (_, change) = (s.sequences_changed.iter_mut())
        .find(|((_, name), _)| name == "S1")
        .expect("S1 was restarted");
    change.later_tests_refused = true;
    (s, b)
}

// Red before the fix: main carries an older Restart, and the guard refused it for a codeunit with no own sequence.
#[test]
fn a_refused_later_test_keeps_mains_answer_without_own_sequences() {
    let (s, mut b) = restart_with_later_tests_refused();
    assert!(matches!(s.carry_numbers_taken(&mut b, None), Some(Ok(()))));
}

#[test]
fn a_refused_later_test_is_not_followed_when_own_sequences_were_touched() {
    let (s, mut b) = restart_with_later_tests_refused();
    let mut start = b.clone();
    start.sequences.retain(|(_, name), _| name != "S2");
    let Some(Err(names)) = s.carry_numbers_taken(&mut b, Some(&start)) else {
        panic!("the older Restart is not followed beside a touched own sequence");
    };
    assert!(names.iter().any(|(_, name)| name == "S1"), "{names:?}");
}
