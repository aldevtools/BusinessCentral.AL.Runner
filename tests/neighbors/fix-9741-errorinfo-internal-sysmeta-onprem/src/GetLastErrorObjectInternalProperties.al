// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/system/system-getlasterrorobject-method
// Scope: in-scope, but ONLY for a Target = OnPrem app, AL compiler 18.0 or newer (see GetLastErrorObject.al and TestDotNetValueKindsContracts.al)
// Fixtures used: Probe Observer (69160), ALT Universal (60000) and "LT EIT Raiser" (77401) from the AL Language Coverage Tests app;
//   self-contained test codeunit 95312
// Probe: follow-up of tests/al-language/errors/errorinfo/ErrorInfoInternalText.al and ErrorInfoInternalTextProperties.al
// (al-runner issue 9741), written against a local BC 29.1 OnPrem container. Every literal asserted below is what that container
// produced.
// Facts: GetLastErrorObject after an Internal ErrorInfo with a Message and one enum property set to a value other than a fresh
// ErrorInfo's: every member of DataClassification other than CustomerContent and every member of Verbosity other than Error
// (each set before ErrorType and each set after it; SystemMetadata and Verbose also by assignment); and with no property set: with a Message, without one,
// and with a DetailedMessage. Ids are written as h, as in ErrorInfoInternalText.al.
//   - After asserterror Error(EI), after a [TryFunction] that returns false, after Codeunit.Run of an instance that returns false,
//     after a non-collectible one raised while the collecting scope holds a collected Client error, after the end of a collecting
//     procedure that holds it, after the end of the outer one of two nested collecting procedures, after the end of one that holds
//     what TestField("Text Field", EI) or TestField("Text Field", 'x', EI) collected, and for an ErrorInfo that GetCollectedErrors
//     returned: after the end of a collecting procedure that holds what TestField collected with it, after the end of one that
//     collected it again, and raised again not collectible: the object's Message is the generic text, CR LF, 'Correlation ID: '
//     and the id of GetLastErrorText() (36 characters, lower case, NO braces); after TestField and for the returned ErrorInfo it is
//     also the id of the collected Message; raised again, it is a new id, not the collected one. ToString() starts with the class
//     name, ': ' and that Message.
//   - After asserterror: the class is Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException, InnerException is null,
//     GetBaseException() is the same class with the same Message.
// BC versions: 29.1 locally; the CI run of the pull request that adds this file gives 27.5, 28.5 and 29.0.
dotnet
{
    assembly("mscorlib")
    {
        type("System.Exception"; LtEipExc) { }
        type("System.Type"; LtEipType) { }
    }
}

