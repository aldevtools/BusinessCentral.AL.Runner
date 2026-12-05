//! `FieldRef.Value(X)` and `FieldRef.Value := X` with `X` an Integer on a Date field (issue 9264): the cells of corpus PR
//! 1629 (merged at 778b8fc1), recordref-fieldref/fieldref-value-convert/FvcTemporalIntoNumberPlaces.al:832-938
//! (assumption `fieldref-value-integer-into-date`). From BC 28, 0, 1 and 31, typed or in a Variant, raise the date-format
//! error of the value's text. Every shape next to them keeps main's answer.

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
    local procedure GetTableOf(var RR: RecordRef; V: Variant)
    begin
        RR.GetTable(V);
    end;
    // The RecordRef's record in a state other than the probe's fresh RecordRef.Open, then FR.Value := 1 on the Date field.
    procedure NotFresh(State: Text): Text
    var Row: Record IntoDateRow; Clean: Record IntoDateRow; Other: RecordRef; RR: RecordRef; FR: FieldRef; I: Integer; V: Variant;
    begin
        // Another variable empties the table: the `gettable_fresh` states hand GetTable a Row nothing used.
        Clean.DeleteAll();
        case State of
            'gettable_fresh':
                RR.GetTable(Row);
            'gettable_variant_fresh':
                begin
                    V := Row;
                    RR.GetTable(V);
                end;
            'gettable_variant_param':
                GetTableOf(RR, Row);
            'gettable_variant_recordref':
                begin
                    Other.Open(Database::IntoDateRow);
                    V := Other;
                    RR.GetTable(V);
                end;
            'duplicate':
                begin
                    Other.Open(Database::IntoDateRow);
                    RR := Other.Duplicate();
                end;
            'gettable_inserted':
                begin
                    Row.K := 1;
                    Row.Insert();
                    RR.GetTable(Row);
                end;
            'recordref_inserted':
                begin
                    RR.Open(Database::IntoDateRow);
                    RR.Field(1).Value := 2;
                    RR.Insert();
                end;
            'recordref_found':
                begin
                    Row.K := 3;
                    Row.Insert();
                    RR.Open(Database::IntoDateRow);
                    RR.FindFirst();
                end;
            'other_field_written':
                begin
                    RR.Open(Database::IntoDateRow);
                    RR.Field(1).Value := 4;
                end;
            'temporary':
                RR.Open(Database::IntoDateRow, true);
            'init':
                begin
                    RR.Open(Database::IntoDateRow);
                    RR.Init();
                end;
        end;
        FR := RR.Field(2);
        I := 1;
        FR.Value := I;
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

fn cell(field: i32, call: &str, x: i32, typed: bool) -> String {
    al_testkit::text(al_testkit::run_with(SRC, "C", "Cell", cell_args(field, call, x, typed)).map(|r| r.0))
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

/// FvcTemporalIntoNumberPlaces.al:832-938 DateField_TypedInteger, DateField_TypedInteger3132, DateField_VariantInteger and
/// DateField_VariantInteger31 (the BC 28 and later readings of `_value` and `_assign`), flagged.
#[test]
fn an_integer_of_0_1_or_31_into_a_date_field_raises_the_date_format_error() {
    for x in [0, 1, 31] {
        for call in ["value", "assign"] {
            for typed in [true, false] {
                clear_hits();
                assert_eq!(
                    cell(2, call, x, typed),
                    date_error(&x.to_string()),
                    "{x} {call} typed={typed}"
                );
                assert_eq!(
                    take_hits(),
                    vec![Assumption::FieldRefValueIntegerIntoDate],
                    "{x} {call} typed={typed}"
                );
            }
        }
    }
}

/// Shapes the probe did not measure, or measured typed only (the runtime does not tell a typed value from a Variant
/// holding it), keep main's refusal: other Integers of 2 to 30, a FlowFilter or FlowField Date field, Validate, a BigInteger or a Decimal, an Integer into a Time
/// or DateTime field, Record.Validate with a Variant, another session language.
#[test]
fn an_unmeasured_shape_keeps_mains_refusal() {
    for x in [2, 30] {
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

/// The probe measured a fresh `RecordRef.Open` only (FvcTemporalIntoNumberPlaces.al:707-723 `CellsInt`, :800-815 `CellsVar`):
/// a record that was inserted, read, written or opened temporary keeps main's refusal. So does a copy that RecordRef.GetTable
/// made of a Record nothing used (directly, through a Variant, or through a Variant parameter), or of a Variant holding a fresh
/// RecordRef.Open, and a RecordRef.Duplicate of one: none is the record the Open built.
#[test]
fn a_record_other_than_a_fresh_open_keeps_mains_refusal() {
    let mut not_refused = Vec::new();
    for state in [
        "gettable_fresh",
        "gettable_variant_fresh",
        "gettable_variant_param",
        "gettable_variant_recordref",
        "duplicate",
        "gettable_inserted",
        "recordref_inserted",
        "recordref_found",
        "other_field_written",
        "temporary",
        "init",
    ] {
        let got = al_testkit::run_with(SRC, "C", "NotFresh", vec![Value::Text(state.into())]).map(|r| r.0);
        match got {
            Err(al_builtins::native::Signal::Unsupported(why)) => {
                assert!(why.contains("conversion of Integer 1 to Date"), "{state}: {why}")
            }
            other => not_refused.push(format!("{state}: {other:?}")),
        }
    }
    assert!(not_refused.is_empty(), "not refused: {not_refused:#?}");
}

/// FvcTemporalIntoNumberPlaces.al:847-855 (the BC 27.5 readings): main's conversion error, unflagged.
#[test]
fn on_the_oldest_major_an_integer_into_a_date_field_keeps_mains_conversion_error() {
    clear_hits();
    let got = al_testkit::text(on_version("27.5", "Cell", cell_args(2, "assign", 1, true)));
    assert_eq!(
        got,
        "E: Unable to convert from Microsoft.Dynamics.Nav.Runtime.NavInteger to System.DateTime. | Conversion"
    );
    assert!(take_hits().is_empty());
}

/// On a major the corpus does not cover no cell is measured: main's refusal.
#[test]
fn on_a_major_the_corpus_does_not_cover_an_integer_into_a_date_field_refuses() {
    let why = refusal(on_version("30.0", "Cell", cell_args(2, "assign", 1, true)));
    assert!(why.contains("conversion of Integer 1 to Date"), "{why}");
}
