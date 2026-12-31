//! Review neighbors of the temporary-record filter-group-1 sequence at AtSignAloneMethods.al:507.

use al_builtins::native::Signal;
use al_builtins::value::Value;

const SRC: &str = r#"
table 69620 "At Sign Review Group1 Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Kind; Code[20]) { }
        field(3; Note; Text[50]) { }
        field(5; Tag; Integer) { }
        field(4; Kind Lookup; Code[20])
        {
            FieldClass = FlowField;
            CalcFormula = lookup("At Sign Review Group1 Row".Kind where("No." = field("No.")));
        }
    }
    keys { key(PK; "No.") { } }
}
codeunit 69620 "At Sign Review Group1"
{
    procedure FreshTemporaryClear(): Integer
    var
        Row: Record "At Sign Review Group1 Row" temporary;
    begin
        Row.FilterGroup(1);
        Row.SetRange(Kind);
        Row.FilterGroup(0);
        exit(Row.Count());
    end;

    procedure MainIntegerSequence()
    var
        Row: Record "At Sign Review Group1 Row" temporary;
    begin
        Row.FilterGroup(1);
        Row.SetRange(Tag, 1);
        Row.SetRange(Tag);
    end;

    procedure MainIntegerPrimaryKeySequence()
    var
        Row: Record "At Sign Review Group1 Row" temporary;
    begin
        Row.FilterGroup(1);
        Row.SetRange("No.", 1);
        Row.SetRange("No.");
    end;

    procedure DatabaseIntegerPrimaryKeyCopy(): Text
    var
        Db: Record "At Sign Review Group1 Row";
        Other: Record "At Sign Review Group1 Row";
        Temp: Record "At Sign Review Group1 Row" temporary;
        Seen: Integer;
    begin
        Db."No." := 1;
        Db.Insert();
        Db."No." := 2;
        Db.Insert();
        Db.FilterGroup(1);
        Db.SetRange("No.", 1);
        Temp.Copy(Db);
        Seen := Other.Count();
        Temp.FilterGroup(1);
        Temp.SetRange("No.");
        Temp."No." := 1;
        Temp.Insert();
        Temp."No." := 2;
        Temp.Insert();
        exit(StrSubstNo('%1|%2|%3|%4', Seen, Other.Count(), Db.Count(), Temp.Count()));
    end;

    procedure ExactSequence()
    var
        Row: Record "At Sign Review Group1 Row" temporary;
    begin
        Row."No." := 1;
        Row.Insert();
        Row.FilterGroup(1);
        Row.SetFilter(Kind, '<>@');
        Row.FilterGroup(0);
        if Row.Count() <> 0 then
            Error('count');
        if Row.FindSet() then
            Error('findset');
        Row.FilterGroup(1);
        Row.SetRange(Kind);
        Row.SetRange(Note);
    end;

    procedure DatabaseSetter()
    var
        Db: Record "At Sign Review Group1 Row";
        Temp: Record "At Sign Review Group1 Row" temporary;
    begin
        Db."No." := 1;
        Db.Insert();
        Db.FilterGroup(1);
        Db.SetFilter(Kind, '<>@');
        Temp := Db;
        Temp.Insert();
        Temp.FilterGroup(0);
        Temp.FindSet();
    end;

    procedure DatabaseSetterCounts(): Text
    var
        Db: Record "At Sign Review Group1 Row";
        Other: Record "At Sign Review Group1 Row";
        Temp: Record "At Sign Review Group1 Row" temporary;
        Before: Integer;
        Found: Boolean;
    begin
        Db."No." := 1;
        Db.Insert();
        Db.FilterGroup(1);
        Db.SetFilter(Kind, '<>@');
        Temp := Db;
        Temp.Insert();
        Temp.FilterGroup(0);
        Before := Temp.Count();
        Found := Temp.FindSet();
        Temp."No." := 2;
        Temp.Kind := 'X';
        Temp.Insert();
        exit(StrSubstNo('%1|%2|%3|%4', Before, Found, Temp.Count(), Other.Count()));
    end;

    procedure FieldRefSetter()
    var
        Temp: Record "At Sign Review Group1 Row" temporary;
        R: RecordRef;
        F: FieldRef;
    begin
        Temp."No." := 1;
        Temp.Insert();
        R.GetTable(Temp);
        R.FilterGroup(1);
        F := R.Field(Temp.FieldNo(Kind));
        F.SetFilter('<>@');
    end;

    procedure FlowFieldClear()
    var Temp: Record "At Sign Review Group1 Row" temporary;
    begin
        Temp.FilterGroup(1);
        Temp.SetFilter("Kind Lookup", '<>@');
        Temp.SetRange("Kind Lookup");
    end;

    procedure DifferentFieldClear()
    var Temp: Record "At Sign Review Group1 Row" temporary;
    begin
        Temp.FilterGroup(1);
        Temp.SetFilter(Kind, '<>@');
        Temp.SetRange(Tag);
    end;
}
"#;

