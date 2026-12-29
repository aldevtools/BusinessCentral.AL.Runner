//! The copy a Validate in the table's own OnDelete of a `DeleteAll(true)` row gets is pinned by the corpus
//! (table-objects/extensions/xrec-insert-delete/XRecOwnValidateTests.al `T0_DeleteAll_Range` :783), so reading it marks
//! no assumption; after a record method on Rec those cells do not run (here `Get`, which corpus PR 1912 alone measures),
//! the copy is read under `xrec-copy-at-call` again, also when that method runs after the copy was given
//! (records/write_call_xrec.rs `WriteCall::validate_copy_pinned`, `WriteCall::leave_cells`).

use al_builtins::assumptions::{Assumption, take_hits};

const SRC: &str = r#"
table 69980 "PIN Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Note; Text[30]) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var Log: Codeunit "PIN Log";
            begin
                if Mode = 2 then
                    Get(Id);
                Log.Add(xRec.Note + ' ' + xRec.GetFilters());
                if Mode = 15 then
                    xRec.Note := 'W';
                if Mode = 16 then
                    xRec.SetFilter(Id, '2');
            end;
        }
        field(4; Mode; Integer) { }
    }
    keys { key(PK; Id) { } key(ByNote; Note) { } }
    trigger OnDelete()
    begin
        Note := 'TRIG';
        if Mode = 1 then
            Get(Id);
        if Mode = 4 then
            SetRange(Id, Id);
        if Mode = 5 then
            xRec.Note := 'W';
        if Mode = 10 then
            SetRange(Id, 1, 9);
        if Mode = 11 then
            SetFilter(Id, '<>9');
        if Mode = 12 then
            SetFilter(Id, '1..9');
        if Mode = 7 then
            WriteXRec();
        if Mode = 8 then
            Rec.WriteXRecOnRec();
        if Mode = 17 then
            Id := 5;
        Validate(Aux, 9);
    end;
    procedure WriteXRecOnRec()
    begin
        xRec.Note := 'W';
    end;
    procedure WriteXRec()
    begin
        xRec.Note := 'W';
    end;
}
tableextension 69984 "PIN Ext" extends "PIN Row"
{
    fields { field(69984; Extra; Integer) { } }
}
table 69985 "PIN Two"
{
    fields
    {
        field(1; A; Integer) { }
        field(2; B; Integer) { }
        field(3; Aux; Integer)
        {
            trigger OnValidate()
            var Log: Codeunit "PIN Log";
            begin
                Log.Add(xRec.GetFilters());
            end;
        }
        field(4; Mode; Integer) { }
    }
    keys { key(PK; A, B) { } }
    trigger OnDelete()
    begin
        if Mode = 1 then
            SetFilter(A, '1..9');
        if (Mode = 2) or (Mode = 3) then
            SetRange(B, B);
        Validate(Aux, 9);
    end;
}
codeunit 69981 "PIN Log"
{
    SingleInstance = true;
    var Seen: Text;
    procedure Add(T: Text) begin Seen += T + ';'; end;
    procedure Take(): Text var T: Text; begin T := Seen; Seen := ''; exit(T); end;
}
codeunit 69983 "PIN Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"PIN Row", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure S(var Rec: Record "PIN Row")
    begin
        if Rec.Mode = 4 then begin
            Rec.Note := 'SUB';
            Rec.Aux := 1;
        end;
    end;
}
codeunit 69982 C
{
    Subtype = Test;
    procedure Rows(Mode: Integer)
    var R: Record "PIN Row"; Log: Codeunit "PIN Log"; i: Integer;
    begin
        for i := 1 to 2 do begin R.Id := i; R.Note := 'ROW' + Format(i); R.Mode := Mode; R.Insert(false); end;
        R.SetRange(Id, 1, 2);
        Log.Take();
        R.DeleteAll(true);
        Error(Log.Take());
    end;
    procedure Marked()
    var R: Record "PIN Row"; Log: Codeunit "PIN Log";
    begin
        R.Id := 1; R.Note := 'ROW1'; R.Insert(false);
        R.Mark(true);
        R.MarkedOnly(true);
        Log.Take();
        R.DeleteAll(true);
        Error(Log.Take());
    end;
    procedure Sorted()
    var R: Record "PIN Row"; Log: Codeunit "PIN Log";
    begin
        R.Id := 1; R.Note := 'ROW1'; R.Insert(false);
        R.SetCurrentKey(Note);
        Log.Take();
        R.DeleteAll(true);
        Error(Log.Take());
    end;
    procedure Filtered(Which: Integer)
    var R: Record "PIN Row"; Log: Codeunit "PIN Log";
    begin
        R.Id := 1; R.Note := 'ROW1'; R.Aux := 2; R.Insert(false);
        if Which = 1 then R.SetRange(Aux, 0, 100);
        if Which = 2 then R.SetFilter(Aux, '2|3');
        if Which = 3 then begin R.SetRange(Id, 1, 2); R.SetRange(Aux, 2); end;
        if Which = 4 then R.SetRange(Aux, 2);
        Log.Take();
        R.DeleteAll(true);
        Error(Log.Take());
    end;
    procedure ActAfterAlternatives()
    var R: Record "PIN Row"; Log: Codeunit "PIN Log"; i: Integer;
    begin
        for i := 1 to 2 do begin R.Id := i; R.Mode := 12; R.Insert(false); end;
        R.SetFilter(Id, '1|2');
        Log.Take();
        R.DeleteAll(true);
        Error(Log.Take());
    end;
    [Test] procedure OwnViewUnderAlternatives() begin ActAfterAlternatives(); end;
    procedure Two(Field: Integer)
    var R: Record "PIN Two"; Log: Codeunit "PIN Log";
    begin
        R.A := 1; R.B := 2; R.Insert(false);
        if Field = 1 then R.SetRange(A, 1);
        if Field = 2 then R.SetRange(B, 2);
        Log.Take();
        R.DeleteAll(true);
        Error(Log.Take());
    end;
    procedure TwoAct(Mode: Integer)
    var R: Record "PIN Two"; Log: Codeunit "PIN Log"; i: Integer;
    begin
        for i := 1 to 2 do begin R.A := 1; R.B := i; R.Mode := Mode; R.Insert(false); end;
        if (Mode = 1) or (Mode = 2) then R.SetRange(A, 1);
        Log.Take();
        R.DeleteAll(true);
        Error(Log.Take());
    end;
    [Test] procedure ActOnTheCallersKeyField() begin TwoAct(1); end;
    [Test] procedure ActOnTheOtherKeyField() begin TwoAct(2); end;
    [Test] procedure ActWithNoCallerFilterOnALongerKey() begin TwoAct(3); end;
    [Test] procedure NoActOnALongerKey() begin TwoAct(0); end;
    [Test] procedure KeyFieldWrittenBeforeTheValidate() begin Rows(17); end;
    procedure Temp(Ranged: Boolean)
    var R: Record "PIN Row" temporary; Log: Codeunit "PIN Log"; i: Integer;
    begin
        for i := 1 to 2 do begin R.Id := i; R.Insert(false); end;
        if Ranged then R.SetRange(Id, 1, 2);
        Log.Take();
        R.DeleteAll(true);
        Error(Log.Take());
    end;
    procedure Unfiltered()
    var R: Record "PIN Row"; Log: Codeunit "PIN Log";
    begin
        R.Id := 1; R.Insert(false);
        Log.Take();
        R.DeleteAll(true);
        Error(Log.Take());
    end;
    [Test] procedure TemporaryUnfiltered() begin Temp(false); end;
    [Test] procedure TemporaryRanged() begin Temp(true); end;
    [Test] procedure UnfilteredRows() begin Unfiltered(); end;
    procedure Isolated()
    var R: Record "PIN Row"; Log: Codeunit "PIN Log";
    begin
        R.Id := 1; R.Note := 'ROW1'; R.Insert(false);
        R.ReadIsolation := IsolationLevel::UpdLock;
        Log.Take();
        R.DeleteAll(true);
        Error(Log.Take());
    end;
    [Test] procedure LaterKeyField() begin Two(2); end;
    [Test] procedure FirstKeyField() begin Two(1); end;
    [Test] procedure IsolatedRows() begin Isolated(); end;
    [Test] procedure XRecWrittenThroughRec() begin Rows(8); end;
    [Test] procedure XRecWrittenInProcedure() begin Rows(7); end;
    [Test] procedure TwoEndedRangeOffKey() begin Filtered(1); end;
    [Test] procedure AlternativesOffKey() begin Filtered(2); end;
    [Test] procedure TwoFilters() begin Filtered(3); end;
    [Test] procedure OneValueOffKey() begin Filtered(4); end;
    [Test] procedure OwnTwoValueSetRange() begin Rows(10); end;
    [Test] procedure OwnUnequalSetFilter() begin Rows(11); end;
    [Test] procedure OwnRangeSetFilter() begin Rows(12); end;
    [Test] procedure XRecWrittenInOnValidate() begin Rows(15); end;
    [Test] procedure XRecFilteredInOnValidate() begin Rows(16); end;
    [Test] procedure Plain() begin Rows(0); end;
    [Test] procedure SubscriberWritesTwo() begin Rows(4); end;
    [Test] procedure XRecWritten() begin Rows(5); end;
    [Test] procedure MarkedRows() begin Marked(); end;
    [Test] procedure SortedRows() begin Sorted(); end;
    [Test] procedure GetBefore() begin Rows(1); end;
    [Test] procedure GetAfter() begin Rows(2); end;
}
"#;

