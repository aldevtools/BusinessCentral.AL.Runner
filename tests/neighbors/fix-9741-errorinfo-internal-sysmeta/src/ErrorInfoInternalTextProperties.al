// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/errorinfo/errorinfo-dataclassification-method
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160), ALT Universal (table 60000), ALT ErrorInfo Action Sink (codeunit 60352) and
//   LT EIT Raiser (codeunit 77401, ErrorInfoInternalText.al); self-contained test codeunit 77480
// Probe: follow-up of ErrorInfoInternalText.al (al-runner issue 9741: an Internal ErrorInfo with DataClassification SystemMetadata),
// written against a local BC 29.1 OnPrem container. Every literal asserted below is what that container produced.
// Facts: an Internal ErrorInfo with a Message and ONE property set to a value other than a fresh ErrorInfo's shows the same text as
// without that property. Ids are written as h, as in ErrorInfoInternalText.al: 36 characters, lower case hex with dashes, NO braces.
//   - The *_EveryPath tests: every member of DataClassification other than CustomerContent (ToBeClassified,
//     EndUserIdentifiableInformation, AccountData, EndUserPseudonymousIdentifiers, OrganizationIdentifiableInformation,
//     SystemMetadata) and every member of Verbosity other than Error (Critical, Warning, Normal, Verbose), each set before ErrorType
//     and each set after it (the *AfterErrorType_EveryPath tests); SystemMetadata and Verbose also by assignment; and with no property set: with a Message, without one,
//     and with a DetailedMessage. On every path:
//     - raised not collectible: after asserterror, a [TryFunction] that returns false, Codeunit.Run of an instance that returns
//       false, and while the collecting scope holds a collected Client error: the generic text, a backslash, 'Correlation ID: '
//       and the id; code Dialog. After asserterror, GetLastErrorText(false) is the same text and GetLastErrorText(true) is the
//       personal data removed text.
//     - collected in one collecting procedure, as the second error after a collected Client error, and in the inner one of two
//       nested collecting procedures: the generic text, CR LF, 'Correlation ID: ' and the id. The end of the collecting procedure
//       (and of the outer nested one, with the inner id) raises it with a backslash, code Dialog.
//     - an ErrorInfo GetCollectedErrors returned, collected again: the same Message (same id); given to TestField("Text Field",
//       EI) in a collecting procedure: that Message collected unchanged, and the end raises its id; collected again by a
//       collecting procedure that ends with it: the backslash text with the same id; made not collectible and raised: the
//       backslash text with a NEW id.
//     - TestField("Text Field", EI) and TestField("Text Field", 'x', EI) on a row whose Text Field is empty, in a collecting
//       procedure: 1 collected error with the CR LF text; the end of the procedure raises the backslash text with the same id.
//     - GetLastErrorText(true) after the end of every collecting procedure above that holds the collected error is 'Message not
//       shown because the NavBaseException constructor was used without privacy classification', not the personal data removed
//       text a direct raise gives. GetLastErrorText(false) there is the backslash text, as GetLastErrorText().
//   - The *_RaisedText tests, one value each: Title, ControlName, TableId (an existing table), FieldNo, PageNo, RecordId, SystemId,
//     CustomDimensions (one entry, or only read), one AddAction, one AddNavigationAction, and SystemMetadata together with a
//     DetailedMessage, without a Message or with Verbose: raised not collectible under asserterror, the same backslash text, code
//     Dialog; GetLastErrorText(false) the same text, GetLastErrorText(true) the personal data removed text. Only that path was
//     measured for these.
//   The order of the setters makes no difference: each member set after ErrorType gives what it gives set before it.
//   Not measured here: two properties other than SystemMetadata and Verbose set together, other values of the open-valued
//   properties, ErrorInfo.Create with a record, and the failure text read in a TestRunner's OnAfterTestRun (a test cannot run a
//   TestRunner codeunit, see ErrorInfoInternalText.al).
// BC versions: 29.1 locally; the CI run of the pull request that adds this file gives 27.5, 28.5 and 29.0.

