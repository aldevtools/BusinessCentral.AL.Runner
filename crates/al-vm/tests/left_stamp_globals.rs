//! Which globals of a SingleInstance codeunit `Session::left_stamp` counts as changed, for the codeunit, report,
//! RecordRef, TestPage and array globals of codeunit Memo. An integration test: a TestPage value holds the page state of
//! the one `al_vm` that registered it, and a unit test of the crate links a second `al_vm` through `al-testkit`.

use al_testkit::Built;

const MEMO: &str = r#"
codeunit 50100 Store
{
    var
        Name: Text;
        Inner: Codeunit Inner;

    procedure Get(): Text
    begin
        exit(Name);
    end;

    procedure Set()
    begin
        Name := 'x';
    end;

    procedure GetInner(): Integer
    begin
        exit(Inner.Get());
    end;
}

codeunit 50101 Inner
{
    var
        N: Integer;

    procedure Get(): Integer
    begin
        exit(N);
    end;
}

report 50103 Rep
{
    ProcessingOnly = true;

    var
        N: Integer;

    procedure Get(): Integer
    begin
        exit(N);
    end;
}

table 50106 Row
{
    fields { field(1; Id; Integer) { } }
}

page 50105 Pg
{
    SourceTable = Row;

    procedure Hello()
    begin
    end;
}

codeunit 50102 Memo
{
    SingleInstance = true;

    var
        Storage: Codeunit Store;
        R: Report Rep;
        Alias: Codeunit Store;
        Ref: RecordRef;
        RefAlias: RecordRef;
        Tp: TestPage Pg;
        TpAlias: TestPage Pg;
        Refs: array[2] of RecordRef;
        Pv: Page Pg;
        PvAlias: Page Pg;

    procedure Touch()
    begin
    end;

    procedure Read()
    begin
        Storage.Get();
    end;

    procedure ReadInner()
    begin
        Storage.GetInner();
    end;

    procedure Write()
    begin
        Storage.Set();
    end;

    procedure ReadReport()
    begin
        R.Get();
    end;

    procedure ShareRead()
    begin
        Alias := Storage;
        Storage.Get();
    end;

    procedure ShareRef()
    begin
        RefAlias := Ref;
    end;

    procedure OpenPage()
    begin
        Tp.OpenView();
        Tp.Close();
    end;

    procedure SharePage()
    begin
        TpAlias := Tp;
    end;

    procedure CallPageVar()
    begin
        Pv.Hello();
    end;

    procedure LookupPageVar()
    begin
        Pv.LookupMode(true);
    end;

    procedure ViewPageVar()
    var
        Row: Record Row;
    begin
        Pv.SetTableView(Row);
    end;

    procedure SharePageVar()
    begin
        PvAlias := Pv;
    end;
}

codeunit 50104 Driver
{
    procedure Touch() var M: Codeunit Memo; begin M.Touch(); end;
    procedure Read() var M: Codeunit Memo; begin M.Read(); end;
    procedure ReadInner() var M: Codeunit Memo; begin M.ReadInner(); end;
    procedure Write() var M: Codeunit Memo; begin M.Write(); end;
    procedure ReadReport() var M: Codeunit Memo; begin M.ReadReport(); end;
    procedure ShareRead() var M: Codeunit Memo; begin M.ShareRead(); end;
    procedure ShareRef() var M: Codeunit Memo; begin M.ShareRef(); end;
    procedure OpenPage() var M: Codeunit Memo; begin M.OpenPage(); end;
    procedure SharePage() var M: Codeunit Memo; begin M.SharePage(); end;
    procedure CallPageVar() var M: Codeunit Memo; begin M.CallPageVar(); end;
    procedure LookupPageVar() var M: Codeunit Memo; begin M.LookupPageVar(); end;
    procedure ViewPageVar() var M: Codeunit Memo; begin M.ViewPageVar(); end;
    procedure SharePageVar() var M: Codeunit Memo; begin M.SharePageVar(); end;
}
"#;

/// The globals of codeunit Memo that changed between its first use (`Touch`) and a call of `routine`, on an instance
/// made before (`made`) or by the call itself. Driver calls Memo through a variable, so the call reaches the session's
/// single instance.
fn memo_change(routine: &str, made: bool) -> std::collections::BTreeSet<usize> {
    memo_left(routine, made).0
}

/// [`memo_change`], with the number of codeunits that counted unchanged only through their declared form and whether
/// nothing changed.
fn memo_left(routine: &str, made: bool) -> (std::collections::BTreeSet<usize>, usize, bool) {
    memo_left_in(routine, made, false)
}

/// [`memo_left`]; `watched`: in a session that notes the use of SingleInstance globals, as `al-runner test` does.
fn memo_left_in(routine: &str, made: bool, watched: bool) -> (std::collections::BTreeSet<usize>, usize, bool) {
    let mut b = Built::from_source(MEMO);
    if watched {
        b.session.track_single_instances();
    }
    if made {
        b.run_in("Driver", "Touch").unwrap();
    }
    let before = b.session.left_stamp();
    b.run_in("Driver", routine).unwrap();
    let change = before.changed(&b.session.left_stamp());
    let (form, empty) = (change.declared_form.len(), change.is_empty());
    (change.singles.into_values().next().unwrap_or_default(), form, empty)
}

