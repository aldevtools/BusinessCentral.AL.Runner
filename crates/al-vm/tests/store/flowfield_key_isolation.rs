//! `Get`, `Find`, `ReadIsolation` and `LockTable` on a record sorted by a lookup FlowField: the looked up values decide
//! the place of a row, whatever their type, their number or the app that declares the field (assumption
//! `flowfield-lookup-key-isolation`, corpus PR 3013 "RIM Matrix Tests").

use al_testkit::text;

const SRC: &str = r#"
table 69980 "IM Head"
{
    fields { field(1; "Code"; Code[10]) { } field(2; OnDate; Date) { } field(3; AtTime; DateTime) { } field(4; Rank; Code[10]) { } field(5; Flag; Boolean) { } field(6; No; Integer) { } }
    keys { key(PK; "Code") { } }
}
table 69981 "IM Line"
{
    fields
    {
        field(1; Doc; Code[10]) { }
        field(2; D; Date) { FieldClass = FlowField; CalcFormula = lookup("IM Head".OnDate where("Code" = field(Doc))); }
        field(3; T; DateTime) { FieldClass = FlowField; CalcFormula = lookup("IM Head".AtTime where("Code" = field(Doc))); }
        field(4; C; Code[10]) { FieldClass = FlowField; CalcFormula = lookup("IM Head".Rank where("Code" = field(Doc))); }
        field(6; N; Integer) { FieldClass = FlowField; CalcFormula = lookup("IM Head".No where("Code" = field(Doc))); }
        field(5; B; Boolean) { FieldClass = FlowField; CalcFormula = lookup("IM Head".Flag where("Code" = field(Doc))); }
        field(7; G; Code[10]) { }
    }
    keys { key(PK; Doc) { } }
}
tableextension 69982 "IM Line Ext" extends "IM Line"
{
    fields { field(69980; X; Date) { FieldClass = FlowField; CalcFormula = lookup("IM Head".OnDate where("Code" = field(Doc))); } }
}
codeunit 69983 "IM Probe"
{
    local procedure Add(No: Code[10]; OnDate: Date; Rank: Code[10]; Flag: Boolean)
    var H: Record "IM Head"; L: Record "IM Line";
    begin
        H."Code" := No; H.OnDate := OnDate; H.AtTime := CreateDateTime(OnDate, 120000T); H.Rank := Rank; H.Flag := Flag; H.No := Date2DMY(OnDate, 1); H.Insert();
        L.Doc := No; L.Insert();
    end;

    local procedure Seed()
    begin
        Add('A', 20260110D, 'C9', true); Add('B', 20260105D, 'C5', false); Add('C', 20260107D, 'C1', true);
    end;

    procedure Run(): Text
    var
        L: Record "IM Line";
        M: Record "IM Line";
        H: Record "IM Head";
        Ref: RecordRef;
        Result: Text;
    begin
        Seed();
        BODY
        exit(Result);
    end;
}
"#;

fn run(body: &str) -> Result<al_builtins::value::Value, al_builtins::native::Signal> {
    al_testkit::run_in(&SRC.replace("BODY", body), "IM Probe", "Run")
}

#[track_caller]
fn gives(body: &str, want: &str) {
    assert_eq!(text(run(body)), want, "{body}");
}

/// A DateTime lookup, two lookups in one key, a lookup of a table extension and a Boolean lookup, with the rows in the
/// order of each.
const KEYS: [(&str, [&str; 3]); 4] = [
    ("T", ["B", "C", "A"]),
    ("D, C", ["B", "C", "A"]),
    ("X", ["B", "C", "A"]),
    ("B", ["B", "A", "C"]),
];

#[test]
fn get_and_every_find_form_read_the_row_on_each_lookup_key() {
    for (key, [first, mid, last]) in KEYS {
        let start = format!("L.SetCurrentKey({key}); L.Get('{mid}');");
        gives(&format!("{start} L.Next(); Result := L.Doc;"), last);
        gives(&format!("{start} L.Next(-1); Result := L.Doc;"), first);
        for (form, want) in [
            ("", mid),
            ("'='", mid),
            ("'=>'", mid),
            ("'=<'", mid),
            ("'>'", last),
            ("'<'", first),
        ] {
            gives(&format!("{start} L.Find({form}); Result := L.Doc;"), want);
        }
    }
}

