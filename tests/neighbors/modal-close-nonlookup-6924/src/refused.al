// Neighbors of the rule "a refused close of a modal page, left open by a handler or action error, raises FormCloseNotAllowed only when the
// RunModal call is compiled in the method body of the running asserterror" (corpus probes ModalCloseErrorOrigin.al and
// ModalFormsStatement.al; assumption modal-handler-error-close-outside-lookup).
// Each test runs a refused close (the part refuses, the page is not asked) and reads error text, code and trace.
page 69245 "NB Card NoSrc One" { PageType = Card;
    layout { area(Content) { part(L0; "NB Part A") { ApplicationArea = All; } } }
    actions { area(Processing) { action(RaiseErr) { ApplicationArea = All; trigger OnAction() begin Error('Page failure'); end; } } }
    trigger OnQueryClosePage(CloseAction: Action): Boolean var T: Codeunit "NB Multi Trace"; begin T.Add('Page', CloseAction); exit(T.IsCloseAllowed('Page')); end; }

codeunit 69331 "NB Runner"
{
    procedure RunLocal() var P: Page "NB Worksheet"; begin P.RunModal(); end;
    procedure RunVar(var P: Page "NB Worksheet") begin P.RunModal(); end;
    procedure RunExit(): Action var P: Page "NB Worksheet"; begin exit(P.RunModal()); end;
    procedure AssertLocal() var P: Page "NB Worksheet"; begin asserterror P.RunModal(); end;
    procedure AssertVar(var P: Page "NB Worksheet") begin asserterror P.RunModal(); end;
}
codeunit 69332 "NB Runner Assert" { trigger OnRun() var P: Page "NB Worksheet"; begin asserterror P.RunModal(); end; }
codeunit 69333 "NB Runner Plain" { trigger OnRun() var P: Page "NB Worksheet"; begin P.RunModal(); end; }

codeunit 69302 "NB Modal 69302"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('HdlH')]
    procedure Direct_HandlerError_Refused()
    var P: Page "NB Worksheet"; T: Codeunit "NB Trace"; Ok: Boolean; Act: Action; Runner: Codeunit "NB Runner"; Msg: Text;
    begin
        T.Reset(false);
        
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;Part:None' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure HdlH(var Modal: TestPage "NB Worksheet") begin Error('Handler failure'); end;
}

codeunit 69303 "NB Modal 69303"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('HdlH')]
    procedure Direct_ActionError_Refused()
    var P: Page "NB Worksheet"; T: Codeunit "NB Trace"; Ok: Boolean; Act: Action; Runner: Codeunit "NB Runner"; Msg: Text;
    begin
        T.Reset(false);
        
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;Part:None' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure HdlH(var Modal: TestPage "NB Worksheet") begin Modal.RaiseErr.Invoke(); end;
}

codeunit 69304 "NB Modal 69304"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('HdlH')]
    procedure DirectResultAssigned_Refused()
    var P: Page "NB Worksheet"; T: Codeunit "NB Trace"; Ok: Boolean; Act: Action; Runner: Codeunit "NB Runner"; Msg: Text;
    begin
        T.Reset(false);
        
        asserterror Act := P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;Part:None' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure HdlH(var Modal: TestPage "NB Worksheet") begin Error('Handler failure'); end;
}

codeunit 69305 "NB Modal 69305"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('HdlH')]
    procedure DirectIfCondition_Refused()
    var P: Page "NB Worksheet"; T: Codeunit "NB Trace"; Ok: Boolean; Act: Action; Runner: Codeunit "NB Runner"; Msg: Text;
    begin
        T.Reset(false);
        
        asserterror if P.RunModal() = Action::OK then Ok := true;
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;Part:None' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure HdlH(var Modal: TestPage "NB Worksheet") begin Error('Handler failure'); end;
}

codeunit 69306 "NB Modal 69306"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('HdlH')]
    procedure DirectBeginEndBlock_Refused()
    var P: Page "NB Worksheet"; T: Codeunit "NB Trace"; Ok: Boolean; Act: Action; Runner: Codeunit "NB Runner"; Msg: Text;
    begin
        T.Reset(false);
        
        asserterror begin P.RunModal(); end;
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;Part:None' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure HdlH(var Modal: TestPage "NB Worksheet") begin Error('Handler failure'); end;
}

