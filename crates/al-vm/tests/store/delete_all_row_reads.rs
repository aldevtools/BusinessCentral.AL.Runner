//! The reads that the row code of a descending DeleteAll may make (records/delete_all_order.rs
//! `row_code_read_starts`, assumptions `delete-all-webhook-is-empty` and
//! `delete-all-change-log-setup-get`) where the corpus does not reach: the reads of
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
        field(4; Grp; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } key(ByGrp; Grp) { } }
    trigger OnDelete()
    var Ctl: Codeunit "RR Ctl";
    begin
        if Ctl.Place() in ['T', 'T then A'] then Ctl.Read(Rec);
        if Ctl.Place() = 'X' then Ctl.Read(xRec);
    end;
}
table 69821 "RR Other"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; RowCount; Integer) { FieldClass = FlowField; CalcFormula = count("RR Row"); }
    }
    keys { key(PK; Id) { Clustered = true; } }
}
table 69825 "RR Empty" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
table 69826 "RR Code" { fields { field(1; Id; Code[10]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 403 "Change Log Setup (Table)" { fields { field(1; "Table No."; Integer) { } } keys { key(PK; "Table No.") { } } }
codeunit 69822 "RR Ctl"
{
    SingleInstance = true;
    var
        Cached: Record "Change Log Setup (Table)" temporary;
        Statement: Record "RR Row";
        KeptOwn: Record "RR Row";
        KeptOther: Record "RR Other";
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

    // The DeleteAll of a record that its row code can reach.
    procedure DeleteThroughGlobal()
    begin
        Statement.Ascending(false);
        Statement.DeleteAll(true);
    end;

    local procedure FindsNext()
    var Other: Record "RR Other";
    begin
        Other.FindSet();
    end;

    local procedure NextAlone()
    var Other: Record "RR Other";
    begin
        if Other.Next() = 0 then;
    end;

    // The Next of a FindSet that ran at the place before.
    procedure NextOfKept()
    begin
        case Kind of
            'kept own findset': if KeptOwn.Next() = 0 then;
            'kept findset': if KeptOther.Next() = 0 then;
        end;
    end;

    procedure Read(var Row: Record "RR Row")
    var
        Other: Record "RR Other"; Other2: Record "RR Other"; Own: Record "RR Row"; Empty: Record "RR Empty";
        ByCode: Record "RR Code"; RR: RecordRef; Id: RecordId;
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
            'filtered isempty, found': begin Other.SetRange(Id, 1); if Other.IsEmpty() then; end;
            'empty isempty': if Empty.IsEmpty() then;
            'empty count': if Empty.Count() = 0 then;
            'findset, other record get, next': begin Other.FindSet(); Other2.Get(3); if Other.Next() = 0 then; end;
            'findlast': Other.FindLast();
            'range isempty': begin Other.SetRange(Id, 1, 2); if Other.IsEmpty() then; end;
            'filtered count': begin Other.SetRange(Id, 1); if Other.Count() = 0 then; end;
            'get not found': if Other.Get(9) then;
            'descending findfirst': begin Other.Ascending(false); Other.FindFirst(); end;
            'own findfirst': Own.FindFirst();
            'recordref isempty': begin RR.Open(Database::"RR Other"); if RR.IsEmpty() then; end;
            'sum': Row.CalcFields(Total);
            'own findset, auto calc': begin Own.SetAutoCalcFields(Total); if Own.FindSet() then; end;
            'findfirst, auto calc': begin Other.SetAutoCalcFields(RowCount); Other.FindFirst(); end;
            'findfirst, load fields': begin Other.SetLoadFields(Id); Other.FindFirst(); end;
            'isempty, read isolation': begin Other.ReadIsolation := IsolationLevel::ReadUncommitted; if Other.IsEmpty() then; end;
            'count, security filtering': begin Other.SecurityFiltering := SecurityFilter::Ignored; if Other.Count() = 0 then; end;
            'row findset': begin Row.Reset(); if Row.FindSet() then repeat until Row.Next() = 0; end;
            'row isempty': begin Row.Reset(); if Row.IsEmpty() then; end;
            'row count': begin Row.Reset(); if Row.Count() = 0 then; end;
            'statement isempty': begin Statement.Reset(); if Statement.IsEmpty() then; end;
            'get recordid': begin Other2.Id := 2; Id := Other2.RecordId(); Other.Get(Id); end;
            'get code key': ByCode.Get('');
            'cached get recordid': begin Cached."Table No." := 1; Id := Cached.RecordId(); Cached.Get(Id); end;
            'cached get, load fields': begin Cached.SetLoadFields("Table No."); Cached.Get(1); end;
            'findset, get, next': begin Other.FindSet(); Other.Get(2); if Other.Next() = 0 then; end;
            'findset, findfirst, next': begin Other.FindSet(); Other.FindFirst(); if Other.Next() = 0 then; end;
            'findset, isempty, next': begin Other.FindSet(); if Other.IsEmpty() then; if Other.Next() = 0 then; end;
            'findset, key changed, next': begin Other.FindSet(); Other.Id := 2; if Other.Next() = 0 then; end;
            'kept own findset': if KeptOwn.FindSet() then;
            'kept findset': KeptOther.FindSet();
            'findset, insert, next': begin Other.FindSet(); Other2.Id := 100 + Row.Id; Other2.Insert(false); if Other.Next() = 0 then; end;
            'findset, next of another': begin FindsNext(); NextAlone(); end;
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
        if Ctl.Place() = 'T then A' then Ctl.NextOfKept();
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
    var Row: Record "RR Row"; Other: Record "RR Other"; ByCode: Record "RR Code"; Ctl: Codeunit "RR Ctl"; i: Integer;
    begin
        ByCode.Insert(false);
        for i := 1 to 3 do begin
            Row.Id := i; Row.Insert(false);
            Other.Id := i; Other.Insert(false);
        end;
        Ctl.Set(Place, Kind);
        if Kind = 'statement isempty' then
            Ctl.DeleteThroughGlobal()
        else begin
            Row.Ascending(false);
            Row.DeleteAll(Run);
        end;
        exit(Ctl.Take());
    end;

    // The `Get` of the temporary table 403 in OnDatabaseDelete, in a DeleteAll of the rows 1 to 3 (Grp 2, 1, 2).
    procedure CachedGet(Form: Text; Run: Boolean): Text
    var Row: Record "RR Row"; RR: RecordRef; Ctl: Codeunit "RR Ctl"; i: Integer;
    begin
        for i := 1 to 3 do begin
            Row.Id := i; Row.Grp := 1 + i mod 2; Row.Insert(false);
            if i <> 2 then Row.Mark(true);
        end;
        Ctl.Set('d', 'cached get');
        if Form in ['secondary key', 'set ascending'] then Row.SetCurrentKey(Grp);
        case Form of
            'filter': Row.SetRange(Id, 1, 2);
            'filter on another field': Row.SetRange(Grp, 2);
            'marked only': Row.MarkedOnly(true);
            'filter group': begin Row.FilterGroup(2); Row.SetRange(Id, 1, 2); Row.FilterGroup(0); end;
            'load fields': Row.SetLoadFields(Grp);
            'auto calc': Row.SetAutoCalcFields(Total);
        end;
        case Form of
            'set ascending': begin Row.SetAscending(Grp, false); Row.DeleteAll(Run); end;
            'recordref': begin RR.Open(Database::"RR Row"); RR.Ascending(false); RR.DeleteAll(Run); end;
            else begin Row.Ascending(false); Row.DeleteAll(Run); end;
        end;
        exit(Ctl.Take());
    end;
}
"#;

fn go(place: &str, kind: &str, run: bool) -> Result<al_builtins::value::Value, Signal> {
    use al_builtins::value::Value;
    let args = vec![Value::Text(place.into()), Value::Text(kind.into()), Value::Boolean(run)];
    al_testkit::run_with(SRC, "C", "Go", args).map(|(v, _)| v)
}

fn cached_get(form: &str, run: bool) -> Result<al_builtins::value::Value, Signal> {
    use al_builtins::value::Value;
    al_testkit::run_with(
        SRC,
        "C",
        "CachedGet",
        vec![Value::Text(form.into()), Value::Boolean(run)],
    )
    .map(|(v, _)| v)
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
    // Answers of the same reads the probe did not give: `IsEmpty` with a filter that finds a row, an empty other table.
    cells.extend(["filtered isempty, found", "empty isempty", "empty count"].map(|kind| ("T", kind, true)));
    // A read through another record does not end the FindSet.
    cells.push(("T", "findset, other record get, next", true));
    cells.push(("d", "cached get", true));
    cells.push(("d", "cached get", false));
    let mut wrong = Vec::new();
    for (place, kind, run) in cells {
        take_hits();
        let r = go(place, kind, run);
        let entry = match kind {
            "cached get" => Assumption::DeleteAllChangeLogSetupGet,
            _ => Assumption::DeleteAllWebhookIsEmpty,
        };
        let flagged = take_hits().contains(&entry);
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
        // The state of the record that reads.
        "own findset, auto calc",
        "findfirst, auto calc",
        "findfirst, load fields",
        "isempty, read isolation",
        "count, security filtering",
        // The running row's own record, and the record of the DeleteAll statement.
        "row findset",
        "row isempty",
        "row count",
        "statement isempty",
        // Another form of Get, another key type.
        "get recordid",
        "get code key",
        // A Next that does not follow the FindSet of its record.
        "findset, get, next",
        "findset, findfirst, next",
        "findset, isempty, next",
        "findset, key changed, next",
        "findset, next of another",
        // An Insert between the two, which the scan order alone allows.
        "findset, insert, next",
    ]
    .map(|kind| ("T", kind, true))
    .to_vec();
    // DeleteAll(false) was probed with the read in OnDatabaseDelete only; the cached Get there only.
    cells.extend([
        ("B", "get", false),
        ("A", "get", false),
        ("T", "cached get", true),
        ("B", "cached get", true),
        ("d", "cached get recordid", true),
        ("d", "cached get, load fields", true),
        // The row's own Delete runs between the FindSet and the Next.
        ("T then A", "kept own findset", true),
        ("T then A", "kept findset", true),
        ("X", "row isempty", true),
        ("X", "row findset", true),
        ("B", "row findset", true),
        ("A", "row findset", true),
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

/// The forms of the statement corpus-pr2820:"DRO Setup Probe"/RowCodeReads_TempChangeLogSetupGet_* measures.
#[test]
fn the_cached_get_keeps_the_scan_order_in_every_measured_form_of_the_statement() {
    let mut wrong = Vec::new();
    for (form, order) in [
        ("primary key", "321"),
        ("filter", "21"),
        ("filter on another field", "31"),
        ("secondary key", "312"),
        ("set ascending", "132"),
        ("marked only", "31"),
        ("recordref", "321"),
    ] {
        for run in [true, false] {
            take_hits();
            let r = cached_get(form, run);
            let flagged = take_hits().contains(&Assumption::DeleteAllChangeLogSetupGet);
            if !matches!(&r, Ok(v) if text(Ok(v.clone())) == order) || !flagged {
                wrong.push(format!("{form} {run}: {r:?}, flagged {flagged}"));
            }
        }
    }
    assert!(wrong.is_empty(), "{wrong:#?}");
}

#[test]
fn the_cached_get_stays_refused_in_the_other_forms_of_the_statement() {
    let mut wrong = Vec::new();
    for form in ["filter group", "load fields", "auto calc"] {
        match cached_get(form, true) {
            Err(Signal::Unsupported(m)) if m.starts_with("DeleteAll with delete events") => {}
            other => wrong.push(format!("{form}: {other:?}")),
        }
    }
    assert!(wrong.is_empty(), "{wrong:#?}");
}
