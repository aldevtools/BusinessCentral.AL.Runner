codeunit 77196 "NB RS Key Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB RS Key Log";

    [Test]
    [HandlerFunctions('FreeOk')]
    procedure FreeKeyWithModifyTrigger()
    begin
        Log.Start(1);
        Report.Run(Report::"NB RS Key");
        AssertLog('q OK Z[BZ] x=Z ;c Z[BZ];RUN;');
    end;

    [Test]
    [HandlerFunctions('TakenOk')]
    procedure TakenKeyOk()
    begin
        Log.Start(1);
        Report.Run(Report::"NB RS Key");
        AssertLog('q OK B[AB] x=B DB:RecordExists;c B[AB];RUN;');
        if GetLastErrorText() <> 'The record in table NB RS Row already exists. Identification fields and values: Code=''B''' then
            Error('got <%1>', GetLastErrorText());
    end;

    [Test]
    [HandlerFunctions('TakenCancel')]
    procedure TakenKeyCancel()
    begin
        Log.Start(1);
        Report.Run(Report::"NB RS Key");
        AssertLog('q Cancel A[AB] x=A DB:RecordExists;c A[AB];');
    end;

    [Test]
    [HandlerFunctions('TakenTry')]
    procedure TakenKeyTryFunction()
    begin
        Log.Start(1);
        Report.Run(Report::"NB RS Key");
        AssertLog('q OK B[AB] x=B DB:RecordExists;c B[AB];ok;RUN;');
    end;

    [Test]
    [HandlerFunctions('TakenOkStored')]
    procedure TakenKeyStoredOk()
    var
        Row: Record "NB RS Row";
    begin
        Log.Start(1);
        Log.Fill(Row);
        Commit();
        Report.Run(Report::"NB RS Key Stored");
        AssertLog('q OK B[AB] x=B DB:RecordExists;c B[AB];RUN;');
    end;

    [Test]
    [HandlerFunctions('TakenOkTwice')]
    procedure TakenKeyRefusedOkThenOk()
    begin
        Log.Start(4);
        Report.Run(Report::"NB RS Key");
        AssertLog('q OK B[AB] x=B DB:RecordExists;v=B 1;q OK B[AB] x=B FormCloseNotAllowed;c B[AB];RUN;');
    end;

    [Test]
    [HandlerFunctions('TakenTwiceGet')]
    procedure TakenKeySecondCloseWithOnAfterGetRecord()
    begin
        Log.Start(4);
        Report.Run(Report::"NB RS Key Get");
        AssertLog('agr A;q OK B[AB] x=B DB:RecordExists;agr A;q OK B[AB] x=B FormCloseNotAllowed;c B[AB];RUN;');
    end;

    [Test]
    [HandlerFunctions('TakenThenFree')]
    procedure SetValueAfterRefusedOk()
    begin
        Log.Start(4);
        Report.Run(Report::"NB RS Key");
        AssertLog('q OK B[AB] x=B DB:RecordExists;q OK Z[BZ] x=Z FormCloseNotAllowed;c Z[BZ];RUN;');
    end;

    [Test]
    [HandlerFunctions('TakenCancel')]
    procedure TakenKeyRefusedCancelThenPlatformCancel()
    begin
        Log.Start(4);
        Report.Run(Report::"NB RS Key");
        AssertLog('q Cancel A[AB] x=A DB:RecordExists;q Cancel A[AB] x=A FormCloseNotAllowed;c A[AB];');
    end;

    [Test]
    [HandlerFunctions('TakenCancelTwice')]
    procedure TakenKeyRefusedCancelThenCancel()
    begin
        Log.Start(4);
        Report.Run(Report::"NB RS Key");
        AssertLog('q Cancel A[AB] x=A DB:RecordExists;q Cancel A[AB] x=A FormCloseNotAllowed;c A[AB];');
    end;

    [Test]
    [HandlerFunctions('TakenCancelThenRead')]
    procedure TakenKeyRefusedCancelThenRead()
    begin
        Log.Start(4);
        Report.Run(Report::"NB RS Key");
        AssertLog('q Cancel A[AB] x=A DB:RecordExists;v=A;q Cancel A[AB] x=A FormCloseNotAllowed;c A[AB];');
    end;

    [Test]
    [HandlerFunctions('TakenCancelThenOk')]
    procedure TakenKeyRefusedCancelThenOk()
    begin
        Log.Start(4);
        Report.Run(Report::"NB RS Key");
        AssertLog('q Cancel A[AB] x=A DB:RecordExists;q OK A[AB] x=A FormCloseNotAllowed;c A[AB];RUN;');
    end;

    [Test]
    [HandlerFunctions('TakenOkRaisedTwice,AnyMessage')]
    procedure TakenKeyRaisedOkThenOk()
    begin
        Log.Start(5);
        Report.Run(Report::"NB RS Key");
        AssertLog('q OK B[AB] x=B DB:RecordExists;q OK B[AB] x=B Dialog;c B[AB];RUN;');
    end;

    [Test]
    [HandlerFunctions('TakenTwiceCurr')]
    procedure TakenKeySecondCloseWithOnAfterGetCurrRecord()
    begin
        Log.Start(4);
        Report.Run(Report::"NB RS Key Curr");
        AssertLog('agcr A;q OK B[AB] x=B DB:RecordExists;agcr A;q OK B[AB] x=B FormCloseNotAllowed;c B[AB];RUN;');
    end;

    [Test]
    [HandlerFunctions('OtherPageNoRow')]
    procedure OtherPageWithoutRow()
    var
        Rows: Codeunit "NB RS Log";
    begin
        Log.Start(1);
        Rows.Start(0, true, false);
        asserterror Report.Run(Report::"NB RS Rows");
        if GetLastErrorCode() <> 'TestRowNotFound' then
            Error('got code <%1>', GetLastErrorCode());
        if Rows.Joined() <> 'query Cancel  ;close ;' then
            Error('got <%1>', Rows.Joined());
    end;

    [RequestPageHandler]
    procedure FreeOk(var P: TestRequestPage "NB RS Key")
    begin
        P.CodeCtl.SetValue('Z');
        P.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure TakenOk(var P: TestRequestPage "NB RS Key")
    begin
        P.CodeCtl.SetValue('B');
        P.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure TakenCancel(var P: TestRequestPage "NB RS Key")
    begin
        P.CodeCtl.SetValue('B');
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure TakenTry(var P: TestRequestPage "NB RS Key")
    begin
        P.CodeCtl.SetValue('B');
        if TryOk(P) then
            Log.Add('ok')
        else
            Log.Add('caught');
    end;

    [TryFunction]
    local procedure TryOk(var P: TestRequestPage "NB RS Key")
    begin
        P.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure TakenOkStored(var P: TestRequestPage "NB RS Key Stored")
    begin
        P.CodeCtl.SetValue('B');
        P.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure TakenOkTwice(var P: TestRequestPage "NB RS Key")
    begin
        P.CodeCtl.SetValue('B');
        P.OK().Invoke();
        Log.Add('v=' + P.CodeCtl.Value() + ' ' + Format(P.ValidationErrorCount()));
        P.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure TakenTwiceGet(var P: TestRequestPage "NB RS Key Get")
    begin
        P.CodeCtl.SetValue('B');
        P.OK().Invoke();
        P.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure TakenThenFree(var P: TestRequestPage "NB RS Key")
    begin
        P.CodeCtl.SetValue('B');
        P.OK().Invoke();
        P.CodeCtl.SetValue('Z');
        P.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure TakenCancelTwice(var P: TestRequestPage "NB RS Key")
    begin
        P.CodeCtl.SetValue('B');
        P.Cancel().Invoke();
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure TakenCancelThenRead(var P: TestRequestPage "NB RS Key")
    begin
        P.CodeCtl.SetValue('B');
        P.Cancel().Invoke();
        Log.Add('v=' + P.CodeCtl.Value());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure TakenCancelThenOk(var P: TestRequestPage "NB RS Key")
    begin
        P.CodeCtl.SetValue('B');
        P.Cancel().Invoke();
        P.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure TakenOkRaisedTwice(var P: TestRequestPage "NB RS Key")
    begin
        P.CodeCtl.SetValue('B');
        P.OK().Invoke();
        P.OK().Invoke();
    end;

    [MessageHandler]
    procedure AnyMessage(Message: Text[1024])
    begin
    end;

    [RequestPageHandler]
    procedure TakenTwiceCurr(var P: TestRequestPage "NB RS Key Curr")
    begin
        P.CodeCtl.SetValue('B');
        P.OK().Invoke();
        P.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure OtherPageNoRow(var P: TestRequestPage "NB RS Rows")
    var
        L: TestPage "NB RS Other List";
    begin
        L.OpenView();
        L.GoToKey('ZZ');
    end;

    local procedure AssertLog(Expected: Text)
    begin
        if Log.Joined() <> Expected then
            Error('expected <%1>, got <%2>', Expected, Log.Joined());
    end;
}
