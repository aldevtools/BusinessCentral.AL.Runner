// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/system/system-getlasterrorobject-method
// Scope: in-scope, but ONLY for a Target = OnPrem app, AL compiler 18.0 or newer (see GetLastErrorObject.al and TestDotNetValueKindsContracts.al)
// Fixtures used: Probe Observer (69160) and "LT EIT Raiser" (77401, raises an ErrorInfo in OnRun) from the AL Language Coverage Tests app;
//   self-contained codeunit 95310 (tests) and table 95311 (a row whose Name stays empty)
// Probe: follow-up of tests/al-language/errors/errorinfo/ErrorInfoInternalText.al (al-runner issue 9409), written against local BC on
// Linux legs that mirror the corpus CI. Every literal asserted below is what those legs produced.
// Facts: GetLastErrorObject after an Internal ErrorInfo error (ids written as h, as in ErrorInfoInternalText.al):
//   - After asserterror Error(EI), after Codeunit.Run of an instance that raises it, after a collecting procedure that ends with it
//     collected, and after the end of a collecting procedure that holds what TestField(Name, EI) collected: the object is a
//     Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException; InnerException is null; GetBaseException() is the same class.
//   - Its Message (and the base exception's Message) is the generic text, CR LF, 'Correlation ID: ' and the id: 36 characters,
//     lower case, NO braces. It is not equal to GetLastErrorText(), which has a backslash instead of CR LF, but the id is the same.
//   - TestField with a fresh Message and with an ErrorInfo that GetCollectedErrors returned: the object's id is the id of the
//     collected Message (for the returned one also the id of the first collection).
//   - TestField with a Message the test wrote in the form of a collected Internal Message (36 letters a as the id): the collected
//     Message is NOT the written text but the generic text with a new id; GetLastErrorText and the object carry that new id.
//   Code Dialog in every case.
// BC versions: 27.5, 28.5, 29.0
dotnet
{
    assembly("mscorlib")
    {
        type("System.Exception"; LtEioExc) { }
        type("System.Type"; LtEioType) { }
    }
}

