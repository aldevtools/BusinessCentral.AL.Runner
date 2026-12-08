//! ADR-086 step 3, the middle path (owner, 2026-12-04): a login mark travels with the value that carries it, and the
//! running code is flagged with it only where a marked value decides a conditional jump, is an operand of `TestField` or
//! `FieldError`, or of an instruction that raises. A value that is only read flags nothing (al-vm `exec/reach.rs`).

use al_builtins::assumptions::{Assumption, HitBits, clear_hits, take_hits};

const SRC: &str = "codeunit 50100 C {
    procedure ReadOnly(): Integer var D: Date; begin D := WorkDate(); exit(1); end;
    procedure Jump(): Integer var D: Date; begin D := WorkDate(); if D = 0D then exit(2); exit(1); end;
    procedure ForBound(): Integer var D: Date; I: Integer; N: Integer; begin D := WorkDate();
        for I := 1 to Date2DMY(D, 1) do N += 1; exit(1); end;
    procedure Raises() begin Error('%1', WorkDate()); end;
    procedure Seeds(): Integer begin Randomize(Date2DMY(WorkDate(), 1)); exit(1); end;
    procedure Callee(D: Date): Boolean begin if D = 0D then exit(true); end;
    procedure ThroughCall(): Integer var D: Date; begin D := WorkDate(); Callee(D); exit(1); end;
    procedure ThroughRow(): Integer var R: Record T; R2: Record T; begin
        R.K := 1; R.D := WorkDate(); R.Insert(); R2.Get(1); if R2.D = 0D then exit(2); exit(1); end;
    procedure RowOnly(): Integer var R: Record T; R2: Record T; Ok: Boolean; begin
        // No jump on the row: the one sink is the Insert, whose record picks the row it writes (sinks.rs).
        R.K := 1; R.D := WorkDate(); Ok := R.Insert(); Ok := R2.Get(1); exit(1); end;
}
codeunit 50101 G {
    var D: Date;
    procedure SetFromWorkDate(): Integer begin D := WorkDate(); exit(1); end;
    procedure JumpOnGlobal(): Integer begin if D = 0D then exit(2); exit(1); end;
}
codeunit 50103 UsesS {
    procedure SetS(): Integer var Sv: Codeunit S; begin exit(Sv.SetFromWorkDate()); end;
    procedure JumpS(): Integer var Sv: Codeunit S; begin exit(Sv.JumpOnGlobal()); end;
}
codeunit 50102 S {
    SingleInstance = true;
    var D: Date;
    procedure SetFromWorkDate(): Integer begin D := WorkDate(); exit(1); end;
    procedure JumpOnGlobal(): Integer begin if D = 0D then exit(2); exit(1); end;
}
table 50100 T { fields { field(1; K; Integer) { } field(2; D; Date) { } } keys { key(PK; K) { } } }";

/// Runs `routine` with a work date that carries the mark of `a`; the marks the run flagged.
fn marks_of(routine: &str, a: Assumption) -> (al_builtins::value::Value, Vec<Assumption>) {
    let mut b = al_testkit::Built::from_source(SRC);
    b.session.set_work_date(739_000);
    b.session.mark_login_values(HitBits::EMPTY.with(a));
    clear_hits();
    let r = b.run_in("C", routine);
    (r.unwrap_or(al_builtins::value::Value::Integer(-1)), take_hits())
}

#[test]
fn a_login_value_only_read_flags_nothing() {
    let a = Assumption::ALL[0];
    let (v, marks) = marks_of("ReadOnly", a);
    assert!(matches!(v, al_builtins::value::Value::Integer(1)));
    assert_eq!(marks, Vec::<Assumption>::new());
}

#[test]
fn a_login_value_that_decides_a_jump_flags_its_mark() {
    let a = Assumption::ALL[0];
    assert_eq!(marks_of("Jump", a).1, vec![a]);
    assert_eq!(marks_of("ForBound", a).1, vec![a]);
    assert_eq!(marks_of("Raises", a).1, vec![a]);
    // The mark travels into the callee's parameter, whose comparison decides the callee's exit jump.
    assert_eq!(marks_of("ThroughCall", a).1, vec![a]);
    // The row stores the marks of the values written into it; reading it back and jumping on it flags.
    assert_eq!(marks_of("ThroughRow", a).1, vec![a]);
}

