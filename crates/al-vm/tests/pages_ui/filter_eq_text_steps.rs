//! The `'=0'` / `'=1'` drop on a temporary Worksheet opened with OpenEdit is a step of its own (al-runner issue 8230, corpus PR
//! 1946, `WorksheetOpenEditTemp.al`, assumption `testfilter-eq-text-open-edit`): the page, the calls before it and the calls
//! after it are not part of the step. These tests vary what the 1946 cells hold fixed (a subscriber, a computed Editable, a part
//! over another table, many SetValue calls and two actions). A dropped text behaves as an empty-text filter call (probe 8230 cell L,
//! same on 27.5, 28.5 and 29.0): the modify of a changed row first, a re-read of all rows, the landing on row 1, the record-read
//! triggers of the host and its parts. The shapes on a new row stay refused (`eq_text_open_edit_cell`).

use al_builtins::assumptions::take_hits;

const SRC: &str = r#"
table 69980 "ES Other" { fields { field(1; Id; Integer) { } field(2; Note; Text[30]) { } } keys { key(PK; Id) { Clustered = true; } } }
table 69981 "ES Line"
{
    fields { field(1; Id; Integer) { } field(2; IsHist; Boolean) { } field(3; Name; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
    procedure Rows()
    var I: Integer;
    begin
        Rec.Reset(); Rec.DeleteAll();
        for I := 1 to 4 do begin Rec.Init(); Rec.Id := I; Rec.IsHist := I > 2; Rec.Name := 'R' + Format(I); Rec.Insert(); end;
    end;
}
page 69982 "ES Other Part" { PageType = CardPart; SourceTable = "ES Other"; layout { area(Content) { field(NoteCtl; Rec.Note) { ApplicationArea = All; } } } }
page 69983 "ES Reading Part" { PageType = CardPart; SourceTable = "ES Other"; layout { area(Content) { field(NameP; Rec.Note) { ApplicationArea = All; } } } trigger OnAfterGetRecord() var Log: Codeunit "ES Log"; begin Log.Add('P.AGR:' + Rec.Note); end; trigger OnAfterGetCurrRecord() var Log: Codeunit "ES Log"; begin Log.Add('P.AGCR:' + Rec.Note); end; }
page 69984 "ES Host"
{
    PageType = Worksheet; SourceTable = "ES Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout
    {
        area(Content)
        {
            group(Filters) { field(CustFld; CustFilter) { ApplicationArea = All; Caption = 'Customer No.'; } field(RefFld; RefFilter) { ApplicationArea = All; Caption = 'Reference'; } }
            repeater(Rows) { Editable = false; field(IdCtl; Rec.Id) { ApplicationArea = All; } field(NameCtl; Rec.Name) { ApplicationArea = All; } }
        }
        area(FactBoxes) { part(InfoPart; "ES Other Part") { ApplicationArea = All; SubPageLink = Id = field(Id); } }
    }
    actions
    {
        area(Processing)
        {
            action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.Rows(); if Rec.FindFirst() then; CurrPage.Update(false); end; }
            action(Second) { ApplicationArea = All; trigger OnAction() begin RefFilter := 'x'; end; }
        }
    }
    var CustFilter: Code[20]; RefFilter: Text;
    trigger OnOpenPage() begin CurrPage.Editable := ReadOnlyNow(); OnClearFilters(Rec); end;
    local procedure ReadOnlyNow(): Boolean begin exit(Rec.Count() = 0); end;
    [IntegrationEvent(true, false)]
    local procedure OnClearFilters(var Line: Record "ES Line") begin end;
}
page 69995 "ES Bare Host"
{
    PageType = Worksheet; SourceTable = "ES Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { Editable = false; field(IdCtl; Rec.Id) { ApplicationArea = All; } field(NameCtl; Rec.Name) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.Rows(); if Rec.FindFirst() then; CurrPage.Update(false); end; } } }
}
page 69985 "ES Reading Host"
{
    PageType = Worksheet; SourceTable = "ES Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(NameCtl; Rec.Name) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.Rows(); if Rec.FindFirst() then; CurrPage.Update(false); end; } } }
    trigger OnAfterGetRecord() var Log: Codeunit "ES Log"; begin Log.Add('H.AGR:' + Format(Rec.Id)); end;
    trigger OnAfterGetCurrRecord() var Log: Codeunit "ES Log"; begin Log.Add('H.AGCR:' + Format(Rec.Id)); end;
    trigger OnModifyRecord(): Boolean var Log: Codeunit "ES Log"; begin Log.Add('H.Mod:' + Format(Rec.Id)); exit(true); end;
}
page 69986 "ES Part Host"
{
    PageType = Worksheet; SourceTable = "ES Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(NameCtl; Rec.Name) { ApplicationArea = All; } } } area(FactBoxes) { part(InfoPart; "ES Reading Part") { ApplicationArea = All; SubPageLink = Id = field(Id); } } }
    actions { area(Processing) { action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.Rows(); if Rec.FindFirst() then; CurrPage.Update(false); end; } } }
}
codeunit 69990 "ES Task" { trigger OnRun() var R: Dictionary of [Text, Text]; begin R.Add('k', 'v'); Page.SetBackgroundTaskResult(R); end; }
page 69991 "ES Find Part"
{
    PageType = CardPart; SourceTable = "ES Other";
    layout { area(Content) { field(NoteCtl; Rec.Note) { ApplicationArea = All; } } }
    trigger OnFindRecord(Which: Text): Boolean var Log: Codeunit "ES Log"; begin Log.Add('F.Find:' + Which); exit(Rec.Find(Which)); end;
}
page 69992 "ES Task Part"
{
    PageType = CardPart; SourceTable = "ES Other";
    layout { area(Content) { field(NoteCtl; Rec.Note) { ApplicationArea = All; } } }
    var TaskId: Integer;
    trigger OnAfterGetCurrRecord() var Log: Codeunit "ES Log"; begin Log.Add('F.AGCR:' + Format(Rec.Id)); CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"ES Task"); Log.Add('F.Enq'); end;
    trigger OnPageBackgroundTaskCompleted(TaskId: Integer; Results: Dictionary of [Text, Text]) var Log: Codeunit "ES Log"; begin Log.Add('F.Done:' + Format(Rec.Id)); end;
}
page 69993 "ES Find Host"
{
    PageType = Worksheet; SourceTable = "ES Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(NameCtl; Rec.Name) { ApplicationArea = All; } } } area(FactBoxes) { part(InfoPart; "ES Find Part") { ApplicationArea = All; SubPageLink = Id = field(Id); } } }
    actions { area(Processing) { action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.Rows(); if Rec.FindFirst() then; CurrPage.Update(false); end; } } }
}
page 69994 "ES Task Host"
{
    PageType = Worksheet; SourceTable = "ES Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(NameCtl; Rec.Name) { ApplicationArea = All; } } } area(FactBoxes) { part(InfoPart; "ES Task Part") { ApplicationArea = All; SubPageLink = Id = field(Id); } } }
    actions { area(Processing) { action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.Rows(); if Rec.FindFirst() then; CurrPage.Update(false); end; } } }
}
codeunit 69989 "ES Log"
{
    SingleInstance = true;
    var Entries: Text;
    procedure Add(Entry: Text) begin Entries += Entry + ';'; end;
    procedure Take(): Text var R: Text; begin R := Entries; Entries := ''; exit(R); end;
}
codeunit 69987 "ES Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"ES Host", 'OnClearFilters', '', false, false)]
    local procedure OnClear(var Line: Record "ES Line") begin end;
}
codeunit 69988 C
{
    local procedure Walk(var P: TestPage "ES Host"): Text
    var Rows: Text;
    begin
        if not P.First() then exit('none');
        repeat Rows += P.IdCtl.Value() + ':' + P.NameCtl.Value() + ','; until not P.Next();
        exit(Rows);
    end;
    procedure Host(): Text
    var P: TestPage "ES Host"; R: Text;
    begin
        P.OpenEdit();
        P.CustFld.SetValue('A'); P.CustFld.SetValue('B'); P.RefFld.SetValue('C'); P.RefFld.SetValue('D'); P.CustFld.SetValue('E');
        P.Fill.Invoke(); P.Second.Invoke();
        R := 'first=' + Format(P.First()) + ':' + P.IdCtl.Value();
        P.Filter.SetFilter(IsHist, '=1');
        R += ' hist=' + P.Filter.GetFilter(IsHist) + ' rows=' + Walk(P);
        P.Close(); exit(R);
    end;
    procedure ReadingHost(): Text
    var P: TestPage "ES Reading Host"; Log: Codeunit "ES Log";
    begin
        P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Next(); P.Next(); Log.Take();
        P.Filter.SetFilter(IsHist, '=1');
        exit(P.Filter.GetFilter(IsHist) + '|' + P.IdCtl.Value() + '|' + Log.Take());
    end;
    procedure ReadingPart(): Text
    var P: TestPage "ES Part Host"; Log: Codeunit "ES Log"; Other: Record "ES Other"; I: Integer;
    begin
        Other.DeleteAll();
        for I := 1 to 4 do begin Other.Init(); Other.Id := I; Other.Note := 'N' + Format(I); Other.Insert(); end;
        P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Next(); P.Next(); Log.Take();
        P.Filter.SetFilter(IsHist, '=1');
        exit(P.Filter.GetFilter(IsHist) + '|' + P.IdCtl.Value() + '|' + Log.Take());
    end;
    procedure OffFirstRow(): Text
    var P: TestPage "ES Host";
    begin
        P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Next(); P.Next();
        P.Filter.SetFilter(IsHist, '=1');
        exit(P.Filter.GetFilter(IsHist) + '|' + P.IdCtl.Value());
    end;
    procedure ChangedRow(): Text
    var P: TestPage "ES Reading Host"; Log: Codeunit "ES Log"; R: Text;
    begin
        P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Next(); P.Next();
        P.NameCtl.SetValue('X3'); Log.Take();
        P.Filter.SetFilter(IsHist, '=1');
        R := P.IdCtl.Value() + '|' + Log.Take();
        P.GoToKey(3);
        exit(R + '|' + P.NameCtl.Value());
    end;
    procedure FindPart(): Text
    var P: TestPage "ES Find Host"; Log: Codeunit "ES Log"; Other: Record "ES Other"; I: Integer;
    begin
        Other.DeleteAll();
        for I := 1 to 4 do begin Other.Init(); Other.Id := I; Other.Note := 'N' + Format(I); Other.Insert(); end;
        P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Next(); P.Next(); Log.Take();
        P.Filter.SetFilter(IsHist, '=1');
        exit(P.IdCtl.Value() + '|' + Log.Take());
    end;
    procedure TaskPart(): Text
    var P: TestPage "ES Task Host"; Log: Codeunit "ES Log"; Other: Record "ES Other"; I: Integer;
    begin
        Other.DeleteAll();
        for I := 1 to 4 do begin Other.Init(); Other.Id := I; Other.Note := 'N' + Format(I); Other.Insert(); end;
        P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Next(); P.Next(); Log.Take();
        P.Filter.SetFilter(IsHist, '=1');
        exit(P.IdCtl.Value() + '|' + Log.Take());
    end;
    procedure KeepsFilter(): Text
    var P: TestPage "ES Bare Host"; Rows: Text;
    begin
        P.OpenEdit(); P.Fill.Invoke(); P.Filter.SetFilter(IsHist, 'Yes'); P.Filter.SetFilter(IsHist, '=No');
        if P.First() then repeat Rows += P.IdCtl.Value() + ':' + P.NameCtl.Value() + ','; until not P.Next();
        exit(P.Filter.GetFilter(IsHist) + '|' + Rows);
    end;
    procedure KeepsFilterWithPart(): Text
    var P: TestPage "ES Host";
    begin
        P.OpenEdit(); P.Fill.Invoke(); P.Filter.SetFilter(IsHist, 'Yes'); P.Filter.SetFilter(IsHist, '=No');
    end;
    procedure ChangedRowWithPart(): Text
    var P: TestPage "ES Find Host";
    begin
        P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Next(); P.Next();
        P.NameCtl.SetValue('X3');
        P.Filter.SetFilter(IsHist, '=1');
    end;
    procedure NewRow(): Text
    var P: TestPage "ES Host";
    begin
        P.OpenEdit(); P.Fill.Invoke(); P.New();
        P.Filter.SetFilter(IsHist, '=1');
    end;
}
"#;

