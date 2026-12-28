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
    procedure TakeAndRestart()
    begin
        NumberSequence.Next('S1'); NumberSequence.Next('S2'); NumberSequence.Restart('S1', 100);
    end;
    procedure TakeNew()
    begin
        NumberSequence.Next('NEW');
    end;
    procedure CommitOnly()
    begin
        Commit();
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
    after_at(routine, Some(crate::SequenceSite::TestBody))
}

/// The session after `routine` ran at `site` on the baseline `Setup` left.
fn after_at(routine: &str, site: Option<crate::SequenceSite>) -> (Session, Baseline) {
    let l = al_testkit::compile(SRC);
    let engine = Engine::new(l.program.clone(), al_testkit::blocked(&l));
    let mut first = Session::new(engine.clone());
    run(&mut first, "Setup");
    let b = first.capture_baseline();
    let mut s = Session::new(engine);
    s.restore_baseline(&b);
    match site {
        Some(site) => s.at_sequence_site(site, |s| run(s, routine)),
        None => run(&mut s, routine),
    }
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
    assert!(matches!(s.carry_numbers_taken(&mut b, Some(&start)), Some(Err(_))));
    let marked: Vec<_> = b
        .later_codeunit_sequences
        .iter()
        .map(|((_, n), _)| n.as_str())
        .collect();
    assert_eq!(marked, ["S2"]);
}

fn inserted_and_committed(procedure: &str) -> Vec<String> {
    let (s, b) = after(procedure);
    (s.sequences_inserted_and_committed(&b).into_iter())
        .map(|((_, name), _)| name.to_uppercase())
        .collect()
}

// Review round 4, HIGH 3. Red before the fix: the site was not noted, so every Insert with a Commit was named alike.
#[test]
fn the_site_of_the_insert_and_its_commit_is_named_and_code_at_no_site_names_none() {
    use crate::SequenceSite::{OnRun, TestBody};
    for site in [OnRun, TestBody] {
        let (s, b) = after_at("InsertAndCommit", Some(site));
        let sites: Vec<_> = s.sequences_inserted_and_committed(&b).into_values().collect();
        assert_eq!(sites, [site]);
    }
    let (s, b) = after_at("InsertAndCommit", None);
    assert!(s.sequences_inserted_and_committed(&b).is_empty());
}

// An Insert in OnRun whose Commit statement runs in a test method is neither pinned shape.
#[test]
fn an_insert_and_a_commit_at_two_sites_name_none() {
    let (mut s, b) = after_at("InsertOnly", Some(crate::SequenceSite::OnRun));
    s.at_sequence_site(crate::SequenceSite::TestBody, |s| run(s, "CommitOnly"));
    assert!(s.sequences_inserted_and_committed(&b).is_empty());
}

// A session started from a baseline that names a sequence as a test method's passes every call on it through the
// assumption, and hands the mark on with what it captures.
#[test]
fn a_sequence_marked_on_the_baseline_is_assumed_at_each_call_and_stays_marked() {
    use al_builtins::assumptions::{Assumption, take_hit_bits};
    let (mut first, _) = after("InsertAndCommit");
    let mut b = first.capture_baseline();
    b.sequences_from_tests = b
        .sequences
        .keys()
        .filter(|k| k.1.eq_ignore_ascii_case("NEW"))
        .cloned()
        .collect();
    assert_eq!(b.sequences_from_tests.len(), 1);
    let mut s = Session::new(first.engine.clone());
    s.restore_baseline(&b);
    take_hit_bits();
    run(&mut s, "TakeOnly");
    assert!(
        !take_hit_bits().has(Assumption::DisabledTestSequenceNextCodeunit),
        "another sequence"
    );
    run(&mut s, "TakeNew");
    assert!(take_hit_bits().has(Assumption::DisabledTestSequenceNextCodeunit));
    let loose = |b: &Baseline| -> Vec<_> {
        (b.sequences_from_tests.iter())
            .map(|k| crate::storage_checkpoint::loose(&k.0, &k.1))
            .collect()
    };
    assert_eq!(loose(&s.capture_baseline()), loose(&b));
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
