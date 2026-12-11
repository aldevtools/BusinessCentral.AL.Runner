//! A TableRelation lookup from a field of a List the test opened (assumption relation-lookup-close-list, corpus PR 2059 at
//! c8978ca9): served only in the combinations of the table `relation_lookup_cells.rs`, for pages that read as the corpus
//! fixtures (`relation_page_shape`: names, bodies, controls). The pages here are the fixtures under other names ("L Cfg" is
//! CemFixtures.al "CEM Cfg", page P is "CEM Codes", page D is "CEM Codes D"). A page that differs in one body keeps the earlier
//! path; the combinations that refuse (a veto in a handler mode no cell measures, a page with row triggers closed in a mode no
//! cell measures, an error after a veto) are named in the tests below.

use al_testrun::Outcome;

const SRC: &str = r#"
codeunit 50452 "L Cfg"
{
    SingleInstance = true;

    var
        Source: Text;
        Scope: Text;
        HandlerMode: Integer;
        Lines: Text;
        VetoUsed: Boolean;

    procedure Set(NewSource: Text; NewScope: Text; NewMode: Integer)
    begin
        Source := NewSource;
        Scope := NewScope;
        HandlerMode := NewMode;
        Lines := '';
        VetoUsed := false;
    end;

    procedure Quiet()
    begin
        Source := 'none';
    end;

    procedure Mode(): Integer
    begin
        exit(HandlerMode);
    end;

    procedure Add(Line: Text)
    begin
        Lines += Line + '; ';
    end;

    procedure Peek(): Text
    begin
        exit(Lines);
    end;

    procedure Take() Result: Text
    begin
        Result := Lines;
        Lines := '';
    end;

    local procedure Active(Where: Text; What: Text): Boolean
    begin
        exit((Source = What) and (Scope = Where));
    end;

    procedure InsRec(Where: Text; NameValue: Text)
    begin
        Add('I-' + Where + ' ' + NameValue);
        if Active(Where, 'insrec') then
            Error('CEM page insert error');
    end;

    procedure Query(Where: Text; CloseAction: Action): Boolean
    begin
        Add('Q-' + Where + ' ' + Format(CloseAction));
        if Active(Where, 'query') then
            Error('CEM query close error');
        if Active(Where, 'veto') then
            exit(false);
        if Active(Where, 'vetoonce') and not VetoUsed then begin
            VetoUsed := true;
            exit(false);
        end;
        exit(true);
    end;

    procedure Closed(Where: Text)
    var
        Answer: Boolean;
    begin
        Add('C-' + Where);
        if Active(Where, 'close') then
            Error('CEM close page error');
        if Active(Where, 'confirm') then begin
            Answer := Confirm('CEM close confirm?');
            Add('C-' + Where + ' confirm=' + Format(Answer));
        end;
    end;

    procedure ModRec(Where: Text; NameValue: Text)
    begin
        Add('M-' + Where + ' ' + NameValue);
        if Active(Where, 'modrec') then
            Error('CEM page modify error');
    end;

    procedure InsRec(Where: Text; NameValue: Text)
    begin
        Add('I-' + Where + ' ' + NameValue);
        if Active(Where, 'insrec') then
            Error('CEM page insert error');
    end;
}

