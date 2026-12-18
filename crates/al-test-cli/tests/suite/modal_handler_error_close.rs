//! A ModalPageHandler that raised an error left a modal page with an open part: the platform asks the part (None), then the
//! page (its own action); when both allow the close, the page closes and RunModal raises the handler's error
//! (corpus:"LT WB Modal Close Tests"/HandlerErrorLeavesPageOpenAndCloseIsAllowed, corpus:"LT WB Modal Close Tests"/PageActionErrorLeavesPageOpenAndCloseIsAllowed, al-runner issue 6291). Outside lookup mode (a Page variable's RunModal) it runs through assumption
//! `modal-handler-error-close-outside-lookup` for ListParts only (corpus PRs 2350 and 2352); the other part kinds stay refused.

use al_testkit::outcomes_in;

const SRC: &str = r#"
table 50100 "MW Row" { fields { field(1; "Entry No."; Integer) { } } keys { key(PK; "Entry No.") { } } }
codeunit 50101 "MW Trace"
{
    SingleInstance = true;
    var Trace: Text; AllowClose: Boolean;
    procedure Reset(Allow: Boolean) begin Trace := ''; AllowClose := Allow; end;
    procedure Add(Source: Text; CloseAction: Action) begin if Trace <> '' then Trace += '|'; Trace += Source + ':' + Format(CloseAction, 0, 9); end;
    procedure GetTrace(): Text begin exit(Trace); end;
    procedure IsCloseAllowed(): Boolean begin exit(AllowClose); end;
}
page 50102 "MW Part"
{
    PageType = ListPart; SourceTable = "MW Row"; SourceTableTemporary = true;
    layout { area(Content) { repeater(Lines) { field("Entry No."; Rec."Entry No.") { } } } }
    trigger OnOpenPage() begin Rec."Entry No." := 1; Rec.Insert(); end;
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "MW Trace"; begin T.Add('Part', CloseAction); exit(T.IsCloseAllowed()); end;
}
page 50103 "MW Worksheet"
{
    PageType = Worksheet; UsageCategory = None;
    layout { area(Content) { part(Lines; "MW Part") { } } }
    actions { area(Processing) { action(RaisePageError) { trigger OnAction() begin Error('Page failure'); end; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "MW Trace"; begin T.Add('Page', CloseAction); exit(T.IsCloseAllowed()); end;
}
page 50105 "MW Card Part"
{
    PageType = CardPart; SourceTable = "MW Row"; SourceTableTemporary = true;
    layout { area(Content) { field("Entry No."; Rec."Entry No.") { } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "MW Trace"; begin T.Add('Part', CloseAction); exit(T.IsCloseAllowed()); end;
}
page 50106 "MW Card Part Host"
{
    PageType = Worksheet; UsageCategory = None;
    layout { area(Content) { part(Lines; "MW Card Part") { } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "MW Trace"; begin T.Add('Page', CloseAction); exit(T.IsCloseAllowed()); end;
}
codeunit 50104 T
{
    Subtype = Test;
    [Test] [HandlerFunctions('LeaveOpenHandler')]
    procedure HandlerError()
    var T: Codeunit "MW Trace";
    begin
        T.Reset(true);
        asserterror RunModalWorksheet(true);
        Check('Handler failure', T.GetTrace());
    end;
    [Test] [HandlerFunctions('PageErrorHandler')]
    procedure PageActionError()
    var T: Codeunit "MW Trace";
    begin
        T.Reset(true);
        asserterror RunModalWorksheet(true);
        Check('Page failure', T.GetTrace());
    end;
    [Test] [HandlerFunctions('LeaveOpenHandler')]
    procedure NotLookupModeCloses()
    var T: Codeunit "MW Trace";
    begin
        T.Reset(true);
        asserterror RunModalWorksheet(false);
        if GetLastErrorText() <> 'Handler failure' then Error('error %1', GetLastErrorText());
        if T.GetTrace() <> 'Part:None|Page:OK' then Error('trace %1', T.GetTrace());
    end;
    [Test] [HandlerFunctions('CardPartHandler')]
    procedure CardPartIsRefused()
    var T: Codeunit "MW Trace"; W: Page "MW Card Part Host";
    begin
        T.Reset(true);
        asserterror W.RunModal();
    end;
    [Test] [HandlerFunctions('LeaveOpenHandler')]
    procedure RefusedCloseDirectUnderAsserterror()
    var T: Codeunit "MW Trace"; W: Page "MW Worksheet";
    begin
        T.Reset(false);
        asserterror W.RunModal();
        if GetLastErrorCode() <> 'FormCloseNotAllowed' then Error('code %1', GetLastErrorCode());
        if T.GetTrace() <> 'Part:None' then Error('trace %1', T.GetTrace());
    end;
    [Test] [HandlerFunctions('LeaveOpenHandler')]
    procedure RefusedCloseInAnArgumentKeepsTheHandlerError()
    var T: Codeunit "MW Trace"; W: Page "MW Worksheet";
    begin
        T.Reset(false);
        asserterror Take(W.RunModal());
        if GetLastErrorText() <> 'Handler failure' then Error('error %1', GetLastErrorText());
    end;
    [Test] [HandlerFunctions('LeaveOpenHandler')]
    procedure RefusedCloseInAProcedureKeepsTheHandlerError()
    var T: Codeunit "MW Trace";
    begin
        T.Reset(false);
        asserterror RunModalWorksheet(false);
        if GetLastErrorText() <> 'Handler failure' then Error('error %1', GetLastErrorText());
    end;
    [Test] [HandlerFunctions('LeaveOpenHandler')]
    procedure RefusedCloseOfTwoStatementsKeepsTheHandlerError()
    var T: Codeunit "MW Trace"; W: Page "MW Worksheet";
    begin
        T.Reset(false);
        asserterror begin W.RunModal(); W.RunModal(); end;
        if GetLastErrorText() <> 'Handler failure' then Error('error %1', GetLastErrorText());
    end;
    local procedure Take(Answer: Action)
    begin
    end;
    local procedure Check(Expected: Text; Trace: Text)
    begin
        if GetLastErrorText() <> Expected then Error('error %1', GetLastErrorText());
        if Trace <> 'Part:None|Page:LookupCancel' then Error('trace %1', Trace);
    end;
    local procedure RunModalWorksheet(Lookup: Boolean): Action
    var W: Page "MW Worksheet";
    begin
        W.LookupMode(Lookup);
        exit(W.RunModal());
    end;
    [ModalPageHandler] procedure LeaveOpenHandler(var W: TestPage "MW Worksheet") begin Error('Handler failure'); end;
    [ModalPageHandler] procedure CardPartHandler(var W: TestPage "MW Card Part Host") begin Error('Handler failure'); end;
    [ModalPageHandler] procedure PageErrorHandler(var W: TestPage "MW Worksheet") begin W.RaisePageError.Invoke(); end;
}
"#;

#[test]
fn a_handler_error_closes_a_modal_page_with_a_part_whose_close_is_allowed() {
    let o = outcomes_in(SRC, "T");
    let get = |n: &str| format!("{:?}", o.iter().find(|(name, _)| name == n).map(|(_, x)| x));
    assert_eq!(get("HandlerError"), "Some(Pass)");
    assert_eq!(get("PageActionError"), "Some(Pass)");
    assert_eq!(get("NotLookupModeCloses"), "Some(Pass)");
    // A refused close raises FormCloseNotAllowed only when the asserterror statement itself holds the RunModal call (the probe
    // ModalCloseErrorOrigin.al of the corpus); a call in an argument, in a procedure or one of two statements keeps the
    // handler's error (not measured, main's answer).
    assert_eq!(get("RefusedCloseDirectUnderAsserterror"), "Some(Pass)");
    assert_eq!(get("RefusedCloseInAnArgumentKeepsTheHandlerError"), "Some(Pass)");
    assert_eq!(get("RefusedCloseInAProcedureKeepsTheHandlerError"), "Some(Pass)");
    assert_eq!(get("RefusedCloseOfTwoStatementsKeepsTheHandlerError"), "Some(Pass)");
    let g = get("CardPartIsRefused");
    assert!(g.contains("NotRun") && g.contains("whose close is allowed"), "{g}");
}