codeunit 77480 "LT EIP Internal Props"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Shape writes every "Correlation ID: " label as "Correlation ID=" and each hex digit of the id after it as h (0-9, a-f) or
    // H (A-F); braces and dashes stay. IdOf is the id after the first label, without braces, in lower case.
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

    // A fresh ErrorInfo with a Message, the one property of Kind set to a value other than a fresh ErrorInfo's, ErrorType Internal
    // and the given Collectible, set in the order the repro of al-runner issue 9741 sets them. Kind 0 sets none, kinds 1 to 12 are
    // enum values (every member other than the fresh one), 13 to 22 each member of kinds 1 to 12 set after ErrorType, 101 to 114
    // other properties and combinations, 115 no Message and 116 a DetailedMessage with no other property.
    local procedure Build(Kind: Integer; Collectible: Boolean): ErrorInfo
    var
        EI: ErrorInfo;
        Row: Record "ALT Universal";
        Dimensions: Dictionary of [Text, Text];
    begin
        if not (Kind in [113, 115]) then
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
            101:
                EI.Title('A title');
            102:
                EI.ControlName('Text Field');
            103:
                EI.TableId(Database::"ALT Universal");
            104:
                EI.FieldNo(6);
            105:
                EI.PageNo(22);
            106:
                begin
                    Row."Entry No." := 1;
                    EI.RecordId(Row.RecordId);
                end;
            107:
                EI.SystemId(CreateGuid());
            108:
                begin
                    Dimensions.Add('Key', 'Value');
                    EI.CustomDimensions(Dimensions);
                end;
            109:
                EI.CustomDimensions();
            110:
                EI.AddAction('Fix it', Codeunit::"ALT ErrorInfo Action Sink", 'HandleErrorAction');
            111:
                EI.AddNavigationAction('Open it');
            112:
                begin
                    EI.DataClassification(DataClassification::SystemMetadata);
                    EI.DetailedMessage('detail of the internal error');
                end;
            113:
                EI.DataClassification(DataClassification::SystemMetadata);
            114:
                begin
                    EI.DataClassification(DataClassification::SystemMetadata);
                    EI.Verbosity(Verbosity::Verbose);
                end;
            116:
                EI.DetailedMessage('detail of the internal error');
        end;
        EI.ErrorType(ErrorType::Internal);
        // Kinds 13 to 22 set the property after ErrorType.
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

    // A collected Client error, then EI (not collectible).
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

    // A Client error and then EI, both collectible, in one collecting procedure.
    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure CollectTwo(ClientEI: ErrorInfo; EI: ErrorInfo; var Count: Integer; var Second: Text)
    var
        Errors: List of [ErrorInfo];
    begin
        Error(ClientEI);
        Error(EI);
        Errors := GetCollectedErrors(true);
        Count := Errors.Count();
        if Count > 1 then
            Second := Errors.Get(2).Message;
    end;

    // Outer collects and calls Inner, which collects too: Inner raises EI and reads the list without clearing it.
    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure Outer(EI: ErrorInfo)
    begin
        Inner(EI);
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure Inner(EI: ErrorInfo)
    var
        Errors: List of [ErrorInfo];
    begin
        Error(EI);
        Errors := GetCollectedErrors(false);
        InnerCount := Errors.Count();
        if InnerCount > 0 then
            InnerLastMessage := Errors.Get(InnerCount).Message;
    end;

    // TestField("Text Field", EI), or TestField("Text Field", 'x', EI) when WithValue, on a row whose Text Field is empty, in a
    // collecting procedure that reads the list without clearing it, so the procedure ends holding what TestField collected.
    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure TestFieldCollect(EI: ErrorInfo; WithValue: Boolean; var Count: Integer; var First: Text)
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
        Count := Errors.Count();
        if Count > 0 then
            First := Errors.Get(1).Message;
    end;

    // The texts of an Internal ErrorInfo of Kind on every path: raised not collectible (asserterror, TryFunction, Codeunit.Run, while
    // the collecting scope holds a Client error), collected (one scope, its end, after a Client error, nested scopes), collected and
    // then collected again and raised again not collectible, and collected by TestField (with and without a value, and an ErrorInfo
    // that GetCollectedErrors returned).
    local procedure ObservePaths(var Observer: Codeunit "Probe Observer"; Kind: Integer)
    var
        Raiser: Codeunit "LT EIT Raiser";
        Collected: ErrorInfo;
        Recollected: ErrorInfo;
        Count: Integer;
        Msg: Text;
    begin
        asserterror Error(Build(Kind, false));
        Observer.Observe('raise', Shape(GetLastErrorText()) + ' | ' + GetLastErrorCode());
        Observer.Observe('raise true', Shape(GetLastErrorText(true)));
        Observer.Observe('raise false', Shape(GetLastErrorText(false)));
        ClearLastError();
        Observer.Observe('try', Format(TryRaise(Build(Kind, false))) + ' | ' + Shape(GetLastErrorText()));
        ClearLastError();
        Raiser.SetInfo(Build(Kind, false));
        Observer.Observe('run', Format(Raiser.Run()) + ' | ' + Shape(GetLastErrorText()));
        asserterror CollectClientThenRaise(CollectibleClient('client first'), Build(Kind, false));
        Observer.Observe('held', Shape(GetLastErrorText()) + ' | ' + GetLastErrorCode());

        CollectOne(Build(Kind, true), Collected, Count);
        Observer.Observe('collected', Format(Count) + ' | ' + Shape(Collected.Message));
        asserterror CollectAndLeave(Build(Kind, true));
        Observer.Observe('leave', Shape(GetLastErrorText()) + ' | ' + GetLastErrorCode());
        Observer.Observe('leave true', Shape(GetLastErrorText(true)));
        Observer.Observe('leave false', Shape(GetLastErrorText(false)));
        CollectTwo(CollectibleClient('client first'), Build(Kind, true), Count, Msg);
        Observer.Observe('second', Format(Count) + ' | ' + Shape(Msg));
        InnerCount := -1;
        InnerLastMessage := '';
        asserterror Outer(Build(Kind, true));
        Observer.Observe('nested inner', Format(InnerCount) + ' | ' + Shape(InnerLastMessage));
        Observer.Observe('nested end', Shape(GetLastErrorText()));
        Observer.Observe('nested end id = inner id', Format(IdOf(GetLastErrorText()) = IdOf(InnerLastMessage)));
        Observer.Observe('nested end true', Shape(GetLastErrorText(true)));
        Observer.Observe('nested end false', Shape(GetLastErrorText(false)));

        CollectOne(Collected, Recollected, Count);
        Observer.Observe('collected again', Format(Count) + ' | ' + Format(Recollected.Message = Collected.Message));
        asserterror TestFieldCollect(Recollected, false, Count, Msg);
        Observer.Observe('testfield returned', Format(Count) + ' | ' + Format(Msg = Collected.Message));
        Observer.Observe('testfield returned end', Format(IdOf(GetLastErrorText()) = IdOf(Collected.Message)) + ' | ' + Shape(GetLastErrorText(true)));
        asserterror CollectAndLeave(Recollected);
        Observer.Observe('collected again leave', Shape(GetLastErrorText()) + ' | ' + Format(IdOf(GetLastErrorText()) = IdOf(Collected.Message)) + ' | ' + Shape(GetLastErrorText(true)));
        Collected.Collectible(false);
        asserterror Error(Collected);
        Observer.Observe('raised again', Shape(GetLastErrorText()));
        Observer.Observe('raised again id = collected id', Format(IdOf(GetLastErrorText()) = IdOf(Recollected.Message)));

        asserterror TestFieldCollect(Build(Kind, true), false, Count, Msg);
        Observer.Observe('testfield', Format(Count) + ' | ' + Shape(Msg));
        Observer.Observe('testfield end', Shape(GetLastErrorText()) + ' | ' + Format(IdOf(GetLastErrorText()) = IdOf(Msg)));
        Observer.Observe('testfield end true', Shape(GetLastErrorText(true)));
        Observer.Observe('testfield end false', Shape(GetLastErrorText(false)));
        asserterror TestFieldCollect(Build(Kind, true), true, Count, Msg);
        Observer.Observe('testfield value', Format(Count) + ' | ' + Shape(Msg));
        Observer.Observe('testfield value end', Shape(GetLastErrorText()) + ' | ' + Format(IdOf(GetLastErrorText()) = IdOf(Msg)));
        Observer.Observe('testfield value end true', Shape(GetLastErrorText(true)));
    end;

    // The text of an Internal ErrorInfo of Kind raised not collectible under asserterror.
    local procedure ObserveRaise(var Observer: Codeunit "Probe Observer"; Kind: Integer)
    begin
        asserterror Error(Build(Kind, false));
        Observer.Observe('raise', Shape(GetLastErrorText()) + ' | ' + GetLastErrorCode());
        Observer.Observe('raise true', Shape(GetLastErrorText(true)));
        Observer.Observe('raise false', Shape(GetLastErrorText(false)));
    end;

    [Test]
    procedure Title_Set_RaisedText()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObserveRaise(Observer, 101);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Verify();
    end;

    [Test]
    procedure ControlName_Set_RaisedText()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObserveRaise(Observer, 102);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Verify();
    end;

    [Test]
    procedure TableId_Set_RaisedText()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObserveRaise(Observer, 103);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Verify();
    end;

    [Test]
    procedure FieldNo_Set_RaisedText()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObserveRaise(Observer, 104);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Verify();
    end;

    [Test]
    procedure PageNo_Set_RaisedText()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObserveRaise(Observer, 105);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Verify();
    end;

    [Test]
    procedure RecordId_Set_RaisedText()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObserveRaise(Observer, 106);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Verify();
    end;

    [Test]
    procedure SystemId_Set_RaisedText()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObserveRaise(Observer, 107);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Verify();
    end;

    [Test]
    procedure CustomDimensions_OneEntry_RaisedText()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObserveRaise(Observer, 108);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Verify();
    end;

    [Test]
    procedure CustomDimensions_Read_RaisedText()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObserveRaise(Observer, 109);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Verify();
    end;

    [Test]
    procedure AddAction_One_RaisedText()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObserveRaise(Observer, 110);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Verify();
    end;

    [Test]
    procedure AddNavigationAction_One_RaisedText()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObserveRaise(Observer, 111);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Verify();
    end;

    [Test]
    procedure SystemMetadata_WithDetailedMessage_RaisedText()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObserveRaise(Observer, 112);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Verify();
    end;

    [Test]
    procedure SystemMetadata_NoMessage_RaisedText()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObserveRaise(Observer, 113);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Verify();
    end;

    [Test]
    procedure SystemMetadata_AndVerbose_RaisedText()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObserveRaise(Observer, 114);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Verify();
    end;

    // No property set (Kind 0): the paths of the *_EveryPath tests on the shape of ErrorInfoInternalText.al.
    [Test]
    procedure DataClassification_ToBeClassified_EveryPath()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 1);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('collected', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('leave true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('leave false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('second', '2 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested inner', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end id = inner id', 'Yes');
        Observer.Expect('nested end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('nested end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again', '1 | Yes');
        Observer.Expect('testfield returned', '1 | Yes');
        Observer.Expect('testfield returned end', 'Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('testfield end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield value end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Verify();
    end;

    [Test]
    procedure DataClassification_EndUserIdentifiable_EveryPath()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 2);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('collected', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('leave true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('leave false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('second', '2 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested inner', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end id = inner id', 'Yes');
        Observer.Expect('nested end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('nested end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again', '1 | Yes');
        Observer.Expect('testfield returned', '1 | Yes');
        Observer.Expect('testfield returned end', 'Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('testfield end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield value end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Verify();
    end;

    [Test]
    procedure DataClassification_AccountData_EveryPath()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 3);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('collected', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('leave true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('leave false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('second', '2 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested inner', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end id = inner id', 'Yes');
        Observer.Expect('nested end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('nested end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again', '1 | Yes');
        Observer.Expect('testfield returned', '1 | Yes');
        Observer.Expect('testfield returned end', 'Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('testfield end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield value end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Verify();
    end;

    [Test]
    procedure DataClassification_EndUserPseudonymous_EveryPath()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 4);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('collected', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('leave true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('leave false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('second', '2 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested inner', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end id = inner id', 'Yes');
        Observer.Expect('nested end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('nested end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again', '1 | Yes');
        Observer.Expect('testfield returned', '1 | Yes');
        Observer.Expect('testfield returned end', 'Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('testfield end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield value end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Verify();
    end;

    [Test]
    procedure DataClassification_OrganizationIdentifiable_EveryPath()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 5);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('collected', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('leave true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('leave false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('second', '2 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested inner', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end id = inner id', 'Yes');
        Observer.Expect('nested end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('nested end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again', '1 | Yes');
        Observer.Expect('testfield returned', '1 | Yes');
        Observer.Expect('testfield returned end', 'Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('testfield end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield value end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Verify();
    end;

    [Test]
    procedure DataClassification_SystemMetadata_EveryPath()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 6);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('collected', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('leave true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('leave false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('second', '2 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested inner', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end id = inner id', 'Yes');
        Observer.Expect('nested end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('nested end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again', '1 | Yes');
        Observer.Expect('testfield returned', '1 | Yes');
        Observer.Expect('testfield returned end', 'Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('testfield end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield value end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Verify();
    end;

    [Test]
    procedure DataClassification_SystemMetadataAssigned_EveryPath()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 7);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('collected', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('leave true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('leave false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('second', '2 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested inner', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end id = inner id', 'Yes');
        Observer.Expect('nested end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('nested end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again', '1 | Yes');
        Observer.Expect('testfield returned', '1 | Yes');
        Observer.Expect('testfield returned end', 'Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('testfield end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield value end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Verify();
    end;

    [Test]
    procedure Verbosity_Critical_EveryPath()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 8);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('collected', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('leave true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('leave false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('second', '2 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested inner', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end id = inner id', 'Yes');
        Observer.Expect('nested end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('nested end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again', '1 | Yes');
        Observer.Expect('testfield returned', '1 | Yes');
        Observer.Expect('testfield returned end', 'Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('testfield end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield value end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Verify();
    end;

    [Test]
    procedure Verbosity_Warning_EveryPath()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 9);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('collected', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('leave true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('leave false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('second', '2 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested inner', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end id = inner id', 'Yes');
        Observer.Expect('nested end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('nested end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again', '1 | Yes');
        Observer.Expect('testfield returned', '1 | Yes');
        Observer.Expect('testfield returned end', 'Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('testfield end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield value end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Verify();
    end;

    [Test]
    procedure Verbosity_Normal_EveryPath()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 10);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('collected', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('leave true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('leave false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('second', '2 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested inner', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end id = inner id', 'Yes');
        Observer.Expect('nested end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('nested end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again', '1 | Yes');
        Observer.Expect('testfield returned', '1 | Yes');
        Observer.Expect('testfield returned end', 'Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('testfield end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield value end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Verify();
    end;

    [Test]
    procedure Verbosity_Verbose_EveryPath()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 11);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('collected', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('leave true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('leave false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('second', '2 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested inner', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end id = inner id', 'Yes');
        Observer.Expect('nested end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('nested end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again', '1 | Yes');
        Observer.Expect('testfield returned', '1 | Yes');
        Observer.Expect('testfield returned end', 'Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('testfield end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield value end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Verify();
    end;

    [Test]
    procedure Verbosity_VerboseAssigned_EveryPath()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 12);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('collected', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('leave true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('leave false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('second', '2 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested inner', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end id = inner id', 'Yes');
        Observer.Expect('nested end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('nested end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again', '1 | Yes');
        Observer.Expect('testfield returned', '1 | Yes');
        Observer.Expect('testfield returned end', 'Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('testfield end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield value end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Verify();
    end;

    [Test]
    procedure NoProperty_Fresh_EveryPath()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 0);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('collected', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('leave true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('leave false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('second', '2 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested inner', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end id = inner id', 'Yes');
        Observer.Expect('nested end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('nested end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again', '1 | Yes');
        Observer.Expect('testfield returned', '1 | Yes');
        Observer.Expect('testfield returned end', 'Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('testfield end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield value end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Verify();
    end;

    [Test]
    procedure DataClassification_SystemMetadataAfterErrorType_EveryPath()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 13);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('collected', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('leave true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('leave false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('second', '2 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested inner', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end id = inner id', 'Yes');
        Observer.Expect('nested end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('nested end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again', '1 | Yes');
        Observer.Expect('testfield returned', '1 | Yes');
        Observer.Expect('testfield returned end', 'Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('testfield end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield value end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Verify();
    end;

    [Test]
    procedure Verbosity_VerboseAfterErrorType_EveryPath()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 14);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('collected', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('leave true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('leave false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('second', '2 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested inner', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end id = inner id', 'Yes');
        Observer.Expect('nested end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('nested end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again', '1 | Yes');
        Observer.Expect('testfield returned', '1 | Yes');
        Observer.Expect('testfield returned end', 'Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('testfield end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield value end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Verify();
    end;

    [Test]
    procedure NoProperty_NoMessage_EveryPath()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 115);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('collected', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('leave true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('leave false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('second', '2 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested inner', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end id = inner id', 'Yes');
        Observer.Expect('nested end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('nested end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again', '1 | Yes');
        Observer.Expect('testfield returned', '1 | Yes');
        Observer.Expect('testfield returned end', 'Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('testfield end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield value end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Verify();
    end;

    [Test]
    procedure NoProperty_DetailedMessage_EveryPath()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 116);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('collected', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('leave true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('leave false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('second', '2 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested inner', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end id = inner id', 'Yes');
        Observer.Expect('nested end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('nested end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again', '1 | Yes');
        Observer.Expect('testfield returned', '1 | Yes');
        Observer.Expect('testfield returned end', 'Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('testfield end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield value end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Verify();
    end;

    [Test]
    procedure DataClassification_ToBeClassifiedAfterErrorType_EveryPath()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 15);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('collected', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('leave true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('leave false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('second', '2 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested inner', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end id = inner id', 'Yes');
        Observer.Expect('nested end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('nested end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again', '1 | Yes');
        Observer.Expect('testfield returned', '1 | Yes');
        Observer.Expect('testfield returned end', 'Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('testfield end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield value end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Verify();
    end;

    [Test]
    procedure DataClassification_EndUserIdentifiableAfterErrorType_EveryPath()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 16);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('collected', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('leave true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('leave false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('second', '2 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested inner', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end id = inner id', 'Yes');
        Observer.Expect('nested end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('nested end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again', '1 | Yes');
        Observer.Expect('testfield returned', '1 | Yes');
        Observer.Expect('testfield returned end', 'Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('testfield end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield value end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Verify();
    end;

    [Test]
    procedure DataClassification_AccountDataAfterErrorType_EveryPath()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 17);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('collected', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('leave true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('leave false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('second', '2 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested inner', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end id = inner id', 'Yes');
        Observer.Expect('nested end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('nested end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again', '1 | Yes');
        Observer.Expect('testfield returned', '1 | Yes');
        Observer.Expect('testfield returned end', 'Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('testfield end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield value end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Verify();
    end;

    [Test]
    procedure DataClassification_EndUserPseudonymousAfterErrorType_EveryPath()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 18);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('collected', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('leave true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('leave false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('second', '2 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested inner', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end id = inner id', 'Yes');
        Observer.Expect('nested end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('nested end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again', '1 | Yes');
        Observer.Expect('testfield returned', '1 | Yes');
        Observer.Expect('testfield returned end', 'Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('testfield end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield value end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Verify();
    end;

    [Test]
    procedure DataClassification_OrganizationIdentifiableAfterErrorType_EveryPath()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 19);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('collected', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('leave true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('leave false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('second', '2 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested inner', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end id = inner id', 'Yes');
        Observer.Expect('nested end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('nested end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again', '1 | Yes');
        Observer.Expect('testfield returned', '1 | Yes');
        Observer.Expect('testfield returned end', 'Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('testfield end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield value end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Verify();
    end;

    [Test]
    procedure Verbosity_CriticalAfterErrorType_EveryPath()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 20);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('collected', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('leave true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('leave false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('second', '2 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested inner', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end id = inner id', 'Yes');
        Observer.Expect('nested end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('nested end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again', '1 | Yes');
        Observer.Expect('testfield returned', '1 | Yes');
        Observer.Expect('testfield returned end', 'Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('testfield end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield value end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Verify();
    end;

    [Test]
    procedure Verbosity_WarningAfterErrorType_EveryPath()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 21);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('collected', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('leave true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('leave false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('second', '2 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested inner', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end id = inner id', 'Yes');
        Observer.Expect('nested end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('nested end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again', '1 | Yes');
        Observer.Expect('testfield returned', '1 | Yes');
        Observer.Expect('testfield returned end', 'Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('testfield end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield value end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Verify();
    end;

    [Test]
    procedure Verbosity_NormalAfterErrorType_EveryPath()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ObservePaths(Observer, 22);
        Observer.Expect('raise', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('raise true', '[no id] This message had personal data removed. The original may still be in transient telemetry. Find it using the transientTelemetryId.');
        Observer.Expect('raise false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('try', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('run', 'No | An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('held', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('collected', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Dialog');
        Observer.Expect('leave true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('leave false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('second', '2 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested inner', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('nested end id = inner id', 'Yes');
        Observer.Expect('nested end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('nested end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected again', '1 | Yes');
        Observer.Expect('testfield returned', '1 | Yes');
        Observer.Expect('testfield returned end', 'Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('collected again leave', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes | [no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('raised again', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('raised again id = collected id', 'No');
        Observer.Expect('testfield', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Expect('testfield end false', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value', '1 | An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('testfield value end', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh | Yes');
        Observer.Expect('testfield value end true', '[no id] Message not shown because the NavBaseException constructor was used without privacy classification');
        Observer.Verify();
    end;

    var
        InnerCount: Integer;
        InnerLastMessage: Text;
        CidLbl: Label 'Correlation ID: ', Locked = true;
}
