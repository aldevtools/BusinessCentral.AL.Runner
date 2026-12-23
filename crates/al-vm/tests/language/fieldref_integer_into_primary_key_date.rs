//! `FieldRef.Value(X)` and `FieldRef.Value := X` with `X` the Integer 0, 1 or 31 on a Date field of the primary key (issue 9264,
//! assumption `fieldref-value-integer-into-date`). The key layout is a fact: a layout with a cell in corpus PR 2220, 2259, 2273 or
//! 2276 is served, any other keeps main's refusal. The route to the field and the steps before the write are no fact: those PRs
//! vary them, and no cell answers differently; nor does a key changed after the row was read or an InitValue on another field
//! (corpus PR 2569). An InitValue on the Date field itself has no cell and is refused (`UNMEASURED_STATES`).

use al_builtins::native::Signal;
use al_builtins::value::Value;

const SRC: &str = r#"
// One table for each key layout, the Date field `D`.
table 50737 KeyRow { fields { field(1; D; Date) { } field(2; A; Integer) { } field(3; B; Integer) { } field(4; C; Integer) { } field(5; F; Decimal) { } field(6; E; Date) { } } keys { KEYS } }
codeunit 50738 C
{
    [TryFunction]
    local procedure TryAssign(var FR: FieldRef; X: Integer)
    begin
        FR.Value := X;
    end;
    [TryFunction]
    local procedure TryValue(var FR: FieldRef; X: Integer)
    begin
        FR.Value(X);
    end;
    local procedure InsertRow(A: Integer; D: Date; B: Integer)
    var Row: Record KeyRow;
    begin
        Row.A := A;
        Row.D := D;
        Row.B := B;
        Row.Insert();
    end;
    procedure Write(State: Text; CurrentKey: Integer; Route: Text; Call: Text; Frame: Text; X: Integer): Text
    var
        Row: Record KeyRow;
        RR: RecordRef;
        Source: RecordRef;
        Held: Variant;
        KR: KeyRef;
        FR: FieldRef;
        Ok: Boolean;
        First: Integer;
        I: Integer;
        Before: Text;
    begin
        InsertRow(1, 20260115D, 30);
        InsertRow(2, 20260216D, 20);
        InsertRow(3, 20260317D, 10);
        if State in ['get', 'gettable', 'get_findfirst', 'get_date', 'get_date_validate', 'get_b'] then begin
            case CurrentKey of
                2: Row.SetCurrentKey(KEY2);
                3: Row.SetCurrentKey(B);
            end;
            if State <> 'gettable' then
                Row.Get(GET);
            if State = 'get_findfirst' then
                Row.FindFirst();
            RR.GetTable(Row);
        end else if State <> 'recordid' then begin
            RR.Open(Database::KeyRow);
            if CurrentKey > 0 then
                RR.CurrentKeyIndex(CurrentKey);
        end;
        case Route of
            'early', 'early_again': FR := RR.Field(1);
            'early_kref': KR := RR.KeyIndex(1);
        end;
        case State of
            'id_init':
                begin
                    RR.Field(IDNO).Value := 9;
                    RR.Init();
                end;
            'after_filter':
                begin
                    RR.Field(IDNO).SetRange(2);
                    FR := RR.Field(1);
                    RR.FindFirst();
                end;
            'recordid':
                begin
                    Row.FindFirst();
                    Source.Open(Database::KeyRow);
                    Source.Get(Row.RecordId());
                    Held := Source;
                    RR.GetTable(Held);
                end;
            'between':
                begin
                    RR.FindSet();
                    FR := RR.Field(1);
                    RR.Next();
                end;
            'get_date':
                RR.Field(1).Value := 20260301D;
            'get_date_validate':
                RR.Field(1).Validate(20260301D);
            'get_b':
                RR.Field(3).Value := 7;
            'findset_next0':
                begin
                    RR.FindSet();
                    RR.Next(0);
                end;
            'findset_next1':
                begin
                    RR.FindSet();
                    RR.Next(1);
                end;
            'findset_next2':
                begin
                    RR.FindSet();
                    RR.Next(2);
                end;
            'findset_next_end':
                begin
                    Row.DeleteAll();
                    InsertRow(1, 20260115D, 30);
                    RR.FindSet();
                    RR.Next();
                end;
            'findset_update_next':
                begin
                    RR.FindSet(true);
                    RR.Next();
                end;
            'findfirst':
                begin
                    RR.Field(IDNO).SetRange(2);
                    RR.FindFirst();
                end;
            'findfirst_range':
                begin
                    RR.Field(IDNO).SetRange(2, 3);
                    RR.FindFirst();
                end;
            'findfirst_blank':
                begin
                    InsertRow(4, 0D, 5);
                    RR.Field(IDNO).SetRange(4);
                    RR.FindFirst();
                end;
            'findfirst_b':
                begin
                    RR.Field(3).SetRange(20);
                    RR.FindFirst();
                end;
            'findfirst_written':
                begin
                    RR.Field(IDNO).SetRange(2);
                    RR.FindFirst();
                    RR.Field(3).Value := 7;
                end;
            'findfirst_alone':
                RR.FindFirst();
            'findlast':
                RR.FindLast();
            'findset':
                RR.FindSet();
            'findsetnext':
                begin
                    RR.FindSet();
                    RR.Next();
                end;
            'descending':
                begin
                    RR.Ascending(false);
                    RR.FindSet();
                    RR.Next();
                end;
            'filter':
                RR.Field(IDNO).SetRange(2);
            'init', 'initvalue_init':
                RR.Init();
            'new', 'initvalue_new':
                begin
                    RR.Init();
                    RR.Field(IDNO).Value := 9;
                end;
            'new_b':
                begin
                    RR.Init();
                    RR.Field(3).Value := 9;
                end;
            'written':
                RR.Field(3).Value := 9;
        end;
        case Route of
            'field', 'early_again': FR := RR.Field(1);
            'other_date':
                begin
                    FR := RR.Field(6);
                    Ok := TryAssign(FR, 1);
                    FR := RR.Field(1);
                end;
            'early_kref': FR := KR.FieldIndex(PLACE);
            'second', 'second_other':
                begin
                    FR := RR.Field(1);
                    if Route = 'second' then
                        First := 1;
                    Ok := TryAssign(FR, First);
                end;
            // The index of D in the order Business Central lists the fields, which puts the key first (corpus PR 2321,
            // FieldIndexKeyOrder): the route reaches the Date through FieldIndex whatever the layout.
            'fieldindex':
                for I := 1 to RR.FieldCount() do
                    if RR.FieldIndex(I).Number() = 1 then
                        FR := RR.FieldIndex(I);
            'keyindex': FR := RR.KeyIndex(1).FieldIndex(PLACE);
            'keyref':
                begin
                    KR := RR.KeyIndex(1);
                    FR := KR.FieldIndex(PLACE);
                end;
        end;
        Before := Format(FR.Value, 0, 9);
        ClearLastError();
        case Frame + Call of
            'try:=': Ok := TryAssign(FR, X);
            'tryvalue': Ok := TryValue(FR, X);
            'assert:=': asserterror FR.Value := X;
            'assertvalue': asserterror FR.Value(X);
        end;
        if Ok or (Format(FR.Value, 0, 9) <> Before) then
            exit('written');
        exit(GetLastErrorCode() + ' ' + CopyStr(GetLastErrorText(), 1, 31));
    end;
}
"#;

