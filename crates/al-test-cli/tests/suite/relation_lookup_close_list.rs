//! A TableRelation lookup from a field of a List the test opened, whose lookup page is a List with `Editable = false`
//! (assumption relation-lookup-close-list, corpus PR 2059): the page reports LookupOK at every close and only OK writes. A
//! lookup page with code of its own (an action and OnOpenPage) runs OnOpenPage once; an error out of it is served only after
//! the handler returned or invoked OK, and only an AL error of OnQueryClosePage or OnClosePage. From a List opened with
//! OpenView an error out of the close is refused (no cell measures one). OK on a new row of the List is refused.

use al_testrun::Outcome;

const SRC: &str = r#"
table 50450 "L Code" { LookupPageId = "L Codes"; fields { field(1; Code; Code[10]) { } } keys { key(PK; Code) { } } }
table 50456 "L CodeC" { LookupPageId = "L CodesC"; fields { field(1; Code; Code[10]) { } } keys { key(PK; Code) { } } }
table 50451 "L Row"
{
    fields { field(1; No; Code[10]) { } field(2; Ref; Code[10]) { TableRelation = "L Code"; } field(3; RefC; Code[10]) { TableRelation = "L CodeC"; } }
    keys { key(PK; No) { } }
}
codeunit 50452 "L Cfg"
{
    SingleInstance = true;
    var M: Integer; Fail: Integer; Log: Text;
    procedure Set(NewM: Integer; NewFail: Integer) begin M := NewM; Fail := NewFail; Log := ''; end;
    procedure Mode(): Integer begin exit(M); end;
    procedure Opened() begin Log += 'O;'; end;
    procedure Query(A: Action): Boolean begin Log += Format(A) + ';'; exit(true); end;
    procedure Closed()
    begin
        if Fail = 1 then Error('L close error');
        if Fail = 2 then Log += Format(Confirm('L close?')) + ';';
    end;
    procedure Take(): Text begin exit(Log); end;
}
page 50453 "L Codes"
{
    PageType = List; SourceTable = "L Code"; ApplicationArea = All; UsageCategory = None; Editable = false;
    layout { area(Content) { repeater(R) { field(Code; Rec.Code) { } } } }
    var Cfg: Codeunit "L Cfg";
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin exit(Cfg.Query(CloseAction)); end;
    trigger OnClosePage() begin Cfg.Closed(); end;
}
page 50457 "L CodesC"
{
    PageType = List; SourceTable = "L CodeC"; ApplicationArea = All; UsageCategory = None; Editable = false;
    layout { area(Content) { repeater(R) { field(Code; Rec.Code) { } } } }
    actions { area(Processing) { action(Ping) { ApplicationArea = All; trigger OnAction() begin end; } } }
    var Cfg: Codeunit "L Cfg";
    trigger OnOpenPage() begin Cfg.Opened(); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean begin exit(Cfg.Query(CloseAction)); end;
    trigger OnClosePage() begin Cfg.Closed(); end;
}
page 50454 "L Rows"
{
    PageType = List; SourceTable = "L Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(No; Rec.No) { } field(Ref; Rec.Ref) { } field(RefC; Rec.RefC) { } } } }
}
codeunit 50455 "L Tests"
{
    Subtype = Test;
    var Cfg: Codeunit "L Cfg";
    local procedure Setup(M: Integer; Fail: Integer)
    var C: Record "L Code"; CC: Record "L CodeC"; R: Record "L Row";
    begin
        C.DeleteAll(); CC.DeleteAll(); R.DeleteAll();
        C.Code := 'C1'; C.Insert(); C.Code := 'C2'; C.Insert();
        CC.Code := 'C1'; CC.Insert();
        R.No := 'R1'; R.Insert();
        Cfg.Set(M, Fail);
    end;
    {TEST}

    [ModalPageHandler] procedure CodesModal(var P: TestPage "L Codes")
    begin
        case Cfg.Mode() of
            1: P.OK().Invoke();
            2: P.Cancel().Invoke();
            3: P.Close();
            4: begin P.GoToKey('C2'); P.Close(); end;
        end;
    end;

    [ModalPageHandler] procedure CodesCModal(var P: TestPage "L CodesC")
    begin
        case Cfg.Mode() of
            1: P.OK().Invoke();
            2: P.Cancel().Invoke();
            5: begin P.OK().Invoke(); Error('L handler error'); end;
        end;
    end;
}
"#;

