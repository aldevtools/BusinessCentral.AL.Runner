// The shapes next to a refused status code of a mocked response (al-runner issue 11355).
codeunit 50100 "HSC Lib"
{
    [TryFunction]
    procedure TrySet(var Response: TestHttpResponseMessage; Status: Integer)
    begin
        Response.HttpStatusCode := Status;
    end;

    // 'ok' and the status read back, or the text and the code of the error.
    procedure Outcome(Status: Integer): Text
    var
        Response: TestHttpResponseMessage;
    begin
        ClearLastError();
        if TrySet(Response, Status) then
            exit('ok ' + Format(Response.HttpStatusCode));
        exit(GetLastErrorText() + '|' + GetLastErrorCode());
    end;

    procedure NotValid(Status: Integer): Text
    begin
        exit('The value ''' + Format(Status, 0, 9) + ''' is not a valid HTTP status code.|InvalidValue');
    end;

    procedure Redirect(Status: Integer): Text
    begin
        exit('The value ''' + Format(Status, 0, 9) + ''' is outside the allowed range for mocked HTTP status codes. Redirect (3**) status codes are not permitted.|InvalidValue');
    end;

    procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('expected [%1] but was [%2]', Want, Got);
    end;
}

codeunit 50101 "HSC Kept"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "HSC Lib";

    // Every code BC accepts stays accepted, without a mark.
    [Test]
    procedure EveryAcceptedCode()
    var
        Codes: List of [Integer];
        Status: Integer;
    begin
        Codes.AddRange(100, 101, 102, 103, 200, 201, 202, 203, 204, 205, 206, 207, 208, 226);
        Codes.AddRange(400, 401, 402, 403, 404, 405, 406, 407, 408, 409, 410, 411, 412, 413, 414, 415, 416, 417, 421, 422, 423, 424, 426, 428, 429, 431, 451);
        Codes.AddRange(500, 501, 502, 503, 504, 505, 506, 507, 508, 510, 511);
        if Codes.Count() <> 52 then
            Error('%1 codes', Codes.Count());
        foreach Status in Codes do
            Lib.Check(Lib.Outcome(Status), 'ok ' + Format(Status));
    end;

    // The codes the corpus pinned before stay clean passes.
    [Test]
    procedure PinnedNotValidCodes()
    var
        Codes: List of [Integer];
        Status: Integer;
    begin
        Codes.AddRange(299, 418, 599, 0, 999, 1000, -1);
        foreach Status in Codes do
            Lib.Check(Lib.Outcome(Status), Lib.NotValid(Status));
    end;

    // A Variant that holds an Integer is one already.
    [Test]
    procedure Variant418()
    var
        Response: TestHttpResponseMessage;
        Value: Variant;
    begin
        Value := 418;
        asserterror Response.HttpStatusCode := Value;
        Lib.Check(GetLastErrorText() + '|' + GetLastErrorCode(), Lib.NotValid(418));
    end;

    // Not changed: a status without a reason phrase keeps main's phrase (BC gives the phrase of the code).
    [Test]
    procedure ReasonPhraseAfterStatusOnly()
    var
        Response: TestHttpResponseMessage;
    begin
        Response.HttpStatusCode := 404;
        Lib.Check(Response.ReasonPhrase, 'Not Found');
    end;
}

codeunit 50102 "HSC Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "HSC Lib";
        NextStatus: Integer;

    // The issue.
    [Test]
    procedure Code399()
    begin
        Lib.Check(Lib.Outcome(399), Lib.Redirect(399));
    end;

    [Test]
    procedure EveryOtherRedirectCode()
    var
        Status: Integer;
    begin
        for Status := 300 to 399 do
            if not (Status in [301, 302, 304]) then
                Lib.Check(Lib.Outcome(Status), Lib.Redirect(Status));
    end;

    [Test]
    procedure CodesBesideTheAcceptedOnes()
    var
        Codes: List of [Integer];
        Status: Integer;
    begin
        Codes.AddRange(104, 199, 209, 225, 227, 419, 420, 425, 427, 430, 432, 450, 452, 499, 509, 512, 998);
        foreach Status in Codes do
            Lib.Check(Lib.Outcome(Status), Lib.NotValid(Status));
    end;

    [Test]
    procedure EndsOfTheScannedRange()
    var
        Codes: List of [Integer];
        Status: Integer;
    begin
        Codes.AddRange(-1000, -2, 1001, 5000);
        foreach Status in Codes do
            Lib.Check(Lib.Outcome(Status), Lib.NotValid(Status));
    end;

    [Test]
    procedure EndsOfInteger()
    begin
        Lib.Check(Lib.Outcome(-2147483647 - 1), Lib.NotValid(-2147483647 - 1));
        Lib.Check(Lib.Outcome(2147483647), Lib.NotValid(2147483647));
        Lib.Check(Lib.Outcome(65736), Lib.NotValid(65736));
    end;

    [Test]
    procedure RefusedCodeKeepsStatusAndReason()
    var
        Response: TestHttpResponseMessage;
    begin
        Response.HttpStatusCode := 404;
        Response.ReasonPhrase := 'Mine';
        if Lib.TrySet(Response, 399) then
            Error('399 accepted');
        Lib.Check(Format(Response.HttpStatusCode) + Response.ReasonPhrase, '404Mine');
    end;

    [Test]
    procedure CallForm()
    var
        Response: TestHttpResponseMessage;
        Status: Integer;
    begin
        Status := 399;
        asserterror Response.HttpStatusCode(Status);
        Lib.Check(GetLastErrorText() + '|' + GetLastErrorCode(), Lib.Redirect(399));
    end;

    [Test]
    procedure ArrayElement()
    var
        Responses: array[2] of TestHttpResponseMessage;
        Status: Integer;
    begin
        Status := 399;
        asserterror Responses[2].HttpStatusCode := Status;
        Lib.Check(GetLastErrorText() + '|' + GetLastErrorCode(), Lib.Redirect(399));
    end;

    [Test]
    procedure VariantValue()
    var
        Response: TestHttpResponseMessage;
        Value: Variant;
    begin
        Value := 399;
        asserterror Response.HttpStatusCode := Value;
        Lib.Check(GetLastErrorText() + '|' + GetLastErrorCode(), Lib.Redirect(399));
    end;

    [HttpClientHandler]
    procedure StatusHandler(Request: TestHttpRequestMessage; var Response: TestHttpResponseMessage): Boolean
    begin
        Response.HttpStatusCode := NextStatus;
        exit(false);
    end;

    [TryFunction]
    local procedure TryGet()
    var
        Client: HttpClient;
        Response: HttpResponseMessage;
    begin
        Client.Get('https://example.invalid/s', Response);
    end;

    [Test]
    [HandlerFunctions('StatusHandler')]
    procedure InsideAHandler()
    begin
        NextStatus := 399;
        if TryGet() then
            Error('399 accepted');
        Lib.Check(GetLastErrorText() + '|' + GetLastErrorCode(), Lib.Redirect(399));
        NextStatus := 512;
        if TryGet() then
            Error('512 accepted');
        Lib.Check(GetLastErrorText() + '|' + GetLastErrorCode(), Lib.NotValid(512));
    end;
}

// Main refuses to read these texts: a codeunit of its own, since a refused test marks the later ones.
codeunit 50103 "HSC Text"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "HSC Lib";

    [Test]
    procedure PinnedCode99()
    begin
        Lib.Check(Lib.Outcome(99), Lib.NotValid(99));
    end;

    [Test]
    procedure PinnedCode600()
    begin
        Lib.Check(Lib.Outcome(600), Lib.NotValid(600));
    end;

    [Test]
    procedure PinnedTextOf301()
    begin
        Lib.Check(Lib.Outcome(301), Lib.Redirect(301));
    end;

    [Test]
    procedure PinnedTextOf304()
    begin
        Lib.Check(Lib.Outcome(304), Lib.Redirect(304));
    end;

    [Test]
    procedure TextOf302()
    begin
        Lib.Check(Lib.Outcome(302), Lib.Redirect(302));
    end;
}

// The texts in another session language. BC translates them; the code stays.
codeunit 50104 "HSC Language"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "HSC Lib";

    local procedure OutcomeIn(Language: Integer; Status: Integer) Got: Text
    var
        Before: Integer;
    begin
        Before := GlobalLanguage();
        GlobalLanguage(Language);
        Got := Lib.Outcome(Status);
        GlobalLanguage(Before);
    end;

    [Test]
    procedure EnglishUnitedKingdom()
    begin
        Lib.Check(OutcomeIn(2057, 399), Lib.Redirect(399));
        Lib.Check(OutcomeIn(2057, 425), Lib.NotValid(425));
    end;

    [Test]
    procedure German()
    begin
        Lib.Check(OutcomeIn(1031, 425), 'Der Wert „425“ ist kein zulässiger HTTP-Statuscode.|InvalidValue');
    end;

    // Main gave the English text for a code it already refused.
    [Test]
    procedure GermanOfAPinnedCode()
    begin
        Lib.Check(OutcomeIn(1031, 418), 'Der Wert „418“ ist kein zulässiger HTTP-Statuscode.|InvalidValue');
    end;

    [Test]
    procedure Danish()
    begin
        Lib.Check(OutcomeIn(1030, 425), 'Værdien "425" er ikke en gyldig HTTP-statuskode.|InvalidValue');
    end;

    [Test]
    procedure FrenchCodeOnly()
    var
        Response: TestHttpResponseMessage;
        Before: Integer;
        Set: Boolean;
    begin
        Before := GlobalLanguage();
        GlobalLanguage(1036);
        Set := Lib.TrySet(Response, 399);
        GlobalLanguage(Before);
        Lib.Check(Format(Set) + GetLastErrorCode(), 'NoInvalidValue');
    end;
}

// A text in the report's language would be wrong: BC takes the session language.
report 50107 "HSC Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    var
        Status: Integer;

    trigger OnPreReport()
    var
        Lib: Codeunit "HSC Lib";
    begin
        CurrReport.Language := 1031;
        // The error carries the outcome to the caller.
        Error('%1', Lib.Outcome(Status));
    end;

    procedure SetStatus(NewStatus: Integer)
    begin
        Status := NewStatus;
    end;
}

codeunit 50108 "HSC Report Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "HSC Lib";

    local procedure OutcomeInAGermanReport(Status: Integer): Text
    var
        Rep: Report "HSC Report";
    begin
        Rep.SetStatus(Status);
        asserterror Rep.Run();
        exit(GetLastErrorText());
    end;

    [Test]
    procedure NewCodeInAGermanReport()
    begin
        Lib.Check(OutcomeInAGermanReport(399), Lib.Redirect(399));
    end;

    // The same text as on main, without a mark.
    [Test]
    procedure PinnedCodeInAGermanReport()
    begin
        Lib.Check(OutcomeInAGermanReport(418), Lib.NotValid(418));
    end;
}

// What main read cleanly stays clean: the code of 301, 302 and 304, and the English text under another English id.
codeunit 50109 "HSC Clean Reads"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "HSC Lib";

    [Test]
    procedure CodeOfPinnedRedirects()
    var
        Response: TestHttpResponseMessage;
        Codes: List of [Integer];
        Status: Integer;
    begin
        Codes.AddRange(301, 302, 304);
        foreach Status in Codes do begin
            ClearLastError();
            if Lib.TrySet(Response, Status) then
                Error('%1 accepted', Status);
            Lib.Check(GetLastErrorCode(), 'InvalidValue');
        end;
    end;

    [Test]
    procedure PinnedCodeUnderEnglishUnitedKingdom()
    var
        Before: Integer;
        Got: Text;
    begin
        Before := GlobalLanguage();
        GlobalLanguage(2057);
        Got := Lib.Outcome(418);
        GlobalLanguage(Before);
        Lib.Check(Got, Lib.NotValid(418));
    end;
}

// Which text each kind of language id gets: a translation, or the English one under an id without a translation.
codeunit 50105 "HSC Language Text"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "HSC Lib";

    local procedure OutcomeIn(Language: Integer; Status: Integer) Got: Text
    var
        Before: Integer;
    begin
        Before := GlobalLanguage();
        GlobalLanguage(Language);
        Got := Lib.Outcome(Status);
        GlobalLanguage(Before);
    end;

    // The same text as on main, without a mark.
    [Test]
    procedure PinnedCodeUnderIdsWithoutATranslation()
    var
        Languages: List of [Integer];
        Language: Integer;
    begin
        Languages.AddRange(3081, 4105, 5129, 6153, 7177, 1025, 2068, 18441);
        foreach Language in Languages do
            Lib.Check(OutcomeIn(Language, 418), Lib.NotValid(418));
    end;

    [Test]
    procedure NewCodeUnderEnglishNewZealand()
    begin
        Lib.Check(OutcomeIn(5129, 399), Lib.Redirect(399));
    end;

    [Test]
    procedure FrenchTextOfAPinnedCode()
    begin
        Lib.Check(OutcomeIn(1036, 418), 'La valeur « 418 » n’est pas un code statut HTTP valide.|InvalidValue');
    end;

    [Test]
    procedure FrenchBelgiumRedirect()
    begin
        Lib.Check(OutcomeIn(2060, 399), 'La valeur « 399 » est en dehors de la plage autorisée pour les codes de statut HTTP simulés. Les codes de statut de redirection (3**) ne sont pas autorisés.|InvalidValue');
    end;

    local procedure SetLanguage(Language: Integer)
    begin
        GlobalLanguage(Language);
    end;

    // After the call that set the language has returned, BC writes the text in the old one: main's answer, without a mark.
    [Test]
    procedure PinnedCodeAfterAProcedureSetGerman()
    var
        Before: Integer;
        Got: Text;
    begin
        Before := GlobalLanguage();
        SetLanguage(1031);
        Got := Format(GlobalLanguage(), 0, 9) + Lib.Outcome(418);
        GlobalLanguage(Before);
        Lib.Check(Got, '1031' + Lib.NotValid(418));
    end;

    [Test]
    procedure PinnedCodeAfterAnAssertErrorBlockSetGerman()
    var
        Before: Integer;
        Got: Text;
    begin
        Before := GlobalLanguage();
        asserterror
        begin
            GlobalLanguage(1031);
            Error('x');
        end;
        Got := Format(GlobalLanguage(), 0, 9) + Lib.Outcome(418);
        GlobalLanguage(Before);
        Lib.Check(Got, '1031' + Lib.NotValid(418));
    end;

    [Test]
    procedure PinnedCodeInGermanAfterAProcedureSetEnglish()
    var
        Before: Integer;
        Got: Text;
    begin
        Before := GlobalLanguage();
        GlobalLanguage(1031);
        SetLanguage(1033);
        Got := Lib.Outcome(418);
        GlobalLanguage(Before);
        Lib.Check(Got, 'Der Wert „418“ ist kein zulässiger HTTP-Statuscode.|InvalidValue');
    end;

    [Test]
    procedure SpanishTextOfAPinnedCode()
    begin
        Lib.Check(OutcomeIn(1034, 418), 'El valor "418" no es válido para el código de estado HTTP.|InvalidValue');
    end;
}

codeunit 50106 "HSC Value Types"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "HSC Lib";

    // The value types that BC turns into an Integer, with a code main already refuses.
    [Test]
    procedure BigInteger418()
    var
        Response: TestHttpResponseMessage;
        Value: BigInteger;
    begin
        Value := 418;
        asserterror Response.HttpStatusCode := Value;
        Lib.Check(GetLastErrorText() + '|' + GetLastErrorCode(), Lib.NotValid(418));
    end;

    [Test]
    procedure Decimal418()
    var
        Response: TestHttpResponseMessage;
        Value: Decimal;
    begin
        Value := 418;
        asserterror Response.HttpStatusCode := Value;
        Lib.Check(GetLastErrorText() + '|' + GetLastErrorCode(), Lib.NotValid(418));
    end;

    [Test]
    procedure Option0()
    var
        Response: TestHttpResponseMessage;
        Value: Option A,B;
    begin
        asserterror Response.HttpStatusCode := Value;
        Lib.Check(GetLastErrorText() + '|' + GetLastErrorCode(), Lib.NotValid(0));
    end;
}

// A page copies the text into an error of its own. The reader of that one reads the text too.
page 50110 "HSC Card"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(StatusField; Status)
            {
                ApplicationArea = All;

                trigger OnValidate()
                var
                    Client: HttpClient;
                    Response: HttpResponseMessage;
                begin
                    Client.Get('https://example.invalid/s', Response);
                end;
            }
        }
    }

    var
        Status: Text;
}

codeunit 50111 "HSC Page Error"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [HttpClientHandler]
    procedure StatusHandler(Request: TestHttpRequestMessage; var Response: TestHttpResponseMessage): Boolean
    var
        Status: Integer;
    begin
        Status := 302;
        Response.HttpStatusCode := Status;
        exit(false);
    end;

    [Test]
    [HandlerFunctions('StatusHandler')]
    procedure LastErrorTextOfSetValue()
    var
        TestCard: TestPage "HSC Card";
    begin
        TestCard.OpenEdit();
        asserterror TestCard.StatusField.SetValue('x');
        if StrPos(GetLastErrorText(), 'The value ''302'' is outside the allowed range') = 0 then
            Error('other text: %1', GetLastErrorText());
    end;
}

codeunit 50112 "HSC Page Validation Error"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [HttpClientHandler]
    procedure StatusHandler(Request: TestHttpRequestMessage; var Response: TestHttpResponseMessage): Boolean
    var
        Status: Integer;
    begin
        Status := 302;
        Response.HttpStatusCode := Status;
        exit(false);
    end;

    [Test]
    [HandlerFunctions('StatusHandler')]
    procedure ValidationErrorOfTheField()
    var
        TestCard: TestPage "HSC Card";
        Got: Text;
    begin
        TestCard.OpenEdit();
        asserterror TestCard.StatusField.SetValue('x');
        Got := TestCard.StatusField.GetValidationError(1);
        if StrPos(Got, 'The value ''302'' is outside the allowed range') = 0 then
            Error('other text: %1', Got);
    end;
}

// The ErrorText parameter of OnPageBackgroundTaskError.
codeunit 50113 "HSC Task Worker"
{
    trigger OnRun()
    var
        Response: TestHttpResponseMessage;
        Status: Integer;
    begin
        Status := 302;
        Response.HttpStatusCode := Status;
    end;
}

page 50114 "HSC Task Card"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(SeenField; Seen)
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        TaskId: Integer;
    begin
        CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"HSC Task Worker");
    end;

    trigger OnPageBackgroundTaskError(TaskId: Integer; ErrorCode: Text; ErrorText: Text; ErrorCallStack: Text; var IsHandled: Boolean)
    begin
        Seen := ErrorText;
        IsHandled := true;
    end;

    var
        Seen: Text;
}

codeunit 50115 "HSC Background Task"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ErrorTextOfATask()
    var
        TaskCard: TestPage "HSC Task Card";
    begin
        TaskCard.OpenEdit();
        if StrPos(TaskCard.SeenField.Value(), 'The value ''302'' is outside the allowed range') = 0 then
            Error('other text: %1', TaskCard.SeenField.Value());
    end;
}

// The worker starts in the language GlobalLanguage() answers in the test, also when a procedure that has returned set it.
codeunit 50116 "HSC Task Worker 418"
{
    trigger OnRun()
    var
        Response: TestHttpResponseMessage;
        Status: Integer;
    begin
        Status := 418;
        Response.HttpStatusCode := Status;
    end;
}

page 50117 "HSC Task Card 418"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(SeenField; Seen)
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        TaskId: Integer;
    begin
        CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"HSC Task Worker 418");
    end;

    trigger OnPageBackgroundTaskError(TaskId: Integer; ErrorCode: Text; ErrorText: Text; ErrorCallStack: Text; var IsHandled: Boolean)
    begin
        Seen := ErrorText;
        IsHandled := true;
    end;

    var
        Seen: Text;
}

codeunit 50118 "HSC Background Language"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "HSC Lib";

    local procedure SetLanguage(Language: Integer)
    begin
        GlobalLanguage(Language);
    end;

    // The language a worker sets ends with it, for GlobalLanguage() too.
    [Test]
    procedure LanguageAfterATaskThatSetDanish()
    var
        TaskCard: TestPage "HSC Danish Task Card";
        Before: Integer;
        Got: Text;
    begin
        Before := GlobalLanguage();
        TaskCard.OpenEdit();
        TaskCard.Close();
        Got := Format(GlobalLanguage() = Before, 0, 9);
        GlobalLanguage(Before);
        Lib.Check(Got, 'true');
    end;

    // The error trigger gets BC's translated text of the status error.
    [Test]
    procedure SpanishErrorTextOfATask()
    var
        TaskCard: TestPage "HSC Task Card 418";
        Before: Integer;
        Got: Text;
    begin
        Before := GlobalLanguage();
        GlobalLanguage(1034);
        TaskCard.OpenEdit();
        Got := TaskCard.SeenField.Value();
        GlobalLanguage(Before);
        Lib.Check(Got, 'El valor "418" no es válido para el código de estado HTTP.');
    end;

    // Main's answer, without a mark.
    [Test]
    procedure PinnedCodeInAnEnglishTask()
    var
        TaskCard: TestPage "HSC Task Card 418";
    begin
        TaskCard.OpenEdit();
        Lib.Check(TaskCard.SeenField.Value() + '|InvalidValue', Lib.NotValid(418));
    end;

    [Test]
    procedure PinnedCodeInATaskAfterAProcedureSetGerman()
    var
        TaskCard: TestPage "HSC Task Card 418";
        Before: Integer;
        Got: Text;
    begin
        Before := GlobalLanguage();
        SetLanguage(1031);
        TaskCard.OpenEdit();
        Got := TaskCard.SeenField.Value();
        GlobalLanguage(Before);
        Lib.Check(Got, 'Der Wert „418“ ist kein zulässiger HTTP-Statuscode.');
    end;
}

// A language set by code that the platform runs: a subscriber, OnValidate of a field, a handler.
table 50110 "HSC Language Row"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Language; Integer)
        {
            trigger OnValidate()
            begin
                GlobalLanguage(Language);
            end;
        }
    }
}

codeunit 50119 "HSC Platform Calls"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "HSC Lib";
        HandlerLanguage: Integer;

    [HttpClientHandler]
    procedure LanguageHandler(Request: TestHttpRequestMessage; var Response: TestHttpResponseMessage): Boolean
    var
        Status: Integer;
    begin
        Status := 418;
        if HandlerLanguage <> 0 then
            GlobalLanguage(HandlerLanguage)
        else
            Response.HttpStatusCode := Status;
        exit(false);
    end;

    [TryFunction]
    local procedure TryGet()
    var
        Client: HttpClient;
        Response: HttpResponseMessage;
    begin
        Client.Get('https://example.invalid/s', Response);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnBeforeStatus()
    begin
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"HSC Platform Calls", OnBeforeStatus, '', false, false)]
    local procedure SetGerman()
    begin
        GlobalLanguage(1031);
    end;

    // Main's answer, without a mark, in the next three.
    [Test]
    procedure PinnedCodeAfterASubscriberSetGerman()
    var
        Before: Integer;
        Got: Text;
    begin
        Before := GlobalLanguage();
        OnBeforeStatus();
        Got := Format(GlobalLanguage(), 0, 9) + Lib.Outcome(418);
        GlobalLanguage(Before);
        Lib.Check(Got, '1031' + Lib.NotValid(418));
    end;

    [Test]
    procedure PinnedCodeAfterOnValidateSetGerman()
    var
        TempRow: Record "HSC Language Row" temporary;
        Before: Integer;
        Got: Text;
    begin
        Before := GlobalLanguage();
        TempRow.Validate(Language, 1031);
        Got := Format(GlobalLanguage(), 0, 9) + Lib.Outcome(418);
        GlobalLanguage(Before);
        Lib.Check(Got, '1031' + Lib.NotValid(418));
    end;

    [Test]
    [HandlerFunctions('LanguageHandler')]
    procedure PinnedCodeAfterAHandlerSetGerman()
    var
        Before: Integer;
        Got: Text;
    begin
        Before := GlobalLanguage();
        HandlerLanguage := 1031;
        if TryGet() then;
        Got := Format(GlobalLanguage(), 0, 9) + Lib.Outcome(418);
        GlobalLanguage(Before);
        Lib.Check(Got, '1031' + Lib.NotValid(418));
    end;

    [Test]
    [HandlerFunctions('LanguageHandler')]
    procedure PinnedCodeInAHandlerUnderGerman()
    var
        Before: Integer;
        Got: Text;
    begin
        HandlerLanguage := 0;
        Before := GlobalLanguage();
        GlobalLanguage(1031);
        ClearLastError();
        if TryGet() then;
        Got := GetLastErrorText();
        GlobalLanguage(Before);
        Lib.Check(Got, 'Der Wert „418“ ist kein zulässiger HTTP-Statuscode.');
    end;
}

codeunit 50120 "HSC Danish Worker"
{
    trigger OnRun()
    begin
        GlobalLanguage(1030);
    end;
}

page 50120 "HSC Danish Task Card"
{
    PageType = Card;

    trigger OnAfterGetCurrRecord()
    var
        TaskId: Integer;
    begin
        CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"HSC Danish Worker");
    end;
}

// An error that has nothing to do with HTTP: its code is pinned, its German text is not, and the trigger reads the code.
codeunit 50121 "HSC German Evaluate Worker"
{
    trigger OnRun()
    var
        Number: Integer;
    begin
        GlobalLanguage(1031);
        Evaluate(Number, 'x');
    end;
}

page 50121 "HSC Error Code Card"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(SeenField; Seen)
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    var
        TaskId: Integer;
    begin
        CurrPage.EnqueueBackgroundTask(TaskId, Codeunit::"HSC German Evaluate Worker");
    end;

    trigger OnPageBackgroundTaskError(TaskId: Integer; ErrorCode: Text; ErrorText: Text; ErrorCallStack: Text; var IsHandled: Boolean)
    begin
        Seen := ErrorCode;
        IsHandled := true;
    end;

    var
        Seen: Text;
}

codeunit 50122 "HSC Task Error Code"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CodeOfAGermanEvaluateError()
    var
        ErrorCodeCard: TestPage "HSC Error Code Card";
        Before: Integer;
        Got: Text;
    begin
        Before := GlobalLanguage();
        ErrorCodeCard.OpenEdit();
        Got := ErrorCodeCard.SeenField.Value();
        GlobalLanguage(Before);
        if StrPos(Got, 'Evaluate') = 0 then
            Error('other code: %1', Got);
    end;
}
