codeunit 69646 "NB R6 EmptyList Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('H_Src_PartTrig_Herr')]
    procedure LookupFalse_List_EmptyTable_PartTrig_Herr_Allowed()
    var
        P: Page "NB R6 Src PartTrig";
        Row: Record "NB R6 Row";
        T: Codeunit "NB R6 Trace";
    begin
        Row.DeleteAll();
        T.Reset(true, true, true);
        P.LookupMode(false);
        asserterror P.RunModal();
        Assert.AreEqual('Handler failure', GetLastErrorText(), 'Error text');
        Assert.AreEqual('Dialog', GetLastErrorCode(), 'Error code');
        Assert.AreEqual('Part:None|Page:OK', T.GetTrace(), 'Close trace');
    end;

    [Test]
    [HandlerFunctions('H_Src_PartTrig_Herr')]
    procedure LookupFalse_List_EmptyTable_PartTrig_Herr_PartRefused()
    var
        P: Page "NB R6 Src PartTrig";
        Row: Record "NB R6 Row";
        T: Codeunit "NB R6 Trace";
    begin
        Row.DeleteAll();
        T.Reset(true, false, false);
        P.LookupMode(false);
        asserterror P.RunModal();
        Assert.AreEqual('The page cannot be closed at this time.', GetLastErrorText(), 'Error text');
        Assert.AreEqual('FormCloseNotAllowed', GetLastErrorCode(), 'Error code');
        Assert.AreEqual('Part:None', T.GetTrace(), 'Close trace');
    end;

    [Test]
    [HandlerFunctions('H_Src_PartTrig_Herr')]
    procedure LookupFalse_List_EmptyTable_PartTrig_Herr_PageRefused()
    var
        P: Page "NB R6 Src PartTrig";
        Row: Record "NB R6 Row";
        T: Codeunit "NB R6 Trace";
    begin
        Row.DeleteAll();
        T.Reset(false, true, true);
        P.LookupMode(false);
        asserterror P.RunModal();
        Assert.AreEqual('The page cannot be closed at this time.', GetLastErrorText(), 'Error text');
        Assert.AreEqual('FormCloseNotAllowed', GetLastErrorCode(), 'Error code');
        Assert.AreEqual('Part:None|Page:OK', T.GetTrace(), 'Close trace');
    end;

    [Test]
    [HandlerFunctions('H_Src_PartPlain_Herr')]
    procedure LookupFalse_List_EmptyTable_PartPlain_Herr_Allowed()
    var
        P: Page "NB R6 Src PartPlain";
        Row: Record "NB R6 Row";
        T: Codeunit "NB R6 Trace";
    begin
        Row.DeleteAll();
        T.Reset(true, true, true);
        P.LookupMode(false);
        asserterror P.RunModal();
        Assert.AreEqual('Handler failure', GetLastErrorText(), 'Error text');
        Assert.AreEqual('Dialog', GetLastErrorCode(), 'Error code');
        Assert.AreEqual('Page:OK', T.GetTrace(), 'Close trace');
    end;

    [Test]
    [HandlerFunctions('H_Src_PartPlain_Herr')]
    procedure LookupFalse_List_EmptyTable_PartPlain_Herr_PageRefused()
    var
        P: Page "NB R6 Src PartPlain";
        Row: Record "NB R6 Row";
        T: Codeunit "NB R6 Trace";
    begin
        Row.DeleteAll();
        T.Reset(false, true, true);
        P.LookupMode(false);
        asserterror P.RunModal();
        Assert.AreEqual('The page cannot be closed at this time.', GetLastErrorText(), 'Error text');
        Assert.AreEqual('FormCloseNotAllowed', GetLastErrorCode(), 'Error code');
        Assert.AreEqual('Page:OK', T.GetTrace(), 'Close trace');
    end;

    [Test]
    [HandlerFunctions('H_Src_PartTrig_Aerr')]
    procedure LookupFalse_List_EmptyTable_PartTrig_Aerr_Allowed()
    var
        P: Page "NB R6 Src PartTrig";
        Row: Record "NB R6 Row";
        T: Codeunit "NB R6 Trace";
    begin
        Row.DeleteAll();
        T.Reset(true, true, true);
        P.LookupMode(false);
        asserterror P.RunModal();
        Assert.AreEqual('Page failure', GetLastErrorText(), 'Error text');
        Assert.AreEqual('TestWrapped:Dialog', GetLastErrorCode(), 'Error code');
        Assert.AreEqual('Part:None|Page:OK', T.GetTrace(), 'Close trace');
    end;

    [Test]
    [HandlerFunctions('H_Src_PartTrig_Aerr')]
    procedure LookupFalse_List_EmptyTable_PartTrig_Aerr_PartRefused()
    var
        P: Page "NB R6 Src PartTrig";
        Row: Record "NB R6 Row";
        T: Codeunit "NB R6 Trace";
    begin
        Row.DeleteAll();
        T.Reset(true, false, false);
        P.LookupMode(false);
        asserterror P.RunModal();
        Assert.AreEqual('The page cannot be closed at this time.', GetLastErrorText(), 'Error text');
        Assert.AreEqual('FormCloseNotAllowed', GetLastErrorCode(), 'Error code');
        Assert.AreEqual('Part:None', T.GetTrace(), 'Close trace');
    end;

    [Test]
    [HandlerFunctions('H_Src_PartTrig_Aerr')]
    procedure LookupFalse_List_EmptyTable_PartTrig_Aerr_PageRefused()
    var
        P: Page "NB R6 Src PartTrig";
        Row: Record "NB R6 Row";
        T: Codeunit "NB R6 Trace";
    begin
        Row.DeleteAll();
        T.Reset(false, true, true);
        P.LookupMode(false);
        asserterror P.RunModal();
        Assert.AreEqual('The page cannot be closed at this time.', GetLastErrorText(), 'Error text');
        Assert.AreEqual('FormCloseNotAllowed', GetLastErrorCode(), 'Error code');
        Assert.AreEqual('Part:None|Page:OK', T.GetTrace(), 'Close trace');
    end;

    [Test]
    [HandlerFunctions('H_Src_PartPlain_Aerr')]
    procedure LookupFalse_List_EmptyTable_PartPlain_Aerr_Allowed()
    var
        P: Page "NB R6 Src PartPlain";
        Row: Record "NB R6 Row";
        T: Codeunit "NB R6 Trace";
    begin
        Row.DeleteAll();
        T.Reset(true, true, true);
        P.LookupMode(false);
        asserterror P.RunModal();
        Assert.AreEqual('Page failure', GetLastErrorText(), 'Error text');
        Assert.AreEqual('TestWrapped:Dialog', GetLastErrorCode(), 'Error code');
        Assert.AreEqual('Page:OK', T.GetTrace(), 'Close trace');
    end;

    [Test]
    [HandlerFunctions('H_Src_PartPlain_Aerr')]
    procedure LookupFalse_List_EmptyTable_PartPlain_Aerr_PageRefused()
    var
        P: Page "NB R6 Src PartPlain";
        Row: Record "NB R6 Row";
        T: Codeunit "NB R6 Trace";
    begin
        Row.DeleteAll();
        T.Reset(false, true, true);
        P.LookupMode(false);
        asserterror P.RunModal();
        Assert.AreEqual('The page cannot be closed at this time.', GetLastErrorText(), 'Error text');
        Assert.AreEqual('FormCloseNotAllowed', GetLastErrorCode(), 'Error code');
        Assert.AreEqual('Page:OK', T.GetTrace(), 'Close trace');
    end;

    [ModalPageHandler]
    procedure H_Src_PartTrig_Herr(var Modal: TestPage "NB R6 Src PartTrig")
    begin
        Error('Handler failure');
    end;

    [ModalPageHandler]
    procedure H_Src_PartTrig_Aerr(var Modal: TestPage "NB R6 Src PartTrig")
    begin
        Modal.RaiseErr.Invoke();
    end;

    [ModalPageHandler]
    procedure H_Src_PartPlain_Herr(var Modal: TestPage "NB R6 Src PartPlain")
    begin
        Error('Handler failure');
    end;

    [ModalPageHandler]
    procedure H_Src_PartPlain_Aerr(var Modal: TestPage "NB R6 Src PartPlain")
    begin
        Modal.RaiseErr.Invoke();
    end;

    var
        Assert: Codeunit "NB R6 Assert";
}

codeunit 69647 "NB R6 Assert"
{
    procedure AreEqual(Expected: Text; Actual: Text; Msg: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected <%2>, got <%3>', Msg, Expected, Actual);
    end;
}
