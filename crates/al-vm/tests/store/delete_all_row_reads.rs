//! The reads that the row code of a descending DeleteAll may make (records/delete_all_order.rs
//! `row_code_read_starts`, assumption `delete-all-webhook-is-empty`) where the corpus does not reach: the reads of
//! corpus-pr2642:"DRO Probe" (DeleteAllRowCodeReads.al) and the shapes next to them that stay refused.

use al_builtins::assumptions::{Assumption, take_hits};
use al_builtins::native::Signal;
use al_testkit::text;

const SRC: &str = r#"
table 69820 "RR Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Others; Integer) { FieldClass = FlowField; CalcFormula = count("RR Other"); }
        field(3; Total; Integer) { FieldClass = FlowField; CalcFormula = sum("RR Other".Id); }
    }
    keys { key(PK; Id) { Clustered = true; } }
    trigger OnDelete()
    var Ctl: Codeunit "RR Ctl";
    begin
        if Ctl.Place() = 'T' then Ctl.Read(Rec);
    end;
}
table 69821 "RR Other" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
table 403 "Change Log Setup (Table)" { fields { field(1; "Table No."; Integer) { } } keys { key(PK; "Table No.") { } } }
codeunit 69822 "RR Ctl"
{
    SingleInstance = true;
    var
        Cached: Record "Change Log Setup (Table)" temporary;
        At: Text;
        Kind: Text;
        Log: Text;

    procedure Set(NewPlace: Text; NewKind: Text)
    begin
        At := NewPlace; Kind := NewKind; Log := '';
        Cached."Table No." := 1;
        if Cached.Insert() then;
    end;
    procedure Place(): Text begin exit(At); end;
    procedure Take(): Text begin exit(Log); end;

    procedure Read(var Row: Record "RR Row")
    var Other: Record "RR Other"; Own: Record "RR Row"; RR: RecordRef;
    begin
        case Kind of
            'isempty': if Other.IsEmpty() then;
            'filtered isempty': begin Other.SetRange(Id, 9); if Other.IsEmpty() then; end;
            'count': if Other.Count() = 0 then;
            'get': Other.Get(2);
            'findfirst': Other.FindFirst();
            'findset': begin Other.FindSet(); repeat until Other.Next() = 0; end;
            'recordref count': begin RR.Open(Database::"RR Other"); if RR.Count() = 0 then; end;
            'flowfield': Row.CalcFields(Others);
            'own isempty': if Own.IsEmpty() then;
            'own count': if Own.Count() = 0 then;
            'own findset': begin if Own.FindSet() then repeat until Own.Next() = 0; end;
            'cached get': Cached.Get(1);
            'findlast': Other.FindLast();
            'range isempty': begin Other.SetRange(Id, 1, 2); if Other.IsEmpty() then; end;
            'filtered count': begin Other.SetRange(Id, 1); if Other.Count() = 0 then; end;
            'get not found': if Other.Get(9) then;
            'descending findfirst': begin Other.Ascending(false); Other.FindFirst(); end;
            'own findfirst': Own.FindFirst();
            'recordref isempty': begin RR.Open(Database::"RR Other"); if RR.IsEmpty() then; end;
            'sum': Row.CalcFields(Total);
        end;
        Log += Format(Row.Id);
    end;
}
codeunit 69823 "RR Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"RR Row", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure Before(var Rec: Record "RR Row")
    var Ctl: Codeunit "RR Ctl";
    begin
        if Ctl.Place() = 'B' then Ctl.Read(Rec);
    end;
    [EventSubscriber(ObjectType::Table, Database::"RR Row", 'OnAfterDeleteEvent', '', false, false)]
    local procedure After(var Rec: Record "RR Row")
    var Ctl: Codeunit "RR Ctl";
    begin
        if Ctl.Place() = 'A' then Ctl.Read(Rec);
    end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseDelete: Boolean)
    begin
        if TableId = Database::"RR Row" then OnDatabaseDelete := true;
    end;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseDelete', '', false, false)]
    local procedure OnDbDelete(RecRef: RecordRef)
    var Ctl: Codeunit "RR Ctl"; Row: Record "RR Row";
    begin
        if Ctl.Place() <> 'd' then exit;
        RecRef.SetTable(Row);
        Ctl.Read(Row);
    end;
}
codeunit 69824 C
{
    procedure Go(Place: Text; Kind: Text; Run: Boolean): Text
    var Row: Record "RR Row"; Other: Record "RR Other"; Ctl: Codeunit "RR Ctl"; i: Integer;
    begin
        for i := 1 to 3 do begin
            Row.Id := i; Row.Insert(false);
            Other.Id := i; Other.Insert(false);
        end;
        Ctl.Set(Place, Kind);
        Row.Ascending(false);
        Row.DeleteAll(Run);
        exit(Ctl.Take());
    end;
}
"#;

fn go(place: &str, kind: &str, run: bool) -> Result<al_builtins::value::Value, Signal> {
    use al_builtins::value::Value;
    let args = vec![Value::Text(place.into()), Value::Text(kind.into()), Value::Boolean(run)];
    al_testkit::run_with(SRC, "C", "Go", args).map(|(v, _)| v)
}

const MEASURED: [&str; 11] = [
    "isempty",
    "filtered isempty",
    "count",
    "get",
    "findfirst",
    "findset",
    "recordref count",
    "flowfield",
    "own isempty",
    "own count",
    "own findset",
];

#[test]
fn the_measured_reads_keep_the_scan_order_at_the_four_places() {
    let mut cells: Vec<(&str, &str, bool)> = Vec::new();
    for kind in MEASURED {
        cells.extend(["B", "T", "d", "A"].map(|place| (place, kind, true)));
        cells.push(("d", kind, false));
    }
    cells.push(("d", "cached get", true));
    cells.push(("d", "cached get", false));
    let mut wrong = Vec::new();
    for (place, kind, run) in cells {
        take_hits();
        let r = go(place, kind, run);
        let flagged = take_hits().contains(&Assumption::DeleteAllWebhookIsEmpty);
        if !matches!(&r, Ok(v) if text(Ok(v.clone())) == "321") || !flagged {
            wrong.push(format!("{place} {kind} {run}: {r:?}, flagged {flagged}"));
        }
    }
    assert!(wrong.is_empty(), "{wrong:#?}");
}

#[test]
fn the_reads_next_to_the_measured_ones_stay_refused() {
    let mut cells: Vec<(&str, &str, bool)> = [
        "findlast",
        "range isempty",
        "filtered count",
        "get not found",
        "descending findfirst",
        "own findfirst",
        "recordref isempty",
        "sum",
    ]
    .map(|kind| ("T", kind, true))
    .to_vec();
    // DeleteAll(false) was probed with the read in OnDatabaseDelete only; the cached Get there only.
    cells.extend([
        ("B", "get", false),
        ("A", "get", false),
        ("T", "cached get", true),
        ("B", "cached get", true),
    ]);
    let mut wrong = Vec::new();
    for (place, kind, run) in cells {
        match go(place, kind, run) {
            Err(Signal::Unsupported(m)) if m.starts_with("DeleteAll with delete events") => {}
            other => wrong.push(format!("{place} {kind} {run}: {other:?}")),
        }
    }
    assert!(wrong.is_empty(), "{wrong:#?}");
}