/// The log the test's rows wrote, and whether reading it marked `xrec-copy-at-call`.
fn run(test: &str) -> (String, bool) {
    run_src(SRC, test)
}

fn run_src(src: &str, test: &str) -> (String, bool) {
    take_hits();
    let seen = al_testkit::error_message(al_testkit::run_in(src, "C", test));
    (seen, take_hits().contains(&Assumption::XrecCopyAtCall))
}

fn without_subscriber() -> String {
    let src = SRC.replace(
        "[EventSubscriber(ObjectType::Table, Database::\"PIN Row\", 'OnBeforeDeleteEvent', '', false, false)]",
        "",
    );
    assert_ne!(src, SRC);
    src
}

/// [`run`] without the table's subscriber, which limits the caller's filter forms by itself.
fn run_without_subscriber(test: &str) -> bool {
    run_src(&without_subscriber(), test).1
}

#[test]
fn the_cells_copy_in_a_row_marks_nothing() {
    assert_eq!(run("Plain"), ("ROW1 Id: 1..2;ROW2 Id: 1..2;".into(), false));
}

#[test]
fn a_get_on_rec_before_the_validate_marks_the_copy() {
    assert_eq!(run("GetBefore"), ("ROW1 Id: 1..2;ROW2 Id: 1..2;".into(), true));
}