/// Runs one test that opens "L Rows" with `open` (`New` also starts a new row R9), looks up `field` (Ref: the plain lookup
/// page, RefC: the page with code) with handler mode `mode` (`fail` 1: OnClosePage raises, 2: it asks a Confirm no handler
/// takes) and fails with the field's value and the log of the lookup page.
fn outcome(open: &str, field: &str, mode: u8, fail: u8) -> Outcome {
    let handler = if field == "Ref" { "CodesModal" } else { "CodesCModal" };
    let start = if open == "New" {
        "P.New(); P.No.SetValue('R9');"
    } else {
        "P.First();"
    };
    let open = if open == "New" { "OpenEdit" } else { open };
    let test = format!(
        "[Test] [HandlerFunctions('{handler}')] procedure T() var P: TestPage \"L Rows\"; begin Setup({mode}, {fail}); \
         P.{open}(); {start} P.{field}.Lookup(); Error('OBS v=%1 q=%2', P.{field}.Value(), Cfg.Take()); end;"
    );
    let mut o = al_testkit::outcomes_in(&SRC.replace("{TEST}", &test), "L Tests");
    assert_eq!(o.len(), 1, "{o:?}");
    o.remove(0).1
}

#[test]
fn a_lookup_from_a_list_reports_lookup_ok_and_writes_only_on_ok() {
    for (open, mode, want) in [
        ("OpenEdit", 0, "OBS v= q=LookupOK;"),
        ("OpenEdit", 1, "OBS v=C1 q=LookupOK;"),
        ("OpenEdit", 2, "OBS v= q=LookupOK;"),
        ("OpenEdit", 3, "OBS v= q=LookupOK;"),
        ("OpenEdit", 4, "OBS v= q=LookupOK;"),
        ("OpenView", 0, "OBS v= q=LookupOK;"),
        ("OpenView", 1, "OBS v=C1 q=LookupOK;"),
        ("OpenView", 2, "OBS v= q=LookupOK;"),
        ("OpenView", 3, "OBS v= q=LookupOK;"),
    ] {
        let got = outcome(open, "Ref", mode, 0);
        assert!(matches!(&got, Outcome::Fail(m) if m == want), "{open} {mode}: {got:?}");
    }
}

#[test]
fn an_error_out_of_the_close_from_a_list_opened_with_open_view_is_refused() {
    for mode in [0, 1, 3] {
        let got = outcome("OpenView", "Ref", mode, 1);
        assert!(
            matches!(&got, Outcome::NotRun(m) if m.contains("opened with OpenView")),
            "{mode}: {got:?}"
        );
    }
}

#[test]
fn a_lookup_page_with_code_from_a_list_runs_on_open_page_once() {
    for (mode, want) in [
        (0, "OBS v= q=O;LookupOK;"),
        (1, "OBS v=C1 q=O;LookupOK;"),
        (2, "OBS v= q=O;LookupOK;"),
    ] {
        let got = outcome("OpenEdit", "RefC", mode, 0);
        assert!(matches!(&got, Outcome::Fail(m) if m == want), "{mode}: {got:?}");
    }
}

#[test]
fn an_error_out_of_a_lookup_page_with_code_is_refused_where_no_cell_raises_one() {
    // Cancel, then OnClosePage raises: a handler mode no cell measures. The platform's close, then a Confirm no handler
    // takes: not an AL error.
    for (mode, fail) in [(2, 1), (0, 2)] {
        let got = outcome("OpenEdit", "RefC", mode, fail);
        assert!(
            matches!(&got, Outcome::NotRun(m) if m.contains("whose lookup page has code of its own")),
            "{mode} {fail}: {got:?}"
        );
    }
    // OK, then the handler raises: its error comes out (corpus-pr2059:"CEM Lookup Page Code Tests"
    // `ListFieldActionOnOpen_Lookup_HandlerOkThenError`).
    let got = outcome("OpenEdit", "RefC", 5, 0);
    assert!(matches!(&got, Outcome::Fail(m) if m == "L handler error"), "{got:?}");
    // The served shapes next to them: the platform's close and OK, then OnClosePage raises.
    let got = outcome("OpenEdit", "RefC", 1, 1);
    assert!(
        matches!(&got, Outcome::Fail(m) if m.starts_with("One or more errors occurred while closing the page.")),
        "{got:?}"
    );
}

#[test]
fn ok_on_a_new_row_of_a_list_is_refused() {
    for field in ["Ref", "RefC"] {
        let got = outcome("New", field, 1, 0);
        assert!(
            matches!(&got, Outcome::NotRun(m) if m.contains("on a new row of a List")),
            "{field}: {got:?}"
        );
    }
}
