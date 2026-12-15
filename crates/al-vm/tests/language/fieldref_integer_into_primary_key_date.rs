//! `FieldRef.Value(X)` and `FieldRef.Value := X` with `X` the Integer 0, 1 or 31 on a Date field of the primary key (issue 9264,
//! assumption `fieldref-value-integer-into-date`): for each key layout, the writes, routes, current keys and record states a cell
//! of corpus PR 2220 (at c697211c), 2259 (at 902c51a2), 2273 (open, at 46a8f720) or 2276 (open, at 71073498) has, and no other
//! crossing of them. Every refusal is main's.

use al_builtins::native::Signal;
use al_builtins::value::Value;

const SRC: &str = r#"
// One table for each key layout, the Date field `D`.
table 50737 KeyRow { fields { field(1; D; Date) { } field(2; A; Integer) { } field(3; B; Integer) { } field(4; C; Integer) { } field(5; F; Decimal) { } } keys { KEYS } }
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
        KR: KeyRef;
        FR: FieldRef;
        Ok: Boolean;
        First: Integer;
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
        end else begin
            RR.Open(Database::KeyRow);
            if CurrentKey > 0 then
                RR.CurrentKeyIndex(CurrentKey);
        end;
        case Route of
            'early': FR := RR.Field(1);
            'early_kref': KR := RR.KeyIndex(1);
        end;
        case State of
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
            'field': FR := RR.Field(1);
            'early_kref': FR := KR.FieldIndex(PLACE);
            'second', 'second_other':
                begin
                    FR := RR.Field(1);
                    if Route = 'second' then
                        First := 1;
                    Ok := TryAssign(FR, First);
                end;
            'fieldindex': FR := RR.FieldIndex(1);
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
const NOT_CLUSTERED: &str = "key(PK; D) { Clustered = false; } key(S; B) { Clustered = true; }";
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

/// The writes of the control cell of corpus PR 2273, and the other six of the twelve.
const CONTROL: [(&str, &str, i32); 6] = [
    (":=", "try", 0),
    (":=", "try", 1),
    ("value", "try", 1),
    (":=", "assert", 1),
    ("value", "assert", 1),
    ("value", "assert", 31),
];
const OTHER_WRITES: [(&str, &str, i32); 6] = [
    ("value", "try", 0),
    (":=", "assert", 0),
    ("value", "assert", 0),
    (":=", "try", 31),
    ("value", "try", 31),
    (":=", "assert", 31),
];
const READS: [&str; 4] = ["findfirst", "get", "findsetnext", "new"];
const ROUTES: [&str; 3] = ["field", "keyindex", "keyref"];

/// `(keys, state, current key, route)` with every write, or with each of `writes`.
fn every<'a>(at: (&'a str, &'a str, i32, &'a str)) -> impl Iterator<Item = Cell<'a>> {
    cells(at, &CONTROL).chain(cells(at, &OTHER_WRITES))
}
fn cells<'a>(
    at: (&'a str, &'a str, i32, &'a str),
    writes: &'a [(&'a str, &'a str, i32)],
) -> impl Iterator<Item = Cell<'a>> {
    (writes.iter()).map(move |&(call, frame, x)| (at.0, at.1, at.2, at.3, call, frame, x))
}
/// The one write `:= 1` in a used TryFunction, for the crossings no cell has.
fn one<'a>(at: (&'a str, &'a str, i32, &'a str)) -> impl Iterator<Item = Cell<'a>> {
    cells(at, &CONTROL[1..2])
}

#[test]
fn each_key_layout_is_served_with_every_write_on_an_opened_ref() {
    let wrong = wrong(OPENED.iter().flat_map(|k| every((k, "open", 0, "field"))), true);
    assert!(wrong.is_empty(), "{wrong:#?}");
}