// The drop on a page with a subscriber on its integration event, an Editable computed by a procedure, a part over another table,
// five SetValue calls and two actions before the filter: all rows stay (corpus PR 1946, "WOE Tests" HistFull_EqText_OpenEdit and siblings).
#[test]
fn drop_is_independent_of_page_and_calls() {
    take_hits();
    let out = al_testkit::text(al_testkit::run_in(SRC, "C", "Host"));
    assert_eq!(out, "first=Yes:1 hist= rows=1:R1,2:R2,3:R3,4:R4,");
}

// A dropped text is an empty-text filter call (probe 8230 cell L): the page re-reads all rows and lands on row 1 whatever row it stood
// on, and the host's record-read triggers run (the log is the runner's own order, the cell's order for a page with these triggers is
// the neighbor app's check).
#[test]
fn page_with_a_record_read_trigger_lands_on_row_one() {
    take_hits();
    let out = al_testkit::text(al_testkit::run_in(SRC, "C", "ReadingHost"));
    assert!(out.starts_with("|1|"), "{out}");
    assert!(
        out.contains("H.AGR:1;") && out.contains("H.AGR:4;") && out.ends_with("H.AGCR:1;"),
        "{out}"
    );
}

#[test]
fn part_with_a_record_read_trigger_lands_on_row_one() {
    let out = al_testkit::text(al_testkit::run_in(SRC, "C", "ReadingPart"));
    assert!(out.starts_with("|1|"), "{out}");
    assert!(out.contains("P.AGR:N1;"), "{out}");
}

