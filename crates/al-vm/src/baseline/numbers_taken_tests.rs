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

// Red before the fix: the `Err` returns came before the marks of the own sequences.
#[test]
fn own_sequences_are_marked_when_an_older_one_is_not_followed() {
    let (s, mut b) = after("TakeAndDelete");
    let mut start = b.clone();
    start.sequences.retain(|(_, name), _| name != "S2");
    assert!(matches!(
        s.carry_numbers_taken(&mut b, Some(&start)),
        Some(Err(_))
    ));
    let marked: Vec<_> = b.later_codeunit_sequences.iter().map(|(_, n)| n.as_str()).collect();
    assert_eq!(marked, ["S2"]);
}
