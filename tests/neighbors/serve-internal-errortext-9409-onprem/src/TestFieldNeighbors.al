// TestField with a collectible Internal ErrorInfo in a collecting scope (al-runner issue 9409). The probe (corpus PR 1674,
// copies ErrorInfoInternalTextScopes.al and GetLastErrorObjectInternal.al) measured a fresh ErrorInfo with a Message and one
// GetCollectedErrors returned, Message unchanged, in one collecting scope that holds no error: the collected Message is the
// generic text with a bare id. Each test below changes one of those facts; TestField then collects the ErrorInfo's own
// Message (main's answer), and the object Message at the scope end is the raised text. GetLastErrorObject has scope
// OnPrem, so these tests live in this app.
dotnet
{
    assembly("mscorlib")
    {
        type("System.Exception"; NbEitTfExc) { }
    }
}

table 77421 "NB EIT TestField Row"
{
    DataClassification = SystemMetadata;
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

codeunit 77421 "NB EIT TestField"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure CollectTestField(EI: ErrorInfo)
    var
        Row: Record "NB EIT TestField Row";
    begin
        Row.TestField(Name, EI);
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure CollectOne(EI: ErrorInfo; var Collected: ErrorInfo)
    var
        Errors: List of [ErrorInfo];
    begin
        Error(EI);
        Errors := GetCollectedErrors(true);
        Errors.Get(1, Collected);
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure CollectTestFieldNested(EI: ErrorInfo)
    begin
        CollectTestField(EI);
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure CollectTestFieldHolding(EI: ErrorInfo; var CollectedMessage: Text)
    var
        Row: Record "NB EIT TestField Row";
        Client: ErrorInfo;
        Errors: List of [ErrorInfo];
        Collected: ErrorInfo;
    begin
        Client.Message('client');
        Client.Collectible(true);
        Error(Client);
        Row.TestField(Name, EI);
        Errors := GetCollectedErrors(true);
        Errors.Get(2, Collected);
        CollectedMessage := Collected.Message;
    end;

    local procedure Internal(Msg: Text): ErrorInfo
    var
        EI: ErrorInfo;
    begin
        EI.Message(Msg);
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(true);
        exit(EI);
    end;

    local procedure CheckOwnMessage(Expected: Text)
    var
        Exc: DotNet NbEitTfExc;
    begin
        if GetLastErrorText() <> Expected then
            Error('text [%1], expected [%2]', GetLastErrorText(), Expected);
        Exc := GetLastErrorObject();
        if Exc.Message <> Expected then
            Error('object Message [%1], expected [%2]', Exc.Message, Expected);
    end;

    // No Message: TestField collects its own text (main's answer, assumption testfield-errorinfo-empty-message-collected).
    [Test]
    procedure EmptyMessage_NoId()
    begin
        asserterror CollectTestField(Internal(''));
        if StrPos(GetLastErrorText(), 'Correlation ID') <> 0 then
            Error('text [%1]', GetLastErrorText());
    end;

    // Two nested collecting scopes: not measured, the ErrorInfo's own Message.
    [Test]
    procedure Nested_OwnMessage()
    begin
        asserterror CollectTestFieldNested(Internal('x'));
        CheckOwnMessage('x');
    end;

    // The scope holds a Client error: not measured, the ErrorInfo's own Message.
    [Test]
    procedure ScopeHolds_OwnMessage()
    var
        CollectedMessage: Text;
    begin
        CollectTestFieldHolding(Internal('x'), CollectedMessage);
        if CollectedMessage <> 'x' then
            Error('collected [%1]', CollectedMessage);
    end;

    // A Title: not measured, the ErrorInfo's own Message.
    [Test]
    procedure Title_OwnMessage()
    var
        EI: ErrorInfo;
    begin
        EI := Internal('x');
        EI.Title('a title');
        asserterror CollectTestField(EI);
        CheckOwnMessage('x');
    end;

    // An ErrorInfo GetCollectedErrors returned, its Message changed by the test: not measured, that Message.
    [Test]
    procedure ReturnedMessageSet_OwnMessage()
    var
        Collected: ErrorInfo;
    begin
        CollectOne(Internal('x'), Collected);
        Collected.Message('y');
        asserterror CollectTestField(Collected);
        CheckOwnMessage('y');
    end;
}