#[test]
fn cursor_off_the_first_row_lands_on_row_one() {
    assert_eq!(al_testkit::text(al_testkit::run_in(SRC, "C", "OffFirstRow")), "|1");
}

// The modify of a changed row runs first, at the filter call: the row is saved (probe 8230, Changed_*_Edit_drop).
#[test]
fn changed_row_is_modified_at_the_drop() {
    let out = al_testkit::text(al_testkit::run_in(SRC, "C", "ChangedRow"));
    assert!(out.starts_with("1|H.Mod:3;"), "{out}");
    assert!(out.ends_with("|X3"), "{out}");
}

// A blank row the test started with New() is not measured (cell L has stored rows and the landing's blank row only).
#[test]
fn new_row_refuses() {
    let why = al_testkit::refusal(al_testkit::run_in(SRC, "C", "NewRow"));
    assert!(why.contains("New() or typed into"), "{why}");
}

// A list part with OnFindRecord keeps the `=><` it asks as it opens at the landing (`Sync::Landed`, a CardPart asks `-`; probe 8230).
#[test]
fn list_part_with_on_find_record_keeps_the_forward_find_at_the_landing() {
    assert_eq!(
        al_testkit::text(al_testkit::run_in(SRC, "C", "FindPart")),
        "1|F.Find:=><;"
    );
}

