//! A card that closes because its OnAction deleted its row: what an error of OnClosePage means, and a second action on a page
//! a subscriber kept open. The values are cells of a local BC of the 28 series for the assumption `forced-close-events`
//! (E2tc_again, E2veto_again). Dialogs need a test session: `tests/neighbors/forced-close-events/` has those cases.

use al_testkit::{run_in, text};

const SRC: &str = r#"
table 69980 "FP Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}
codeunit 69981 "FP Log"
{
    SingleInstance = true;
    var Mode: Text; Lines: Text;
    procedure SetMode(T: Text) begin Mode := T; Lines := ''; end;
    procedure GetMode(): Text begin exit(Mode); end;
    procedure Add(T: Text) begin Lines += T + ';'; end;
    procedure Take(): Text begin exit(Lines); end;
}
page 69982 "FP Card"
{
    PageType = Card;
    SourceTable = "FP Row";
    layout { area(Content) { field(Id; Rec.Id) { } } }
    actions
    {
        area(Processing)
        {
            action(Del) { trigger OnAction() begin Rec.Delete(); end; }
            action(Again) { trigger OnAction() begin Log.Add('again'); end; }
        }
    }
    var Log: Codeunit "FP Log";
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('T.query');
        exit(true);
    end;
    trigger OnClosePage()
    begin
        Log.Add('T.close');
        if Log.GetMode() = 'tc' then Error('raised in tc');
    end;
}
codeunit 69983 "FP Sub"
{
    var Log: Codeunit "FP Log";
    [EventSubscriber(ObjectType::Page, Page::"FP Card", 'OnQueryClosePageEvent', '', false, false)]
    local procedure OnQuery(var Rec: Record "FP Row"; var AllowClose: Boolean)
    begin
        Log.Add('E.query');
        if Log.GetMode() = 'veto' then AllowClose := false;    end;
    [EventSubscriber(ObjectType::Page, Page::"FP Card", 'OnClosePageEvent', '', false, false)]
    local procedure OnClosed(var Rec: Record "FP Row")
    begin
        Log.Add('E.close');
    end;
}
codeunit 69984 "C"
{
    var Log: Codeunit "FP Log";
    local procedure Open(Mode: Text; var P: TestPage "FP Card")
    var R: Record "FP Row"; I: Integer;
    begin
        for I := 1 to 2 do begin
            R.Id := I;
            R.Insert();
        end;
        Log.SetMode(Mode);
        P.OpenEdit();
        P.First();
    end;
    procedure PageCloseRaises(): Text
    var P: TestPage "FP Card"; First: Text;
    begin
        Open('tc', P);
        asserterror P.Del.Invoke();
        First := GetLastErrorText() + ' [' + GetLastErrorCode() + ']';
        asserterror P.Again.Invoke();
        exit(First + '|' + Log.Take() + '|' + GetLastErrorCode());
    end;
    procedure VetoThenAction(): Text
    var P: TestPage "FP Card"; First: Text;
    begin
        Open('veto', P);
        P.Del.Invoke();
        First := GetLastErrorCode();
        P.Again.Invoke();
        ClearLastError();
        P.Close();
        exit(First + '|' + Log.Take() + '|' + GetLastErrorCode());
    end;
}
"#;

#[test]
fn an_error_in_the_close_is_wrapped_closes_the_page_and_skips_the_event() {
    assert_eq!(
        text(run_in(SRC, "C", "PageCloseRaises")),
        "One or more errors occurred while closing the page.\\\\raised in tc [TestWrapped]|T.query;E.query;T.close;|TestPageNotOpened"
    );
}

#[test]
fn a_second_action_on_a_kept_page_raises_no_event_and_the_next_close_is_refused() {
    assert_eq!(
        text(run_in(SRC, "C", "VetoThenAction")),
        "PageCloseRequest|T.query;E.query;again;T.query;E.query;|FormCloseNotAllowed"
    );
}