#[test]
fn a_field_reached_through_the_key_is_served_in_the_measured_layouts_only() {
    let mut out = Vec::new();
    for route in ["keyindex", "keyref"] {
        for keys in [ALONE, SECOND_OF_THREE] {
            out.extend(wrong(every((keys, "open", 0, route)), true));
        }
        for keys in [SECOND_OF_TWO, FIRST_OF_TWO, THIRD_OF_FOUR, PLAIN, SUM, NOT_CLUSTERED] {
            out.extend(wrong(one((keys, "open", 0, route)), false));
        }
        out.extend(wrong(one((STATES, "findfirst", 2, route)), false));
        out.extend(wrong(one((ALONE_BESIDE_KEY, "findfirst", 0, route)), false));
    }
    assert!(out.is_empty(), "{out:#?}");
}

#[test]
fn the_record_states_are_served_on_their_key_layouts_only() {
    let mut out = Vec::new();
    for state in READS {
        // The Date alone in the primary key: the primary key current, or the key beside it, by every route.
        for route in ROUTES {
            out.extend(wrong(every((ALONE, state, 0, route)), true));
            out.extend(wrong(every((ALONE_BESIDE_KEY, state, 2, route)), true));
        }
        // Second of two and alone in a secondary key: either secondary key current.
        for key in [2, 3] {
            out.extend(wrong(every((STATES, state, key, "field")), true));
        }
        out.extend(wrong(one((STATES, state, 0, "field")), false));
        // The same state in another layout.
        for keys in [
            SECOND_OF_TWO,
            SECOND_AND_KEY,
            FIRST_OF_TWO,
            SECOND_OF_THREE,
            PLAIN,
            SUM,
            NOT_CLUSTERED,
        ] {
            out.extend(wrong(one((keys, state, 0, "field")), false));
        }
        out.extend(wrong(one((SECOND_AND_KEY, state, 2, "field")), false));
    }
    assert!(out.is_empty(), "{out:#?}");
}

/// Corpus PR 2273's control cell: the key beside the primary key, the primary key current, a row by FindFirst, six writes.
#[test]
fn the_control_cell_is_served_with_its_six_writes_only() {
    let control = (ALONE_BESIDE_KEY, "findfirst", 0, "field");
    let mut out = wrong(cells(control, &CONTROL), true);
    out.extend(wrong(cells(control, &OTHER_WRITES), false));
    for state in ["open", "get", "findsetnext", "new"] {
        out.extend(wrong(one((ALONE_BESIDE_KEY, state, 0, "field")), false));
    }
    assert!(out.is_empty(), "{out:#?}");
}

#[test]
fn another_record_state_is_refused_in_every_key_layout() {
    let mut out = Vec::new();
    for state in [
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
    ] {
        for (keys, key) in [(ALONE_BESIDE_KEY, 2), (STATES, 2), (SECOND_OF_TWO, 0)] {
            out.extend(wrong(one((keys, state, key, "field")), false));
        }
    }
    // The cells filter and write the Id field, the table's first Integer in no key, so `findfirst_b` and `new_b` are refused; a
    // Record variable that ran nothing before GetTable has another history than an opened ref.
    for state in [
        "findfirst_alone",
        "findfirst_b",
        "findfirst_range",
        "findlast",
        "findset",
        "filter",
        "init",
        "new_b",
        "written",
        "gettable",
    ] {
        out.extend(wrong(one((ALONE, state, 0, "field")), false));
    }
    // The layouts with a secondary key and a state of their own have no cell on an opened ref with another current key.
    out.extend(wrong(one((STATES, "open", 0, "field")), false));
    out.extend(wrong(one((STATES, "open", 2, "field")), false));
    out.extend(wrong(one((ALONE_BESIDE_KEY, "open", 2, "field")), false));
    out.extend(wrong(one((SECOND_AND_KEY, "open", 2, "field")), false));
    assert!(out.is_empty(), "{out:#?}");
}