/// `Insert` with a used result does not raise when the key exists: the record's marks pick the row it writes, so they
/// flag at the instruction (exec/reach/sinks.rs `picks_rows_to_write`; review round 1 of PR 10360, M1).
#[test]
fn a_marked_row_inserted_with_a_used_result_flags_at_the_insert() {
    let a = Assumption::ALL[0];
    assert_eq!(marks_of("RowOnly", a).1, vec![a]);
}

#[test]
fn a_marked_global_of_another_instance_flags_nothing() {
    let a = Assumption::ALL[0];
    let mut b = al_testkit::Built::from_source(SRC);
    b.session.set_work_date(739_000);
    b.session.mark_login_values(HitBits::EMPTY.with(a));
    clear_hits();
    // The first instance's global holds the marked work date; the second instance's global is its own, still 0D.
    assert!(matches!(
        b.run_in("G", "SetFromWorkDate"),
        Ok(al_builtins::value::Value::Integer(1))
    ));
    assert!(matches!(
        b.run_in("G", "JumpOnGlobal"),
        Ok(al_builtins::value::Value::Integer(2))
    ));
    assert_eq!(take_hits(), Vec::<Assumption>::new());
    // A later session's instance does not see the marks either.
    let mut later = al_testkit::Built::from_source(SRC);
    assert!(matches!(
        later.run_in("G", "JumpOnGlobal"),
        Ok(al_builtins::value::Value::Integer(2))
    ));
    assert_eq!(take_hits(), Vec::<Assumption>::new());
}

#[test]
fn a_jump_inside_a_value_scope_marks_the_scope_not_the_test() {
    let a = Assumption::ALL[0];
    let mut b = al_testkit::Built::from_source(SRC);
    b.session.set_work_date(739_000);
    b.session.mark_login_values(HitBits::EMPTY.with(a));
    clear_hits();
    // The single instance's global carries the marked work date into the scope.
    assert!(matches!(
        b.run_in("UsesS", "SetS"),
        Ok(al_builtins::value::Value::Integer(1))
    ));
    let (r, scope) = al_builtins::assumptions::value_scope(|| b.run_in("UsesS", "JumpS"));
    assert!(matches!(r, Ok(al_builtins::value::Value::Integer(1))));
    assert_eq!(take_hits(), Vec::<Assumption>::new());
    assert!(scope.has(a));
}

const STREAMS: &str = "codeunit 50110 St {
    procedure OutThenLength(): Integer var R: Record B temporary; O: OutStream; begin
        R.B.CreateOutStream(O); O.WriteText(Format(WorkDate())); if R.B.Length = 0 then exit(2); exit(1); end;
    procedure OutOnly(): Integer var R: Record B temporary; O: OutStream; N: Integer; begin
        R.B.CreateOutStream(O); O.WriteText(Format(WorkDate())); N := R.B.Length; exit(1); end;
    procedure InStreamRead(): Integer var R: Record B temporary; O: OutStream; I: InStream; T: Text; begin
        R.B.CreateOutStream(O); O.WriteText(Format(WorkDate()));
        R.B.CreateInStream(I); I.ReadText(T); if T = '' then exit(2); exit(1); end;
    procedure Copied(): Integer var R: Record B temporary; R2: Record B temporary; O: OutStream; I: InStream; O2: OutStream; begin
        R.B.CreateOutStream(O); O.WriteText(Format(WorkDate()));
        R.B.CreateInStream(I); R2.B.CreateOutStream(O2); CopyStream(O2, I);
        if R2.B.Length = 0 then exit(2); exit(1); end;
    procedure Assigned(): Integer var R: Record B temporary; R2: Record B temporary; O: OutStream; begin
        R.B.CreateOutStream(O); O.WriteText(Format(WorkDate())); R2.B := R.B;
        if R2.B.HasValue() then exit(1); exit(2); end;
    procedure ThroughRow(): Integer var R: Record B; R2: Record B; O: OutStream; begin
        R.K := 1; R.B.CreateOutStream(O); O.WriteText(Format(WorkDate())); R.Insert();
        R2.Get(1); R2.CalcFields(B); if R2.B.Length = 0 then exit(2); exit(1); end;
    procedure ThroughHolder(): Integer var H: Codeunit Holder; O: OutStream; begin
        H.CreateOutStream(O); O.WriteText(Format(WorkDate())); if H.Length() = 0 then exit(2); exit(1); end;
}
codeunit 50111 Holder {
    var R: Record B temporary;
    procedure CreateOutStream(var O: OutStream) begin R.B.CreateOutStream(O); end;
    procedure Length(): Integer begin exit(R.B.Length); end;
}
table 50110 B { fields { field(1; K; Integer) { } field(2; B; Blob) { } } keys { key(PK; K) { } } }";