codeunit 95312 "LT EIP Last Error Object"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // As in ErrorInfoInternalText.al: Shape writes every "Correlation ID: " label as "Correlation ID=" and each hex digit of the id
    // after it as h (0-9, a-f) or H (A-F); braces and dashes stay. IdOf is the id after the first label, without braces, in lower case.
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

    // A fresh ErrorInfo with a Message, the one enum property of Kind set to a value other than a fresh ErrorInfo's (every member
    // other than the fresh one), ErrorType Internal and the given Collectible, in the order the repro of al-runner issue
    // 9741 sets them. The Kinds are those of ErrorInfoInternalTextProperties.al: 0 none, 1 to 12 the enum members, 13 to 22
    // every member set after ErrorType, 115 no Message, 116 a DetailedMessage.
    local procedure Build(Kind: Integer; Collectible: Boolean): ErrorInfo
    var
        EI: ErrorInfo;
    begin
        if Kind <> 115 then
            EI.Message('internal with one property set');
        case Kind of
            1:
                EI.DataClassification(DataClassification::ToBeClassified);
            2:
                EI.DataClassification(DataClassification::EndUserIdentifiableInformation);
            3:
                EI.DataClassification(DataClassification::AccountData);
            4:
                EI.DataClassification(DataClassification::EndUserPseudonymousIdentifiers);
            5:
                EI.DataClassification(DataClassification::OrganizationIdentifiableInformation);
            6:
                EI.DataClassification(DataClassification::SystemMetadata);
            7:
                EI.DataClassification := DataClassification::SystemMetadata;
            8:
                EI.Verbosity(Verbosity::Critical);
            9:
                EI.Verbosity(Verbosity::Warning);
            10:
                EI.Verbosity(Verbosity::Normal);
            11:
                EI.Verbosity(Verbosity::Verbose);
            12:
                EI.Verbosity := Verbosity::Verbose;
            116:
                EI.DetailedMessage('detail of the internal error');
        end;
        EI.ErrorType(ErrorType::Internal);
        case Kind of
            13:
                EI.DataClassification(DataClassification::SystemMetadata);
            14:
                EI.Verbosity(Verbosity::Verbose);
            15:
                EI.DataClassification(DataClassification::ToBeClassified);
            16:
                EI.DataClassification(DataClassification::EndUserIdentifiableInformation);
            17:
                EI.DataClassification(DataClassification::AccountData);
            18:
                EI.DataClassification(DataClassification::EndUserPseudonymousIdentifiers);
            19:
                EI.DataClassification(DataClassification::OrganizationIdentifiableInformation);
            20:
                EI.Verbosity(Verbosity::Critical);
            21:
                EI.Verbosity(Verbosity::Warning);
            22:
                EI.Verbosity(Verbosity::Normal);
        end;
        EI.Collectible(Collectible);
        exit(EI);
    end;

    local procedure CollectibleClient(Msg: Text): ErrorInfo
    var
        EI: ErrorInfo;
    begin
        EI.Message(Msg);
        EI.ErrorType(ErrorType::Client);
        EI.Collectible(true);
        exit(EI);
    end;

    [TryFunction]
    local procedure TryRaise(EI: ErrorInfo)
    begin
        Error(EI);
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure CollectClientThenRaise(ClientEI: ErrorInfo; EI: ErrorInfo)
    begin
        Error(ClientEI);
        Error(EI);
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

    // Outer collects and calls Inner, which collects EI too and ends holding it; the end of Outer raises it.
    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure Outer(EI: ErrorInfo)
    begin
        Inner(EI);
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure Inner(EI: ErrorInfo)
    begin
        Error(EI);
    end;

    // TestField("Text Field", EI), or TestField("Text Field", 'x', EI) when WithValue, on a row whose Text Field is empty, in a
    // collecting procedure that reads the list without clearing it, so the procedure ends holding what TestField collected.
    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure TestFieldCollect(EI: ErrorInfo; WithValue: Boolean; var First: Text)
    var
        Row: Record "ALT Universal";
        Errors: List of [ErrorInfo];
    begin
        Row.Init();
        Row."Entry No." := 1;
        if WithValue then
            Row.TestField("Text Field", 'x', EI)
        else
            Row.TestField("Text Field", EI);
        Errors := GetCollectedErrors(false);
        if Errors.Count() > 0 then
            First := Errors.Get(1).Message;
    end;

    // The object GetLastErrorObject answers for the last error as it is now, read after its text: the shape of its Message, whether
    // its id is the id of GetLastErrorText() and of Reference (when given), and whether ToString() starts with the class name, ': '
    // and that Message.
    local procedure DescribeAt(var Observer: Codeunit "Probe Observer"; Name: Text; Reference: Text)
    var
        Exc: DotNet LtEipExc;
        TypeOfExc: DotNet LtEipType;
        LastText: Text;
        ExcMessage: Text;
    begin
        LastText := GetLastErrorText();
        Exc := GetLastErrorObject();
        if IsNull(Exc) then begin
            Observer.Observe(Name, 'null');
            exit;
        end;
        ExcMessage := Exc.Message;
        TypeOfExc := Exc.GetType();
        Observer.Observe(Name, Shape(ExcMessage));
        Observer.Observe(Name + ' ids', Format(IdOf(ExcMessage) = IdOf(LastText)) + ' | ' + Format((Reference = '') or (IdOf(ExcMessage) = IdOf(Reference))));
        Observer.Observe(Name + ' tostring', Format(StrPos(Exc.ToString(), TypeOfExc.FullName + ': ' + ExcMessage) = 1));
    end;

    // The class, inner exception and base exception of the object after asserterror Error(EI).
    local procedure DescribeClass(var Observer: Codeunit "Probe Observer")
    var
        Exc: DotNet LtEipExc;
        Base: DotNet LtEipExc;
        TypeOfExc: DotNet LtEipType;
    begin
        Exc := GetLastErrorObject();
        TypeOfExc := Exc.GetType();
        Observer.Observe('type', TypeOfExc.FullName);
        Observer.Observe('inner is null', Format(IsNull(Exc.InnerException)));
        Base := Exc.GetBaseException();
        TypeOfExc := Base.GetType();
        Observer.Observe('base', TypeOfExc.FullName + ' | ' + Format(Base.Message = Exc.Message));
    end;

    // The object after an Internal ErrorInfo of Kind on each path: raised not collectible (asserterror, TryFunction, Codeunit.Run,
    // while the collecting scope holds a Client error), the end of a collecting procedure that holds it, an ErrorInfo that
    // GetCollectedErrors returned (given to TestField, collected again, and raised again not collectible), and the end of a
    // collecting procedure that holds what TestField collected.
    local procedure ObservePaths(var Observer: Codeunit "Probe Observer"; Kind: Integer)
    var
        Raiser: Codeunit "LT EIT Raiser";
        Collected: ErrorInfo;
        Count: Integer;
        Msg: Text;
        First: Text;
    begin
        asserterror Error(Build(Kind, false));
        DescribeClass(Observer);
        DescribeAt(Observer, 'raise', '');
        ClearLastError();
        Observer.Observe('try result', Format(TryRaise(Build(Kind, false))));
        DescribeAt(Observer, 'try', '');
        ClearLastError();
        Raiser.SetInfo(Build(Kind, false));
        Observer.Observe('run result', Format(Raiser.Run()));
        DescribeAt(Observer, 'run', '');
        asserterror CollectClientThenRaise(CollectibleClient('client first'), Build(Kind, false));
        DescribeAt(Observer, 'held', '');
        asserterror CollectAndLeave(Build(Kind, true));
        DescribeAt(Observer, 'leave', '');
        CollectOne(Build(Kind, true), Collected, Count);
        Msg := Collected.Message;
        asserterror TestFieldCollect(Collected, false, First);
        DescribeAt(Observer, 'testfield returned', Msg);
        asserterror CollectAndLeave(Collected);
        DescribeAt(Observer, 'collected again leave', Msg);
        Collected.Collectible(false);
        asserterror Error(Collected);
        DescribeAt(Observer, 'raised again', '');
        Observer.Observe('raised again id = collected id', Format(IdOf(GetLastErrorText()) = IdOf(Msg)));
        asserterror TestFieldCollect(Build(Kind, true), false, Msg);
        DescribeAt(Observer, 'testfield', Msg);
        asserterror TestFieldCollect(Build(Kind, true), true, Msg);
        DescribeAt(Observer, 'testfield value', Msg);
        asserterror Outer(Build(Kind, true));
        DescribeAt(Observer, 'nested', '');
    end;

    [Test]
    procedure DataClassification_ToBeClassified_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 1);
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException | Yes');
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raise ids', 'Yes | Yes');
        Observer.Expect('raise tostring', 'Yes');
        Observer.Expect('try result', 'No');
        Observer.Expect('try', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try ids', 'Yes | Yes');
        Observer.Expect('try tostring', 'Yes');
        Observer.Expect('run result', 'No');
        Observer.Expect('run', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run ids', 'Yes | Yes');
        Observer.Expect('run tostring', 'Yes');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held ids', 'Yes | Yes');
        Observer.Expect('held tostring', 'Yes');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave ids', 'Yes | Yes');
        Observer.Expect('leave tostring', 'Yes');
        Observer.Expect('testfield returned', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield returned ids', 'Yes | Yes');
        Observer.Expect('testfield returned tostring', 'Yes');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again leave ids', 'Yes | Yes');
        Observer.Expect('collected again leave tostring', 'Yes');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again ids', 'Yes | Yes');
        Observer.Expect('raised again tostring', 'Yes');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield ids', 'Yes | Yes');
        Observer.Expect('testfield tostring', 'Yes');
        Observer.Expect('testfield value', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value ids', 'Yes | Yes');
        Observer.Expect('testfield value tostring', 'Yes');
        Observer.Expect('nested', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested ids', 'Yes | Yes');
        Observer.Expect('nested tostring', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure DataClassification_EndUserIdentifiable_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 2);
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException | Yes');
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raise ids', 'Yes | Yes');
        Observer.Expect('raise tostring', 'Yes');
        Observer.Expect('try result', 'No');
        Observer.Expect('try', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try ids', 'Yes | Yes');
        Observer.Expect('try tostring', 'Yes');
        Observer.Expect('run result', 'No');
        Observer.Expect('run', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run ids', 'Yes | Yes');
        Observer.Expect('run tostring', 'Yes');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held ids', 'Yes | Yes');
        Observer.Expect('held tostring', 'Yes');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave ids', 'Yes | Yes');
        Observer.Expect('leave tostring', 'Yes');
        Observer.Expect('testfield returned', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield returned ids', 'Yes | Yes');
        Observer.Expect('testfield returned tostring', 'Yes');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again leave ids', 'Yes | Yes');
        Observer.Expect('collected again leave tostring', 'Yes');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again ids', 'Yes | Yes');
        Observer.Expect('raised again tostring', 'Yes');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield ids', 'Yes | Yes');
        Observer.Expect('testfield tostring', 'Yes');
        Observer.Expect('testfield value', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value ids', 'Yes | Yes');
        Observer.Expect('testfield value tostring', 'Yes');
        Observer.Expect('nested', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested ids', 'Yes | Yes');
        Observer.Expect('nested tostring', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure DataClassification_AccountData_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 3);
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException | Yes');
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raise ids', 'Yes | Yes');
        Observer.Expect('raise tostring', 'Yes');
        Observer.Expect('try result', 'No');
        Observer.Expect('try', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try ids', 'Yes | Yes');
        Observer.Expect('try tostring', 'Yes');
        Observer.Expect('run result', 'No');
        Observer.Expect('run', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run ids', 'Yes | Yes');
        Observer.Expect('run tostring', 'Yes');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held ids', 'Yes | Yes');
        Observer.Expect('held tostring', 'Yes');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave ids', 'Yes | Yes');
        Observer.Expect('leave tostring', 'Yes');
        Observer.Expect('testfield returned', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield returned ids', 'Yes | Yes');
        Observer.Expect('testfield returned tostring', 'Yes');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again leave ids', 'Yes | Yes');
        Observer.Expect('collected again leave tostring', 'Yes');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again ids', 'Yes | Yes');
        Observer.Expect('raised again tostring', 'Yes');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield ids', 'Yes | Yes');
        Observer.Expect('testfield tostring', 'Yes');
        Observer.Expect('testfield value', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value ids', 'Yes | Yes');
        Observer.Expect('testfield value tostring', 'Yes');
        Observer.Expect('nested', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested ids', 'Yes | Yes');
        Observer.Expect('nested tostring', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure DataClassification_EndUserPseudonymous_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 4);
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException | Yes');
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raise ids', 'Yes | Yes');
        Observer.Expect('raise tostring', 'Yes');
        Observer.Expect('try result', 'No');
        Observer.Expect('try', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try ids', 'Yes | Yes');
        Observer.Expect('try tostring', 'Yes');
        Observer.Expect('run result', 'No');
        Observer.Expect('run', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run ids', 'Yes | Yes');
        Observer.Expect('run tostring', 'Yes');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held ids', 'Yes | Yes');
        Observer.Expect('held tostring', 'Yes');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave ids', 'Yes | Yes');
        Observer.Expect('leave tostring', 'Yes');
        Observer.Expect('testfield returned', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield returned ids', 'Yes | Yes');
        Observer.Expect('testfield returned tostring', 'Yes');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again leave ids', 'Yes | Yes');
        Observer.Expect('collected again leave tostring', 'Yes');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again ids', 'Yes | Yes');
        Observer.Expect('raised again tostring', 'Yes');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield ids', 'Yes | Yes');
        Observer.Expect('testfield tostring', 'Yes');
        Observer.Expect('testfield value', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value ids', 'Yes | Yes');
        Observer.Expect('testfield value tostring', 'Yes');
        Observer.Expect('nested', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested ids', 'Yes | Yes');
        Observer.Expect('nested tostring', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure DataClassification_OrganizationIdentifiable_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 5);
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException | Yes');
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raise ids', 'Yes | Yes');
        Observer.Expect('raise tostring', 'Yes');
        Observer.Expect('try result', 'No');
        Observer.Expect('try', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try ids', 'Yes | Yes');
        Observer.Expect('try tostring', 'Yes');
        Observer.Expect('run result', 'No');
        Observer.Expect('run', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run ids', 'Yes | Yes');
        Observer.Expect('run tostring', 'Yes');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held ids', 'Yes | Yes');
        Observer.Expect('held tostring', 'Yes');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave ids', 'Yes | Yes');
        Observer.Expect('leave tostring', 'Yes');
        Observer.Expect('testfield returned', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield returned ids', 'Yes | Yes');
        Observer.Expect('testfield returned tostring', 'Yes');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again leave ids', 'Yes | Yes');
        Observer.Expect('collected again leave tostring', 'Yes');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again ids', 'Yes | Yes');
        Observer.Expect('raised again tostring', 'Yes');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield ids', 'Yes | Yes');
        Observer.Expect('testfield tostring', 'Yes');
        Observer.Expect('testfield value', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value ids', 'Yes | Yes');
        Observer.Expect('testfield value tostring', 'Yes');
        Observer.Expect('nested', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested ids', 'Yes | Yes');
        Observer.Expect('nested tostring', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure DataClassification_SystemMetadata_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 6);
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException | Yes');
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raise ids', 'Yes | Yes');
        Observer.Expect('raise tostring', 'Yes');
        Observer.Expect('try result', 'No');
        Observer.Expect('try', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try ids', 'Yes | Yes');
        Observer.Expect('try tostring', 'Yes');
        Observer.Expect('run result', 'No');
        Observer.Expect('run', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run ids', 'Yes | Yes');
        Observer.Expect('run tostring', 'Yes');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held ids', 'Yes | Yes');
        Observer.Expect('held tostring', 'Yes');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave ids', 'Yes | Yes');
        Observer.Expect('leave tostring', 'Yes');
        Observer.Expect('testfield returned', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield returned ids', 'Yes | Yes');
        Observer.Expect('testfield returned tostring', 'Yes');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again leave ids', 'Yes | Yes');
        Observer.Expect('collected again leave tostring', 'Yes');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again ids', 'Yes | Yes');
        Observer.Expect('raised again tostring', 'Yes');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield ids', 'Yes | Yes');
        Observer.Expect('testfield tostring', 'Yes');
        Observer.Expect('testfield value', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value ids', 'Yes | Yes');
        Observer.Expect('testfield value tostring', 'Yes');
        Observer.Expect('nested', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested ids', 'Yes | Yes');
        Observer.Expect('nested tostring', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure DataClassification_SystemMetadataAssigned_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 7);
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException | Yes');
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raise ids', 'Yes | Yes');
        Observer.Expect('raise tostring', 'Yes');
        Observer.Expect('try result', 'No');
        Observer.Expect('try', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try ids', 'Yes | Yes');
        Observer.Expect('try tostring', 'Yes');
        Observer.Expect('run result', 'No');
        Observer.Expect('run', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run ids', 'Yes | Yes');
        Observer.Expect('run tostring', 'Yes');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held ids', 'Yes | Yes');
        Observer.Expect('held tostring', 'Yes');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave ids', 'Yes | Yes');
        Observer.Expect('leave tostring', 'Yes');
        Observer.Expect('testfield returned', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield returned ids', 'Yes | Yes');
        Observer.Expect('testfield returned tostring', 'Yes');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again leave ids', 'Yes | Yes');
        Observer.Expect('collected again leave tostring', 'Yes');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again ids', 'Yes | Yes');
        Observer.Expect('raised again tostring', 'Yes');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield ids', 'Yes | Yes');
        Observer.Expect('testfield tostring', 'Yes');
        Observer.Expect('testfield value', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value ids', 'Yes | Yes');
        Observer.Expect('testfield value tostring', 'Yes');
        Observer.Expect('nested', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested ids', 'Yes | Yes');
        Observer.Expect('nested tostring', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Verbosity_Critical_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 8);
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException | Yes');
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raise ids', 'Yes | Yes');
        Observer.Expect('raise tostring', 'Yes');
        Observer.Expect('try result', 'No');
        Observer.Expect('try', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try ids', 'Yes | Yes');
        Observer.Expect('try tostring', 'Yes');
        Observer.Expect('run result', 'No');
        Observer.Expect('run', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run ids', 'Yes | Yes');
        Observer.Expect('run tostring', 'Yes');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held ids', 'Yes | Yes');
        Observer.Expect('held tostring', 'Yes');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave ids', 'Yes | Yes');
        Observer.Expect('leave tostring', 'Yes');
        Observer.Expect('testfield returned', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield returned ids', 'Yes | Yes');
        Observer.Expect('testfield returned tostring', 'Yes');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again leave ids', 'Yes | Yes');
        Observer.Expect('collected again leave tostring', 'Yes');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again ids', 'Yes | Yes');
        Observer.Expect('raised again tostring', 'Yes');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield ids', 'Yes | Yes');
        Observer.Expect('testfield tostring', 'Yes');
        Observer.Expect('testfield value', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value ids', 'Yes | Yes');
        Observer.Expect('testfield value tostring', 'Yes');
        Observer.Expect('nested', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested ids', 'Yes | Yes');
        Observer.Expect('nested tostring', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Verbosity_Warning_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 9);
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException | Yes');
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raise ids', 'Yes | Yes');
        Observer.Expect('raise tostring', 'Yes');
        Observer.Expect('try result', 'No');
        Observer.Expect('try', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try ids', 'Yes | Yes');
        Observer.Expect('try tostring', 'Yes');
        Observer.Expect('run result', 'No');
        Observer.Expect('run', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run ids', 'Yes | Yes');
        Observer.Expect('run tostring', 'Yes');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held ids', 'Yes | Yes');
        Observer.Expect('held tostring', 'Yes');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave ids', 'Yes | Yes');
        Observer.Expect('leave tostring', 'Yes');
        Observer.Expect('testfield returned', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield returned ids', 'Yes | Yes');
        Observer.Expect('testfield returned tostring', 'Yes');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again leave ids', 'Yes | Yes');
        Observer.Expect('collected again leave tostring', 'Yes');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again ids', 'Yes | Yes');
        Observer.Expect('raised again tostring', 'Yes');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield ids', 'Yes | Yes');
        Observer.Expect('testfield tostring', 'Yes');
        Observer.Expect('testfield value', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value ids', 'Yes | Yes');
        Observer.Expect('testfield value tostring', 'Yes');
        Observer.Expect('nested', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested ids', 'Yes | Yes');
        Observer.Expect('nested tostring', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Verbosity_Normal_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 10);
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException | Yes');
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raise ids', 'Yes | Yes');
        Observer.Expect('raise tostring', 'Yes');
        Observer.Expect('try result', 'No');
        Observer.Expect('try', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try ids', 'Yes | Yes');
        Observer.Expect('try tostring', 'Yes');
        Observer.Expect('run result', 'No');
        Observer.Expect('run', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run ids', 'Yes | Yes');
        Observer.Expect('run tostring', 'Yes');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held ids', 'Yes | Yes');
        Observer.Expect('held tostring', 'Yes');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave ids', 'Yes | Yes');
        Observer.Expect('leave tostring', 'Yes');
        Observer.Expect('testfield returned', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield returned ids', 'Yes | Yes');
        Observer.Expect('testfield returned tostring', 'Yes');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again leave ids', 'Yes | Yes');
        Observer.Expect('collected again leave tostring', 'Yes');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again ids', 'Yes | Yes');
        Observer.Expect('raised again tostring', 'Yes');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield ids', 'Yes | Yes');
        Observer.Expect('testfield tostring', 'Yes');
        Observer.Expect('testfield value', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value ids', 'Yes | Yes');
        Observer.Expect('testfield value tostring', 'Yes');
        Observer.Expect('nested', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested ids', 'Yes | Yes');
        Observer.Expect('nested tostring', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Verbosity_Verbose_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 11);
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException | Yes');
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raise ids', 'Yes | Yes');
        Observer.Expect('raise tostring', 'Yes');
        Observer.Expect('try result', 'No');
        Observer.Expect('try', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try ids', 'Yes | Yes');
        Observer.Expect('try tostring', 'Yes');
        Observer.Expect('run result', 'No');
        Observer.Expect('run', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run ids', 'Yes | Yes');
        Observer.Expect('run tostring', 'Yes');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held ids', 'Yes | Yes');
        Observer.Expect('held tostring', 'Yes');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave ids', 'Yes | Yes');
        Observer.Expect('leave tostring', 'Yes');
        Observer.Expect('testfield returned', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield returned ids', 'Yes | Yes');
        Observer.Expect('testfield returned tostring', 'Yes');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again leave ids', 'Yes | Yes');
        Observer.Expect('collected again leave tostring', 'Yes');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again ids', 'Yes | Yes');
        Observer.Expect('raised again tostring', 'Yes');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield ids', 'Yes | Yes');
        Observer.Expect('testfield tostring', 'Yes');
        Observer.Expect('testfield value', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value ids', 'Yes | Yes');
        Observer.Expect('testfield value tostring', 'Yes');
        Observer.Expect('nested', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested ids', 'Yes | Yes');
        Observer.Expect('nested tostring', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Verbosity_VerboseAssigned_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 12);
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException | Yes');
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raise ids', 'Yes | Yes');
        Observer.Expect('raise tostring', 'Yes');
        Observer.Expect('try result', 'No');
        Observer.Expect('try', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try ids', 'Yes | Yes');
        Observer.Expect('try tostring', 'Yes');
        Observer.Expect('run result', 'No');
        Observer.Expect('run', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run ids', 'Yes | Yes');
        Observer.Expect('run tostring', 'Yes');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held ids', 'Yes | Yes');
        Observer.Expect('held tostring', 'Yes');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave ids', 'Yes | Yes');
        Observer.Expect('leave tostring', 'Yes');
        Observer.Expect('testfield returned', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield returned ids', 'Yes | Yes');
        Observer.Expect('testfield returned tostring', 'Yes');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again leave ids', 'Yes | Yes');
        Observer.Expect('collected again leave tostring', 'Yes');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again ids', 'Yes | Yes');
        Observer.Expect('raised again tostring', 'Yes');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield ids', 'Yes | Yes');
        Observer.Expect('testfield tostring', 'Yes');
        Observer.Expect('testfield value', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value ids', 'Yes | Yes');
        Observer.Expect('testfield value tostring', 'Yes');
        Observer.Expect('nested', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested ids', 'Yes | Yes');
        Observer.Expect('nested tostring', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure DataClassification_SystemMetadataAfterErrorType_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 13);
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException | Yes');
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raise ids', 'Yes | Yes');
        Observer.Expect('raise tostring', 'Yes');
        Observer.Expect('try result', 'No');
        Observer.Expect('try', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try ids', 'Yes | Yes');
        Observer.Expect('try tostring', 'Yes');
        Observer.Expect('run result', 'No');
        Observer.Expect('run', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run ids', 'Yes | Yes');
        Observer.Expect('run tostring', 'Yes');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held ids', 'Yes | Yes');
        Observer.Expect('held tostring', 'Yes');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave ids', 'Yes | Yes');
        Observer.Expect('leave tostring', 'Yes');
        Observer.Expect('testfield returned', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield returned ids', 'Yes | Yes');
        Observer.Expect('testfield returned tostring', 'Yes');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again leave ids', 'Yes | Yes');
        Observer.Expect('collected again leave tostring', 'Yes');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again ids', 'Yes | Yes');
        Observer.Expect('raised again tostring', 'Yes');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield ids', 'Yes | Yes');
        Observer.Expect('testfield tostring', 'Yes');
        Observer.Expect('testfield value', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value ids', 'Yes | Yes');
        Observer.Expect('testfield value tostring', 'Yes');
        Observer.Expect('nested', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested ids', 'Yes | Yes');
        Observer.Expect('nested tostring', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Verbosity_VerboseAfterErrorType_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 14);
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException | Yes');
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raise ids', 'Yes | Yes');
        Observer.Expect('raise tostring', 'Yes');
        Observer.Expect('try result', 'No');
        Observer.Expect('try', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try ids', 'Yes | Yes');
        Observer.Expect('try tostring', 'Yes');
        Observer.Expect('run result', 'No');
        Observer.Expect('run', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run ids', 'Yes | Yes');
        Observer.Expect('run tostring', 'Yes');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held ids', 'Yes | Yes');
        Observer.Expect('held tostring', 'Yes');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave ids', 'Yes | Yes');
        Observer.Expect('leave tostring', 'Yes');
        Observer.Expect('testfield returned', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield returned ids', 'Yes | Yes');
        Observer.Expect('testfield returned tostring', 'Yes');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again leave ids', 'Yes | Yes');
        Observer.Expect('collected again leave tostring', 'Yes');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again ids', 'Yes | Yes');
        Observer.Expect('raised again tostring', 'Yes');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield ids', 'Yes | Yes');
        Observer.Expect('testfield tostring', 'Yes');
        Observer.Expect('testfield value', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value ids', 'Yes | Yes');
        Observer.Expect('testfield value tostring', 'Yes');
        Observer.Expect('nested', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested ids', 'Yes | Yes');
        Observer.Expect('nested tostring', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure NoProperty_Fresh_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 0);
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException | Yes');
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raise ids', 'Yes | Yes');
        Observer.Expect('raise tostring', 'Yes');
        Observer.Expect('try result', 'No');
        Observer.Expect('try', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try ids', 'Yes | Yes');
        Observer.Expect('try tostring', 'Yes');
        Observer.Expect('run result', 'No');
        Observer.Expect('run', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run ids', 'Yes | Yes');
        Observer.Expect('run tostring', 'Yes');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held ids', 'Yes | Yes');
        Observer.Expect('held tostring', 'Yes');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave ids', 'Yes | Yes');
        Observer.Expect('leave tostring', 'Yes');
        Observer.Expect('testfield returned', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield returned ids', 'Yes | Yes');
        Observer.Expect('testfield returned tostring', 'Yes');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again leave ids', 'Yes | Yes');
        Observer.Expect('collected again leave tostring', 'Yes');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again ids', 'Yes | Yes');
        Observer.Expect('raised again tostring', 'Yes');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield ids', 'Yes | Yes');
        Observer.Expect('testfield tostring', 'Yes');
        Observer.Expect('testfield value', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value ids', 'Yes | Yes');
        Observer.Expect('testfield value tostring', 'Yes');
        Observer.Expect('nested', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested ids', 'Yes | Yes');
        Observer.Expect('nested tostring', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure NoProperty_NoMessage_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 115);
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException | Yes');
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raise ids', 'Yes | Yes');
        Observer.Expect('raise tostring', 'Yes');
        Observer.Expect('try result', 'No');
        Observer.Expect('try', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try ids', 'Yes | Yes');
        Observer.Expect('try tostring', 'Yes');
        Observer.Expect('run result', 'No');
        Observer.Expect('run', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run ids', 'Yes | Yes');
        Observer.Expect('run tostring', 'Yes');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held ids', 'Yes | Yes');
        Observer.Expect('held tostring', 'Yes');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave ids', 'Yes | Yes');
        Observer.Expect('leave tostring', 'Yes');
        Observer.Expect('testfield returned', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield returned ids', 'Yes | Yes');
        Observer.Expect('testfield returned tostring', 'Yes');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again leave ids', 'Yes | Yes');
        Observer.Expect('collected again leave tostring', 'Yes');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again ids', 'Yes | Yes');
        Observer.Expect('raised again tostring', 'Yes');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield ids', 'Yes | Yes');
        Observer.Expect('testfield tostring', 'Yes');
        Observer.Expect('testfield value', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value ids', 'Yes | Yes');
        Observer.Expect('testfield value tostring', 'Yes');
        Observer.Expect('nested', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested ids', 'Yes | Yes');
        Observer.Expect('nested tostring', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure NoProperty_DetailedMessage_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 116);
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException | Yes');
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raise ids', 'Yes | Yes');
        Observer.Expect('raise tostring', 'Yes');
        Observer.Expect('try result', 'No');
        Observer.Expect('try', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try ids', 'Yes | Yes');
        Observer.Expect('try tostring', 'Yes');
        Observer.Expect('run result', 'No');
        Observer.Expect('run', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run ids', 'Yes | Yes');
        Observer.Expect('run tostring', 'Yes');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held ids', 'Yes | Yes');
        Observer.Expect('held tostring', 'Yes');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave ids', 'Yes | Yes');
        Observer.Expect('leave tostring', 'Yes');
        Observer.Expect('testfield returned', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield returned ids', 'Yes | Yes');
        Observer.Expect('testfield returned tostring', 'Yes');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again leave ids', 'Yes | Yes');
        Observer.Expect('collected again leave tostring', 'Yes');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again ids', 'Yes | Yes');
        Observer.Expect('raised again tostring', 'Yes');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield ids', 'Yes | Yes');
        Observer.Expect('testfield tostring', 'Yes');
        Observer.Expect('testfield value', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value ids', 'Yes | Yes');
        Observer.Expect('testfield value tostring', 'Yes');
        Observer.Expect('nested', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested ids', 'Yes | Yes');
        Observer.Expect('nested tostring', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure DataClassification_ToBeClassifiedAfterErrorType_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 15);
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException | Yes');
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raise ids', 'Yes | Yes');
        Observer.Expect('raise tostring', 'Yes');
        Observer.Expect('try result', 'No');
        Observer.Expect('try', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try ids', 'Yes | Yes');
        Observer.Expect('try tostring', 'Yes');
        Observer.Expect('run result', 'No');
        Observer.Expect('run', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run ids', 'Yes | Yes');
        Observer.Expect('run tostring', 'Yes');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held ids', 'Yes | Yes');
        Observer.Expect('held tostring', 'Yes');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave ids', 'Yes | Yes');
        Observer.Expect('leave tostring', 'Yes');
        Observer.Expect('testfield returned', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield returned ids', 'Yes | Yes');
        Observer.Expect('testfield returned tostring', 'Yes');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again leave ids', 'Yes | Yes');
        Observer.Expect('collected again leave tostring', 'Yes');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again ids', 'Yes | Yes');
        Observer.Expect('raised again tostring', 'Yes');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield ids', 'Yes | Yes');
        Observer.Expect('testfield tostring', 'Yes');
        Observer.Expect('testfield value', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value ids', 'Yes | Yes');
        Observer.Expect('testfield value tostring', 'Yes');
        Observer.Expect('nested', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested ids', 'Yes | Yes');
        Observer.Expect('nested tostring', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure DataClassification_EndUserIdentifiableAfterErrorType_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 16);
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException | Yes');
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raise ids', 'Yes | Yes');
        Observer.Expect('raise tostring', 'Yes');
        Observer.Expect('try result', 'No');
        Observer.Expect('try', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try ids', 'Yes | Yes');
        Observer.Expect('try tostring', 'Yes');
        Observer.Expect('run result', 'No');
        Observer.Expect('run', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run ids', 'Yes | Yes');
        Observer.Expect('run tostring', 'Yes');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held ids', 'Yes | Yes');
        Observer.Expect('held tostring', 'Yes');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave ids', 'Yes | Yes');
        Observer.Expect('leave tostring', 'Yes');
        Observer.Expect('testfield returned', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield returned ids', 'Yes | Yes');
        Observer.Expect('testfield returned tostring', 'Yes');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again leave ids', 'Yes | Yes');
        Observer.Expect('collected again leave tostring', 'Yes');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again ids', 'Yes | Yes');
        Observer.Expect('raised again tostring', 'Yes');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield ids', 'Yes | Yes');
        Observer.Expect('testfield tostring', 'Yes');
        Observer.Expect('testfield value', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value ids', 'Yes | Yes');
        Observer.Expect('testfield value tostring', 'Yes');
        Observer.Expect('nested', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested ids', 'Yes | Yes');
        Observer.Expect('nested tostring', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure DataClassification_AccountDataAfterErrorType_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 17);
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException | Yes');
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raise ids', 'Yes | Yes');
        Observer.Expect('raise tostring', 'Yes');
        Observer.Expect('try result', 'No');
        Observer.Expect('try', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try ids', 'Yes | Yes');
        Observer.Expect('try tostring', 'Yes');
        Observer.Expect('run result', 'No');
        Observer.Expect('run', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run ids', 'Yes | Yes');
        Observer.Expect('run tostring', 'Yes');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held ids', 'Yes | Yes');
        Observer.Expect('held tostring', 'Yes');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave ids', 'Yes | Yes');
        Observer.Expect('leave tostring', 'Yes');
        Observer.Expect('testfield returned', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield returned ids', 'Yes | Yes');
        Observer.Expect('testfield returned tostring', 'Yes');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again leave ids', 'Yes | Yes');
        Observer.Expect('collected again leave tostring', 'Yes');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again ids', 'Yes | Yes');
        Observer.Expect('raised again tostring', 'Yes');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield ids', 'Yes | Yes');
        Observer.Expect('testfield tostring', 'Yes');
        Observer.Expect('testfield value', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value ids', 'Yes | Yes');
        Observer.Expect('testfield value tostring', 'Yes');
        Observer.Expect('nested', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested ids', 'Yes | Yes');
        Observer.Expect('nested tostring', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure DataClassification_EndUserPseudonymousAfterErrorType_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 18);
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException | Yes');
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raise ids', 'Yes | Yes');
        Observer.Expect('raise tostring', 'Yes');
        Observer.Expect('try result', 'No');
        Observer.Expect('try', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try ids', 'Yes | Yes');
        Observer.Expect('try tostring', 'Yes');
        Observer.Expect('run result', 'No');
        Observer.Expect('run', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run ids', 'Yes | Yes');
        Observer.Expect('run tostring', 'Yes');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held ids', 'Yes | Yes');
        Observer.Expect('held tostring', 'Yes');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave ids', 'Yes | Yes');
        Observer.Expect('leave tostring', 'Yes');
        Observer.Expect('testfield returned', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield returned ids', 'Yes | Yes');
        Observer.Expect('testfield returned tostring', 'Yes');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again leave ids', 'Yes | Yes');
        Observer.Expect('collected again leave tostring', 'Yes');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again ids', 'Yes | Yes');
        Observer.Expect('raised again tostring', 'Yes');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield ids', 'Yes | Yes');
        Observer.Expect('testfield tostring', 'Yes');
        Observer.Expect('testfield value', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value ids', 'Yes | Yes');
        Observer.Expect('testfield value tostring', 'Yes');
        Observer.Expect('nested', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested ids', 'Yes | Yes');
        Observer.Expect('nested tostring', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure DataClassification_OrganizationIdentifiableAfterErrorType_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 19);
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException | Yes');
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raise ids', 'Yes | Yes');
        Observer.Expect('raise tostring', 'Yes');
        Observer.Expect('try result', 'No');
        Observer.Expect('try', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try ids', 'Yes | Yes');
        Observer.Expect('try tostring', 'Yes');
        Observer.Expect('run result', 'No');
        Observer.Expect('run', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run ids', 'Yes | Yes');
        Observer.Expect('run tostring', 'Yes');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held ids', 'Yes | Yes');
        Observer.Expect('held tostring', 'Yes');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave ids', 'Yes | Yes');
        Observer.Expect('leave tostring', 'Yes');
        Observer.Expect('testfield returned', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield returned ids', 'Yes | Yes');
        Observer.Expect('testfield returned tostring', 'Yes');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again leave ids', 'Yes | Yes');
        Observer.Expect('collected again leave tostring', 'Yes');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again ids', 'Yes | Yes');
        Observer.Expect('raised again tostring', 'Yes');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield ids', 'Yes | Yes');
        Observer.Expect('testfield tostring', 'Yes');
        Observer.Expect('testfield value', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value ids', 'Yes | Yes');
        Observer.Expect('testfield value tostring', 'Yes');
        Observer.Expect('nested', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested ids', 'Yes | Yes');
        Observer.Expect('nested tostring', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Verbosity_CriticalAfterErrorType_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 20);
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException | Yes');
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raise ids', 'Yes | Yes');
        Observer.Expect('raise tostring', 'Yes');
        Observer.Expect('try result', 'No');
        Observer.Expect('try', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try ids', 'Yes | Yes');
        Observer.Expect('try tostring', 'Yes');
        Observer.Expect('run result', 'No');
        Observer.Expect('run', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run ids', 'Yes | Yes');
        Observer.Expect('run tostring', 'Yes');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held ids', 'Yes | Yes');
        Observer.Expect('held tostring', 'Yes');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave ids', 'Yes | Yes');
        Observer.Expect('leave tostring', 'Yes');
        Observer.Expect('testfield returned', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield returned ids', 'Yes | Yes');
        Observer.Expect('testfield returned tostring', 'Yes');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again leave ids', 'Yes | Yes');
        Observer.Expect('collected again leave tostring', 'Yes');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again ids', 'Yes | Yes');
        Observer.Expect('raised again tostring', 'Yes');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield ids', 'Yes | Yes');
        Observer.Expect('testfield tostring', 'Yes');
        Observer.Expect('testfield value', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value ids', 'Yes | Yes');
        Observer.Expect('testfield value tostring', 'Yes');
        Observer.Expect('nested', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested ids', 'Yes | Yes');
        Observer.Expect('nested tostring', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Verbosity_WarningAfterErrorType_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 21);
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException | Yes');
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raise ids', 'Yes | Yes');
        Observer.Expect('raise tostring', 'Yes');
        Observer.Expect('try result', 'No');
        Observer.Expect('try', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try ids', 'Yes | Yes');
        Observer.Expect('try tostring', 'Yes');
        Observer.Expect('run result', 'No');
        Observer.Expect('run', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run ids', 'Yes | Yes');
        Observer.Expect('run tostring', 'Yes');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held ids', 'Yes | Yes');
        Observer.Expect('held tostring', 'Yes');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave ids', 'Yes | Yes');
        Observer.Expect('leave tostring', 'Yes');
        Observer.Expect('testfield returned', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield returned ids', 'Yes | Yes');
        Observer.Expect('testfield returned tostring', 'Yes');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again leave ids', 'Yes | Yes');
        Observer.Expect('collected again leave tostring', 'Yes');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again ids', 'Yes | Yes');
        Observer.Expect('raised again tostring', 'Yes');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield ids', 'Yes | Yes');
        Observer.Expect('testfield tostring', 'Yes');
        Observer.Expect('testfield value', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value ids', 'Yes | Yes');
        Observer.Expect('testfield value tostring', 'Yes');
        Observer.Expect('nested', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested ids', 'Yes | Yes');
        Observer.Expect('nested tostring', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure Verbosity_NormalAfterErrorType_LastErrorObject()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 22);
        Observer.Expect('type', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException');
        Observer.Expect('inner is null', 'Yes');
        Observer.Expect('base', 'Microsoft.Dynamics.Nav.Types.Exceptions.NavNCLDialogException | Yes');
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raise ids', 'Yes | Yes');
        Observer.Expect('raise tostring', 'Yes');
        Observer.Expect('try result', 'No');
        Observer.Expect('try', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try ids', 'Yes | Yes');
        Observer.Expect('try tostring', 'Yes');
        Observer.Expect('run result', 'No');
        Observer.Expect('run', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run ids', 'Yes | Yes');
        Observer.Expect('run tostring', 'Yes');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held ids', 'Yes | Yes');
        Observer.Expect('held tostring', 'Yes');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave ids', 'Yes | Yes');
        Observer.Expect('leave tostring', 'Yes');
        Observer.Expect('testfield returned', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield returned ids', 'Yes | Yes');
        Observer.Expect('testfield returned tostring', 'Yes');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again leave ids', 'Yes | Yes');
        Observer.Expect('collected again leave tostring', 'Yes');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again ids', 'Yes | Yes');
        Observer.Expect('raised again tostring', 'Yes');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield ids', 'Yes | Yes');
        Observer.Expect('testfield tostring', 'Yes');
        Observer.Expect('testfield value', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value ids', 'Yes | Yes');
        Observer.Expect('testfield value tostring', 'Yes');
        Observer.Expect('nested', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested ids', 'Yes | Yes');
        Observer.Expect('nested tostring', 'Yes');
        Observer.Verify();
    end;

    var
        CidLbl: Label 'Correlation ID: ', Locked = true;
}