/// What the rule `gone_row_rule` reads: the route of the action (a RunObject codeunit that got Rec) and whether every
/// subscriber of the close events has code.
const ROUTE: &str = r#"
table 69985 "FR Row"
{
    fields { field(1; Id; Integer) { } field(2; V; Integer) { } }
    keys { key(PK; Id) { } }
}
codeunit 69986 "FR Log"
{
    SingleInstance = true;
    var Lines: Text;
    procedure Add(T: Text) begin Lines += T + ';'; end;
    procedure Take(): Text begin exit(Lines); end;
}
codeunit 69987 "FR Delete"
{
    TableNo = "FR Row";
    trigger OnRun() begin Rec.Delete(); end;
}
page 69988 "FR Passed"
{
    PageType = Card;
    SourceTable = "FR Row";
    layout { area(Content) { field(Id; Rec.Id) { } } }
    actions { area(Processing) { action(Del) { RunObject = codeunit "FR Delete"; } } }
    var Log: Codeunit "FR Log";
    trigger OnClosePage() begin Log.Add(StrSubstNo('T.close %1:%2', Rec.Id, Rec.V)); end;
}
page 69989 "FR Refused"
{
    PageType = Card;
    SourceTable = "FR Row";
    layout { area(Content) { field(Id; Rec.Id) { } } }
    actions { area(Processing) { action(Del) { trigger OnAction() begin Rec.Delete(); end; } } }
    var Log: Codeunit "FR Log";
    trigger OnClosePage() begin Log.Add(StrSubstNo('T.close %1:%2', Rec.Id, Rec.V)); end;
}
codeunit 69990 "FR Sub"
{
    var Log: Codeunit "FR Log";
    [EventSubscriber(ObjectType::Page, Page::"FR Passed", 'OnClosePageEvent', '', false, false)]
    local procedure OnPassed(var Rec: Record "FR Row") begin Log.Add(StrSubstNo('E.close %1:%2', Rec.Id, Rec.V)); end;
}
codeunit 69991 "FR Sub No Code"
{
    var Log: Codeunit "FR Log";
    [EventSubscriber(ObjectType::Page, Page::"FR Refused", 'OnClosePageEvent', '', false, false)]
    local procedure OnRefused(var Rec: Record "FR Row")
    var I: Integer;
    begin
        Log.Add('E.close');
        for I := 1 to 1 do
            if I = 2 then
                continue;
    end;
    [TryFunction]
    local procedure Continue() begin end;
}
codeunit 69992 "C"
{
    var Log: Codeunit "FR Log";
    local procedure Rows()
    var R: Record "FR Row"; I: Integer;
    begin
        for I := 1 to 2 do begin
            R.Id := I;
            R.V := 7;
            R.Insert();
        end;
    end;
    procedure Passed(): Text
    var P: TestPage "FR Passed";
    begin
        Rows();
        P.OpenEdit();
        P.First();
        P.Del.Invoke();
        exit(Log.Take());
    end;
    procedure Refused(): Text
    var P: TestPage "FR Refused";
    begin
        Rows();
        P.OpenEdit();
        P.First();
        P.Del.Invoke();
        exit(Log.Take());
    end;
}
"#;

/// Cell E_B_DelR_2 of `tests/neighbors/forced-close-events-review-r5`: the page does not move to the second row.
#[test]
fn a_codeunit_that_got_rec_and_deleted_it_leaves_its_values_to_the_close() {
    assert_eq!(text(run_in(ROUTE, "C", "Passed")), "T.close 1:7;E.close 1:7;");
}

/// A subscriber whose body the lowering refused would turn the close into a refusal: the answer before the rule instead, the
/// next row and only the page's own trigger.
#[test]
fn a_subscriber_without_code_keeps_the_close_without_events() {
    assert_eq!(text(run_in(ROUTE, "C", "Refused")), "T.close 2:7;");
}