table 95311 "LT EIO Row"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 95310 "LT EIO Last Error Object"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // As in ErrorInfoInternalText.al: the Probe Observer masks the text after "Correlation ID: ", so Shape writes every label
    // as "Correlation ID=" and every hex digit of the id as h (0-9, a-f) or H (A-F). Braces and dashes stay.
    local procedure Shape(T: Text): Text
    var
        P: Integer;
        Result: Text;
        Rest: Text;
        Id: Text;
    begin
        if StrPos(T, CidLbl) = 0 then
            exit('[no id] ' + T);
        Rest := T;
        P := StrPos(Rest, CidLbl);
        while P > 0 do begin
            Result += CopyStr(Rest, 1, P - 1) + 'Correlation ID=';
            Rest := CopyStr(Rest, P + StrLen(CidLbl));
            Id := IdPart(Rest);
            Result += HexShape(Id);
            Rest := CopyStr(Rest, StrLen(Id) + 1);
            P := StrPos(Rest, CidLbl);
        end;
        exit(Result + Rest);
    end;

    local procedure IdPart(Rest: Text): Text
    var
        i: Integer;
    begin
        i := 1;
        while (i <= StrLen(Rest)) and (StrPos('0123456789abcdefABCDEF{}-', CopyStr(Rest, i, 1)) > 0) do
            i += 1;
        exit(CopyStr(Rest, 1, i - 1));
    end;

    // The id after the first label, without braces, in lower case.
    local procedure IdOf(T: Text): Text
    var
        P: Integer;
    begin
        P := StrPos(T, CidLbl);
        if P = 0 then
            exit('');
        exit(LowerCase(DelChr(IdPart(CopyStr(T, P + StrLen(CidLbl))), '=', '{}')));
    end;

    local procedure HexShape(Id: Text): Text
    var
        i: Integer;
        C: Integer;
        Result: Text;
    begin
        for i := 1 to StrLen(Id) do begin
            C := Id[i];
            case true of
                (C >= 48) and (C <= 57), (C >= 97) and (C <= 102):
                    Result += 'h';
                (C >= 65) and (C <= 70):
                    Result += 'H';
                else
                    Result += CopyStr(Id, i, 1);
            end;
        end;
        exit(Result);
    end;

    local procedure Internal(Msg: Text): ErrorInfo
    var
        EI: ErrorInfo;
    begin
        EI.Message(Msg);
        EI.ErrorType(ErrorType::Internal);
        exit(EI);
    end;

    local procedure CollectibleInternal(Msg: Text): ErrorInfo
    var
        EI: ErrorInfo;
    begin
        EI := Internal(Msg);
        EI.Collectible(true);
        exit(EI);
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure CollectOne(EI: ErrorInfo; var Collected: ErrorInfo; var Count: Integer)
    var
        Errors: List of [ErrorInfo];
    begin
        Error(EI);
        Errors := GetCollectedErrors(true);
        Count := Errors.Count();
        if Count > 0 then
            Errors.Get(1, Collected);
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure CollectAndLeave(EI: ErrorInfo)
    begin
        Error(EI);
    end;

    // TestField(Name, EI) on a row whose Name is empty, in a collecting procedure that reads the list without clearing it.
    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure TestFieldCollect(EI: ErrorInfo; var Count: Integer; var First: Text)
    var
        Row: Record "LT EIO Row";
        Errors: List of [ErrorInfo];
    begin
        Row.Init();
        Row.Id := 1;
        Row.TestField(Name, EI);
        Errors := GetCollectedErrors(false);
        Count := Errors.Count();
        if Count > 0 then
            First := Errors.Get(1).Message;
    end;

    // The reads of cell 12, on the last error as it is now. The texts are read first, then the object once.
    local procedure Describe(var Observer: Codeunit "Probe Observer"; Reference: Text)
    var
        Exc: DotNet LtEioExc;
        Base: DotNet LtEioExc;
        TypeOfExc: DotNet LtEioType;
        LastText: Text;
        LastCode: Text;
        ExcMessage: Text;
    begin
        LastText := GetLastErrorText();
        LastCode := GetLastErrorCode();
        Exc := GetLastErrorObject();
        Observer.Observe('text shape', Shape(LastText));
        Observer.Observe('code', LastCode);
        Observer.Observe('object is null', Format(IsNull(Exc)));
        if IsNull(Exc) then
            exit;
        ExcMessage := Exc.Message;
        TypeOfExc := Exc.GetType();
        Observer.Observe('type', TypeOfExc.FullName);
        Observer.Observe('message shape', Shape(ExcMessage));
        Observer.Observe('message = text', Format(ExcMessage = LastText));
        Observer.Observe('message id = text id', Format(IdOf(ExcMessage) = IdOf(LastText)));
        if Reference <> '' then
            Observer.Observe('message id = reference id', Format(IdOf(ExcMessage) = IdOf(Reference)));
        Observer.Observe('inner is null', Format(IsNull(Exc.InnerException)));
        Base := Exc.GetBaseException();
        TypeOfExc := Base.GetType();
        Observer.Observe('base type', TypeOfExc.FullName);
        Observer.Observe('base message shape', Shape(Base.Message));
    end;

    // Cell 12: after asserterror Error(EI).
    [Test]
    procedure Internal_Asserterror_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
    begin
        asserterror Error(Internal('x'));
        Describe(Observer, '');
        Observer.Expect('text shape', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('code', 'Dialog');
        Observer.Expect('object is null', 'No');
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('message shape', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('message = text', 'No');
        Observer.Expect('message id = text id', 'Yes');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('base message shape', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Verify();
    end;

    // Cell 13: after Codeunit.Run of an instance that raises the Internal ErrorInfo in OnRun.
    [Test]
    procedure Internal_CodeunitRun_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
        Raiser: Codeunit "LT EIT Raiser";
    begin
        Raiser.SetInfo(Internal('x'));
        Observer.Observe('run result', Format(Raiser.Run()));
        Describe(Observer, '');
        Observer.Expect('run result', 'No');
        Observer.Expect('text shape', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('code', 'Dialog');
        Observer.Expect('object is null', 'No');
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('message shape', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('message = text', 'No');
        Observer.Expect('message id = text id', 'Yes');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('base message shape', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Verify();
    end;

    // Cell 14: after a collecting procedure ends with one collected Internal error.
    [Test]
    procedure Internal_CollectedLeave_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
    begin
        asserterror CollectAndLeave(CollectibleInternal('x'));
        Describe(Observer, '');
        Observer.Expect('text shape', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('code', 'Dialog');
        Observer.Expect('object is null', 'No');
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('message shape', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('message = text', 'No');
        Observer.Expect('message id = text id', 'Yes');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('base message shape', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Verify();
    end;

    // Cell 15a: after the end of a collecting procedure that holds what TestField collected (fresh Message).
    [Test]
    procedure TestField_FreshMessage_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
        Count: Integer;
        First: Text;
    begin
        asserterror TestFieldCollect(CollectibleInternal('x'), Count, First);
        Observer.Observe('collected shape', Shape(First));
        Describe(Observer, First);
        Observer.Expect('collected shape', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('text shape', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('code', 'Dialog');
        Observer.Expect('object is null', 'No');
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('message shape', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('message = text', 'No');
        Observer.Expect('message id = text id', 'Yes');
        Observer.Expect('message id = reference id', 'Yes');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('base message shape', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Verify();
    end;

    // Cell 15b: the same with the ErrorInfo GetCollectedErrors returned in a first collecting procedure.
    [Test]
    procedure TestField_ReturnedErrorInfo_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
        Collected: ErrorInfo;
        FirstCount: Integer;
        Count: Integer;
        First: Text;
    begin
        CollectOne(CollectibleInternal('x'), Collected, FirstCount);
        asserterror TestFieldCollect(Collected, Count, First);
        Observer.Observe('returned shape', Shape(Collected.Message));
        Observer.Observe('collected shape', Shape(First));
        Describe(Observer, Collected.Message);
        Observer.Expect('returned shape', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected shape', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('text shape', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('code', 'Dialog');
        Observer.Expect('object is null', 'No');
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('message shape', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('message = text', 'No');
        Observer.Expect('message id = text id', 'Yes');
        Observer.Expect('message id = reference id', 'Yes');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('base message shape', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Verify();
    end;

    // Cell 15c: TestField with a Message the test wrote in the form of a collected Internal Message.
    [Test]
    procedure TestField_WrittenMessage_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
        EI: ErrorInfo;
        CrLf: Text[2];
        Written: Text;
        Count: Integer;
        First: Text;
    begin
        CrLf[1] := 13;
        CrLf[2] := 10;
        Written := 'An error has occurred. If the error persists, please contact your system administrator.' + CrLf + CidLbl +
            'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
        EI := CollectibleInternal(Written);
        asserterror TestFieldCollect(EI, Count, First);
        Observer.Observe('count', Format(Count));
        Observer.Observe('collected = written', Format(First = Written));
        Observer.Observe('collected shape', Shape(First));
        Observer.Observe('collected id = written id', Format(IdOf(First) = IdOf(Written)));
        Describe(Observer, Written);
        Observer.Expect('count', '1');
        Observer.Expect('collected = written', 'No');
        Observer.Expect('collected shape', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected id = written id', 'No');
        Observer.Expect('text shape', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('code', 'Dialog');
        Observer.Expect('object is null', 'No');
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('message shape', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('message = text', 'No');
        Observer.Expect('message id = text id', 'Yes');
        Observer.Expect('message id = reference id', 'No');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('base message shape', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Verify();
    end;

    var
        CidLbl: Label 'Correlation ID: ', Locked = true;
}
