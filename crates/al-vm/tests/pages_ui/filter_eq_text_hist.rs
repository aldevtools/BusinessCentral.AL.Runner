//! The TestPage filter `'=0'` / `'=1'` on a Worksheet over a temporary table opened with OpenEdit, on the search-page shapes of
//! corpus PR 1946 (merged, WorksheetOpenEditTemp.al, codeunit 78903 "WOE Tests", measured on 27.5, 28.5 and 29.0): the page
//! shapes (properties, controls on page variables, a FactBox part, OnOpenPage), the calls before the filter (SetValue on the
//! variable controls, the action, First, a value read) and the calls after it (`'=Order'` then `'<>Order'` on an Enum field
//! with a control). Every shape next to them refuses (`eq_text_open_edit_cell` in `crates/al-vm/src/pages/filter_eq_text.rs`; al-runner issue 8230).

use al_builtins::assumptions::{Assumption, take_hits};

const SRC: &str = r#"
enum 69970 "EH Svc Type" { Extensible = false; value(0; Quote) { Caption = 'Quote'; } value(1; "Order") { Caption = 'Order'; } value(2; Invoice) { Caption = 'Invoice'; } value(3; "Credit Memo") { Caption = 'Credit Memo'; } }
enum 69971 "EH Ten Type"
{
    Extensible = false;
    value(0; Quote) { Caption = 'Quote'; } value(1; "Blanket Order") { Caption = 'Blanket Order'; } value(2; Invoice) { Caption = 'Invoice'; }
    value(3; "Credit Memo") { Caption = 'Credit Memo'; } value(4; "Order") { Caption = 'Order'; } value(5; "Return Order") { Caption = 'Return Order'; }
    value(6; Receipt) { Caption = 'Receipt'; } value(7; Shipment) { Caption = 'Shipment'; } value(8; Transfer) { Caption = 'Transfer'; } value(9; Archive) { Caption = 'Archive'; }
}
table 69972 "EH Line"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; DocType; Enum "EH Svc Type") { }
        field(3; IsHist; Boolean) { }
        field(4; Name; Text[30]) { }
        field(5; TType; Enum "EH Ten Type") { }
    }
    keys { key(PK; Id) { Clustered = true; } }
    local procedure AddRow(NewId: Integer; NewType: Enum "EH Svc Type"; NewTType: Enum "EH Ten Type"; NewHist: Boolean)
    begin
        Rec.Init(); Rec.Id := NewId; Rec.DocType := NewType; Rec.TType := NewTType; Rec.IsHist := NewHist; Rec.Name := 'R' + Format(NewId); Rec.Insert();
    end;
    procedure FourRows()
    begin
        Rec.Reset(); Rec.DeleteAll();
        AddRow(1, "EH Svc Type"::Quote, "EH Ten Type"::Quote, false);
        AddRow(2, "EH Svc Type"::"Order", "EH Ten Type"::"Order", false);
        AddRow(3, "EH Svc Type"::Invoice, "EH Ten Type"::Invoice, true);
        AddRow(4, "EH Svc Type"::"Order", "EH Ten Type"::"Order", true);
    end;
}
page 69973 "EH FactBox"
{
    PageType = CardPart; SourceTable = "EH Line";
    layout { area(Content) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(NameCtl; Rec.Name) { ApplicationArea = All; } } }
}
page 69974 "EH Plain"
{
    PageType = Worksheet; SourceTable = "EH Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(DocTypeCtl; Rec.DocType) { ApplicationArea = All; } field(TTypeCtl; Rec.TType) { ApplicationArea = All; } field(NameCtl; Rec.Name) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.FourRows(); if Rec.FindFirst() then; CurrPage.Update(false); end; } } }
}
page 69975 "EH Props"
{
    PageType = Worksheet; SourceTable = "EH Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = Tasks;
    InsertAllowed = false; ModifyAllowed = true; DeleteAllowed = false; SaveValues = true;
    layout { area(Content) { repeater(Rows) { field(IdCtl; Rec.Id) { ApplicationArea = All; } field(DocTypeCtl; Rec.DocType) { ApplicationArea = All; } field(TTypeCtl; Rec.TType) { ApplicationArea = All; } field(NameCtl; Rec.Name) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.FourRows(); if Rec.FindFirst() then; CurrPage.Update(false); end; } } }
}
page 69976 "EH Ctls"
{
    PageType = Worksheet; SourceTable = "EH Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = None;
    layout
    {
        area(Content)
        {
            group(Filters)
            {
                Editable = true;
                field(OrderFld; DocFilter[2]) { ApplicationArea = All; Caption = 'Order'; }
                field(CustFld; CustFilter) { ApplicationArea = All; Caption = 'Customer No.'; trigger OnLookup(var Text: Text): Boolean begin exit(false); end; }
                field(RefFld; RefFilter) { ApplicationArea = All; Caption = 'Reference'; }
            }
            repeater(Rows)
            {
                Editable = false;
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(DocTypeCtl; Rec.DocType) { ApplicationArea = All; }
                field(TTypeCtl; Rec.TType) { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; trigger OnDrillDown() begin end; }
            }
        }
        area(FactBoxes)
        {
            part(InfoPart; "EH FactBox") { ApplicationArea = All; SubPageLink = Id = field(Id); }
            systempart(LinksPart; Links) { ApplicationArea = All; }
            systempart(NotesPart; Notes) { ApplicationArea = All; }
        }
    }
    actions { area(Processing) { action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.FourRows(); if Rec.FindFirst() then; CurrPage.Update(false); end; } } }
    var
        DocFilter: array[10] of Boolean;
        CustFilter: Code[20];
        RefFilter: Text;
}
page 69977 "EH Full"
{
    PageType = Worksheet; SourceTable = "EH Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = Tasks;
    InsertAllowed = false; ModifyAllowed = true; DeleteAllowed = false; SaveValues = true;
    layout
    {
        area(Content)
        {
            group(Filters)
            {
                Editable = true;
                field(OrderFld; DocFilter[2]) { ApplicationArea = All; Caption = 'Order'; }
                field(CustFld; CustFilter) { ApplicationArea = All; Caption = 'Customer No.'; trigger OnLookup(var Text: Text): Boolean begin exit(false); end; }
                field(RefFld; RefFilter) { ApplicationArea = All; Caption = 'Reference'; }
            }
            repeater(Rows)
            {
                Editable = false;
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(DocTypeCtl; Rec.DocType) { ApplicationArea = All; }
                field(TTypeCtl; Rec.TType) { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; trigger OnDrillDown() begin end; }
            }
        }
        area(FactBoxes)
        {
            part(InfoPart; "EH FactBox") { ApplicationArea = All; SubPageLink = Id = field(Id); }
            systempart(LinksPart; Links) { ApplicationArea = All; }
            systempart(NotesPart; Notes) { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.Reset(); Rec.FourRows(); if Rec.FindFirst() then; CurrPage.Update(false); end; }
            action(OpenAction) { ApplicationArea = All; trigger OnAction() begin end; }
        }
    }
    var
        DocFilter: array[10] of Boolean;
        CustFilter: Code[20];
        RefFilter: Text;
    trigger OnOpenPage()
    begin
        CurrPage.Editable := true;
        ClearFilters();
    end;
    procedure ClearFilters()
    begin
        Rec.Reset(); CustFilter := ''; RefFilter := ''; OnClearFilters(Rec);
    end;
    [IntegrationEvent(true, false)]
    local procedure OnClearFilters(var Line: Record "EH Line") begin end;
}
page 69978 "EH Full RO"
{
    PageType = Worksheet; SourceTable = "EH Line"; SourceTableTemporary = true; ApplicationArea = All; UsageCategory = Tasks;
    InsertAllowed = false; ModifyAllowed = true; DeleteAllowed = false; SaveValues = true;
    layout
    {
        area(Content)
        {
            group(Filters)
            {
                Editable = true;
                field(OrderFld; DocFilter[2]) { ApplicationArea = All; Caption = 'Order'; }
                field(CustFld; CustFilter) { ApplicationArea = All; Caption = 'Customer No.'; trigger OnLookup(var Text: Text): Boolean begin exit(false); end; }
                field(RefFld; RefFilter) { ApplicationArea = All; Caption = 'Reference'; }
            }
            repeater(Rows)
            {
                Editable = false;
                field(IdCtl; Rec.Id) { ApplicationArea = All; }
                field(DocTypeCtl; Rec.DocType) { ApplicationArea = All; }
                field(TTypeCtl; Rec.TType) { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; trigger OnDrillDown() begin end; }
            }
        }
        area(FactBoxes)
        {
            part(InfoPart; "EH FactBox") { ApplicationArea = All; SubPageLink = Id = field(Id); }
            systempart(LinksPart; Links) { ApplicationArea = All; }
            systempart(NotesPart; Notes) { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Fill) { ApplicationArea = All; trigger OnAction() begin Rec.Reset(); Rec.FourRows(); if Rec.FindFirst() then; CurrPage.Update(false); end; }
            action(OpenAction) { ApplicationArea = All; trigger OnAction() begin end; }
        }
    }
    var
        DocFilter: array[10] of Boolean;
        CustFilter: Code[20];
        RefFilter: Text;
    trigger OnOpenPage()
    begin
        CurrPage.Editable := false;
        ClearFilters();
    end;
    procedure ClearFilters()
    begin
        Rec.Reset(); CustFilter := ''; RefFilter := ''; OnClearFilters(Rec);
    end;
    [IntegrationEvent(true, false)]
    local procedure OnClearFilters(var Line: Record "EH Line") begin end;
}
codeunit 69979 C
{
    // The sequence of corpus PR 1946, "WOE Tests" HistPlain_EqText_OpenEdit and its siblings: OpenEdit, optionally SetValue on the filter
    // controls, the action, First and a value read, then '=0' or '=1' on IsHist (no control), '=Order' on an Enum field with a control,
    // a walk, '<>Order' on it, a walk.
    local procedure WalkP(var P: TestPage "EH Plain"): Text
    var Rows: Text;
    begin
        if not P.First() then exit('none');
        repeat Rows += P.IdCtl.Value() + ':' + P.NameCtl.Value() + ','; until not P.Next();
        exit(Rows);
    end;
    local procedure WalkR(var P: TestPage "EH Full RO"): Text
    var Rows: Text;
    begin
        if not P.First() then exit('none');
        repeat Rows += P.IdCtl.Value() + ':' + P.NameCtl.Value() + ','; until not P.Next();
        exit(Rows);
    end;
    local procedure WalkF(var P: TestPage "EH Full"): Text
    var Rows: Text;
    begin
        if not P.First() then exit('none');
        repeat Rows += P.IdCtl.Value() + ':' + P.NameCtl.Value() + ','; until not P.Next();
        exit(Rows);
    end;
    local procedure WalkC(var P: TestPage "EH Ctls"): Text
    var Rows: Text;
    begin
        if not P.First() then exit('none');
        repeat Rows += P.IdCtl.Value() + ':' + P.NameCtl.Value() + ','; until not P.Next();
        exit(Rows);
    end;
    local procedure WalkS(var P: TestPage "EH Props"): Text
    var Rows: Text;
    begin
        if not P.First() then exit('none');
        repeat Rows += P.IdCtl.Value() + ':' + P.NameCtl.Value() + ','; until not P.Next();
        exit(Rows);
    end;
    procedure Plain(HistText: Text; Fld: Integer): Text
    var P: TestPage "EH Plain"; R: Text;
    begin
        P.OpenEdit(); P.Fill.Invoke();
        R := 'first=' + Format(P.First()) + ':' + P.IdCtl.Value();
        P.Filter.SetFilter(IsHist, HistText);
        R += ' hist=' + P.Filter.GetFilter(IsHist);
        if Fld = 1 then P.Filter.SetFilter(DocType, '=Order') else P.Filter.SetFilter(TType, '=Order');
        if Fld = 1 then R += ' eq=' + P.Filter.GetFilter(DocType) else R += ' eq=' + P.Filter.GetFilter(TType); R += ' rows=' + WalkP(P);
        if Fld = 1 then P.Filter.SetFilter(DocType, '<>Order') else P.Filter.SetFilter(TType, '<>Order');
        if Fld = 1 then R += ' ne=' + P.Filter.GetFilter(DocType) else R += ' ne=' + P.Filter.GetFilter(TType); R += ' rows=' + WalkP(P);
        P.Close(); exit(R);
    end;
    procedure Props(HistText: Text; Fld: Integer): Text
    var P: TestPage "EH Props"; R: Text;
    begin
        P.OpenEdit(); P.Fill.Invoke();
        R := 'first=' + Format(P.First()) + ':' + P.IdCtl.Value();
        P.Filter.SetFilter(IsHist, HistText);
        R += ' hist=' + P.Filter.GetFilter(IsHist);
        if Fld = 1 then P.Filter.SetFilter(DocType, '=Order') else P.Filter.SetFilter(TType, '=Order');
        if Fld = 1 then R += ' eq=' + P.Filter.GetFilter(DocType) else R += ' eq=' + P.Filter.GetFilter(TType); R += ' rows=' + WalkS(P);
        if Fld = 1 then P.Filter.SetFilter(DocType, '<>Order') else P.Filter.SetFilter(TType, '<>Order');
        if Fld = 1 then R += ' ne=' + P.Filter.GetFilter(DocType) else R += ' ne=' + P.Filter.GetFilter(TType); R += ' rows=' + WalkS(P);
        P.Close(); exit(R);
    end;
    procedure Ctls(HistText: Text; Fld: Integer; SetCtls: Boolean): Text
    var P: TestPage "EH Ctls"; R: Text;
    begin
        P.OpenEdit();
        if SetCtls then begin P.OrderFld.SetValue(true); P.CustFld.SetValue('C1'); P.RefFld.SetValue(''); end;
        P.Fill.Invoke();
        R := 'first=' + Format(P.First()) + ':' + P.IdCtl.Value();
        P.Filter.SetFilter(IsHist, HistText);
        R += ' hist=' + P.Filter.GetFilter(IsHist);
        if Fld = 1 then P.Filter.SetFilter(DocType, '=Order') else P.Filter.SetFilter(TType, '=Order');
        if Fld = 1 then R += ' eq=' + P.Filter.GetFilter(DocType) else R += ' eq=' + P.Filter.GetFilter(TType); R += ' rows=' + WalkC(P);
        if Fld = 1 then P.Filter.SetFilter(DocType, '<>Order') else P.Filter.SetFilter(TType, '<>Order');
        if Fld = 1 then R += ' ne=' + P.Filter.GetFilter(DocType) else R += ' ne=' + P.Filter.GetFilter(TType); R += ' rows=' + WalkC(P);
        P.Close(); exit(R);
    end;
    procedure Full(HistText: Text; Fld: Integer; SetCtls: Boolean): Text
    var P: TestPage "EH Full"; R: Text;
    begin
        P.OpenEdit();
        if SetCtls then begin P.OrderFld.SetValue(true); P.CustFld.SetValue('C1'); P.RefFld.SetValue(''); end;
        P.Fill.Invoke();
        R := 'first=' + Format(P.First()) + ':' + P.IdCtl.Value();
        P.Filter.SetFilter(IsHist, HistText);
        R += ' hist=' + P.Filter.GetFilter(IsHist);
        if Fld = 1 then P.Filter.SetFilter(DocType, '=Order') else P.Filter.SetFilter(TType, '=Order');
        if Fld = 1 then R += ' eq=' + P.Filter.GetFilter(DocType) else R += ' eq=' + P.Filter.GetFilter(TType); R += ' rows=' + WalkF(P);
        if Fld = 1 then P.Filter.SetFilter(DocType, '<>Order') else P.Filter.SetFilter(TType, '<>Order');
        if Fld = 1 then R += ' ne=' + P.Filter.GetFilter(DocType) else R += ' ne=' + P.Filter.GetFilter(TType); R += ' rows=' + WalkF(P);
        P.Close(); exit(R);
    end;
    procedure FullRo(HistText: Text; Fld: Integer; SetCtls: Boolean): Text
    var P: TestPage "EH Full RO"; R: Text;
    begin
        P.OpenEdit();
        if SetCtls then begin P.OrderFld.SetValue(true); P.CustFld.SetValue('C1'); P.RefFld.SetValue(''); end;
        P.Fill.Invoke();
        R := 'first=' + Format(P.First()) + ':' + P.IdCtl.Value();
        P.Filter.SetFilter(IsHist, HistText);
        R += ' hist=' + P.Filter.GetFilter(IsHist);
        if Fld = 1 then P.Filter.SetFilter(DocType, '=Order') else P.Filter.SetFilter(TType, '=Order');
        if Fld = 1 then R += ' eq=' + P.Filter.GetFilter(DocType) else R += ' eq=' + P.Filter.GetFilter(TType); R += ' rows=' + WalkR(P);
        if Fld = 1 then P.Filter.SetFilter(DocType, '<>Order') else P.Filter.SetFilter(TType, '<>Order');
        if Fld = 1 then R += ' ne=' + P.Filter.GetFilter(DocType) else R += ' ne=' + P.Filter.GetFilter(TType); R += ' rows=' + WalkR(P);
        P.Close(); exit(R);
    end;
    procedure PlainEq0(): Text begin exit(Plain('=0', 1)); end;
    procedure PlainEq1Ten(): Text begin exit(Plain('=1', 3)); end;
    procedure PropsEq1(): Text begin exit(Props('=1', 1)); end;
    procedure CtlsEq0(): Text begin exit(Ctls('=0', 1, false)); end;
    procedure CtlsEq1Set(): Text begin exit(Ctls('=1', 1, true)); end;
    procedure FullEq0(): Text begin exit(Full('=0', 1, false)); end;
    procedure FullEq1Set(): Text begin exit(Full('=1', 1, true)); end;
    procedure FullEq1Ten(): Text begin exit(Full('=1', 3, true)); end;
    procedure FullRoEq0(): Text begin exit(FullRo('=0', 1, false)); end;
    procedure FullRoEq1SetTen(): Text begin exit(FullRo('=1', 3, true)); end;
}
"#;

