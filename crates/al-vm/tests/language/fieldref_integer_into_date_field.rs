//! `FieldRef.Value(X)` and `FieldRef.Value := X` with `X` the Integer 1 on a Date field (issue 9264, assumption
//! `fieldref-value-integer-into-date`): corpus PR 1979, recordref-fieldref/fieldref-value-convert/
//! FvcIntegerIntoDateRecordStates.al:152-374, measured it in nine record states, and corpus PR 1629 (merged at 778b8fc1),
//! FvcTemporalIntoNumberPlaces.al:832-938, on a fresh `RecordRef.Open`. From BC 28 it raises the date-format error of `1` and
//! the field keeps its value. Every shape next to it keeps main's answer.

use al_builtins::assumptions::{Assumption, clear_hits, take_hits};
use al_builtins::value::Value;

const SRC: &str = r#"
table 50717 IntoDateRow
{
    fields
    {
        field(1; K; Integer) { } field(2; D; Date) { } field(3; T; Time) { } field(4; Dt; DateTime) { }
        field(5; DFilter; Date) { FieldClass = FlowFilter; }
        field(6; DFlow; Date) { FieldClass = FlowField; CalcFormula = max(IntoDateRow.D); }
        field(7; N; Integer) { }
    }
    keys { key(PK; K) { } }
}
codeunit 50770 C {
    local procedure Outcome(Ok: Boolean): Text
    begin
        if Ok then exit('ok');
        exit('E: ' + GetLastErrorText() + ' | ' + GetLastErrorCode());
    end;
    [TryFunction]
    local procedure TryInt(var FR: FieldRef; Call: Text; X: Integer)
    begin
        case Call of
            'value': FR.Value(X);
            'assign': FR.Value := X;
            'validate': FR.Validate(X);
        end;
    end;
    [TryFunction]
    local procedure TryVariant(var FR: FieldRef; Call: Text; X: Variant)
    begin
        case Call of
            'value': FR.Value(X);
            'assign': FR.Value := X;
        end;
    end;
    [TryFunction]
    local procedure TryOther(var FR: FieldRef; Kind: Text)
    var B: BigInteger; D: Decimal;
    begin
        B := 1;
        D := 1;
        case Kind of
            'biginteger': FR.Value := B;
            'decimal': FR.Value := D;
        end;
    end;
    // `Call` on the field `FieldNo` with the Integer `X`, typed (`Typed`) or in a Variant.
    procedure Cell(FieldNo: Integer; Call: Text; X: Integer; Typed: Boolean): Text
    var RR: RecordRef; FR: FieldRef; V: Variant; Ok: Boolean;
    begin
        RR.Open(Database::IntoDateRow);
        FR := RR.Field(FieldNo);
        ClearLastError();
        if Typed then
            Ok := TryInt(FR, Call, X)
        else begin
            V := X;
            Ok := TryVariant(FR, Call, V);
        end;
        exit(Outcome(Ok));
    end;
    procedure Other(Kind: Text): Text
    var RR: RecordRef; FR: FieldRef;
    begin
        RR.Open(Database::IntoDateRow);
        FR := RR.Field(2);
        exit(Outcome(TryOther(FR, Kind)));
    end;
    procedure RecordValidateVariant(): Text
    var Row: Record IntoDateRow; V: Variant;
    begin
        V := 1;
        Row.Validate(D, V);
    end;
    // A record state of corpus PR 1979 (FvcIntegerIntoDateRecordStates.al:61-101), or `temporary`, then `Call` with `X` on the
    // Date field, typed (`Typed`) or in a Variant; then the outcome and the field's value after the call.
    procedure RecState(State: Text; Call: Text; X: Integer; Typed: Boolean): Text
    var Row: Record IntoDateRow; Fetched: Record IntoDateRow; Clean: Record IntoDateRow; TempRow: Record IntoDateRow temporary;
        RR: RecordRef; FR: FieldRef; Other: FieldRef;
        V: Variant; XV: Variant; Ok: Boolean; T: Text;
    begin
        // Another variable empties the table: the `gettable_new` and `gettable_var` states hand GetTable a Row nothing used.
        Clean.DeleteAll();
        case State of
            'control':
                RR.Open(Database::IntoDateRow);
            'gettable_new':
                RR.GetTable(Row);
            'gettable_var':
                begin
                    V := Row;
                    RR.GetTable(V);
                end;
            'gettable_init':
                begin
                    Row.Init();
                    RR.GetTable(Row);
                end;
            'gettable_set':
                begin
                    Row.N := 7;
                    RR.GetTable(Row);
                end;
            'inserted':
                begin
                    Row.K := 1;
                    Row.Insert();
                    RR.GetTable(Row);
                end;
            'fetched':
                begin
                    Row.K := 1;
                    Row.Insert();
                    Fetched.Get(1);
                    RR.GetTable(Fetched);
                end;
            'otherfield':
                begin
                    RR.Open(Database::IntoDateRow);
                    Other := RR.Field(7);
                    Other.Value := 7;
                end;
            'samefield':
                begin
                    RR.Open(Database::IntoDateRow);
                    Other := RR.Field(2);
                    Other.Value := 20260115D;
                end;
            'temporary':
                RR.Open(Database::IntoDateRow, true);
            'gettable_temporary':
                RR.GetTable(TempRow);
        end;
        FR := RR.Field(2);
        ClearLastError();
        if Typed then
            Ok := TryInt(FR, Call, X)
        else begin
            XV := X;
            Ok := TryVariant(FR, Call, XV);
        end;
        T := Outcome(Ok);
        Clean.DeleteAll();
        exit(T + ' | after ' + Format(FR.Value, 0, 9));
    end;
    // A Variant written into the key field and the Date field, then the typed Integer 1 into the Date field.
    procedure VariantThenTyped(): Text
    var RR: RecordRef; FR: FieldRef; V: Variant;
    begin
        RR.Open(Database::IntoDateRow);
        V := 42;
        RR.Field(1).Value := V;
        FR := RR.Field(2);
        V := 20260115D;
        FR.Value(V);
        ClearLastError();
        exit(Format(RR.Field(1).Value) + ' ' + Format(FR.Value, 0, 9) + ' ' + Outcome(TryInt(FR, 'assign', 1)));
    end;
    procedure German(): Text
    var RR: RecordRef; FR: FieldRef; I: Integer;
    begin
        RR.Open(Database::IntoDateRow);
        FR := RR.Field(2);
        I := 1;
        GlobalLanguage(1031);
        FR.Value := I;
    end;
}
"#;

