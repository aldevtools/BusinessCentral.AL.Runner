//! The `'=0'` / `'=1'` drop on a temporary Worksheet opened with OpenEdit is a step of its own (al-runner issue 8230, corpus PR
//! 1946, `WorksheetOpenEditTemp.al`, assumption `testfilter-eq-text-open-edit`): the page, the calls before it and the calls
//! after it are not part of the step. These tests vary what the 1946 cells hold fixed (a subscriber, a computed Editable, a part
//! over another table, many SetValue calls and two actions) and pin the two shapes that stay refused: a page that reads its
//! rows again (record-read trigger in the tree) and a cursor that is not on the first row at the drop
//! (`drop_landing_unobservable` of `al-vm/src/pages/filter_eq_text.rs`).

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
page 69983 "ES Reading Part" { PageType = CardPart; SourceTable = "ES Line"; layout { area(Content) { field(NameP; Rec.Name) { ApplicationArea = All; } } } trigger OnAfterGetRecord() begin end; }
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
page 69985 "ES Reading Host"
{
    PageType = Worksheet; SourceTable = "ES Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(NameCtl; Rec.Name) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.Rows(); if Rec.FindFirst() then; CurrPage.Update(false); end; } } }
    trigger OnAfterGetCurrRecord() begin end;
}
page 69986 "ES Part Host"
{
    PageType = Worksheet; SourceTable = "ES Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(NameCtl; Rec.Name) { ApplicationArea = All; } } } area(FactBoxes) { part(InfoPart; "ES Reading Part") { ApplicationArea = All; SubPageLink = Id = field(Id); } } }
    actions { area(Processing) { action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.Rows(); if Rec.FindFirst() then; CurrPage.Update(false); end; } } }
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
    var P: TestPage "ES Reading Host";
    begin
        P.OpenEdit(); P.Fill.Invoke(); P.First();
        P.Filter.SetFilter(IsHist, '=1');
        exit(P.Filter.GetFilter(IsHist));
    end;
    procedure ReadingPart(): Text
    var P: TestPage "ES Part Host";
    begin
        P.OpenEdit(); P.Fill.Invoke(); P.First();
        P.Filter.SetFilter(IsHist, '=1');
        exit(P.Filter.GetFilter(IsHist));
    end;
    procedure OffFirstRow(): Text
    var P: TestPage "ES Host";
    begin
        P.OpenEdit(); P.Fill.Invoke(); P.First(); P.Next(); P.Next();
        P.Filter.SetFilter(IsHist, '=1');
        exit(P.Filter.GetFilter(IsHist));
    end;
}
"#;

// The drop on a page with a subscriber on its integration event, an Editable computed by a procedure, a part over another table,
// five SetValue calls and two actions before the filter: all rows stay (corpus:"WOE Tests"/HistFull_EqText_OpenEdit and siblings).
#[test]
fn drop_is_independent_of_page_and_calls() {
    take_hits();
    let out = al_testkit::text(al_testkit::run_in(SRC, "C", "Host"));
    assert_eq!(out, "first=Yes:1 hist= rows=1:R1,2:R2,3:R3,4:R4,");
}

#[test]
fn page_with_a_record_read_trigger_refuses() {
    let why = al_testkit::refusal(al_testkit::run_in(SRC, "C", "ReadingHost"));
    assert!(why.contains("reads its rows again"), "{why}");
}

#[test]
fn part_with_a_record_read_trigger_refuses() {
    let why = al_testkit::refusal(al_testkit::run_in(SRC, "C", "ReadingPart"));
    assert!(why.contains("reads its rows again"), "{why}");
}

#[test]
fn cursor_off_the_first_row_refuses() {
    let why = al_testkit::refusal(al_testkit::run_in(SRC, "C", "OffFirstRow"));
    assert!(why.contains("not on the first row"), "{why}");
}
