//! Loads in the record events (`CaptureConfig::events`, ADR-030 amendment 2026-12-22, al-runner issue 10894 part 2): one event
//! per `Get`, `Find`, `FindFirst`, `FindLast`, `FindSet`, `Next` and `GetBySystemId` of AL code, on a Record or a RecordRef.
//! Tooling output (ADR-009), so no corpus test pins the events; what each call loads is what the runtime does.

use super::capture_transaction_ends::{ALL, events_of, line_in, run_capturing, run_on_run, sender};
use super::permission_writes::run_main;
use al_testrun::Outcome;
use al_testrun::runtime::{RunOptions, TestResult};
use al_vm::{LoadEvent, MAX_RECORD_EVENTS, Rendered};

fn value(v: &Rendered) -> String {
    match v {
        Rendered::Int(i) => i.to_string(),
        Rendered::Text(t) => t.clone(),
        other => format!("{other:?}"),
    }
}

/// `found Box[2] as B`, `miss Box`; ` temporary` for a temporary record.
fn load_line(l: &LoadEvent) -> String {
    let mut s = format!("{} {}", if l.found { "found" } else { "miss" }, l.table_name);
    if !l.key.is_empty() {
        let key: Vec<String> = l.key.iter().map(|k| value(&k.value)).collect();
        s += &format!("[{}]", key.join(","));
    }
    if let Some(v) = &l.variable {
        s += &format!(" as {v}");
    }
    if l.temporary {
        s += " temporary";
    }
    s
}

fn loads(r: &TestResult) -> Vec<String> {
    events_of(r).loads.iter().map(load_line).collect()
}

/// The loads of the `OnRun` whose variables are `vars` and whose statements are `body`, after the rows 1 and 2 were inserted
/// through `B`.
fn loads_of(vars: &str, body: &str) -> Vec<String> {
    let setup = "        B.Id := 1;\n        B.Insert();\n        B.Id := 2;\n        B.Insert();\n";
    let r = run_on_run(&sender(&format!("B: Record Box; {vars}"), &format!("{setup}{body}")));
    assert_eq!(r.outcome, Outcome::Pass, "{r:?}");
    loads(&r)
}

#[test]
fn a_get_that_finds_and_one_that_does_not_have_the_key() {
    let got = loads_of(
        "",
        "        B.Get(1);\n        if B.Get(9) then;\n        asserterror B.Get(8);",
    );
    assert_eq!(got, ["found Box[1] as B", "miss Box[9] as B", "miss Box[8] as B"]);
}

/// A `Get` of a RecordId asks for the RecordId's key values; too many values name no key.
#[test]
fn a_missed_get_of_a_record_id_has_its_key_and_too_many_values_have_none() {
    let got = loads_of(
        "Id: RecordId;",
        "        B.Get(2);\n        Id := B.RecordId;\n        B.Delete();\n        if B.Get(Id) then;\n\
         \x20       asserterror B.Get(1, 2);",
    );
    assert_eq!(got, ["found Box[2] as B", "miss Box[2] as B", "miss Box as B"]);
}

#[test]
fn each_find_reports_a_hit_and_a_miss() {
    let got = loads_of(
        "",
        "        B.Find('-');\n        B.Find('+');\n        B.FindFirst();\n        B.FindLast();\n        B.FindSet();\n\
         \x20       B.SetRange(Id, 9);\n        if B.Find('-') then;\n        if B.FindFirst() then;\n\
         \x20       if B.FindLast() then;\n        if B.FindSet() then;\n        asserterror B.FindFirst();",
    );
    assert_eq!(
        got,
        [
            "found Box[1] as B",
            "found Box[2] as B",
            "found Box[1] as B",
            "found Box[2] as B",
            "found Box[1] as B",
            "miss Box as B",
            "miss Box as B",
            "miss Box as B",
            "miss Box as B",
            "miss Box as B",
        ]
    );
}

