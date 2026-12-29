//! `Get`, `Find`, `ReadIsolation` and `LockTable` on a record sorted by a lookup FlowField: the looked up values decide
//! the place of a row, whatever their type, their number or the app that declares the field (assumption
//! `flowfield-lookup-key-isolation`, corpus PR 3013 "RIM Matrix Tests").

use al_testkit::text;

const SRC: &str = r#"
table 69980 "IM Head"
{
    fields { field(1; "Code"; Code[10]) { } field(2; OnDate; Date) { } field(3; AtTime; DateTime) { } field(4; Rank; Code[10]) { } field(5; Flag; Boolean) { } }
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
        field(5; B; Boolean) { FieldClass = FlowField; CalcFormula = lookup("IM Head".Flag where("Code" = field(Doc))); }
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
        H."Code" := No; H.OnDate := OnDate; H.AtTime := CreateDateTime(OnDate, 120000T); H.Rank := Rank; H.Flag := Flag; H.Insert();
        L.Doc := No; L.Insert();
    end;

    local procedure Seed()
    begin
        Add('A', 20260110D, 'C9', true); Add('B', 20260105D, 'C5', false); Add('C', 20260107D, 'C1', true);
    end;

    procedure Run(): Text
    var
        L: Record "IM Line";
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