fn date_error(text: &str) -> String {
    format!(
        "E: The format of the Date '{text}' does not match your device's date settings.\\\\Make sure that the day, month, and \
         year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the \
         format 'yyyy-mm-dd'. | Evaluate:Conversion"
    )
}

fn cell_args(field: i32, call: &str, x: i32, typed: bool) -> Vec<Value> {
    vec![
        Value::Integer(field),
        Value::Text(call.into()),
        Value::Integer(x),
        Value::Boolean(typed),
    ]
}

/// The record states of corpus PR 1979 (FvcIntegerIntoDateRecordStates.al:61-101).
const STATES_1979: [&str; 9] = [
    "control",
    "gettable_new",
    "gettable_var",
    "gettable_init",
    "gettable_set",
    "inserted",
    "fetched",
    "otherfield",
    "samefield",
];

fn state_args(state: &str, call: &str, x: i32, typed: bool) -> Vec<Value> {
    vec![
        Value::Text(state.into()),
        Value::Text(call.into()),
        Value::Integer(x),
        Value::Boolean(typed),
    ]
}

fn rec_state(state: &str, call: &str, x: i32, typed: bool) -> Result<Value, al_builtins::native::Signal> {
    al_testkit::run_with(SRC, "C", "RecState", state_args(state, call, x, typed)).map(|r| r.0)
}

