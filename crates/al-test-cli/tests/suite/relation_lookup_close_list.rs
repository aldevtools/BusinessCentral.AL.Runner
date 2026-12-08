//! A TableRelation lookup from a field of a List the test opened, whose lookup page is a List with `Editable = false` and only
//! OnQueryClosePage and OnClosePage (assumption relation-lookup-close-list, corpus PR 2059): the page reports LookupOK at every
//! close and only OK writes. From a List opened with OpenView an error out of the close is refused (no cell measures one), and a
//! handler error keeps the path it had.

use al_testrun::Outcome;

const SRC: &str = r#"
table 50450 "L Code" { LookupPageId = "L Codes"; fields { field(1; Code; Code[10]) { } } keys { key(PK; Code) { } } }
table 50451 "L Row" { fields { field(1; No; Code[10]) { } field(2; Ref; Code[10]) { TableRelation = "L Code"; } } keys { key(PK; No) { } } }
codeunit 50452 "L Cfg"
{
    SingleInstance = true;
    var M: Integer; Fail: Boolean; Log: Text;
    procedure Set(NewM: Integer; NewFail: Boolean) begin M := NewM; Fail := NewFail; Log := ''; end;
    procedure Mode(): Integer begin exit(M); end;
    procedure Query(A: Action): Boolean begin Log += Format(A) + ';'; exit(true); end;
    procedure Closed() begin if Fail then Error('L close error'); end;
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
page 50454 "L Rows"
{
    PageType = List; SourceTable = "L Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(No; Rec.No) { } field(Ref; Rec.Ref) { } } } }
}
codeunit 50455 "L Tests"
{
    Subtype = Test;
    var Cfg: Codeunit "L Cfg";
    local procedure Setup(M: Integer; Fail: Boolean)
    var C: Record "L Code"; R: Record "L Row";
    begin
        C.DeleteAll(); R.DeleteAll();
        C.Code := 'C1'; C.Insert(); C.Code := 'C2'; C.Insert();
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
}
"#;

/// Runs one test that opens "L Rows" with `open`, looks up Ref with handler mode `mode` (`fail`: OnClosePage raises) and fails
/// with the field's value and the close actions the lookup page saw.
fn outcome(open: &str, mode: &str, fail: bool) -> Outcome {
    let test = format!(
        "[Test] [HandlerFunctions('CodesModal')] procedure T() var P: TestPage \"L Rows\"; begin Setup({mode}, {fail}); \
         P.{open}(); P.First(); P.Ref.Lookup(); Error('OBS v=%1 q=%2', P.Ref.Value(), Cfg.Take()); end;"
    );
    let mut o = al_testkit::outcomes_in(&SRC.replace("{TEST}", &test), "L Tests");
    assert_eq!(o.len(), 1, "{o:?}");
    o.remove(0).1
}

#[test]
fn a_lookup_from_a_list_reports_lookup_ok_and_writes_only_on_ok() {
    for (open, mode, want) in [
        ("OpenEdit", "0", "OBS v= q=LookupOK;"),
        ("OpenEdit", "1", "OBS v=C1 q=LookupOK;"),
        ("OpenEdit", "2", "OBS v= q=LookupOK;"),
        ("OpenEdit", "3", "OBS v= q=LookupOK;"),
        ("OpenEdit", "4", "OBS v= q=LookupOK;"),
        ("OpenView", "0", "OBS v= q=LookupOK;"),
        ("OpenView", "1", "OBS v=C1 q=LookupOK;"),
        ("OpenView", "2", "OBS v= q=LookupOK;"),
        ("OpenView", "3", "OBS v= q=LookupOK;"),
    ] {
        let got = outcome(open, mode, false);
        assert!(matches!(&got, Outcome::Fail(m) if m == want), "{open} {mode}: {got:?}");
    }
}

#[test]
fn an_error_out_of_the_close_from_a_list_opened_with_open_view_is_refused() {
    for mode in ["0", "1", "3"] {
        let got = outcome("OpenView", mode, true);
        assert!(
            matches!(&got, Outcome::NotRun(m) if m.contains("opened with OpenView")),
            "{mode}: {got:?}"
        );
    }
}