table 50450 "L Code P" { LookupPageId = "L Codes P"; fields { field(1; "Code"; Code[10]) { } field(2; Description; Text[30]) { } } keys { key(PK; "Code") { } } }
table 50451 "L Code D" { LookupPageId = "L Codes D"; fields { field(1; "Code"; Code[10]) { } field(2; Description; Text[30]) { } } keys { key(PK; "Code") { } } }
table 50453 "L Code Q" { LookupPageId = "L Codes Q"; fields { field(1; "Code"; Code[10]) { } field(2; Description; Text[30]) { } } keys { key(PK; "Code") { } } }
table 50461 "L Code B" { LookupPageId = "L Codes B"; fields { field(1; "Code"; Code[10]) { } field(2; Description; Text[30]) { } } keys { key(PK; "Code") { } } }
table 50454 "L Row"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; RefP; Code[10]) { TableRelation = "L Code P"; }
        field(3; RefD; Code[10]) { TableRelation = "L Code D"; }
        field(4; RefQ; Code[10]) { TableRelation = "L Code Q"; }
        field(5; RefB; Code[10]) { TableRelation = "L Code B"; }
        field(6; Name; Text[30]) { }
    }
    keys { key(PK; "Code") { } }
    trigger OnInsert()
    var Cfg: Codeunit "L Cfg";
    begin
        Cfg.Add('T-ins ' + Rec."Code" + ' ' + Rec.Name);
        if Rec.Name = 'FAILINS' then Error('CEM table insert refused');
    end;
    trigger OnModify()
    var Cfg: Codeunit "L Cfg";
    begin
        Cfg.Add('T-mod ' + Rec."Code" + ' ' + Rec.Name);
        if Rec.Name = 'FAILMOD' then Error('CEM table modify refused');
    end;
}
page 50455 "L Codes P"
{
    PageType = List; SourceTable = "L Code P"; ApplicationArea = All; UsageCategory = None; Editable = false;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Description; Rec.Description) { ApplicationArea = All; } } } }
    var Cfg: Codeunit "L Cfg";
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin exit(Cfg.Query('codesP', CloseAction)); end;
    trigger OnClosePage() begin Cfg.Closed('codesP'); end;
}
page 50456 "L Codes Q"
{
    PageType = List; SourceTable = "L Code Q"; ApplicationArea = All; UsageCategory = None; Editable = false;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Description; Rec.Description) { ApplicationArea = All; } } } }
    var Cfg: Codeunit "L Cfg";
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin exit(Cfg.Query('codesP', CloseAction)); end;
    trigger OnClosePage() begin Cfg.Closed('codesP'); Cfg.Add('one more statement'); end;
}
page 50457 "L Codes D"
{
    PageType = List; SourceTable = "L Code D"; ApplicationArea = All; UsageCategory = None; Editable = false;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Description; Rec.Description) { ApplicationArea = All; } } } }
    var Cfg: Codeunit "L Cfg";
    trigger OnOpenPage() begin Cfg.Add('O-codesD'); end;
    trigger OnAfterGetRecord() begin Cfg.Add('R:' + Rec."Code"); end;
    trigger OnAfterGetCurrRecord() begin Cfg.Add('C:' + Rec."Code"); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin exit(Cfg.Query('codesD', CloseAction)); end;
    trigger OnClosePage() begin Cfg.Closed('codesD'); end;
}
page 50462 "L Codes B"
{
    PageType = List; SourceTable = "L Code B"; ApplicationArea = All; UsageCategory = None; Editable = false; CardPageID = "L Card";
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Description; Rec.Description) { ApplicationArea = All; } } } }
}
page 50458 "L Rows"
{
    PageType = List; SourceTable = "L Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field("Code"; Rec."Code") { } field(RefP; Rec.RefP) { } field(RefD; Rec.RefD) { } field(RefQ; Rec.RefQ) { } field(RefB; Rec.RefB) { } } } }
    var Cfg: Codeunit "L Cfg";
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean begin Cfg.InsRec('rows', Rec.Name); exit(true); end;
}
page 50459 "L Card"
{
    PageType = Card; SourceTable = "L Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { field("Code"; Rec."Code") { } field(RefP; Rec.RefP) { } } }
}
codeunit 50460 "L Tests"
{
    Subtype = Test;
    var Cfg: Codeunit "L Cfg";
    local procedure Setup(M: Integer; Source: Text; Scope: Text; Rows: Integer; Held: Text)
    var P: Record "L Code P"; D: Record "L Code D"; Q: Record "L Code Q"; B: Record "L Code B"; R: Record "L Row"; i: Integer;
    begin
        P.DeleteAll(); D.DeleteAll(); Q.DeleteAll(); B.DeleteAll(); R.DeleteAll();
        for i := 1 to Rows do begin
            P."Code" := 'C' + Format(i); P.Insert();
            D."Code" := 'C' + Format(i); D.Insert();
            Q."Code" := 'C' + Format(i); Q.Insert();
            B."Code" := 'C' + Format(i); B.Insert();
        end;
        R."Code" := 'R1'; R.RefP := CopyStr(Held, 1, 10); R.RefD := CopyStr(Held, 1, 10); R.RefB := CopyStr(Held, 1, 10); R.Insert();
        Cfg.Set(Source, Scope, M);
    end;
    {TEST}

    [ModalPageHandler] procedure PModal(var P: TestPage "L Codes P")
    begin
        case Cfg.Mode() of
            1: P.OK().Invoke();
            2: P.Cancel().Invoke();
            3: P.Close();
            5: begin P.OK().Invoke(); Error('L handler error'); end;
            6: begin P.Cancel().Invoke(); Error('L handler error'); end;
            8: begin P.GoToKey('C2'); P.OK().Invoke(); end;
        end;
    end;

    [ModalPageHandler] procedure BModal(var P: TestPage "L Codes B")
    begin
        case Cfg.Mode() of
            1: P.OK().Invoke();
            2: P.Cancel().Invoke();
            3: P.Close();
            11: begin P.GoToKey('C2'); P.Close(); end;
        end;
    end;

    [ModalPageHandler] procedure QModal(var P: TestPage "L Codes Q")
    begin
        case Cfg.Mode() of
            1: P.OK().Invoke();
        end;
    end;

    [ModalPageHandler] procedure DModal(var P: TestPage "L Codes D")
    var D: Record "L Code D";
    begin
        case Cfg.Mode() of
            1: P.OK().Invoke();
            2: P.Cancel().Invoke();
            3: P.Close();
            8: begin P.GoToKey('C2'); P.OK().Invoke(); end;
            12: begin P.GoToKey('C1'); P.Close(); end;
            13: begin P.GoToKey('C2'); D.Get('C2'); D.Delete(); P.OK().Invoke(); end;
            14: begin D.Get('C1'); D.Description := 'x'; D.Modify(); P.OK().Invoke(); end;
            15: begin D.Get('C1'); D.Description := 'x'; D.Modify(); P.GoToKey('C1'); P.OK().Invoke(); end;
            16: begin D.Get('C1'); D.Delete(); P.OK().Invoke(); end;
            17: begin P.GoToKey('C2'); D.Get('C3'); D.Delete(); P.OK().Invoke(); end;
            18: begin D.Get('C1'); D.Description := 'x'; D.Modify(); D.Get('C2'); D.Description := 'x'; D.Modify(); P.GoToKey('C2'); P.OK().Invoke(); end;
        end;
    end;
}
"#;

