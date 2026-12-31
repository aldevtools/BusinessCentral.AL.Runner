//! A card that closes because its OnAction deleted its row: what an error means before the close and in it, and a second
//! action on a page a subscriber kept open. The values are cells of a local BC of the 28 series for the assumption
//! `forced-close-events` (E2tq_again, E2tc_again, E2veto_again, E2q_msg).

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
        if Log.GetMode() = 'tq' then Error('raised in tq');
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
        if Log.GetMode() = 'veto' then AllowClose := false;
        if Log.GetMode() = 'msg' then Message('said in q');
    end;
    [EventSubscriber(ObjectType::Page, Page::"FP Card", 'OnClosePageEvent', '', false, false)]
    local procedure OnClosed(var Rec: Record "FP Row")
    begin
        Log.Add('E.close');
    end;
}
codeunit 69984 "C"
{
    var Log: Codeunit "FP Log";
    local procedure Del(Mode: Text; var P: TestPage "FP Card"): Text
    var R: Record "FP Row"; I: Integer;
    begin
        for I := 1 to 2 do begin
            R.Id := I;
            R.Insert();
        end;
        Log.SetMode(Mode);
        P.OpenEdit();
        P.First();
        asserterror begin P.Del.Invoke(); Error('no error'); end;
        exit(GetLastErrorText() + ' [' + GetLastErrorCode() + ']');
    end;
    local procedure Raised(Mode: Text): Text
    var P: TestPage "FP Card"; First: Text;
    begin
        First := Del(Mode, P);
        asserterror P.Again.Invoke();
        exit(First + '|' + Log.Take() + '|' + GetLastErrorCode());
    end;
    procedure PageQueryRaises(): Text begin exit(Raised('tq')); end;
    procedure PageCloseRaises(): Text begin exit(Raised('tc')); end;
    procedure EventAsks(): Text begin exit(Raised('msg')); end;
    procedure VetoThenAction(): Text
    var P: TestPage "FP Card"; First: Text;
    begin
        First := Del('veto', P);
        P.Again.Invoke();
        ClearLastError();
        P.Close();
        exit(First + '|' + Log.Take() + '|' + GetLastErrorCode());
    end;
}
"#;

#[test]
fn an_error_before_the_close_becomes_a_message_and_the_page_closes_without_a_handler() {
    assert_eq!(
        text(run_in(SRC, "C", "PageQueryRaises")),
        "Unhandled UI: Message raised in tq [MissingUIHandler]|T.query;|TestPageNotOpened"
    );
}

#[test]
fn a_dialog_of_a_subscriber_before_the_close_comes_out_wrapped() {
    assert_eq!(
        text(run_in(SRC, "C", "EventAsks")),
        "Unhandled UI: Message said in q [TestWrapped]|T.query;E.query;|TestPageNotOpened"
    );
}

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
        "no error [Dialog]|T.query;E.query;again;T.query;E.query;|FormCloseNotAllowed"
    );
}