/// Runs `routine` of codeunit `St` with a work date that carries the mark of `a`; the marks the run flagged.
fn stream_marks(routine: &str, a: Assumption) -> Vec<Assumption> {
    let mut b = al_testkit::Built::from_source(STREAMS);
    b.session.set_work_date(739_000);
    b.session.mark_login_values(HitBits::EMPTY.with(a));
    clear_hits();
    let r = b.run_in("St", routine);
    assert!(
        matches!(r, Ok(al_builtins::value::Value::Integer(1))),
        "{routine}: {r:?}"
    );
    take_hits()
}

#[test]
fn a_marked_value_written_through_a_stream_travels_with_the_blob() {
    let a = Assumption::ALL[0];
    // OutThenLength: the OutStream writes into the Blob behind it, so the Blob's content carries the mark. InStreamRead:
    // an InStream on that Blob reads it back. Copied: CopyStream writes what the InStream reads into the other Blob.
    // Assigned, ThroughRow: a Blob assignment and a database row keep the content's marks. ThroughHolder: the stream of
    // a Blob another codeunit's global record holds (the Temp Blob shape).
    let wrong: Vec<_> = [
        "OutThenLength",
        "InStreamRead",
        "Copied",
        "Assigned",
        "ThroughRow",
        "ThroughHolder",
    ]
    .into_iter()
    .map(|r| (r, stream_marks(r, a)))
    .filter(|(_, m)| *m != vec![a])
    .collect();
    assert!(wrong.is_empty(), "{wrong:?}");
}

#[test]
fn a_marked_blob_only_read_flags_nothing() {
    assert_eq!(stream_marks("OutOnly", Assumption::ALL[0]), Vec::<Assumption>::new());
}

/// Owner decision 2026-12-07 (exec/reach/tracked.rs): a value marked with install-user-login-other-company that reaches
/// a builtin off the list (`Randomize` sets the session's seed, where no mark follows it) refuses the run that read a row
/// the assumed install code wrote. A run that got the value another way is flagged with the id and runs on, and the
/// reason is kept for the tests after it (exec/reach/leak.rs; review round 1, H1). The mark of every other source
/// passes the builtin as before.
#[test]
fn an_install_user_login_value_at_a_builtin_whose_effects_are_not_followed_refuses_or_flags() {
    use al_builtins::assumptions::{HitSet, clear_install_rows_read, row_marks_reach};
    let run = |a: Assumption, read_install_row: bool| {
        let mut b = al_testkit::Built::from_source(SRC);
        b.session.set_work_date(739_000);
        b.session.mark_login_values(HitBits::EMPTY.with(a));
        clear_install_rows_read();
        if read_install_row {
            row_marks_reach(HitSet::of(HitBits::EMPTY.with(a)).installed());
        }
        clear_hits();
        b.run_in("C", "Seeds").map_err(|e| format!("{e:?}"))
    };
    let source = Assumption::InstallUserLoginOtherCompany;
    let text = "reaches the builtin `System.Randomize#1`, whose effects the assumption marks do not follow";
    let why = run(source, true).expect_err("refused");
    assert!(why.contains(text), "{why}");
    assert_eq!(al_vm::reach::take_leak(), None);
    assert!(matches!(run(source, false), Ok(al_builtins::value::Value::Integer(1))));
    assert_eq!(take_hits(), vec![source]);
    let leaked = al_vm::reach::take_leak().expect("the reason is kept");
    assert!(leaked.contains(text), "{leaked}");
    let other = Assumption::ALL
        .iter()
        .copied()
        .find(|&a| a != Assumption::InstallUserLoginOtherCompany)
        .expect("a second assumption");
    assert!(matches!(run(other, true), Ok(al_builtins::value::Value::Integer(1))));
    assert_eq!(al_vm::reach::take_leak(), None);
    clear_install_rows_read();
}