codeunit 69307 "NB Modal 69307"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('HdlH')]
    procedure DirectAfterCommit_Refused()
    var P: Page "NB Worksheet"; T: Codeunit "NB Trace"; Ok: Boolean; Act: Action; Runner: Codeunit "NB Runner"; Msg: Text;
    begin
        T.Reset(false);
        
        Commit();
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;Part:None' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure HdlH(var Modal: TestPage "NB Worksheet") begin Error('Handler failure'); end;
}

codeunit 69308 "NB Modal 69308"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('HdlH')]
    procedure AssertInCalleeLocalVar_Refused()
    var P: Page "NB Worksheet"; T: Codeunit "NB Trace"; Ok: Boolean; Act: Action; Runner: Codeunit "NB Runner"; Msg: Text;
    begin
        T.Reset(false);
        
        Runner.AssertLocal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;Part:None' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure HdlH(var Modal: TestPage "NB Worksheet") begin Error('Handler failure'); end;
}

codeunit 69309 "NB Modal 69309"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('HdlH')]
    procedure AssertInCalleeVarParam_Refused()
    var P: Page "NB Worksheet"; T: Codeunit "NB Trace"; Ok: Boolean; Act: Action; Runner: Codeunit "NB Runner"; Msg: Text;
    begin
        T.Reset(false);
        
        Runner.AssertVar(P);
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;Part:None' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure HdlH(var Modal: TestPage "NB Worksheet") begin Error('Handler failure'); end;
}

codeunit 69310 "NB Modal 69310"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('HdlH')]
    procedure AssertInOnRunOfCodeunitRun_Refused()
    var P: Page "NB Worksheet"; T: Codeunit "NB Trace"; Ok: Boolean; Act: Action; Runner: Codeunit "NB Runner"; Msg: Text;
    begin
        T.Reset(false);
        
        Ok := Codeunit.Run(Codeunit::"NB Runner Assert");
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;Part:None' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure HdlH(var Modal: TestPage "NB Worksheet") begin Error('Handler failure'); end;
}

codeunit 69311 "NB Modal 69311"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('HdlH')]
    procedure InCalleeProcedure_Refused()
    var P: Page "NB Worksheet"; T: Codeunit "NB Trace"; Ok: Boolean; Act: Action; Runner: Codeunit "NB Runner"; Msg: Text;
    begin
        T.Reset(false);
        
        asserterror Runner.RunLocal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;Part:None' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure HdlH(var Modal: TestPage "NB Worksheet") begin Error('Handler failure'); end;
}

codeunit 69312 "NB Modal 69312"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('HdlH')]
    procedure InCalleeProcedure_ActionError_Refused()
    var P: Page "NB Worksheet"; T: Codeunit "NB Trace"; Ok: Boolean; Act: Action; Runner: Codeunit "NB Runner"; Msg: Text;
    begin
        T.Reset(false);
        
        asserterror Runner.RunLocal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Page failure;TestWrapped:Dialog;Part:None' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure HdlH(var Modal: TestPage "NB Worksheet") begin Modal.RaiseErr.Invoke(); end;
}

codeunit 69313 "NB Modal 69313"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('HdlH')]
    procedure InCalleeVarParam_Refused()
    var P: Page "NB Worksheet"; T: Codeunit "NB Trace"; Ok: Boolean; Act: Action; Runner: Codeunit "NB Runner"; Msg: Text;
    begin
        T.Reset(false);
        
        asserterror Runner.RunVar(P);
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;Part:None' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure HdlH(var Modal: TestPage "NB Worksheet") begin Error('Handler failure'); end;
}

codeunit 69314 "NB Modal 69314"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('HdlH')]
    procedure ExitOfCalleeProcedure_Refused()
    var P: Page "NB Worksheet"; T: Codeunit "NB Trace"; Ok: Boolean; Act: Action; Runner: Codeunit "NB Runner"; Msg: Text;
    begin
        T.Reset(false);
        
        asserterror Act := Runner.RunExit();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;Part:None' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure HdlH(var Modal: TestPage "NB Worksheet") begin Error('Handler failure'); end;
}

codeunit 69315 "NB Modal 69315"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('HdlH')]
    procedure InCodeunitRunWithoutAssert_Refused()
    var P: Page "NB Worksheet"; T: Codeunit "NB Trace"; Ok: Boolean; Act: Action; Runner: Codeunit "NB Runner"; Msg: Text;
    begin
        T.Reset(false);
        
        asserterror Codeunit.Run(Codeunit::"NB Runner Plain");
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'Handler failure;Dialog;Part:None' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure HdlH(var Modal: TestPage "NB Worksheet") begin Error('Handler failure'); end;
}