/// What one lookup observes: the value of the field and the log of the lookup page. `open` is the origin (`OpenEdit`, `OpenView`,
/// `Card`), `field` the field (`RefP`: page P, `RefQ`: P with one more statement, `RefD`: page D), `mode` the handler's mode
/// (0 returns, 1 OK, 2 Cancel, 3 Close(), 5 OK then raises, 8 GoToKey to the second row then OK), `source` what the log
/// codeunit does (`veto`, `vetoonce`, `none`), `rows` the related rows, `held` the value the field holds, `new_row` starts a
/// new row of the List first.
fn outcome(open: &str, field: &str, mode: u8, source: &str, rows: u8, held: &str, new_row: bool) -> Outcome {
    let (handler, scope) = match field {
        "RefP" => ("PModal", "codesP"),
        "RefQ" => ("QModal", "codesP"),
        "RefB" => ("BModal", "codesB"),
        _ => ("DModal", "codesD"),
    };
    let (page, start) = if open == "Card" {
        ("L Card", "")
    } else if new_row {
        ("L Rows", "P.New(); P.\"Code\".SetValue('R9');")
    } else {
        ("L Rows", "P.First();")
    };
    let open = if open == "Card" { "OpenEdit" } else { open };
    let test = format!(
        "[Test] [HandlerFunctions('{handler}')] procedure T() var P: TestPage \"{page}\"; begin Setup({mode}, '{source}', '{scope}', {rows}, '{held}'); \
         P.{open}(); {start} P.{field}.Lookup(); Error('OBS v=%1 q=%2', P.{field}.Value(), Cfg.Take()); end;"
    );
    let mut o = al_testkit::outcomes_in(&SRC.replace("{TEST}", &test), "L Tests");
    assert_eq!(o.len(), 1, "{o:?}");
    o.remove(0).1
}

fn fails_with(got: &Outcome, want: &str) -> bool {
    matches!(got, Outcome::Fail(m) if m == want)
}

fn not_run_with(got: &Outcome, text: &str) -> bool {
    matches!(got, Outcome::NotRun(m) if m.contains(text))
}