/// One write: the keys of the table, the record state, the current key (0: as the Open leaves it), the route to the FieldRef, the
/// call, the frame and the Integer.
type Cell<'a> = (&'a str, &'a str, i32, &'a str, &'a str, &'a str, i32);

fn write((keys, state, key, route, call, frame, x): Cell) -> Result<Value, Signal> {
    let pk = keys.split(['(', ')']).nth(1).unwrap_or_default();
    let place = (pk.split([';', ',']).skip(1))
        .position(|f| f.trim() == "D")
        .unwrap_or_default()
        + 1;
    // The second row's values of the primary key fields.
    let value = |f: &str| match f.trim() {
        "A" => "2",
        "D" => "20260216D",
        "B" => "20",
        _ => "0",
    };
    let row_2: Vec<&str> = pk.split([';', ',']).skip(1).map(value).collect();
    // Where the Date is alone in the primary key, the filtered and written Id field is in no key, and `B` in the secondary one.
    let alone = !pk.contains(',');
    let src = (SRC.replace("KEYS", keys).replace("PLACE", &place.to_string()))
        .replace("KEY2", if alone { "B" } else { "D" })
        .replace("GET)", &format!("{})", row_2.join(", ")))
        .replace("IDNO", "2");
    let src = match state.starts_with("initvalue") {
        true => src.replace("field(2; A; Integer) { }", "field(2; A; Integer) { InitValue = 9; }"),
        false => src,
    };
    // The same steps on a table whose Date field itself declares the InitValue.
    let src = match state.starts_with("initdate") {
        true => src.replace("field(1; D; Date) { }", "field(1; D; Date) { InitValue = 20260105D; }"),
        false => src,
    };
    let state = &state.replace("initdate", "initvalue");
    let text = |t: &str| Value::Text(t.into());
    let args = vec![
        text(state),
        Value::Integer(key),
        text(route),
        text(call),
        text(frame),
        Value::Integer(x),
    ];
    al_testkit::run_with(&src, "C", "Write", args).map(|r| r.0)
}