#[test]
fn a_get_on_rec_after_the_copy_was_given_marks_it() {
    assert_eq!(run("GetAfter"), ("ROW1 Id: 1..2;ROW2 Id: 1..2;".into(), true));
}

#[test]
fn an_unmeasured_subscriber_marks_the_copy_after_the_triggers_own_set_range() {
    assert!(run("SubscriberWritesTwo").1);
}

#[test]
fn a_row_of_a_marked_only_record_marks_the_copy() {
    assert!(run("MarkedRows").1);
}

#[test]
fn a_row_under_another_key_marks_the_copy() {
    assert_eq!(run("SortedRows"), ("ROW1 ;".into(), true));
}

#[test]
fn a_write_to_xrec_before_the_validate_marks_the_copy() {
    assert!(run("XRecWritten").1);
}

#[test]
fn a_write_to_xrec_in_a_returned_procedure_marks_the_copy() {
    assert!(run("XRecWrittenInProcedure").1);
}

#[test]
fn a_row_of_a_table_with_a_blob_marks_the_copy() {
    let src = SRC.replace(
        "field(69984; Extra; Integer) { }",
        "field(69984; Extra; Integer) { } field(69985; Data; Blob) { }",
    );
    assert!(run_src(&src, "Plain").1);
}

#[test]
fn a_callers_filter_form_no_cell_runs_marks_the_copy() {
    for test in [
        "TwoEndedRangeOffKey",
        "AlternativesOffKey",
        "TwoFilters",
        "OneValueOffKey",
        "LaterKeyField",
        "FirstKeyField",
        "IsolatedRows",
    ] {
        assert!(run_without_subscriber(test), "{test}");
    }
}