#[test]
fn a_fixture_page_from_a_list_reports_lookup_ok_and_writes_only_on_ok() {
    // corpus-pr2059:"CEM Lookup Tests" `ListField_Lookup_Handler{Returns,OkFirstRow,Cancel,Close,PicksC2Ok}_NoError` (two rows).
    for (open, mode, want) in [
        ("OpenEdit", 0, "OBS v= q=Q-codesP LookupOK; C-codesP; "),
        ("OpenEdit", 1, "OBS v=C1 q=Q-codesP LookupOK; C-codesP; "),
        ("OpenEdit", 2, "OBS v= q=Q-codesP LookupOK; C-codesP; "),
        ("OpenEdit", 3, "OBS v= q=Q-codesP LookupOK; C-codesP; "),
        ("OpenEdit", 8, "OBS v=C2 q=Q-codesP LookupOK; C-codesP; "),
        ("OpenView", 0, "OBS v= q=Q-codesP LookupOK; C-codesP; "),
        ("OpenView", 8, "OBS v=C2 q=Q-codesP LookupOK; C-codesP; "),
    ] {
        let got = outcome(open, "RefP", mode, "none", 2, "", false);
        assert!(fails_with(&got, want), "{open} {mode}: {got:?}");
    }
}

#[test]
fn a_page_without_trigger_is_served_for_the_handlers_of_the_issue() {
    // Issue 10499 (Base App's Customer Lookup: no trigger, CardPageID): return, Cancel and Close() leave the field unchanged, OK
    // writes the row (corpus-pr2114:"CEM Lookup Bare Tests" `ListFieldBare_Lookup_Rows{2,3,4}Handler*_NoError`).
    for (mode, rows, want) in [
        (0, 2, "OBS v= q="),
        (1, 3, "OBS v=C1 q="),
        (2, 2, "OBS v= q="),
        (3, 2, "OBS v= q="),
        (11, 3, "OBS v= q="),
        (3, 4, "OBS v= q="),
    ] {
        let got = outcome("OpenEdit", "RefB", mode, "none", rows, "", false);
        assert!(fails_with(&got, want), "{mode} {rows}: {got:?}");
    }
    // Five related rows are no row of the table: Close() keeps the earlier refusal.
    let got = outcome("OpenEdit", "RefB", 3, "none", 5, "", false);
    assert!(
        not_run_with(&got, "a TestPage.Close() in a ModalPageHandler"),
        "{got:?}"
    );
}

#[test]
fn a_page_whose_body_differs_from_the_fixture_keeps_the_earlier_path() {
    // Page Q is page P with one more statement in OnClosePage: the platform's close reports LookupCancel to a return, as before.
    let got = outcome("OpenEdit", "RefQ", 0, "none", 2, "", false);
    assert!(
        matches!(&got, Outcome::Fail(m) if m.contains("LookupCancel")),
        "{got:?}"
    );
    // The same page and the same handler over the number of related rows of no cell (page P has cells for two and for three
    // rows held): a return reports LookupCancel too.
    for rows in [1, 4] {
        let got = outcome("OpenEdit", "RefP", 0, "none", rows, "", false);
        assert!(
            matches!(&got, Outcome::Fail(m) if m.contains("LookupCancel")),
            "{rows}: {got:?}"
        );
    }
}

#[test]
fn a_veto_in_a_handler_mode_no_cell_measures_is_refused() {
    // OpenView measures a veto after a return only (corpus-pr2059:"CEM Lookup Tests" `ListFieldOpenView_Lookup_HandlerReturns_Veto*`).
    for (open, mode, source, held) in [
        ("OpenView", 2, "veto", ""),
        ("OpenView", 1, "vetoonce", ""),
        ("OpenEdit", 1, "vetoonce", "C2"),
    ] {
        let rows = if held.is_empty() { 2 } else { 3 };
        let got = outcome(open, "RefP", mode, source, rows, held, false);
        assert!(
            not_run_with(&got, "no cell measures with a veto"),
            "{open} {mode} {source}: {got:?}"
        );
    }
    // The measured modes: OpenEdit, OK, the first ask vetoed, the second allowed (`ListField_Lookup_HandlerOkFirstRow_VetoOnce`).
    let got = outcome("OpenEdit", "RefP", 1, "vetoonce", 2, "", false);
    assert!(
        fails_with(&got, "OBS v=C1 q=Q-codesP LookupOK; Q-codesP LookupOK; C-codesP; "),
        "{got:?}"
    );
}

