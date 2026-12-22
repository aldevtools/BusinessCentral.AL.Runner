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
    procedure TakeAndInsert()
    begin
        NumberSequence.Next('S1'); NumberSequence.Insert('NEW'); Commit();
    end;
    procedure InsertOnly()
    begin
        NumberSequence.Insert('NEW');
    end;
    procedure InsertAndCommit()
    begin
        NumberSequence.Insert('NEW'); Commit();
    end;
    procedure CommitThenInsert()
    begin
        Commit(); NumberSequence.Insert('NEW');
    end;
    procedure InsertCommitAndReinsert()
    begin
        NumberSequence.Insert('NEW'); Commit(); NumberSequence.Delete('NEW'); Commit(); NumberSequence.Insert('NEW');
    end;
    procedure InsertAndTake()
    begin
        NumberSequence.Insert('NEW'); NumberSequence.Next('NEW'); Commit();
    end;
    procedure InsertAndRange()
    begin
        NumberSequence.Insert('NEW'); NumberSequence.Range('NEW', 3); Commit();
    end;
    procedure RestartDeleteAndReinsert()
    begin
        NumberSequence.Restart('S1', 9); NumberSequence.Next('S1'); NumberSequence.Delete('S2'); NumberSequence.Next('S3');
    end;
    procedure TakeOnly()
    begin
        NumberSequence.Next('S1');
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
    let Some(Err(names)) = s.carry_numbers_taken(&mut b) else {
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
    assert!(matches!(s.carry_numbers_taken(&mut b), Some(Ok(()))));
}

fn inserted_and_committed(procedure: &str) -> Vec<String> {
    let (s, b) = after(procedure);
    (s.sequences_inserted_and_committed(&b).into_iter())
        .map(|(_, name)| name.to_uppercase())
        .collect()
}

#[test]
fn only_an_insert_with_a_commit_statement_after_it_is_named() {
    assert_eq!(inserted_and_committed("InsertAndCommit"), ["NEW"]);
    assert_eq!(inserted_and_committed("InsertOnly"), Vec::<String>::new());
    assert_eq!(inserted_and_committed("CommitThenInsert"), Vec::<String>::new());
    assert_eq!(inserted_and_committed("InsertCommitAndReinsert"), Vec::<String>::new());
    assert_eq!(inserted_and_committed("TakeAndInsert"), ["NEW"]);
}

#[test]
fn a_number_taken_a_restart_and_a_delete_are_more_than_an_insert() {
    assert_eq!(inserted_and_committed("InsertAndTake"), Vec::<String>::new());
    assert_eq!(inserted_and_committed("InsertAndRange"), Vec::<String>::new());
    assert_eq!(inserted_and_committed("RestartDeleteAndReinsert"), Vec::<String>::new());
}

#[test]
fn a_rollback_is_counted() {
    let (mut s, _) = after("InsertAndCommit");
    let before = s.rollbacks_made();
    s.rollback_transaction();
    assert_eq!(s.rollbacks_made(), before + 1);
}
