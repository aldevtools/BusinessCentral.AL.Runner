// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-error-collection
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); self-contained codeunit 77430 (tests) and table 77431 (a row whose Name stays empty)
// Probe: follow-up of ErrorInfoInternalText.al (al-runner issue 9409), written against local BC on Linux legs that mirror the corpus
// CI. Every literal asserted below is what those legs produced.
// Facts: the text of an Internal ErrorInfo error (Message 'x' or another text) in error collection shapes. In every shape below the id
// has 36 characters, lower case hex with dashes and NO braces (it equals LowerCase(Format(Guid, 0, 4))). A raised text has one
// backslash before 'Correlation ID: ' (length 140), a collected Message has CR LF there (length 141). Code Dialog.
//   - Nested collecting procedures: the inner one sees 1 collected error with the bare id; the outer one goes on after the inner one
//     returns and sees the same single error; the end of the outer one raises the backslash text with the same id.
//   - A collected Client error first, then the Internal one: 2 collected errors, the second has the bare id.
//   - An ErrorInfo that GetCollectedErrors returned (still collectible, type Internal), made non-collectible and raised again: the
//     backslash text with a NEW id; the variable keeps its collected Message.
//   - The same ErrorInfo collected again in a second collecting procedure: its Message stays the same (same id, the label once).
//   - A non-collectible Internal error while the scope holds a collected Client error: the backslash text.
//   - Title, Verbosity, DataClassification, ControlName, TableId, FieldNo, PageNo set to the value a fresh ErrorInfo has (each one
//     alone, and all of them): the same text as without them.
//   - A collected Client error, the list emptied by ClearCollectedErrors or by GetCollectedErrors(true), then the Internal one:
//     1 collected error with the bare id; a procedure that ends there raises the backslash text.
//   - TestField(Name, ErrorInfo) with a collectible Internal ErrorInfo, in a collecting procedure: 1 collected error with the bare id;
//     the end of the procedure raises the backslash text with the same id. With an ErrorInfo that GetCollectedErrors returned in an
//     earlier collecting procedure, TestField collects that Message unchanged (same id) and the end raises it with the backslash.
//   Not measured here: the failure text read in a TestRunner's OnAfterTestRun (a test cannot run a TestRunner codeunit: "You cannot
//   nest the execution of test codeunits", events/platform-triggers/PTestRunnerTriggers.al).
// BC versions: 27.5, 28.5, 29.0

table 77431 "LT EIS Row"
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