#[test]
fn a_triggers_own_view_form_no_cell_runs_marks_the_copy() {
    for test in ["OwnTwoValueSetRange", "OwnUnequalSetFilter"] {
        assert!(run(test).1, "{test}");
    }
    assert!(!run("OwnRangeSetFilter").1);
    assert!(run_without_subscriber("OwnViewUnderAlternatives"));
}

#[test]
fn a_write_to_xrec_in_a_procedure_called_on_rec_marks_the_copy() {
    assert!(run("XRecWrittenThroughRec").1);
}

#[test]
fn a_write_to_the_copy_in_on_validate_marks_the_test() {
    assert!(run("XRecWrittenInOnValidate").1);
}

#[test]
fn a_record_method_no_cell_runs_on_the_copy_marks_the_test() {
    assert!(run("XRecFilteredInOnValidate").1);
}

#[test]
fn on_a_longer_key_only_an_act_on_the_other_field_marks_nothing() {
    assert!(run("ActOnTheCallersKeyField").1);
    assert!(run("ActWithNoCallerFilterOnALongerKey").1);
    assert!(!run("ActOnTheOtherKeyField").1);
}

#[test]
fn a_longer_key_without_an_act_or_a_written_key_field_marks_the_copy() {
    assert!(run("NoActOnALongerKey").1);
    assert!(run("KeyFieldWrittenBeforeTheValidate").1);
}

#[test]
fn a_temporary_record_or_an_extensions_validate_is_unmarked_only_under_a_two_ended_range() {
    assert!(run_without_subscriber("TemporaryUnfiltered"));
    assert!(!run_without_subscriber("TemporaryRanged"));
    assert!(!run_without_subscriber("UnfilteredRows"));
    let src = SRC.replace(
        "fields { field(69984; Extra; Integer) { } }",
        "fields { field(69984; Extra; Integer) { } } trigger OnBeforeDelete() begin Rec.Validate(Aux, 9); end;",
    );
    assert_ne!(src, SRC);
    assert!(run_src(&src, "UnfilteredRows").1);
}

#[test]
fn beside_an_extension_with_triggers_the_own_trigger_is_unmarked_only_under_a_two_ended_range() {
    let trigger = |name: &str| {
        format!(
            "trigger {name}() var Log: Codeunit \"PIN Lines\"; begin Log.Add('e x=' + xRec.\"Note\" + '/' + Format(xRec.\"Aux\")); end;"
        )
    };
    let src = without_subscriber().replace(
        "fields { field(69984; Extra; Integer) { } }",
        &format!(
            "fields {{ field(69984; Extra; Integer) {{ }} }} {} {}",
            trigger("OnBeforeInsert"),
            trigger("OnBeforeDelete")
        ),
    ) + "codeunit 69986 \"PIN Lines\" { var Lines: List of [Text]; procedure Add(Line: Text) begin Lines.Add(Line); end; }";
    assert!(!run_src(&src, "Plain").1);
    assert!(run_src(&src, "UnfilteredRows").1);
}