// A codeunit global that counts unchanged only through its declared form is named, for the caller to mark its reads
// with assumption clear-shared-codeunit; one that changed, or a report's, is not.
#[test]
fn a_codeunit_global_counted_through_its_declared_form_is_named() {
    for made in [true, false] {
        assert_eq!(memo_left("Read", made).1, 1, "made before: {made}");
        assert!(memo_left("Read", made).2, "made before: {made}");
        assert_eq!(memo_left("Write", made).1, 0, "made before: {made}");
        assert_eq!(memo_left("ReadReport", made).1, 0, "made before: {made}");
    }
}

// al-runner issue 8912: the first call on a codeunit variable makes its instance; while every global of it holds its
// declared value, nothing AL code reads differs, so it is no change, for a new single instance and a known one alike.
#[test]
fn a_codeunit_global_first_used_with_its_declared_globals_is_no_change() {
    for made in [true, false] {
        assert!(memo_change("Read", made).is_empty(), "made before: {made}");
        assert!(memo_change("ReadInner", made).is_empty(), "made before: {made}");
    }
}

// A report variable's first call runs OnInitReport (corpus:"PA Report Contracts"/ReportVariable_RunTwice_GlobalsReset),
// so its first use stays a change.
#[test]
fn a_report_global_first_used_is_a_change() {
    for made in [true, false] {
        assert_eq!(memo_change("ReadReport", made), [1].into(), "made before: {made}");
    }
}

// A codeunit global made by its first call whose instance a second global holds is a change: a write through either
// shows in the other, which two fresh variables do not do.
#[test]
fn a_codeunit_global_made_by_a_call_and_shared_is_a_change() {
    for made in [true, false] {
        assert!(memo_change("ShareRead", made).contains(&0), "made before: {made}");
    }
}

// A RecordRef the SingleInstance codeunit holds directly and never opened holds what a fresh one holds: every member reads
// as on one never opened (corpus:"LT UH Unopened RecordRef"/Untouched_Number), so it is no change, with no
// mark. One another RecordRef variable holds is a change.
#[test]
fn a_never_opened_record_ref_global_is_no_change_unless_shared() {
    for made in [true, false] {
        assert_eq!(
            memo_left("Touch", made),
            (Default::default(), 0, true),
            "made before: {made}"
        );
        assert!(memo_change("ShareRef", made).contains(&3), "made before: {made}");
    }
}

// A TestPage the SingleInstance codeunit holds and never opened is what the variable was declared as: no change
// (at corpus ae228e042, CrmTableTriggers.al:126-139 runs beside the `TestPage` global of FailedInsertDatabaseHookEffects.al:98).
// One that was opened, or that a second variable holds, is a change.
#[test]
fn a_never_opened_test_page_global_is_no_change_unless_opened_or_shared() {
    for made in [true, false] {
        assert!(memo_change("Touch", made).is_empty(), "made before: {made}");
        assert!(memo_change("OpenPage", made).contains(&5), "made before: {made}");
        assert!(memo_change("SharePage", made).contains(&6), "made before: {made}");
    }
}

// A `Page` variable holds the same value as a `TestPage` one (al-builtins `value.rs`): one no call has touched is what was
// declared (at corpus ae228e042, CrmTableTriggers.al:126-139 measures it beside a `TestPage` global). A procedure call, a
// setting, a table view or a second holder is a change.
#[test]
fn an_untouched_page_variable_global_is_no_change_until_a_call_or_a_second_holder() {
    for watched in [false, true] {
        for made in [true, false] {
            let changed = |routine| memo_left_in(routine, made, watched).0;
            let touch = changed("Touch");
            assert!(
                !touch.contains(&8) && !touch.contains(&9),
                "made {made}, watched {watched}"
            );
            for routine in ["CallPageVar", "LookupPageVar", "ViewPageVar", "SharePageVar"] {
                assert!(
                    changed(routine).contains(&8),
                    "{routine}: made {made}, watched {watched}"
                );
            }
        }
    }
}

// The runner's own note of a watched global's start value is no holder of it.
#[test]
fn a_watched_never_opened_test_page_global_is_no_change_unless_shared() {
    for made in [true, false] {
        assert!(!memo_left_in("Touch", made, true).0.contains(&5), "made before: {made}");
        assert!(
            memo_left_in("SharePage", made, true).0.contains(&6),
            "made before: {made}"
        );
        assert!(
            memo_left_in("OpenPage", made, true).0.contains(&5),
            "made before: {made}"
        );
    }
}

#[test]
fn a_watched_never_opened_record_ref_global_is_no_change_unless_shared() {
    for made in [true, false] {
        assert!(!memo_left_in("Touch", made, true).0.contains(&3), "made before: {made}");
        assert!(
            memo_left_in("ShareRef", made, true).0.contains(&3),
            "made before: {made}"
        );
    }
}

#[test]
fn a_watched_untouched_array_global_is_no_change() {
    for made in [true, false] {
        assert!(!memo_left_in("Touch", made, true).0.contains(&7), "made before: {made}");
    }
}

#[test]
fn a_codeunit_global_whose_global_was_set_is_a_change() {
    for made in [true, false] {
        assert_eq!(memo_change("Write", made), [0].into(), "made before: {made}");
    }
}