/// The cells of `cells` that are not answered as `served` says: BC's date-format error, or main's refusal.
fn wrong<'a>(cells: impl IntoIterator<Item = Cell<'a>>, served: bool) -> Vec<String> {
    let mut out = Vec::new();
    for cell in cells {
        let got = write(cell);
        let want = format!("Evaluate:Conversion The format of the Date '{}' does", cell.6);
        let refusal = format!("conversion of Integer {} to Date", cell.6);
        let ok = match &got {
            Ok(Value::Text(t)) => served && want.starts_with(t.as_str().trim_end()) && t.len() > 20,
            Err(Signal::Unsupported(why)) => !served && why.to_string().contains(&refusal),
            _ => false,
        };
        if !ok {
            out.push(format!("{cell:?}: {got:?}"));
        }
    }
    out
}

const ALONE: &str = "key(PK; D) { Clustered = true; }";
const ALONE_BESIDE_KEY: &str = "key(PK; D) { Clustered = true; } key(S; B) { }";
const SECOND_OF_TWO: &str = "key(PK; A, D) { Clustered = true; }";
const SECOND_AND_KEY: &str = "key(PK; A, D) { Clustered = true; } key(S; D) { }";
const FIRST_OF_TWO: &str = "key(PK; D, A) { Clustered = true; }";
const SECOND_OF_THREE: &str = "key(PK; A, D, B) { Clustered = true; }";
const THIRD_OF_FOUR: &str = "key(PK; A, B, D, C) { Clustered = true; }";
const PLAIN: &str = "key(PK; D) { }";
const SUM: &str = "key(PK; D) { Clustered = true; SumIndexFields = F; }";
const STATES: &str = "key(PK; A, D) { Clustered = true; } key(S; D) { } key(T; B) { }";

/// Layouts measured on a ref that only its Open touched, through `RR.Field`.
const OPENED: [&str; 16] = [
    ALONE,
    SECOND_OF_TWO,
    FIRST_OF_TWO,
    SECOND_AND_KEY,
    "key(PK; D) { Clustered = false; } key(S; A) { Clustered = true; }",
    "key(PK; D, A, B) { Clustered = true; }",
    SECOND_OF_THREE,
    "key(PK; A, B, D) { Clustered = true; }",
    THIRD_OF_FOUR,
    "key(PK; D, A) { Clustered = true; } key(S; D) { }",
    "key(PK; D, A) { Clustered = true; } key(S; B, D) { }",
    "key(PK; A, D) { Clustered = false; } key(S; B) { Clustered = true; }",
    "key(PK; A, D) { Clustered = false; } key(S; B, C) { Clustered = true; }",
    SUM,
    "key(PK; D) { Clustered = true; MaintainSiftIndex = false; }",
    PLAIN,
];