#[test]
fn read_isolation_and_lock_table_change_no_row_on_each_lookup_key() {
    for (key, [first, _, _]) in KEYS {
        for lock in ["L.ReadIsolation(IsolationLevel::ReadCommitted);", "L.LockTable();"] {
            gives(
                &format!("L.SetCurrentKey({key}); {lock} L.FindFirst(); Result := L.Doc;"),
                first,
            );
        }
    }
}

/// No cell has `>` or `<` after another variable wrote the table: the refusal of the key stays, as under Code lookups.
/// The `=` forms still run.
#[test]
fn find_greater_or_less_after_another_variable_wrote_the_table_refuses() {
    for (key, [_, mid, _]) in KEYS {
        let start = format!("L.SetCurrentKey({key}); L.Get('{mid}'); M.Doc := 'Z'; M.Insert();");
        for form in ["'>'", "'<'"] {
            let r = run(&format!("{start} if L.Find({form}) then;"));
            assert!(
                matches!(r, Err(al_builtins::native::Signal::Unsupported(_))),
                "{key} {form}: {r:?}"
            );
        }
        gives(&format!("{start} L.Find('=>'); Result := L.Doc;"), mid);
    }
}

#[track_caller]
fn refuses(body: &str) {
    let r = run(body);
    assert!(
        matches!(r, Err(al_builtins::native::Signal::Unsupported(_))),
        "{body}: {r:?}"
    );
}

const LOCKS: [&str; 3] = [
    "L.ReadIsolation(IsolationLevel::UpdLock);",
    "if L.ReadIsolation() = IsolationLevel::UpdLock then;",
    "L.LockTable();",
];

/// Directly after a `FindSet` or a `Get`, under each lookup type, `Next` and `Find` go on
/// (corpus-pr3013:"RIF Lock After Read Tests"/LockAfterRead_DateKey, one test per key type).
#[test]
fn a_lock_directly_after_a_read_keeps_the_walk() {
    for lock in LOCKS {
        for (key, [first, mid, last]) in KEYS {
            gives(
                &format!("L.SetCurrentKey({key}); L.FindSet(); {lock} L.Next(); Result := L.Doc;"),
                mid,
            );
            gives(
                &format!("L.SetCurrentKey({key}); L.Get('{mid}'); {lock} L.Find('='); L.Next(); Result := L.Doc;"),
                last,
            );
            gives(
                &format!("L.SetCurrentKey({key}); {lock} L.FindSet(); repeat Result += L.Doc; until L.Next() = 0;"),
                &format!("{first}{mid}{last}"),
            );
        }
    }
}

/// No cell has a set or a lock after a `Next`, after a write since the read, or a set to another level.
#[test]
fn a_lock_no_cell_has_after_a_read_keeps_the_refusal() {
    for (key, _) in KEYS {
        let read = format!("L.SetCurrentKey({key}); L.FindSet();");
        for lock in [LOCKS[0], LOCKS[2]] {
            refuses(&format!("{read} L.Next(); {lock}"));
            refuses(&format!("{read} M.Doc := 'Z'; M.Insert(); {lock}"));
        }
        for level in ["RepeatableRead", "Default"] {
            refuses(&format!("{read} L.ReadIsolation(IsolationLevel::{level});"));
        }
    }
}

/// No cell has `>` or `<` after a write since the read, under a Code or a Date lookup.
#[test]
fn find_greater_or_less_after_a_write_since_the_read_refuses() {
    let writes = [
        "H.Get('A'); H.Rank := 'C0'; H.OnDate := 20260101D; H.Modify();",
        "M.Get('A'); M.G := 'Z'; M.Modify();",
        "M.Doc := 'Z'; M.Insert();",
        "M.Get('A'); M.Delete();",
    ];
    for key in ["C", "D"] {
        for read in ["L.FindFirst();", "L.FindSet();", "L.Get('C');"] {
            for write in writes {
                for form in ["'>'", "'<'"] {
                    refuses(&format!(
                        "L.SetCurrentKey({key}); {read} {write} if L.Find({form}) then;"
                    ));
                }
            }
        }
    }
}