fn ran(proc: &str) -> (String, Vec<Assumption>) {
    take_hits();
    let out = al_testkit::text(al_testkit::run_in(SRC, "C", proc));
    (out, take_hits())
}

const ALL_ROWS: &str = "1:R1,2:R2,3:R3,4:R4,";
const NO_ORDER: &str = "1:R1,3:R3,";

/// The text the cells expect: `new_line` for the editable Plain page, which shows the empty new line `0:` after the rows.
fn expected(ne: &str, new_line: bool) -> String {
    let extra = if new_line { "0:," } else { "" };
    format!("first=Yes:1 hist= eq= rows={ALL_ROWS}{extra} ne={ne} rows={NO_ORDER}{extra}")
}

// corpus PR 1946, "WOE Tests" HistPlain_EqText_OpenEdit (pdoc and doc), HistPlain_TenEnum_OpenEdit.
#[test]
fn plain_page_runs() {
    assert_eq!(ran("PlainEq0").0, expected("<>1", true));
    assert_eq!(ran("PlainEq1Ten").0, expected("<>4", true));
}

// corpus PR 1946, "WOE Tests" HistProps_EqText_OpenEdit: the five properties.
#[test]
fn props_page_runs() {
    assert_eq!(ran("PropsEq1").0, expected("<>1", false));
}

/// The refusal reason of a page with a shown part: main's answer, the part reads of the landing are not measured (al-runner issue 6924, phase 3).
fn refused_with_part(proc: &str) -> String {
    match al_testkit::run_in(SRC, "C", proc) {
        Err(al_builtins::native::Signal::Unsupported(why)) => why.into_reason(),
        other => panic!("{proc}: expected a refusal, got {other:?}"),
    }
}

// corpus PR 1946 (open probe, not pinned), "WOE Tests" HistCtls_EqText_OpenEdit, HistFull_*_OpenEdit and HistFullRo_*_OpenEdit: the pages have a
// FactBox part. A part shown at the landing reads the target view in an order no pinned cell covers, so the drop keeps main's refusal.
#[test]
fn pages_with_a_shown_part_keep_main_refusal() {
    for proc in [
        "CtlsEq0",
        "CtlsEq1Set",
        "FullEq0",
        "FullEq1Set",
        "FullEq1Ten",
        "FullRoEq0",
        "FullRoEq1SetTen",
    ] {
        let why = refused_with_part(proc);
        assert!(
            why.contains("not a measured Boolean word, member name or ordinal"),
            "{proc}: {why}"
        );
    }
}