/// Three of the layouts no cell has (`fieldref_integer_into_date_field.rs`, UNMEASURED_PRIMARY_KEYS, has them all): the fourth of
/// four, the only field with `Unique`, and the only field that is in a secondary key too.
const WITHOUT_CELL: [&str; 3] = [
    "key(PK; A, B, C, D) { Clustered = true; }",
    "key(PK; D) { Clustered = true; Unique = true; }",
    "key(PK; D) { Clustered = true; } key(S; D) { }",
];

/// The twelve writes of a cell: the call, the frame and the Integer.
const WRITES: [(&str, &str, i32); 12] = [
    (":=", "try", 1),
    ("value", "try", 1),
    (":=", "assert", 1),
    ("value", "assert", 1),
    (":=", "try", 0),
    ("value", "try", 0),
    (":=", "assert", 0),
    ("value", "assert", 0),
    (":=", "try", 31),
    ("value", "try", 31),
    (":=", "assert", 31),
    ("value", "assert", 31),
];
/// The record states of the cells, and others: none is a fact of the rule.
const STATES_OF_CELLS: [&str; 4] = ["findfirst", "get", "findsetnext", "new"];
const OTHER_STATES: [&str; 24] = [
    "id_init",
    "after_filter",
    "recordid",
    "between",
    "findfirst_alone",
    "findfirst_b",
    "findfirst_range",
    "findfirst_blank",
    "findfirst_written",
    "findlast",
    "findset",
    "descending",
    "filter",
    "init",
    "new_b",
    "written",
    "get_findfirst",
    "gettable",
    "findset_next0",
    "findset_next1",
    "findset_next2",
    "findset_next_end",
    "findset_update_next",
    "get_b",
];
/// The Date of the primary key changed after the row was read, and a table with an InitValue on another field: the same answer
/// (corpus PR 2569, FvcIntegerIntoPkDateStates.al:147-425).
const KEY_AND_INITVALUE_STATES: [&str; 4] = ["get_date", "get_date_validate", "initvalue_init", "initvalue_new"];
/// An InitValue on the Date field that is written: no cell has it.
const UNMEASURED_STATES: [&str; 2] = ["initdate_init", "initdate_new"];
/// The ways to the FieldRef, and what came before the write through it.
const ROUTES: [&str; 9] = [
    "keyindex",
    "keyref",
    "fieldindex",
    "early",
    "early_again",
    "early_kref",
    "second",
    "second_other",
    "other_date",
];

/// `(keys, state, current key, route)` with every write, or with `:= 1` in a used TryFunction.
fn every<'a>(at: (&'a str, &'a str, i32, &'a str)) -> impl Iterator<Item = Cell<'a>> {
    (WRITES.iter()).map(move |&(call, frame, x)| (at.0, at.1, at.2, at.3, call, frame, x))
}
fn one<'a>(at: (&'a str, &'a str, i32, &'a str)) -> impl Iterator<Item = Cell<'a>> {
    every(at).take(1)
}

#[test]
fn each_measured_key_layout_is_served_with_every_write() {
    let wrong = wrong(OPENED.iter().flat_map(|k| every((k, "open", 0, "field"))), true);
    assert!(wrong.is_empty(), "{wrong:#?}");
}

/// Also with a record and a route that other layouts have cells for.
#[test]
fn a_key_layout_without_a_cell_is_refused() {
    let mut out = Vec::new();
    for keys in WITHOUT_CELL {
        for (state, route) in [("open", "field"), ("findfirst", "field"), ("open", "keyindex")] {
            out.extend(wrong(one((keys, state, 0, route)), false));
        }
    }
    assert!(out.is_empty(), "{out:#?}");
}