/// The field's value after the failed call: blank, or the date the `samefield` state wrote first.
fn after(state: &str) -> &'static str {
    if state == "samefield" { "2026-01-15" } else { "" }
}

/// Runs `routine` of codeunit C on a target of BC `version`.
fn on_version(version: &str, routine: &str, args: Vec<Value>) -> Result<Value, al_builtins::native::Signal> {
    let target = al_version::Target::for_bc(al_version::BcVersion::parse(version).unwrap());
    let apps = vec![al_sema::workspace::AppSource {
        id: "a".into(),
        name: "a".into(),
        dependencies: vec![],
        files: vec![("f.al".into(), SRC.into())],
    }];
    let (ws, l) = al_sema::lower::compile_for(apps, &Default::default(), &target);
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    let blocked: Vec<Vec<Option<String>>> = l
        .unsupported
        .iter()
        .map(|o| o.iter().map(|r| r.first().map(|r| r.to_string())).collect())
        .collect();
    let oi = l.program.objects.iter().position(|o| o.name == "C").unwrap();
    let ri = l.program.objects[oi]
        .routines
        .iter()
        .position(|r| r.name == routine)
        .unwrap();
    let engine = al_vm::Engine::with_target(l.program, blocked, Some(target));
    let mut s = al_vm::Session::new(engine);
    let inst = s.instance(oi);
    s.call(oi, ri, inst, args).map(|(v, _)| v)
}

fn refusal(r: Result<Value, al_builtins::native::Signal>) -> String {
    match r {
        Err(al_builtins::native::Signal::Unsupported(why)) => why.to_string(),
        other => panic!("expected a refusal, got {other:?}"),
    }
}

/// FvcIntegerIntoDateRecordStates.al:152-374 (the BC 28.5 and 29.0 readings of `_value` and `_assign` and their `_after`):
/// in every record state, the date-format error of `1` and the field unchanged, flagged.
#[test]
fn an_integer_1_into_a_date_field_raises_the_date_format_error_in_every_measured_record_state() {
    for state in STATES_1979 {
        for call in ["value", "assign"] {
            clear_hits();
            assert_eq!(
                al_testkit::text(rec_state(state, call, 1, true)),
                format!("{} | after {}", date_error("1"), after(state)),
                "{state} {call}"
            );
            assert_eq!(
                take_hits(),
                vec![Assumption::FieldRefValueIntegerIntoDate],
                "{state} {call}"
            );
        }
    }
}

/// Shapes corpus PR 1979 did not measure keep main's refusal: other Integers of 0 to 31 (corpus PR 1629 measured 0 and 31 on a
/// fresh `RecordRef.Open` only, and the rule does not tell the record states apart), a FlowFilter or FlowField Date field,
/// Validate, a BigInteger or a Decimal, an Integer into a Time or DateTime field, Record.Validate with a Variant, another
/// session language.
#[test]
fn an_unmeasured_shape_keeps_mains_refusal() {
    for x in [0, 2, 30, 31] {
        let why = refusal(al_testkit::run_with(SRC, "C", "Cell", cell_args(2, "assign", x, true)).map(|r| r.0));
        assert!(
            why.contains(&format!("conversion of Integer {x} to Date")),
            "{x}: {why}"
        );
    }
    // The probe's Date field is a Normal one: a FlowFilter and a FlowField keep main's refusal.
    for field in [5, 6] {
        let why = refusal(al_testkit::run_with(SRC, "C", "Cell", cell_args(field, "assign", 1, true)).map(|r| r.0));
        assert!(why.contains("conversion of Integer 1 to Date"), "field {field}: {why}");
    }
    let why = refusal(al_testkit::run_with(SRC, "C", "Cell", cell_args(2, "validate", 1, true)).map(|r| r.0));
    assert!(why.contains("conversion of Integer 1 to Date"), "validate: {why}");
    for (field, ty) in [(3, "Time"), (4, "DateTime")] {
        let why = refusal(al_testkit::run_with(SRC, "C", "Cell", cell_args(field, "assign", 1, true)).map(|r| r.0));
        assert!(why.contains(&format!("conversion of Integer 1 to {ty}")), "{ty}: {why}");
    }
    for (kind, name) in [("biginteger", "BigInteger"), ("decimal", "Decimal")] {
        let why = refusal(al_testkit::run_with(SRC, "C", "Other", vec![Value::Text(kind.into())]).map(|r| r.0));
        assert!(
            why.contains(&format!("conversion of {name} 1 to Date")),
            "{kind}: {why}"
        );
    }
    let why = refusal(al_testkit::run_in(SRC, "C", "RecordValidateVariant"));
    assert!(
        why.contains("conversion of Integer 1 to Date"),
        "Record.Validate: {why}"
    );
    let why = refusal(al_testkit::run_in(SRC, "C", "German"));
    assert!(why.contains("conversion of Integer 1 to Date"), "German: {why}");
}

