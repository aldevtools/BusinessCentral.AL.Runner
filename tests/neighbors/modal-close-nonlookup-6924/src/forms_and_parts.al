// Neighbors of the frame rule over every statement form, the static Page.RunModal(Id), parts of any number and kind on a host with and
// without a source table, and writes (corpus probe files ModalFormsStatement.al, ModalFormsParts.al, ModalFormsWrites.al;
// assumption modal-handler-error-close-outside-lookup). Each test reads error text, code and trace of a RunModal after a handler error.
// Shapes the probes did not measure (a part of another type, a part's OnQueryClosePage that raises, a Commit in a close trigger, a
// static result used with a record, a handler that closes without an error) keep main's answer: their tests give the same on main and head.

page 69350 "NB Part NoSrc"
{
    PageType = ListPart;
    layout { area(Content) { field(Dummy; Txt) { ApplicationArea = All; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Multi Trace"; begin T.Add('PartB', CloseAction); exit(T.IsCloseAllowed('PartB')); end;
    var Txt: Text;
}
page 69351 "NB Card Part NoSrc"
{
    PageType = CardPart;
    layout { area(Content) { field(Dummy; Txt) { ApplicationArea = All; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Multi Trace"; begin T.Add('PartC', CloseAction); exit(T.IsCloseAllowed('PartC')); end;
    var Txt: Text;
}
page 69352 "NB Card NoSrc Three"
{
    PageType = Card;
    layout { area(Content) { part(L0; "NB Part A") { ApplicationArea = All; } part(L1; "NB Part NoSrc") { ApplicationArea = All; } part(L2; "NB Card Part NoSrc") { ApplicationArea = All; } } }
    actions { area(Processing) { action(RaiseErr) { ApplicationArea = All; trigger OnAction() begin Error('Page failure'); end; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Multi Trace"; begin T.Add('Page', CloseAction); exit(T.IsCloseAllowed('Page')); end;
}
page 69353 "NB List Part Of Type List"
{
    PageType = List;
    SourceTable = "NB Row";
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { ApplicationArea = All; } } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Multi Trace"; begin T.Add('PartA', CloseAction); exit(T.IsCloseAllowed('PartA')); end;
}
page 69354 "NB Card Other Part Type"
{
    PageType = Card;
    layout { area(Content) { part(L0; "NB List Part Of Type List") { ApplicationArea = All; } } }
    actions { area(Processing) { action(RaiseErr) { ApplicationArea = All; trigger OnAction() begin Error('Page failure'); end; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Multi Trace"; begin T.Add('Page', CloseAction); exit(T.IsCloseAllowed('Page')); end;
}
page 69355 "NB Part Raises"
{
    PageType = ListPart;
    SourceTable = "NB Row";
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { ApplicationArea = All; } } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Multi Trace"; begin T.Add('PartA', CloseAction); Error('Part close failure'); end;
}
page 69356 "NB Card Part Raises Host"
{
    PageType = Card;
    layout { area(Content) { part(L0; "NB Part Raises") { ApplicationArea = All; } } }
    actions { area(Processing) { action(RaiseErr) { ApplicationArea = All; trigger OnAction() begin Error('Page failure'); end; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Multi Trace"; begin T.Add('Page', CloseAction); exit(T.IsCloseAllowed('Page')); end;
}
page 69357 "NB Part Commits"
{
    PageType = ListPart;
    SourceTable = "NB Row";
    layout { area(Content) { repeater(R) { field(No; Rec."No.") { ApplicationArea = All; } } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Multi Trace"; begin T.Add('PartA', CloseAction); Commit(); exit(T.IsCloseAllowed('PartA')); end;
}
page 69358 "NB Card Part Commits Host"
{
    PageType = Card;
    layout { area(Content) { part(L0; "NB Part Commits") { ApplicationArea = All; } } }
    actions { area(Processing) { action(RaiseErr) { ApplicationArea = All; trigger OnAction() begin Error('Page failure'); end; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Multi Trace"; begin T.Add('Page', CloseAction); exit(T.IsCloseAllowed('Page')); end;
}

codeunit 69340 "NB Forms 69340"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var Msg: Text;

    [Test] [HandlerFunctions('HdlH')]
    procedure BeginEndSeveralStatements_FormCloseNotAllowed()
    var P: Page "NB Worksheet"; T: Codeunit "NB Trace"; Ok: Boolean;
    begin
        T.Reset(false);
        asserterror begin Ok := true; P.RunModal(); Ok := false; end;
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;Part:None' then Error('got ' + Msg);
    end;

    [Test] [HandlerFunctions('HdlH')]
    procedure CaseOnResult_FormCloseNotAllowed()
    var P: Page "NB Worksheet"; T: Codeunit "NB Trace"; Ok: Boolean;
    begin
        T.Reset(false);
        asserterror case P.RunModal() of Action::OK: Ok := true; else Ok := false; end;
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;Part:None' then Error('got ' + Msg);
    end;

    [Test] [HandlerFunctions('HdlH')]
    procedure NotOfComparison_FormCloseNotAllowed()
    var P: Page "NB Worksheet"; T: Codeunit "NB Trace"; Ok: Boolean;
    begin
        T.Reset(false);
        asserterror Ok := not (P.RunModal() = Action::Cancel);
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;Part:None' then Error('got ' + Msg);
    end;

    [Test] [HandlerFunctions('HdlH')]
    procedure StaticUsedAssigned_Allowed_LookupCancel()
    var T: Codeunit "NB Trace"; Act: Action;
    begin
        T.Reset(true);
        asserterror Act := Page.RunModal(Page::"NB Worksheet");
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;Part:None|Page:LookupCancel' then Error('got ' + Msg);
    end;

    [Test] [HandlerFunctions('HdlH')]
    procedure StaticUsedAssigned_FormCloseNotAllowed()
    var T: Codeunit "NB Trace"; Act: Action;
    begin
        T.Reset(false);
        asserterror Act := Page.RunModal(Page::"NB Worksheet");
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;Part:None' then Error('got ' + Msg);
    end;

    [Test] [HandlerFunctions('HdlH')]
    procedure StaticStatementWithRecord_FormCloseNotAllowed()
    var T: Codeunit "NB Trace"; Row: Record "NB Row";
    begin
        T.Reset(false);
        asserterror Page.RunModal(Page::"NB Worksheet", Row);
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;Part:None' then Error('got ' + Msg);
    end;

    [Test] [HandlerFunctions('HdlH')]
    procedure StaticUsedBelowTheAsserterror_HandlerError()
    var T: Codeunit "NB Trace"; Runner: Codeunit "NB Forms Runner";
    begin
        T.Reset(false);
        asserterror Runner.StaticUsed();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;Part:None' then Error('got ' + Msg);
    end;

    [Test] [HandlerFunctions('HdlH')]
    procedure StaticUsedWithRecord_Allowed()
    var T: Codeunit "NB Trace"; Act: Action; Row: Record "NB Row";
    begin
        T.Reset(true);
        asserterror Act := Page.RunModal(Page::"NB Worksheet", Row);
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;Part:None|Page:LookupCancel' then Error('got ' + Msg);
    end;

    [Test] [HandlerFunctions('HdlH')]
    procedure HandlerWritesThenRaises_Allowed()
    var T: Codeunit "NB Trace"; Ok: Boolean;
    begin
        T.Reset(true);
        asserterror RunWritingHandler();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;Part:None|Page:OK' then Error('got ' + Msg);
    end;

    [Test] [HandlerFunctions('HWrite')]
    procedure HandlerWritesThenRaises_FormCloseNotAllowed()
    var T: Codeunit "NB Trace"; P: Page "NB Worksheet";
    begin
        T.Reset(false);
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;Part:None' then Error('got ' + Msg);
    end;

    [Test] [HandlerFunctions('HdlH')]
    procedure RowInsertedBeforeRunModal_FormCloseNotAllowed()
    var T: Codeunit "NB Trace"; P: Page "NB Worksheet"; Row: Record "NB Row";
    begin
        Row.DeleteAll();
        Row.Init(); Row."No." := 'PRE'; Row.Insert();
        T.Reset(false);
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;Part:None' then Error('got ' + Msg);
    end;

    local procedure RunWritingHandler()
    var P: Page "NB Worksheet";
    begin
        P.RunModal();
    end;

    [ModalPageHandler] procedure HdlH(var Modal: TestPage "NB Worksheet") begin Error('Handler failure'); end;
    [ModalPageHandler] procedure HWrite(var Modal: TestPage "NB Worksheet") var Row: Record "NB Row"; begin Row.Init(); Row."No." := 'H1'; Row.Insert(); Error('Handler failure'); end;
}

codeunit 69341 "NB Forms Runner"
{
    procedure StaticUsed() var Act: Action; begin Act := Page.RunModal(Page::"NB Worksheet"); end;
}

codeunit 69342 "NB Forms 69342"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var Msg: Text;

    [Test] [HandlerFunctions('HdlH')]
    procedure NoSourceThreeParts_AllAllow()
    var P: Page "NB Card NoSrc Three"; T: Codeunit "NB Multi Trace";
    begin
        T.Reset(true, true, true, true);
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;PartC:None|PartB:None|PartA:None|Page:OK' then Error('got ' + Msg);
    end;

    [Test] [HandlerFunctions('HdlH')]
    procedure NoSourceThreeParts_MiddleRefuses_FormCloseNotAllowed()
    var P: Page "NB Card NoSrc Three"; T: Codeunit "NB Multi Trace";
    begin
        T.Reset(true, true, false, true);
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;PartC:None|PartB:None' then Error('got ' + Msg);
    end;

    [Test] [HandlerFunctions('HdlH')]
    procedure NoSourceThreeParts_BelowTheAsserterror_HandlerError()
    var T: Codeunit "NB Multi Trace"; Runner: Codeunit "NB Forms Runner 2";
    begin
        T.Reset(true, true, false, true);
        asserterror Runner.RunThree();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;PartC:None|PartB:None' then Error('got ' + Msg);
    end;

    [Test] [HandlerFunctions('HOther')]
    procedure PartOfPageTypeList_Allowed()
    var P: Page "NB Card Other Part Type"; T: Codeunit "NB Multi Trace";
    begin
        T.Reset(true, true, true, true);
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;PartA:None|Page:OK' then Error('got ' + Msg);
    end;

    [Test] [HandlerFunctions('HRaises')]
    procedure PartCloseTriggerRaises()
    var P: Page "NB Card Part Raises Host"; T: Codeunit "NB Multi Trace";
    begin
        T.Reset(true, true, true, true);
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;PartA:None' then Error('got ' + Msg);
    end;

    [Test] [HandlerFunctions('HCommits')]
    procedure PartCloseTriggerCommits_Allowed()
    var P: Page "NB Card Part Commits Host"; T: Codeunit "NB Multi Trace";
    begin
        T.Reset(true, true, true, true);
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;PartA:None|Page:OK' then Error('got ' + Msg);
    end;

    [Test] [HandlerFunctions('HCloses')]
    procedure HandlerClosesWithoutAnError_PageRefuses()
    var P: Page "NB Card NoSrc Three"; T: Codeunit "NB Multi Trace"; Act: Action; Ran: Boolean;
    begin
        T.Reset(false, true, true, true);
        Ran := Codeunit.Run(Codeunit::"NB Forms Runner 3");
        Msg := Format(Ran) + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Yes;FormCloseNotAllowed;PartA:None|PartB:None|PartC:None|Page:OK|PartA:None|PartB:None|PartC:None|Page:OK' then Error('got ' + Msg);
    end;

    [ModalPageHandler] procedure HdlH(var Modal: TestPage "NB Card NoSrc Three") begin Error('Handler failure'); end;
    [ModalPageHandler] procedure HOther(var Modal: TestPage "NB Card Other Part Type") begin Error('Handler failure'); end;
    [ModalPageHandler] procedure HRaises(var Modal: TestPage "NB Card Part Raises Host") begin Error('Handler failure'); end;
    [ModalPageHandler] procedure HCommits(var Modal: TestPage "NB Card Part Commits Host") begin Error('Handler failure'); end;
    [ModalPageHandler] procedure HCloses(var Modal: TestPage "NB Card NoSrc Three") begin Modal.OK().Invoke(); end;
}

codeunit 69343 "NB Forms Runner 2"
{
    procedure RunThree() var P: Page "NB Card NoSrc Three"; begin P.RunModal(); end;
}

codeunit 69344 "NB Forms Runner 3"
{
    trigger OnRun() var P: Page "NB Card NoSrc Three"; begin P.RunModal(); end;
}