codeunit 69316 "NB Modal 69316"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('HdlH')]
    procedure InArgumentOfCall_FormCloseNotAllowed()
    var P: Page "NB Worksheet"; T: Codeunit "NB Trace"; Ok: Boolean; Act: Action; Runner: Codeunit "NB Runner"; Msg: Text;
    begin
        T.Reset(false);
        
        asserterror Take(P.RunModal());
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;Part:None' then Error('got ' + Msg);
    end;
    local procedure Take(Answer: Action) begin end;
    [ModalPageHandler] procedure HdlH(var Modal: TestPage "NB Worksheet") begin Error('Handler failure'); end;
}

codeunit 69317 "NB Modal 69317"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('HdlH')]
    procedure TwoRunModalStatements_FormCloseNotAllowed()
    var P: Page "NB Worksheet"; T: Codeunit "NB Trace"; Ok: Boolean; Act: Action; Runner: Codeunit "NB Runner"; Msg: Text;
    begin
        T.Reset(false);
        
        asserterror begin P.RunModal(); P.RunModal(); end;
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;Part:None' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure HdlH(var Modal: TestPage "NB Worksheet") begin Error('Handler failure'); end;
}

codeunit 69318 "NB Modal 69318"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('HdlH')]
    procedure DirectLookupModeTrue_Refused()
    var P: Page "NB Worksheet"; T: Codeunit "NB Trace"; Ok: Boolean; Act: Action; Runner: Codeunit "NB Runner"; Msg: Text;
    begin
        T.Reset(false);
        
        P.LookupMode(true);
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;Part:None' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure HdlH(var Modal: TestPage "NB Worksheet") begin Error('Handler failure'); end;
}

codeunit 69319 "NB Modal 69319"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('HdlH')]
    procedure DirectStaticRunModal_FormCloseNotAllowed()
    var P: Page "NB Worksheet"; T: Codeunit "NB Trace"; Ok: Boolean; Act: Action; Runner: Codeunit "NB Runner"; Msg: Text;
    begin
        T.Reset(false);
        
        asserterror Page.RunModal(Page::"NB Worksheet");
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;Part:None' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure HdlH(var Modal: TestPage "NB Worksheet") begin Error('Handler failure'); end;
}

codeunit 69320 "NB Modal 69320"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('HdlH')]
    procedure Direct_CardPartHost_FormCloseNotAllowed()
    var P: Page "NB Card Part Host"; T: Codeunit "NB Trace"; Ok: Boolean; Act: Action; Runner: Codeunit "NB Runner"; Msg: Text;
    begin
        T.Reset(false);
        
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;Page:OK' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure HdlH(var Modal: TestPage "NB Card Part Host") begin Error('Handler failure'); end;
}

codeunit 69321 "NB Modal 69321"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('HdlH')]
    procedure Direct_NoSourceOnePart_Refused()
    var P: Page "NB Card NoSrc One"; T: Codeunit "NB Multi Trace"; Ok: Boolean; Act: Action; Runner: Codeunit "NB Runner"; Msg: Text;
    begin
        T.Reset(true,false,true,true);
        
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;PartA:None' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure HdlH(var Modal: TestPage "NB Card NoSrc One") begin Error('Handler failure'); end;
}

codeunit 69322 "NB Modal 69322"
{
    Subtype = Test;
    TestPermissions = Disabled;
    [Test] [HandlerFunctions('HdlH')]
    procedure Direct_NoSourceTwoParts_FormCloseNotAllowed()
    var P: Page "NB Card NoSrc Two TrigTrig"; T: Codeunit "NB Multi Trace"; Ok: Boolean; Act: Action; Runner: Codeunit "NB Runner"; Msg: Text;
    begin
        T.Reset(true,true,false,true);
        
        asserterror P.RunModal();
        Msg := GetLastErrorText() + ';' + GetLastErrorCode() + ';' + T.GetTrace();
        if Msg <> 'The page cannot be closed at this time.;FormCloseNotAllowed;PartB:None' then Error('got ' + Msg);
    end;
    [ModalPageHandler] procedure HdlH(var Modal: TestPage "NB Card NoSrc Two TrigTrig") begin Error('Handler failure'); end;
}