/// Corpus PR 1979 measured a typed Integer in a non-temporary record: the Integer 1 written as a Variant (on a fresh
/// `RecordRef.Open`, which corpus PR 1629 measured, and on a GetTable copy, which it did not), and a temporary record
/// (`RecordRef.Open(Table, true)`, a GetTable of a temporary Record) keep main's refusal.
#[test]
fn a_variant_or_a_temporary_record_keeps_mains_refusal() {
    let mut not_refused = Vec::new();
    for (state, typed) in [
        ("control", false),
        ("gettable_new", false),
        ("temporary", true),
        ("gettable_temporary", true),
    ] {
        for call in ["value", "assign"] {
            match rec_state(state, call, 1, typed) {
                Err(al_builtins::native::Signal::Unsupported(why)) => {
                    assert!(why.contains("conversion of Integer 1 to Date"), "{state} {call}: {why}")
                }
                other => not_refused.push(format!("{state} {call} typed={typed}: {other:?}")),
            }
        }
    }
    assert!(not_refused.is_empty(), "not refused: {not_refused:#?}");
}

/// FvcIntegerIntoDateRecordStates.al:152-374 (the BC 27.5 readings): main's conversion error in every record state, the
/// field unchanged, unflagged.
#[test]
fn on_the_oldest_major_an_integer_1_into_a_date_field_keeps_mains_conversion_error_in_every_record_state() {
    for state in STATES_1979 {
        for call in ["value", "assign"] {
            clear_hits();
            assert_eq!(
                al_testkit::text(on_version("27.5", "RecState", state_args(state, call, 1, true))),
                format!(
                    "E: Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavInteger to System.DateTime. | Conversion | after {}",
                    after(state)
                ),
                "{state} {call}"
            );
            assert!(take_hits().is_empty(), "{state} {call}");
        }
    }
}

/// A value written as a Variant converts as on main (a Variant into an Integer and a Date field), and the typed Integer 1
/// written after it is served: the Variant-written flag ends with its call.
#[test]
fn a_variant_write_keeps_mains_conversion_and_ends_before_the_next_write() {
    clear_hits();
    assert_eq!(
        al_testkit::text(al_testkit::run_in(SRC, "C", "VariantThenTyped")),
        format!("42 2026-01-15 {}", date_error("1"))
    );
    assert_eq!(take_hits(), vec![Assumption::FieldRefValueIntegerIntoDate]);
}

/// On a major the corpus does not cover no cell is measured: main's refusal.
#[test]
fn on_a_major_the_corpus_does_not_cover_an_integer_into_a_date_field_refuses() {
    let why = refusal(on_version("30.0", "Cell", cell_args(2, "assign", 1, true)));
    assert!(why.contains("conversion of Integer 1 to Date"), "{why}");
}