#[test]
fn a_page_with_row_triggers_closed_in_a_mode_no_cell_measures_is_refused() {
    // Held D2: Cancel and Close() are measured (corpus-pr2114:"CEM Lookup Bare Tests"
    // `ListFieldGetRecord_Lookup_HoldsMiddleHandler{Cancel,Close}_NoError`); GoToKey to the first row then Close() is not, and
    // the open already left out its reads.
    for (mode, want) in [
        (
            2,
            "OBS v=C2 q=O-codesD; R:C2; R:C2; R:C3; R:C2; R:C1; R:C2; R:C2; C:C2; Q-codesD LookupOK; C-codesD; ",
        ),
        (
            3,
            "OBS v=C2 q=O-codesD; R:C2; R:C2; R:C3; R:C2; R:C1; R:C2; Q-codesD LookupOK; C-codesD; ",
        ),
    ] {
        let got = outcome("OpenEdit", "RefD", mode, "none", 3, "C2", false);
        assert!(fails_with(&got, want), "{mode}: {got:?}");
    }
    let got = outcome("OpenEdit", "RefD", 12, "none", 3, "C2", false);
    assert!(
        not_run_with(&got, "closed after a call the cells do not make"),
        "{got:?}"
    );
}

#[test]
fn an_error_out_of_the_close_of_a_kind_the_row_lacks_is_refused() {
    // Page D measures an error of OnQueryClosePage and of OnClosePage after a return and OK with the field blank
    // (corpus-pr2114:"CEM Lookup Bare More Tests"
    // `ListFieldGetRecord_Lookup_Handler{Returns,OkFirstRow}_QueryCloseError`, "CEM Lookup Matrix Error Tests"
    // `ListFieldMxD_Lookup_{Returns,OkCurrent}_ClosePageError`), none with the field holding a row.
    let got = outcome("OpenEdit", "RefD", 0, "close", 3, "C2", false);
    assert!(not_run_with(&got, "no cell has (not measured)"), "{got:?}");
    // The measured kind is served: the call comes back without an error and OnClosePage does not run.
    let got = outcome("OpenEdit", "RefD", 0, "query", 3, "", false);
    assert!(
        fails_with(&got, "OBS v= q=O-codesD; R:C1; R:C2; R:C3; R:C1; Q-codesD LookupOK; "),
        "{got:?}"
    );
}

#[test]
fn an_error_of_the_handler_after_a_veto_is_refused() {
    // OK, the first ask vetoed, then the handler raises: no cell raises an error after a veto.
    let got = outcome("OpenEdit", "RefP", 5, "vetoonce", 2, "", false);
    assert!(not_run_with(&got, "refused the close (not measured)"), "{got:?}");
}

#[test]
fn a_veto_from_a_card_is_refused() {
    let got = outcome("Card", "RefP", 1, "vetoonce", 2, "", false);
    assert!(not_run_with(&got, "refused the close (not pinned)"), "{got:?}");
}

#[test]
fn a_page_with_row_triggers_refuses_a_close_after_the_handler_changed_a_related_row() {
    // The page's buffer is not the store: a change or a delete through a Record variable with no GoToKey is seen at the close (the
    // cells measure it with a GoToKey then OK only).
    // The third row changed, with the GoToKey and OK, is no change the matrix measures (it changes the first and the second row).
    // Two changed rows (modify C1 and C2) are one change too many: the matrix changes one row, once.
    for mode in [14, 16, 17, 18] {
        let got = outcome("OpenEdit", "RefD", mode, "none", 3, "", false);
        assert!(
            not_run_with(&got, "closed after the handler changed a related row"),
            "{mode}: {got:?}"
        );
    }
    // A GoToKey then OK after a change is measured (corpus-pr2114:"CEM Lookup Matrix Change Tests"
    // `ListFieldMxD_Lookup_DSecondDeletesAfterGoToSecondOk_Error`, `ListFieldMxD_Lookup_DFirstModifiesAfterGoToFirstOk_NoError`).
    for mode in [13, 15] {
        let got = outcome("OpenEdit", "RefD", mode, "none", 3, "", false);
        assert!(!not_run_with(&got, "closed after"), "{mode}: {got:?}");
    }
    // The control: the move to the second row with no change is measured (corpus-pr2059:"CEM Lookup Trigger Tests"
    // `ListFieldGetRecord_Lookup_HandlerPicksSecondOk_NoError`).
    let got = outcome("OpenEdit", "RefD", 8, "none", 3, "", false);
    assert!(
        matches!(&got, Outcome::Fail(m) if m.starts_with("OBS v=C2 ")),
        "{got:?}"
    );
}