#[test]
fn the_record_state_and_the_current_key_are_no_fact() {
    let mut out = Vec::new();
    for state in STATES_OF_CELLS.into_iter().chain(OTHER_STATES) {
        for (keys, key) in [(ALONE, 0), (ALONE_BESIDE_KEY, 0), (ALONE_BESIDE_KEY, 2), (STATES, 2)] {
            out.extend(wrong(one((keys, state, key, "field")), true));
        }
    }
    for state in STATES_OF_CELLS {
        for keys in OPENED {
            out.extend(wrong(one((keys, state, 0, "field")), true));
        }
    }
    assert!(out.is_empty(), "{out:#?}");
}

#[test]
fn the_route_and_an_earlier_write_are_no_fact() {
    let mut out = Vec::new();
    // The state takes the FieldRef again: after the filter, and between FindSet and Next.
    for state in ["after_filter", "between"] {
        out.extend(wrong(one((ALONE, state, 0, "early")), true));
    }
    for route in ROUTES {
        for state in STATES_OF_CELLS {
            for (keys, key) in [(ALONE, 0), (ALONE_BESIDE_KEY, 2), (STATES, 3)] {
                out.extend(wrong(one((keys, state, key, route)), true));
            }
        }
        for keys in OPENED {
            out.extend(wrong(one((keys, "open", 0, route)), true));
        }
    }
    assert!(out.is_empty(), "{out:#?}");
}

/// Every state of `states` on three key layouts, answered as `served` says.
fn states_wrong(states: &[&str], served: bool) -> Vec<String> {
    let mut out = Vec::new();
    for state in states {
        for (keys, key) in [(ALONE, 0), (ALONE_BESIDE_KEY, 2), (STATES, 2)] {
            out.extend(wrong(one((keys, state, key, "field")), served));
        }
    }
    out
}

#[test]
fn a_changed_key_and_an_initvalue_on_another_field_are_no_fact() {
    let out = states_wrong(&KEY_AND_INITVALUE_STATES, true);
    assert!(out.is_empty(), "{out:#?}");
}

#[test]
fn an_initvalue_on_the_date_field_is_refused() {
    let out = states_wrong(&UNMEASURED_STATES, false);
    assert!(out.is_empty(), "{out:#?}");
}

/// RecordRef.FieldIndex(2) of a table whose key is its field 2, a Date: Business Central lists the key first, so index 2 is field 1,
/// a Boolean (corpus PR 2321, FieldIndexKeyOrder; issue 10886). The Integer write through it is no Date write: Business Central's
/// Boolean answer, or a refusal, never the Date error (pull request 10784, review round 4).
#[test]
fn fieldindex_follows_the_key_and_reaches_the_boolean() {
    let src = r#"
table 50739 ShiftedRow { fields { field(1; Flag; Boolean) { } field(2; D2; Date) { } field(3; Id; Integer) { } } keys { key(PK; D2) { Clustered = true; } } }
codeunit 50740 C
{
    [TryFunction]
    local procedure TryAssign(var FR: FieldRef; X: Integer)
    begin
        FR.Value := X;
    end;
    procedure Write(): Text
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::ShiftedRow);
        FR := RR.FieldIndex(2);
        if not TryAssign(FR, 1) then
            exit(Format(FR.Number) + ' ' + GetLastErrorCode());
        exit(Format(FR.Number) + ' ' + Format(FR.Value));
    end;
}
"#;
    match al_testkit::run_with(src, "C", "Write", vec![]).map(|r| r.0) {
        Ok(Value::Text(t)) => assert_eq!(t.as_str(), "1 Yes"),
        Err(Signal::Unsupported(why)) => assert!(!why.to_string().contains("to Date"), "{why}"),
        other => panic!("{other:?}"),
    }
}
