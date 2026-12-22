//! The recorder of record events (`CaptureConfig::events`, al-runner issue 10894) only looks. What it records:
//! al-testrun `tests/suite/capture_record_events.rs`.

use al_testkit::Built;

const SRC: &str = r#"
table 50970 "RE Row"
{
    fields { field(1; Id; Integer) { } field(2; V; Integer) { } }
    keys { key(PK; Id) { } }
}
codeunit 50971 "RE C"
{
    procedure Writes()
    var
        R: Record "RE Row";
        T: Record "RE Row" temporary;
    begin
        R.Id := 1;
        R.Insert();
        R.V := 2;
        R.Modify();
        R.Rename(2);
        R.Delete();
        R.Insert();
        R.ModifyAll(V, 3);
        R.DeleteAll();
        T.Insert();
        T.V := 1;
        T.Modify();
        T.Delete();
    end;

    procedure Ends()
    var
        R: Record "RE Row";
    begin
        R.Id := 10;
        R.Insert();
        Commit();
        R.Id := 11;
        R.Insert();
        asserterror Error('undone');
    end;

    procedure Reads()
    var
        R: Record "RE Row";
    begin
        R.Id := 1;
        R.Insert();
        R.Get(1);
        if R.Get(2) then;
        R.FindSet();
        R.Next();
    end;
}
"#;

/// The SQL counters AL reads compare `al_data::memory::store_ops`, so the recorder's own reads are none of them.
#[test]
fn recording_counts_no_operation_of_the_store() {
    let ops = |events: bool| {
        let mut b = Built::from_source(SRC);
        b.session.enable_capture(al_vm::CaptureConfig {
            values: !events,
            loops: false,
            events,
        });
        let before = al_data::memory::store_ops();
        b.run_in("RE C", "Writes").unwrap();
        let done = al_data::memory::store_ops() - before;
        (done, b.session.take_record_events().map_or(0, |e| e.writes.len()))
    };
    let (without, with) = (ops(false), ops(true));
    assert_eq!((without.1, with.1), (0, 10));
    assert_eq!(without.0, with.0);
}

/// What a test reached of the tables (`Session::data_access`) and the watch the runner keeps on them compare between tests, so
/// the rows the recorder reads before a write are no access either (review of pull request 10895, MED 1).
#[test]
fn recording_reaches_no_table() {
    let reached = |events: bool| {
        let mut b = Built::from_source(SRC);
        b.session.enable_capture(al_vm::CaptureConfig {
            values: !events,
            loops: false,
            events,
        });
        b.session.store_mut().watch([50970].into());
        b.run_in("RE C", "Writes").unwrap();
        let store = b.session.store_mut();
        let watched = (store.watch_hits(), store.watch_reads(), store.writes());
        (b.session.data_access(), watched)
    };
    assert_eq!(reached(false), reached(true));
}

/// The transaction ends (ADR-030 amendment 2026-12-19, al-runner issue 10894 part 3) are taken in `Session::note_tx_end`,
/// which also notes what the test reached (`note_tx_point` reads `data_access`): the hook reads nothing of the store, so the
/// counts and the access are the same with and without events. The commit and the asserterror rollback are the two ends
/// (corpus pin: al-language/errors/TestAssertErrorRollback.al:72).
#[test]
fn recording_transaction_ends_reaches_no_table() {
    let reached = |events: bool| {
        let mut b = Built::from_source(SRC);
        b.session.enable_capture(al_vm::CaptureConfig {
            values: !events,
            loops: false,
            events,
        });
        b.session.store_mut().watch([50970].into());
        let before = al_data::memory::store_ops();
        b.run_in("RE C", "Ends").unwrap();
        let done = al_data::memory::store_ops() - before;
        let ends = b.session.take_record_events().map_or(0, |e| e.ends.len());
        let store = b.session.store_mut();
        let watched = (store.watch_hits(), store.watch_reads(), store.writes());
        (done, b.session.data_access(), watched, ends)
    };
    let (without, with) = (reached(false), reached(true));
    assert_eq!((without.3, with.3), (0, 2));
    assert_eq!((without.0, without.1, without.2), (with.0, with.1, with.2));
}

/// The loads (ADR-030 amendment 2026-12-22, al-runner issue 10894 part 2) read the record variable only: the counts of the
/// store and what was reached are the same with and without events.
#[test]
fn recording_loads_reads_nothing_of_the_store() {
    let reached = |events: bool| {
        let mut b = Built::from_source(SRC);
        b.session.enable_capture(al_vm::CaptureConfig {
            values: !events,
            loops: false,
            events,
        });
        b.session.store_mut().watch([50970].into());
        let before = al_data::memory::store_ops();
        b.run_in("RE C", "Reads").unwrap();
        let done = al_data::memory::store_ops() - before;
        let loads = b.session.take_record_events().map_or(0, |e| e.loads.len());
        let store = b.session.store_mut();
        let watched = (store.watch_hits(), store.watch_reads(), store.writes());
        (done, b.session.data_access(), watched, loads)
    };
    let (without, with) = (reached(false), reached(true));
    assert_eq!((without.3, with.3), (0, 4));
    assert_eq!((without.0, without.1, without.2), (with.0, with.1, with.2));
}