/// The cells step off the first row by one `Next()` after `FindSet()`, both without an argument.
#[test]
fn another_step_after_find_set_is_refused() {
    let mut out = Vec::new();
    for state in [
        "findset_next0",
        "findset_next1",
        "findset_next2",
        "findset_next_end",
        "findset_update_next",
    ] {
        for (keys, key) in [(ALONE, 0), (ALONE_BESIDE_KEY, 2), (STATES, 2)] {
            out.extend(wrong(one((keys, state, key, "field")), false));
        }
    }
    assert!(out.is_empty(), "{out:#?}");
}

/// The cells write into the buffer as it came from `GetTable`.
#[test]
fn a_buffer_changed_after_get_table_is_refused() {
    let mut out = Vec::new();
    for state in ["get_date", "get_date_validate", "get_b"] {
        for (keys, key) in [(ALONE, 0), (ALONE_BESIDE_KEY, 2), (STATES, 2)] {
            out.extend(wrong(one((keys, state, key, "field")), false));
        }
    }
    assert!(out.is_empty(), "{out:#?}");
}

/// The new record of the cells has its Id from a FieldRef, in a table without an `InitValue`.
#[test]
fn a_new_record_of_a_table_with_an_init_value_is_refused() {
    let mut out = Vec::new();
    for state in ["initvalue_init", "initvalue_new"] {
        for (keys, key) in [(ALONE, 0), (ALONE_BESIDE_KEY, 2)] {
            out.extend(wrong(one((keys, state, key, "field")), false));
        }
    }
    assert!(out.is_empty(), "{out:#?}");
}

/// `RecordRef.FieldIndex` has cells on the Date alone in the primary key only: an opened ref and a row by FindFirst (corpus PR 2276).
#[test]
fn a_field_reached_by_field_index_is_served_in_its_two_cells_only() {
    let mut out = Vec::new();
    for state in ["open", "findfirst"] {
        out.extend(wrong(every((ALONE, state, 0, "fieldindex")), true));
    }
    for state in ["get", "findsetnext", "new"] {
        out.extend(wrong(one((ALONE, state, 0, "fieldindex")), false));
    }
    for keys in OPENED.into_iter().filter(|k| *k != ALONE) {
        out.extend(wrong(one((keys, "open", 0, "fieldindex")), false));
    }
    for state in READS {
        out.extend(wrong(one((ALONE_BESIDE_KEY, state, 2, "fieldindex")), false));
        out.extend(wrong(one((STATES, state, 2, "fieldindex")), false));
    }
    out.extend(wrong(one((ALONE_BESIDE_KEY, "findfirst", 0, "fieldindex")), false));
    assert!(out.is_empty(), "{out:#?}");
}

/// A FieldRef taken before the read, and a second write after a failed one, have cells on the Date alone in the primary key only
/// (corpus PR 2276).
#[test]
fn an_early_field_ref_and_a_second_write_are_served_in_their_cells_only() {
    let mut out = Vec::new();
    for (state, route) in [
        ("findfirst", "early"),
        ("findsetnext", "early"),
        ("findfirst", "second"),
    ] {
        out.extend(wrong(every((ALONE, state, 0, route)), true));
        out.extend(wrong(one((ALONE_BESIDE_KEY, state, 2, route)), false));
        out.extend(wrong(one((STATES, state, 2, route)), false));
    }
    for (state, route) in [
        ("new", "early"),
        ("open", "second"),
        ("findsetnext", "second"),
        ("new", "second"),
        ("get", "second"),
        ("findfirst", "second_other"),
        ("between", "field"),
        ("findfirst", "early_kref"),
        ("findsetnext", "early_kref"),
    ] {
        out.extend(wrong(one((ALONE, state, 0, route)), false));
    }
    for keys in [SECOND_OF_TWO, THIRD_OF_FOUR, PLAIN] {
        out.extend(wrong(one((keys, "open", 0, "second")), false));
    }
    assert!(out.is_empty(), "{out:#?}");
}