/// BC finds nothing here (a Boolean lookup, the primary key assigned, the lookups not read), though the row's looked up
/// value is blank too.
#[test]
fn find_equal_on_an_assigned_key_with_an_unread_blank_lookup_refuses() {
    for form in ["", "'='"] {
        let r = run(&format!(
            "L.SetCurrentKey(B); L.Doc := 'B'; if L.Find({form}) then Result := L.Doc;"
        ));
        assert!(
            matches!(r, Err(al_builtins::native::Signal::Unsupported(_))),
            "{form}: {r:?}"
        );
    }
}

#[test]
fn a_recordref_find_equal_runs_on_a_blank_row_that_a_read_filled() {
    gives(
        "L.SetCurrentKey(B); L.FindFirst(); Ref.GetTable(L); Result := Format(Ref.Find('='), 0, 9) + L.Doc;",
        "trueB",
    );
}

/// `L` after a find of the one row C under the Integer lookup, the filter taken off again.
const AFTER_ONE_KEY: &str = "L.SetCurrentKey(N); L.SetRange(Doc, 'C'); L.FindFirst(); L.SetRange(Doc);";

/// Every `Find` form that starts from the buffer, on the Record and through `Ref`, is refused after `start`.
#[track_caller]
fn no_find_runs_after(start: &str) {
    for form in ["", "'='", "'=>'", "'=<'", "'>'", "'<'"] {
        for call in [
            format!("if L.Find({form}) then;"),
            format!("Ref.GetTable(L); if Ref.Find({form}) then;"),
        ] {
            let r = run(&format!("{start} {call}"));
            assert!(
                matches!(r, Err(al_builtins::native::Signal::Unsupported(_))),
                "{start} {call}: {r:?}"
            );
        }
    }
}

/// BC leaves the lookups blank after a find of one primary key and starts there; the runner's buffer holds the value.
#[test]
fn no_find_runs_after_a_find_of_one_primary_key() {
    no_find_runs_after(AFTER_ONE_KEY);
    for form in ["'=>'", "'=<'"] {
        let r = run(&format!(
            "Ref.Open(Database::\"IM Line\"); Ref.SetView('SORTING(N)'); Ref.Field(1).SetRange('C'); Ref.FindFirst(); \
             Ref.Field(1).SetRange(); if Ref.Find({form}) then;"
        ));
        assert!(
            matches!(r, Err(al_builtins::native::Signal::Unsupported(_))),
            "{form}: {r:?}"
        );
    }
}

/// No cell measures these buffers: a read under another key, a key field or the lookup assigned after the read.
#[test]
fn no_find_runs_from_a_buffer_no_cell_measures() {
    for start in [
        "L.Get('C'); L.SetCurrentKey(N);",
        "L.SetCurrentKey(D); L.Get('C'); L.SetCurrentKey(N);",
        "L.SetCurrentKey(N); L.Get('C'); L.Doc := 'A';",
        "L.SetCurrentKey(N); L.Get('C'); L.N := 5;",
        "L.SetCurrentKey(N); L.N := 5;",
    ] {
        no_find_runs_after(start);
    }
}

/// No cell measures a buffer that another variable's fields went into, though its lookups are blank.
#[test]
fn no_find_runs_from_a_buffer_copied_from_another_variable() {
    for start in [
        "M.Doc := 'C'; L.SetCurrentKey(N); L := M;",
        "M.Doc := 'C'; L.SetCurrentKey(N); L.TransferFields(M);",
        "L.SetCurrentKey(N); L := M;",
    ] {
        no_find_runs_after(start);
    }
}

/// A `Next` that reads no row and a `Modify` leave the buffer of the read: an assignment before them still shows.
#[test]
fn no_find_runs_after_an_assignment_that_no_read_followed() {
    for start in [
        "L.SetCurrentKey(N); L.FindLast(); L.N := 99; if L.Next() <> 0 then Error('moved');",
        "L.SetCurrentKey(N); L.Get('C'); L.N := 5; L.Modify();",
    ] {
        no_find_runs_after(start);
    }
}

/// Measured: `Next` past the end keeps the row, and a filter set and taken off after the read moves nothing.
#[test]
fn a_find_runs_after_next_past_the_end_and_after_a_filter() {
    gives(
        "L.SetCurrentKey(N); L.FindLast(); L.Next(); L.Find('=>'); Result := L.Doc;",
        "A",
    );
    gives(
        "L.SetCurrentKey(N); L.Get('C'); L.SetRange(Doc, 'C'); L.SetRange(Doc); L.Find('=>'); Result := L.Doc;",
        "C",
    );
}
