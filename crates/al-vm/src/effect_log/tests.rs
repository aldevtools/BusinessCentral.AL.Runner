//! One test per dispatch point of the effect log (ADR-087 step 1), the counter chain, and the unknown windows.

use super::{Entry, Role, RunEnded};
use crate::Session;
use crate::state::TxWriteKind;

const SRC: &str = r#"
table 50100 Row { fields { field(1; Id; Integer) { } field(2; V; Integer) { } } keys { key(PK; Id) { } }
    trigger OnInsert() begin V := 7; end; }
codeunit 50101 Inner { trigger OnRun() begin end; }
codeunit 50102 Pub { [IntegrationEvent(false, false)] procedure OnEvt() begin end; }
codeunit 50103 Sub { [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnEvt', '', false, false)]
    local procedure Handle() begin end; }
codeunit 50104 C {
    procedure Nothing() begin Plain(); end;
    local procedure Plain() var I: Integer; begin I := 1; end;
    procedure Write() var R: Record Row; begin R.Id := 1; R.Insert(); R.V := 2; R.Modify(); R.Delete(); end;
    procedure ModifyMany() var R: Record Row; begin Two(); R.ModifyAll(V, 3); end;
    procedure ModifyManyRun() var R: Record Row; begin Two(); R.ModifyAll(V, 3, true); end;
    procedure DeleteMany() var R: Record Row; begin Two(); R.DeleteAll(); end;
    procedure DeleteManyRun() var R: Record Row; begin Two(); R.DeleteAll(true); end;
    procedure TruncateAll() var R: Record Row; begin Two(); Commit(); R.Truncate(); end;
    procedure RenameOne() var R: Record Row; begin R.Id := 1; R.Insert(); R.Rename(2); end;
    local procedure Two() var R: Record Row; begin R.Id := 1; R.Insert(); R.Id := 2; R.Insert(); end;
    procedure DoCommit() var R: Record Row; begin R.Id := 2; R.Insert(); Commit(); end;
    procedure Caught() begin asserterror Error('x'); end;
    procedure UsedTry() begin if Failing() then; end;
    [TryFunction] local procedure Failing() begin Error('y'); end;
    procedure RunInner() begin Codeunit.Run(Codeunit::Inner); end;
    procedure Raise() var P: Codeunit Pub; begin P.OnEvt(); end;
    procedure Temp() var R: Record Row temporary; begin R.Id := 1; R.Insert(); end;
}"#;

fn session() -> (Session, impl Fn(&str) -> (usize, usize)) {
    let l = al_testkit::compile(SRC);
    let engine = crate::Engine::new(l.program.clone(), al_testkit::blocked(&l));
    let program = engine.program.clone();
    let find = move |name: &str| {
        let o = program.objects.iter().position(|o| o.name == "C").unwrap();
        (
            o,
            program.objects[o].routines.iter().position(|r| r.name == name).unwrap(),
        )
    };
    (Session::new(engine), find)
}

/// Runs `routine` of codeunit C as a runner step inside a window and returns the window's entries and why it is unknown.
fn window_of(s: &mut Session, at: (usize, usize)) -> (Vec<Entry>, Option<&'static str>) {
    let inst = s.instance(at.0);
    let mark = s.effect_mark();
    s.call_as(Role::RunnerStep, at.0, at.1, inst, Vec::new()).unwrap();
    let w = s.effect_window(&mark);
    let out = (w.entries().to_vec(), w.unknown());
    s.effect_close(mark);
    out
}

/// The entries between the runner step's own begin and end.
fn inside(entries: &[Entry]) -> &[Entry] {
    assert!(
        matches!(
            entries.first(),
            Some(Entry::RunBegin {
                role: Role::RunnerStep,
                ..
            })
        ),
        "{entries:?}"
    );
    assert_eq!(
        entries.last(),
        Some(&Entry::RunEnd {
            role: Role::RunnerStep,
            ended: RunEnded::Returned
        })
    );
    &entries[1..entries.len() - 1]
}

fn kinds(entries: &[Entry]) -> Vec<String> {
    entries
        .iter()
        .map(|e| match e {
            Entry::RunBegin { role, .. } => format!("begin {role:?}"),
            Entry::RunEnd { role, ended } => format!("end {role:?} {ended:?}"),
            Entry::Write { kind, .. } => format!("write {kind:?}"),
            Entry::TxEnd { commit, .. } => format!("txend commit={commit}"),
            Entry::Caught => "caught".into(),
            Entry::Opaque { reason } => format!("opaque {reason}"),
        })
        .collect()
}

#[test]
fn no_open_mark_records_nothing_and_counts_still_move() {
    let (mut s, find) = session();
    let at = find("DoCommit");
    let inst = s.instance(at.0);
    s.call(at.0, at.1, inst, Vec::new()).unwrap();
    assert!(s.effect_log.entries.is_empty());
    let c = s.effect_log.counts();
    assert_eq!((c.writes, c.commits, c.commits), (1, s.commits, 1));
}

#[test]
fn a_plain_call_writes_no_entry() {
    let (mut s, find) = session();
    let (entries, unknown) = window_of(&mut s, find("Nothing"));
    assert_eq!(inside(&entries), &[]);
    assert_eq!(unknown, None);
}

#[test]
fn record_writes_are_entries_whose_counters_chain() {
    let (mut s, find) = session();
    let (entries, unknown) = window_of(&mut s, find("Write"));
    let inner = inside(&entries);
    assert_eq!(kinds(inner), ["write Insert", "write Modify", "write Delete"]);
    let mut at = None;
    for e in inner {
        let Entry::Write {
            table,
            kind: _,
            before,
            after,
        } = *e
        else {
            unreachable!()
        };
        assert_eq!(
            Some(table as usize),
            s.engine.program.objects.iter().position(|o| o.name == "Row")
        );
        assert!(at.is_none_or(|a| a == before) && after > before, "{inner:?}");
        at = Some(after);
    }
    assert_eq!(at, Some(s.store.change_counter()));
    assert_eq!(unknown, None);
}

/// A bulk write and a Rename are noted before the store changes: the end of the call closes the entry's counters.
#[test]
fn a_bulk_write_and_a_rename_leave_the_window_known() {
    for routine in [
        "ModifyMany",
        "ModifyManyRun",
        "DeleteMany",
        "DeleteManyRun",
        "TruncateAll",
        "RenameOne",
    ] {
        let (mut s, find) = session();
        let (entries, unknown) = window_of(&mut s, find(routine));
        assert_eq!(unknown, None, "{routine}: {entries:?}");
    }
}

#[test]
fn a_write_to_a_temporary_table_is_no_entry() {
    let (mut s, find) = session();
    let (entries, unknown) = window_of(&mut s, find("Temp"));
    assert_eq!((inside(&entries), unknown), (&[][..], None));
}

#[test]
fn a_commit_and_a_rollback_are_tx_ends() {
    let (mut s, find) = session();
    let (entries, unknown) = window_of(&mut s, find("DoCommit"));
    assert_eq!(kinds(inside(&entries)), ["write Insert", "txend commit=true"]);
    assert_eq!(unknown, None);
    let mark = s.effect_mark();
    s.rollback_transaction();
    let w = s.effect_window(&mark);
    assert_eq!(
        (kinds(w.entries()), w.unknown()),
        (vec!["txend commit=false".to_string()], None)
    );
    s.effect_close(mark);
}

#[test]
fn a_caught_error_is_an_entry() {
    let (mut s, find) = session();
    let (entries, _) = window_of(&mut s, find("Caught"));
    assert!(kinds(inside(&entries)).contains(&"caught".to_string()), "{entries:?}");
    assert_eq!(s.effect_log.counts().caught, s.caught_errors);
}

#[test]
fn a_used_try_function_is_a_run_that_ends_in_an_error_and_a_catch() {
    let (mut s, find) = session();
    let (entries, _) = window_of(&mut s, find("UsedTry"));
    let k = kinds(inside(&entries));
    let begin = k.iter().position(|e| e == "begin TryFunction").expect("begin");
    let end = k.iter().position(|e| e == "end TryFunction Error").expect("end");
    let caught = k.iter().position(|e| e == "caught").expect("caught");
    assert!(begin < end && end < caught, "{k:?}");
}

#[test]
fn codeunit_run_and_a_subscriber_are_runs_with_their_role() {
    let (mut s, find) = session();
    let (entries, _) = window_of(&mut s, find("RunInner"));
    let k = kinds(inside(&entries));
    assert!(
        k.contains(&"begin OnRun".to_string()) && k.contains(&"end OnRun Returned".to_string()),
        "{k:?}"
    );
    let (entries, _) = window_of(&mut s, find("Raise"));
    let k = kinds(inside(&entries));
    assert!(
        k.contains(&"begin Subscriber".to_string()) && k.contains(&"end Subscriber Returned".to_string()),
        "{k:?}"
    );
}

#[test]
fn a_run_without_a_role_makes_the_window_unknown() {
    let (mut s, find) = session();
    let at = find("Nothing");
    let inst = s.instance(at.0);
    let mark = s.effect_mark();
    s.call(at.0, at.1, inst, Vec::new()).unwrap();
    let w = s.effect_window(&mark);
    assert_eq!(w.unknown(), Some("a run whose caller names no role"));
    assert!(!w.is_empty());
    s.effect_close(mark);
}

#[test]
fn an_opaque_entry_and_an_overflow_make_the_window_unknown() {
    let (mut s, _) = session();
    let mark = s.effect_mark();
    assert!(s.effect_window(&mark).is_empty());
    s.effect_log.opaque("a .NET call");
    assert_eq!(s.effect_window(&mark).unknown(), Some("a .NET call"));
    s.effect_close(mark);
    let mark = s.effect_mark();
    for _ in 0..=super::MAX_ENTRIES {
        s.effect_log.caught();
    }
    assert_eq!(s.effect_log.entries.len(), super::MAX_ENTRIES);
    assert_eq!(
        s.effect_window(&mark).unknown(),
        Some("more entries than the log holds")
    );
    s.effect_close(mark);
    let mark = s.effect_mark();
    assert!(s.effect_window(&mark).is_empty(), "the last close empties the log");
    s.effect_close(mark);
}

#[test]
fn a_store_write_outside_the_log_breaks_the_counter_chain() {
    let (mut s, _) = session();
    let mark = s.effect_mark();
    let now = s.store.change_counter();
    // A write whose `before` is not the mark's counter: one the log did not see came first.
    s.effect_log.write(50100, TxWriteKind::Insert, now + 1, now + 2);
    assert_eq!(
        s.effect_window(&mark).unknown(),
        Some("a write to the store that is not in the log")
    );
    s.effect_close(mark);
}

#[test]
fn a_nested_mark_sees_only_what_came_after_it() {
    let (mut s, _) = session();
    let outer = s.effect_mark();
    s.effect_log.caught();
    let inner = s.effect_mark();
    s.effect_log.caught();
    s.effect_log.caught();
    assert_eq!(s.effect_window(&inner).entries().len(), 2);
    s.effect_close(inner);
    assert_eq!(s.effect_window(&outer).entries().len(), 3);
    s.effect_close(outer);
    assert!(s.effect_log.entries.is_empty());
}

#[test]
fn the_differential_check_agrees_with_the_session_counters() {
    let (mut s, find) = session();
    let check = s.effect_check_begin();
    for name in ["Write", "DoCommit", "Caught", "UsedTry"] {
        let at = find(name);
        let inst = s.instance(at.0);
        s.call_as(Role::RunnerStep, at.0, at.1, inst, Vec::new()).unwrap();
    }
    s.rollback_transaction();
    let checked = s.effect_check_end(check);
    assert_eq!(checked.differs, Vec::<String>::new());
    assert_eq!(checked.unknown, None);
    assert!(checked.entries > 8);
    // A counter the log did not see is named.
    let check = s.effect_check_begin();
    s.commits += 1;
    assert_eq!(
        s.effect_check_end(check).differs,
        ["commits: session 1, counts 0, entries 0"]
    );
}