/// A lookup from a new row of a List, the key typed: the value after the lookup and the stored rows after it, and the value the
/// stored row has after the List closes (`close`).
fn new_row(mode: u8, rows: u8, source: &str, close: bool) -> Outcome {
    let after = if close {
        "P.Close(); R.Get('R9'); Error('OBS %1', R.RefP);"
    } else {
        "Error('OBS v=%1 n=%2', P.RefP.Value(), R.Count());"
    };
    new_row_then(mode, rows, source, "", after)
}

/// `new_row` with `lookup` (`asserterror` or empty) before the lookup call and the AL statements `after` that run once it is over.
fn new_row_then(mode: u8, rows: u8, source: &str, lookup: &str, after: &str) -> Outcome {
    // `insrec` raises in the OnInsertRecord of the origin List (its scope is `rows`).
    let scope = if source == "insrec" { "rows" } else { "codesP" };
    let test = format!(
        "[Test] [HandlerFunctions('PModal')] procedure T() var P: TestPage \"L Rows\"; R: Record \"L Row\"; begin Setup({mode}, '{source}', '{scope}', {rows}, ''); \
         P.OpenEdit(); P.New(); P.\"Code\".SetValue('R9'); {lookup} P.RefP.Lookup(); {after} end;"
    );
    let mut o = al_testkit::outcomes_in(&SRC.replace("{TEST}", &test), "L Tests");
    assert_eq!(o.len(), 1, "{o:?}");
    o.remove(0).1
}

#[test]
fn a_lookup_from_a_new_row_of_a_list_assigns_the_draft_and_stores_nothing() {
    // corpus-pr2059:"CEM Lookup Tests" `ListFieldNewRow_Lookup_Handler{OkFirstRow,Close}_NoError` `value=C1 ... (1 rows)`, `value= ... (1 rows)`;
    // the List stores the draft, with the value, when it closes (corpus-pr2114:"CEM Lookup Bare Tests"
    // `ListFieldBareNewRow_Lookup_Rows3HandlerOkFirstRow_NoError` `closed`).
    // A Cancel stores the draft, blank, when the page is asked to close (corpus-pr2114:"CEM Lookup Bare Draft Tests"
    // `ListFieldNewRowEnd_Lookup_HandlerCancel_Closed` `R1=start/ R9=/ (2 rows)`), a return leaves it (`..._HandlerReturns_Closed`).
    for (mode, close, want) in [
        (1, false, "OBS v=C1 n=1"),
        (3, false, "OBS v= n=1"),
        (1, true, "OBS C1"),
        (2, false, "OBS v= n=2"),
        (0, false, "OBS v= n=1"),
    ] {
        let got = new_row(mode, 2, "none", close);
        assert!(fails_with(&got, want), "{mode} {close}: {got:?}");
    }
}

#[test]
fn an_error_of_the_handler_after_a_cancel_whose_store_of_the_new_row_failed_is_refused() {
    // The Cancel stores the draft inside the lookup; OnInsertRecord raises there (corpus-pr2114:"CEM Lookup Matrix NewRow Tests"
    // `ListFieldNewRowPageInsertRaises_Lookup_HandlerCancel_Error`), and which of the two errors the lookup then ends with is not
    // measured (an error after a Cancel whose store did not fail is: `ListFieldNewRowErr_HandlerCancelThenError_Error`).
    let got = new_row(6, 2, "insrec", false);
    assert!(
        not_run_with(&got, "after a Cancel whose store of the new row failed"),
        "{got:?}"
    );
}

#[test]
fn a_lookup_from_a_new_row_of_a_list_in_a_mode_no_cell_measures_keeps_the_earlier_path() {
    // A related table of three rows has no cell for the plain page from a new row (the earlier path writes and stores the row).
    let got = new_row(1, 3, "none", false);
    assert!(fails_with(&got, "OBS v=C1 n=2"), "{got:?}");
}

#[test]
fn a_list_after_the_store_of_its_new_row_failed_at_the_cancel_answers_a_field_read_and_refuses_the_rest() {
    // The state of that List is its own (`relation_failed_store`), not the failed save of a card: a field read is measured
    // (corpus-pr2114:"CEM Lookup Matrix NewRow Tests" `ListFieldNewRowPageInsertRaises_Lookup_HandlerCancel_Error` `fieldAfter`),
    // SetValue and Next after it are not.
    for call in ["P.\"Code\".SetValue('x');", "P.Next();"] {
        let got = new_row_then(2, 2, "insrec", "asserterror", call);
        assert!(
            not_run_with(&got, "failed to store at the Cancel of a lookup"),
            "{call}: {got:?}"
        );
    }
}