/// The `Next` that answers 0 is a load that found nothing; the loop's events carry their iteration.
#[test]
fn next_reports_each_step_and_the_end_of_the_set() {
    let objects = sender(
        "B: Record Box; N: Integer;",
        "        B.Id := 1;\n        B.Insert();\n        B.Id := 2;\n        B.Insert();\n\
         \x20       B.FindSet();\n        repeat\n            N += 1;\n        until B.Next() = 0;\n\
         \x20       B.Next(-1);\n        B.Next(5);",
    );
    // Loop tracking is on: the loads of a loop carry it.
    let opts = RunOptions {
        capture: ALL,
        ..RunOptions::default()
    };
    let r = run_capturing(&objects, true, opts).remove(0);
    assert_eq!(r.outcome, Outcome::Pass, "{r:?}");
    assert_eq!(
        loads(&r),
        [
            "found Box[1] as B",
            "found Box[2] as B",
            "miss Box as B",
            "found Box[1] as B",
            "found Box[2] as B",
        ]
    );
    let c = r.captured.as_ref().unwrap();
    let e = events_of(&r);
    let line = |l: &LoadEvent| c.locations[&l.statement.unwrap()].line;
    // A statement has one position id: a call in an `until` condition is placed at the `repeat`.
    assert_eq!(line(&e.loads[1]), line_in(&objects, "repeat"));
    assert_eq!(e.loads[0].scope.as_deref(), Some("OnRun"));
    assert_eq!(e.loads[0].iteration, None);
    assert_eq!(
        (e.loads[1].iteration, e.loads[2].iteration),
        (Some(1), Some(2)),
        "{:?}",
        e.loads
    );
    assert_eq!(e.loads[1].loop_id, e.loads[2].loop_id);
}

#[test]
fn get_by_system_id_has_the_primary_key_when_it_finds_and_none_when_not() {
    let got = loads_of(
        "G: Guid;",
        "        B.Get(2);\n        G := B.SystemId;\n        B.GetBySystemId(G);\n        Clear(G);\n\
         \x20       if B.GetBySystemId(G) then;",
    );
    assert_eq!(got, ["found Box[2] as B", "found Box[2] as B", "miss Box as B"]);
}

#[test]
fn a_temporary_record_is_marked() {
    let got = loads_of(
        "T: Record Box temporary;",
        "        T.Id := 5;\n        T.Insert();\n        T.Get(5);\n        if T.Get(6) then;",
    );
    assert_eq!(got, ["found Box[5] as T temporary", "miss Box[6] as T temporary"]);
}

/// A RecordRef loads as a Record does; it names no variable, as for a write.
#[test]
fn a_record_ref_load_is_an_event() {
    let got = loads_of(
        "R: RecordRef; Id: RecordId; G: Guid;",
        "        R.Open(Database::Box);\n        R.FindSet();\n        Id := R.RecordId;\n        R.Next();\n\
         \x20       R.Next();\n        R.Get(Id);\n        G := R.Field(2000000000).Value;\n        R.GetBySystemId(G);\n\
         \x20       R.Close();\n        R.Get(Id);",
    );
    assert_eq!(
        got,
        [
            "found Box[1]",
            "found Box[2]",
            "miss Box",
            "found Box[1]",
            "found Box[1]",
            "found Box[1]",
        ]
    );
}

/// A statement with a call on a Record and one on a RecordRef names no variable: the event of the RecordRef's row must not
/// carry the Record's name (review of pull request 11112).
#[test]
fn a_record_and_a_record_ref_call_in_one_statement_name_no_variable() {
    let got = loads_of(
        "R: RecordRef; N: Integer;",
        "        R.Open(Database::Box);\n        if B.Get(2) and R.FindFirst() then;\n\
         \x20       repeat\n            N += 1;\n        until (R.Next() = 0) or B.Get(1);",
    );
    assert_eq!(got, ["found Box[2]", "found Box[1]", "found Box[2]", "found Box[1]"]);
}

#[test]
fn a_write_of_a_record_and_of_a_record_ref_in_one_statement_names_no_variable() {
    let r = run_on_run(&sender(
        "B: Record Box; R: RecordRef;",
        "        B.Id := 1;\n        B.Insert();\n        B.Id := 2;\n        B.Insert();\n        R.Open(Database::Box);\n\
         \x20       R.FindLast();\n        B.Get(1);\n        if B.Delete() and R.Delete() then;",
    ));
    assert_eq!(r.outcome, Outcome::Pass, "{r:?}");
    let got: Vec<_> = events_of(&r).writes.iter().map(|w| w.variable.clone()).collect();
    assert_eq!(got, [Some("B".to_string()), Some("B".to_string()), None, None]);
}