#[test]
fn a_clear_without_the_temporary_not_at_entry_is_refused() {
    match al_testkit::run_in(SRC, "At Sign Review Group1", "FreshTemporaryClear") {
        Err(Signal::Unsupported(why)) => assert!(
            why.contains("SetRange in filter group 1 (the global group) on a temporary record"),
            "{why}"
        ),
        other => panic!("expected a refusal, got {other:?}"),
    }
}

#[test]
fn the_main_temporary_integer_sequence_keeps_running() {
    assert!(al_testkit::run_in(SRC, "At Sign Review Group1", "MainIntegerSequence").is_ok());
}

#[test]
fn the_main_temporary_integer_primary_key_sequence_keeps_running() {
    assert!(al_testkit::run_in(SRC, "At Sign Review Group1", "MainIntegerPrimaryKeySequence").is_ok());
}

// Cell `PrimaryKeyCopy`, measured on a local BC for al-runner issue 12500 (assumption `group-one-set-every-call`; no
// corpus case yet): these statements give 1|2|2|2, so the database set on the Integer key narrows another variable and
// the temporary take-back removes it for every variable.
#[test]
fn a_temporary_take_back_after_a_copy_removes_the_database_set() {
    let r = al_testkit::run_in(SRC, "At Sign Review Group1", "DatabaseIntegerPrimaryKeyCopy");
    assert!(matches!(&r, Ok(Value::Text(t)) if &**t == "1|2|2|2"), "{r:?}");
}

#[test]
fn the_exact_temporary_sequence_still_runs() {
    assert!(al_testkit::run_in(SRC, "At Sign Review Group1", "ExactSequence").is_ok());
}

// Cells `Setter` and `SetterCounts` of the same measurement (assumption `group-one-set-every-call`): the database set
// '<>@' applies to the temporary reader, so its FindSet finds no row and errors; the counts are 0|No|0|0 on BC.
#[test]
fn a_temporary_reader_sees_the_set_of_a_database_setter() {
    let r = al_testkit::run_in(SRC, "At Sign Review Group1", "DatabaseSetter");
    let Err(Signal::Error(e)) = &r else {
        panic!("expected BC's FindSet error: {r:?}");
    };
    assert_eq!(e.message.to_string(), "The At Sign Review Group1 Row table is empty.");
    let counts = al_testkit::run_in(SRC, "At Sign Review Group1", "DatabaseSetterCounts");
    assert!(
        matches!(&counts, Ok(Value::Text(t)) if &**t == "0|No|0|0"),
        "{counts:?}"
    );
}

#[test]
fn a_fieldref_set_does_not_claim_the_record_sequence() {
    let Err(Signal::Unsupported(why)) = al_testkit::run_in(SRC, "At Sign Review Group1", "FieldRefSetter") else {
        panic!("expected a refusal");
    };
    assert!(why.contains("SetFilter in filter group 1"), "{why}");
}

#[test]
fn a_nonstored_field_does_not_claim_the_record_sequence() {
    let Err(Signal::Unsupported(why)) = al_testkit::run_in(SRC, "At Sign Review Group1", "FlowFieldClear") else {
        panic!("expected a refusal");
    };
    assert!(why.contains("SetFilter in filter group 1"), "{why}");
}

#[test]
fn a_clear_of_another_field_does_not_claim_the_record_sequence() {
    let Err(Signal::Unsupported(why)) = al_testkit::run_in(SRC, "At Sign Review Group1", "DifferentFieldClear") else {
        panic!("expected a refusal");
    };
    assert!(why.contains("SetRange in filter group 1"), "{why}");
}