// A part whose OnAfterGetCurrRecord enqueues a page background task: the completion runs before Enqueue returns (probe 8230 cells M,
// host T: `F.AGCR:R1;F.Done:R1;F.Enq`).
#[test]
fn part_with_a_background_task_completes_before_enqueue_returns() {
    assert_eq!(
        al_testkit::text(al_testkit::run_in(SRC, "C", "TaskPart")),
        "1|F.AGCR:1;F.Done:1;F.Enq;"
    );
}

// The dropped text keeps a filter the test typed on the field (probe 8230 cell M sequences: `Yes` then `=No` keeps `Yes`).
#[test]
fn dropped_text_keeps_the_filter_on_the_field() {
    assert_eq!(
        al_testkit::text(al_testkit::run_in(SRC, "C", "KeepsFilter")),
        "Yes|3:R3,4:R4,"
    );
}

// The same on a host with a shown part: the part's reads at the landing are not measured, main's refusal stays.
#[test]
fn dropped_text_on_a_host_with_a_part_keeps_main_refusal() {
    match al_testkit::run_in(SRC, "C", "KeepsFilterWithPart") {
        Err(al_builtins::native::Signal::Unsupported(_)) => {}
        other => panic!("expected a refusal, got {other:?}"),
    }
}

// A SetValue of a field of the row with a part on the page: the part's row write is discarded at the drop, the part runs no trigger
// of it (`Sync::Landed`, the part's `dirty` cleared; probe 8230 cell L, Changed_*).
#[test]
fn drop_after_a_row_field_was_written_with_a_part_is_served() {
    assert_eq!(al_testkit::text(al_testkit::run_in(SRC, "C", "ChangedRowWithPart")), "");
}