/// A `GetBySystemId` the permissions deny raised an error: one event with no row, on a Record as on a RecordRef.
#[test]
fn a_denied_get_by_system_id_is_an_event_on_both_forms() {
    let main = r#"
table 50201 Sealed { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
table 50202 Open { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
permissionset 50201 "Only Open" { Assignable = true; Permissions = tabledata Open = R; }
codeunit 50201 "Denied Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    procedure Denied()
    var
        S: Record Sealed;
        R: RecordRef;
        Mock: Codeunit "Permissions Mock";
        G: Guid;
    begin
        S.Id := 1;
        S.Insert();
        // Each `asserterror` rolls back what is not committed.
        Commit();
        G := S.SystemId;
        R.Open(Database::Sealed);
        Mock.Start();
        Mock.ClearAssignments();
        Mock.Set('Only Open');
        asserterror S.GetBySystemId(G);
        if not GetLastErrorText().Contains('TableData 50201 Sealed Read') then
            Error('Record: %1', GetLastErrorText());
        ClearLastError();
        asserterror R.GetBySystemId(G);
        if not GetLastErrorText().Contains('TableData 50201 Sealed Read') then
            Error('RecordRef: %1', GetLastErrorText());
        Mock.Stop();
    end;
}
"#;
    let opts = RunOptions {
        capture: ALL,
        ..RunOptions::default()
    };
    let rt = run_main(main, &opts);
    let r = &rt.results()[0];
    assert_eq!(r.outcome, Outcome::Pass, "{r:?}");
    let got: Vec<String> = loads(r).into_iter().filter(|l| l.contains("Sealed")).collect();
    assert_eq!(got, ["miss Sealed as S", "miss Sealed"]);
}

/// Loads are in the one count with the writes and the transaction ends.
#[test]
fn loads_writes_and_transaction_ends_share_one_order() {
    let r = run_on_run(&sender(
        "B: Record Box;",
        "        B.Id := 1;\n        B.Insert();\n        B.Get(1);\n        Commit();\n        B.Note := 'x';\n\
         \x20       B.Modify();\n        asserterror Error('undone');\n        B.Get(1);",
    ));
    assert_eq!(r.outcome, Outcome::Pass, "{r:?}");
    let e = events_of(&r);
    let writes: Vec<u32> = e.writes.iter().map(|w| w.seq).collect();
    let loaded: Vec<u32> = e.loads.iter().map(|l| l.seq).collect();
    let ends: Vec<u32> = e.ends.iter().map(|t| t.seq).collect();
    assert_eq!((writes, loaded, ends), (vec![0, 3], vec![1, 5], vec![2, 4]));
    assert_eq!(e.ends[1].undone, [3]);
}

/// The loads have a bound and a flag of their own: a read loop past it leaves every write in the list, those after it too.
/// A dropped load still uses up its `seq`.
#[test]
fn loads_past_their_bound_are_dropped_and_no_write_is() {
    let body = format!(
        "        B.Id := 1;\n        B.Insert();\n        for i := 1 to {MAX_RECORD_EVENTS} + 1 do\n            B.Get(1);\n\
         \x20       B.Delete();\n        Commit();"
    );
    let r = run_on_run(&sender("B: Record Box; i: Integer;", &body));
    assert_eq!(r.outcome, Outcome::Pass, "{r:?}");
    let e = events_of(&r);
    assert_eq!((e.truncated, e.loads_truncated, e.ends_truncated), (false, true, false));
    assert_eq!((e.writes.len(), e.loads.len()), (2, MAX_RECORD_EVENTS));
    assert_eq!(e.writes[1].seq, MAX_RECORD_EVENTS as u32 + 2);
    assert_eq!(e.ends[0].seq, MAX_RECORD_EVENTS as u32 + 3);
}