codeunit 77430 "LT EIS Internal Scopes"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // The Probe Observer replaces everything after "Correlation ID: " up to the next backslash by x. Shape keeps the text
    // around every id, writes each label as "Correlation ID=" and replaces each hex digit of the id by h (0-9, a-f) or
    // H (A-F). Braces and dashes stay as they are.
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

    // The id after the first label, without braces, in lower case: two ids compare equal whatever their form.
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

    local procedure LabelCount(T: Text): Integer
    var
        N: Integer;
        P: Integer;
    begin
        P := StrPos(T, CidLbl);
        while P > 0 do begin
            N += 1;
            T := CopyStr(T, P + StrLen(CidLbl));
            P := StrPos(T, CidLbl);
        end;
        exit(N);
    end;

    // Shape and length of one text, and whether its first id equals the lower case Format 4 of the Guid it parses as.
    local procedure ObserveId(var Observer: Codeunit "Probe Observer"; Name: Text; T: Text)
    var
        G: Guid;
        Id: Text;
        P: Integer;
    begin
        Observer.Observe(Name + ' shape', Shape(T));
        Observer.Observe(Name + ' len', Format(StrLen(T)));
        P := StrPos(T, CidLbl);
        if P > 0 then
            Id := IdPart(CopyStr(T, P + StrLen(CidLbl)));
        Observer.Observe(Name + ' id = lower format 4', Format(Evaluate(G, Id) and (LowerCase(Format(G, 0, 4)) = Id)));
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

    local procedure CollectibleClient(Msg: Text): ErrorInfo
    var
        EI: ErrorInfo;
    begin
        EI.Message(Msg);
        EI.ErrorType(ErrorType::Client);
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

    // Cells 1 and 2: Outer collects and calls Inner, which collects too. Inner raises EI and reads the list without clearing
    // it; Outer reads the list after Inner returned (if it returns), without clearing it.
    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure Outer(EI: ErrorInfo)
    begin
        Inner(EI);
        OuterReached := true;
        OuterCount := GetCollectedErrors(false).Count();
        if OuterCount > 0 then
            OuterLastMessage := GetCollectedErrors(false).Get(OuterCount).Message;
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

    // Cell 3: a Client error and then the Internal one, both collectible, in one collecting procedure.
    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure CollectTwo(ClientEI: ErrorInfo; EI: ErrorInfo; var Count: Integer; var First: Text; var Second: Text)
    var
        Errors: List of [ErrorInfo];
    begin
        Error(ClientEI);
        Error(EI);
        Errors := GetCollectedErrors(true);
        Count := Errors.Count();
        if Count > 0 then
            First := Errors.Get(1).Message;
        if Count > 1 then
            Second := Errors.Get(2).Message;
    end;

    // Cell 6: a collected Client error, then a non-collectible Internal one.
    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure CollectThenRaise(ClientEI: ErrorInfo; EI: ErrorInfo)
    begin
        Error(ClientEI);
        Error(EI);
    end;

    // Cell 9: a collected Client error, the list emptied (Mode 1: ClearCollectedErrors, Mode 2: GetCollectedErrors(true)),
    // then the Internal one. With Read the list is read (and cleared) at the end, otherwise the procedure ends holding it.
    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure EmptyThenCollect(ClientEI: ErrorInfo; EI: ErrorInfo; Mode: Integer; Read: Boolean; var Count: Integer; var First: Text)
    var
        Errors: List of [ErrorInfo];
    begin
        Error(ClientEI);
        if Mode = 1 then
            ClearCollectedErrors()
        else
            Errors := GetCollectedErrors(true);
        Error(EI);
        if not Read then
            exit;
        Errors := GetCollectedErrors(true);
        Count := Errors.Count();
        if Count > 0 then
            First := Errors.Get(1).Message;
    end;

    // Cells 10 and 11: TestField(Name, EI) on a row whose Name is empty, in a collecting procedure that reads the list
    // without clearing it, so the procedure ends holding what TestField collected.
    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure TestFieldCollect(EI: ErrorInfo; var Count: Integer; var First: Text)
    var
        Row: Record "LT EIS Row";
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

    local procedure ResetNested()
    begin
        InnerCount := -1;
        InnerLastMessage := '';
        OuterReached := false;
        OuterCount := -1;
        OuterLastMessage := '';
    end;

    // Cells 1 and 2: nested collecting procedures. What Inner sees, whether Outer goes on after Inner and what it sees,
    // and the text at the end of Outer.
    [Test]
    procedure Nested_CollectedMessage_AndOuterEndText()
    var
        Observer: Codeunit "Probe Observer";
    begin
        ResetNested();
        asserterror Outer(CollectibleInternal('nested internal'));
        Observer.Observe('inner count', Format(InnerCount));
        ObserveId(Observer, 'inner message', InnerLastMessage);
        Observer.Observe('outer reached', Format(OuterReached));
        Observer.Observe('outer count', Format(OuterCount));
        Observer.Observe('outer message = inner message', Format(OuterLastMessage = InnerLastMessage));
        ObserveId(Observer, 'text', GetLastErrorText());
        Observer.Observe('text id = inner id', Format(IdOf(GetLastErrorText()) = IdOf(InnerLastMessage)));
        Observer.Observe('code', GetLastErrorCode());
        Observer.Expect('inner count', '1');
        Observer.Expect('inner message shape', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('inner message len', '141');
        Observer.Expect('inner message id = lower format 4', 'Yes');
        Observer.Expect('outer reached', 'Yes');
        Observer.Expect('outer count', '1');
        Observer.Expect('outer message = inner message', 'Yes');
        Observer.Expect('text shape', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('text len', '140');
        Observer.Expect('text id = lower format 4', 'Yes');
        Observer.Expect('text id = inner id', 'Yes');
        Observer.Expect('code', 'Dialog');
        Observer.Verify();
    end;

    // Cell 3: the second collected error of one scope is the Internal one.
    [Test]
    procedure SecondCollected_InternalMessage()
    var
        Observer: Codeunit "Probe Observer";
        Count: Integer;
        First: Text;
        Second: Text;
    begin
        CollectTwo(CollectibleClient('client first'), CollectibleInternal('internal second'), Count, First, Second);
        Observer.Observe('count', Format(Count));
        Observer.Observe('first', First);
        ObserveId(Observer, 'second', Second);
        Observer.Expect('count', '2');
        Observer.Expect('first', 'client first');
        Observer.Expect('second shape', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('second len', '141');
        Observer.Expect('second id = lower format 4', 'Yes');
        Observer.Verify();
    end;

    // Cell 4: an ErrorInfo that GetCollectedErrors returned, made non-collectible and raised again.
    [Test]
    procedure Collected_RaisedAgain_NotCollectible_Text()
    var
        Observer: Codeunit "Probe Observer";
        Collected: ErrorInfo;
        Count: Integer;
        CollectedMessage: Text;
    begin
        CollectOne(CollectibleInternal('collect then raise'), Collected, Count);
        CollectedMessage := Collected.Message;
        Collected.Collectible(false);
        asserterror Error(Collected);
        Observer.Observe('count', Format(Count));
        ObserveId(Observer, 'collected message', CollectedMessage);
        ObserveId(Observer, 'text', GetLastErrorText());
        Observer.Observe('text id = collected id', Format(IdOf(GetLastErrorText()) = IdOf(CollectedMessage)));
        Observer.Observe('code', GetLastErrorCode());
        Observer.Observe('message after raise = collected message', Format(Collected.Message = CollectedMessage));
        Observer.Expect('count', '1');
        Observer.Expect('collected message shape', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected message len', '141');
        Observer.Expect('collected message id = lower format 4', 'Yes');
        Observer.Expect('text shape', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('text len', '140');
        Observer.Expect('text id = lower format 4', 'Yes');
        Observer.Expect('text id = collected id', 'No');
        Observer.Expect('code', 'Dialog');
        Observer.Expect('message after raise = collected message', 'Yes');
        Observer.Verify();
    end;

    // Cell 5: an ErrorInfo that GetCollectedErrors returned, still collectible, collected again in a second scope.
    [Test]
    procedure Collected_CollectedAgain_Message()
    var
        Observer: Codeunit "Probe Observer";
        Collected: ErrorInfo;
        Again: ErrorInfo;
        Count: Integer;
        AgainCount: Integer;
    begin
        CollectOne(CollectibleInternal('collect twice'), Collected, Count);
        Observer.Observe('returned collectible', Format(Collected.Collectible));
        Observer.Observe('returned type', Format(Collected.ErrorType));
        CollectOne(Collected, Again, AgainCount);
        Observer.Observe('second count', Format(AgainCount));
        ObserveId(Observer, 'first message', Collected.Message);
        ObserveId(Observer, 'second message', Again.Message);
        Observer.Observe('second id = first id', Format(IdOf(Again.Message) = IdOf(Collected.Message)));
        Observer.Observe('second label count', Format(LabelCount(Again.Message)));
        Observer.Expect('returned collectible', 'Yes');
        Observer.Expect('returned type', 'Internal');
        Observer.Expect('second count', '1');
        Observer.Expect('first message shape', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('first message len', '141');
        Observer.Expect('first message id = lower format 4', 'Yes');
        Observer.Expect('second message shape', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('second message len', '141');
        Observer.Expect('second message id = lower format 4', 'Yes');
        Observer.Expect('second id = first id', 'Yes');
        Observer.Expect('second label count', '1');
        Observer.Verify();
    end;

    // Cell 6: a non-collectible Internal error while the collecting scope holds a collected Client error.
    [Test]
    procedure NotCollectible_AfterCollected_Text()
    var
        Observer: Codeunit "Probe Observer";
    begin
        asserterror CollectThenRaise(CollectibleClient('client held'), Internal('internal not collectible'));
        ObserveId(Observer, 'text', GetLastErrorText());
        Observer.Observe('code', GetLastErrorCode());
        Observer.Expect('text shape', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('text len', '140');
        Observer.Expect('text id = lower format 4', 'Yes');
        Observer.Expect('code', 'Dialog');
        Observer.Verify();
    end;

    // Cell 7: each property set to the value a fresh ErrorInfo has, one at a time.
    [Test]
    procedure DefaultProperties_OneByOne_TextA()
    var
        Observer: Codeunit "Probe Observer";
        EI: ErrorInfo;
    begin
        EI := Internal('x');
        EI.Title := '';
        asserterror Error(EI);
        ObserveId(Observer, 'title', GetLastErrorText());
        EI := Internal('x');
        EI.Verbosity := Verbosity::Error;
        asserterror Error(EI);
        ObserveId(Observer, 'verbosity', GetLastErrorText());
        EI := Internal('x');
        EI.DataClassification := DataClassification::CustomerContent;
        asserterror Error(EI);
        ObserveId(Observer, 'data classification', GetLastErrorText());
        EI := Internal('x');
        EI.ControlName := '';
        asserterror Error(EI);
        ObserveId(Observer, 'control name', GetLastErrorText());
        Observer.Expect('title shape', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('title len', '140');
        Observer.Expect('title id = lower format 4', 'Yes');
        Observer.Expect('verbosity shape', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('verbosity len', '140');
        Observer.Expect('verbosity id = lower format 4', 'Yes');
        Observer.Expect('data classification shape', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('data classification len', '140');
        Observer.Expect('data classification id = lower format 4', 'Yes');
        Observer.Expect('control name shape', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('control name len', '140');
        Observer.Expect('control name id = lower format 4', 'Yes');
        Observer.Verify();
    end;

    [Test]
    procedure DefaultProperties_OneByOne_TextB()
    var
        Observer: Codeunit "Probe Observer";
        EI: ErrorInfo;
    begin
        EI := Internal('x');
        EI.TableId := 0;
        asserterror Error(EI);
        ObserveId(Observer, 'table id', GetLastErrorText());
        EI := Internal('x');
        EI.FieldNo := 0;
        asserterror Error(EI);
        ObserveId(Observer, 'field no', GetLastErrorText());
        EI := Internal('x');
        EI.PageNo := 0;
        asserterror Error(EI);
        ObserveId(Observer, 'page no', GetLastErrorText());
        Observer.Expect('table id shape', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('table id len', '140');
        Observer.Expect('table id id = lower format 4', 'Yes');
        Observer.Expect('field no shape', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('field no len', '140');
        Observer.Expect('field no id = lower format 4', 'Yes');
        Observer.Expect('page no shape', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('page no len', '140');
        Observer.Expect('page no id = lower format 4', 'Yes');
        Observer.Verify();
    end;

    // Cell 7: all of them on one ErrorInfo.
    [Test]
    procedure DefaultProperties_All_Text()
    var
        Observer: Codeunit "Probe Observer";
        EI: ErrorInfo;
    begin
        EI := Internal('x');
        EI.Title := '';
        EI.Verbosity := Verbosity::Error;
        EI.DataClassification := DataClassification::CustomerContent;
        EI.ControlName := '';
        EI.TableId := 0;
        EI.FieldNo := 0;
        EI.PageNo := 0;
        asserterror Error(EI);
        ObserveId(Observer, 'text', GetLastErrorText());
        Observer.Observe('code', GetLastErrorCode());
        Observer.Expect('text shape', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('text len', '140');
        Observer.Expect('text id = lower format 4', 'Yes');
        Observer.Expect('code', 'Dialog');
        Observer.Verify();
    end;

    // Cell 9: collect, empty the list with ClearCollectedErrors, collect again; read the list.
    [Test]
    procedure ClearThenCollect_Message()
    var
        Observer: Codeunit "Probe Observer";
        Count: Integer;
        First: Text;
    begin
        EmptyThenCollect(CollectibleClient('client cleared'), CollectibleInternal('internal after clear'), 1, true, Count, First);
        Observer.Observe('count', Format(Count));
        ObserveId(Observer, 'message', First);
        Observer.Expect('count', '1');
        Observer.Expect('message shape', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('message len', '141');
        Observer.Expect('message id = lower format 4', 'Yes');
        Observer.Verify();
    end;

    // Cell 9: the same with GetCollectedErrors(true) as the way to empty the list.
    [Test]
    procedure TakeThenCollect_Message()
    var
        Observer: Codeunit "Probe Observer";
        Count: Integer;
        First: Text;
    begin
        EmptyThenCollect(CollectibleClient('client taken'), CollectibleInternal('internal after take'), 2, true, Count, First);
        Observer.Observe('count', Format(Count));
        ObserveId(Observer, 'message', First);
        Observer.Expect('count', '1');
        Observer.Expect('message shape', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('message len', '141');
        Observer.Expect('message id = lower format 4', 'Yes');
        Observer.Verify();
    end;

    // Cell 9: both forms, the procedure ends holding the Internal error: the text at its end.
    [Test]
    procedure EmptyThenCollect_EndText()
    var
        Observer: Codeunit "Probe Observer";
        Count: Integer;
        First: Text;
    begin
        asserterror EmptyThenCollect(CollectibleClient('client cleared'), CollectibleInternal('internal after clear'), 1, false, Count, First);
        ObserveId(Observer, 'clear text', GetLastErrorText());
        Observer.Observe('clear code', GetLastErrorCode());
        ClearLastError();
        asserterror EmptyThenCollect(CollectibleClient('client taken'), CollectibleInternal('internal after take'), 2, false, Count, First);
        ObserveId(Observer, 'take text', GetLastErrorText());
        Observer.Observe('take code', GetLastErrorCode());
        Observer.Expect('clear text shape', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('clear text len', '140');
        Observer.Expect('clear text id = lower format 4', 'Yes');
        Observer.Expect('clear code', 'Dialog');
        Observer.Expect('take text shape', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('take text len', '140');
        Observer.Expect('take text id = lower format 4', 'Yes');
        Observer.Expect('take code', 'Dialog');
        Observer.Verify();
    end;

    // Cell 10: TestField with a collectible Internal ErrorInfo whose Message is fresh: what is collected, and the text at
    // the end of the collecting procedure.
    [Test]
    procedure TestField_FreshMessage_CollectedAndEndText()
    var
        Observer: Codeunit "Probe Observer";
        Count: Integer;
        First: Text;
    begin
        Count := -1;
        asserterror TestFieldCollect(CollectibleInternal('x'), Count, First);
        Observer.Observe('count', Format(Count));
        ObserveId(Observer, 'collected', First);
        ObserveId(Observer, 'text', GetLastErrorText());
        Observer.Observe('text id = collected id', Format(IdOf(GetLastErrorText()) = IdOf(First)));
        Observer.Observe('code', GetLastErrorCode());
        Observer.Expect('count', '1');
        Observer.Expect('collected shape', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected len', '141');
        Observer.Expect('collected id = lower format 4', 'Yes');
        Observer.Expect('text shape', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('text len', '140');
        Observer.Expect('text id = lower format 4', 'Yes');
        Observer.Expect('text id = collected id', 'Yes');
        Observer.Expect('code', 'Dialog');
        Observer.Verify();
    end;

    // Cell 11: TestField with the ErrorInfo that GetCollectedErrors returned in a first collecting procedure.
    [Test]
    procedure TestField_ReturnedErrorInfo_CollectedAndEndText()
    var
        Observer: Codeunit "Probe Observer";
        Collected: ErrorInfo;
        FirstCount: Integer;
        Count: Integer;
        First: Text;
    begin
        CollectOne(CollectibleInternal('x'), Collected, FirstCount);
        Count := -1;
        asserterror TestFieldCollect(Collected, Count, First);
        Observer.Observe('first count', Format(FirstCount));
        ObserveId(Observer, 'returned message', Collected.Message);
        Observer.Observe('count', Format(Count));
        ObserveId(Observer, 'collected', First);
        Observer.Observe('collected id = returned id', Format(IdOf(First) = IdOf(Collected.Message)));
        ObserveId(Observer, 'text', GetLastErrorText());
        Observer.Observe('text id = returned id', Format(IdOf(GetLastErrorText()) = IdOf(Collected.Message)));
        Observer.Observe('code', GetLastErrorCode());
        Observer.Expect('first count', '1');
        Observer.Expect('returned message shape', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('returned message len', '141');
        Observer.Expect('returned message id = lower format 4', 'Yes');
        Observer.Expect('count', '1');
        Observer.Expect('collected shape', 'An error has occurred. If the error persists, please contact your system administrator.\r\nCorrelation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('collected len', '141');
        Observer.Expect('collected id = lower format 4', 'Yes');
        Observer.Expect('collected id = returned id', 'Yes');
        Observer.Expect('text shape', 'An error has occurred. If the error persists, please contact your system administrator.\Correlation ID=hhhhhhhh-hhhh-hhhh-hhhh-hhhhhhhhhhhh');
        Observer.Expect('text len', '140');
        Observer.Expect('text id = lower format 4', 'Yes');
        Observer.Expect('text id = returned id', 'Yes');
        Observer.Expect('code', 'Dialog');
        Observer.Verify();
    end;

    var
        CidLbl: Label 'Correlation ID: ', Locked = true;
        InnerCount: Integer;
        InnerLastMessage: Text;
        OuterReached: Boolean;
        OuterCount: Integer;
        OuterLastMessage: Text;
}
