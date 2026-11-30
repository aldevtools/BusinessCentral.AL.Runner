// Neighbors of the Internal ErrorInfo text with one enum property set (al-runner issue 9741, corpus PR 1724). Each test changes
// one fact of the shapes the probe measured on every path. "Braced" means the id after "Correlation ID: " keeps main's braces;
// "bare" means the measured form (36 characters, lower case, no braces).
codeunit 77485 "NB EIP Neighbors"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure SystemMetadata(): ErrorInfo
    var
        EI: ErrorInfo;
    begin
        EI.Message('neighbor internal');
        EI.DataClassification(DataClassification::SystemMetadata);
        EI.ErrorType(ErrorType::Internal);
        exit(EI);
    end;

    local procedure IdForm(T: Text): Text
    var
        P: Integer;
        Id: Text;
    begin
        P := StrPos(T, 'Correlation ID: ');
        if P = 0 then
            exit('no id: ' + T);
        Id := CopyStr(T, P + 16);
        if CopyStr(Id, 1, 1) = '{' then
            exit('braced');
        if (StrLen(Id) = 36) and (StrPos(Id, '{') = 0) and (LowerCase(Id) = Id) then
            exit('bare');
        exit('other');
    end;

    local procedure Check(T: Text; Expected: Text)
    begin
        if IdForm(T) <> Expected then
            Error('id form %1, expected %2', IdForm(T), Expected);
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure CollectOne(EI: ErrorInfo; var Collected: ErrorInfo)
    var
        Errors: List of [ErrorInfo];
    begin
        Error(EI);
        Errors := GetCollectedErrors(true);
        if Errors.Count() > 0 then
            Errors.Get(1, Collected);
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure CollectAndLeave(EI: ErrorInfo)
    begin
        Error(EI);
    end;

    // The measured shape, SystemMetadata set before ErrorType.
    [Test]
    procedure SystemMetadata_Raised_Bare()
    begin
        asserterror Error(SystemMetadata());
        Check(GetLastErrorText(), 'bare');
    end;

    // SystemMetadata set after ErrorType: the ErrorInfo holds the same state, so the runner cannot tell the order.
    [Test]
    procedure SystemMetadata_AfterErrorType_Bare()
    var
        EI: ErrorInfo;
    begin
        EI.Message('neighbor internal');
        EI.ErrorType(ErrorType::Internal);
        EI.DataClassification(DataClassification::SystemMetadata);
        asserterror Error(EI);
        Check(GetLastErrorText(), 'bare');
    end;

    // An enum member other than SystemMetadata and Verbose set after ErrorType (corpus PR 1724 measures every member both ways).
    [Test]
    procedure AccountData_AfterErrorType_Bare()
    var
        EI: ErrorInfo;
    begin
        EI.Message('neighbor internal');
        EI.ErrorType := ErrorType::Internal;
        EI.DataClassification := DataClassification::AccountData;
        asserterror Error(EI);
        Check(GetLastErrorText(), 'bare');
    end;

    [Test]
    procedure Critical_AfterErrorType_Bare()
    var
        EI: ErrorInfo;
    begin
        EI.Message('neighbor internal');
        EI.ErrorType := ErrorType::Internal;
        EI.Verbosity := Verbosity::Critical;
        asserterror Error(EI);
        Check(GetLastErrorText(), 'bare');
    end;

    // Two enum properties set: measured on the raised text only, so every path keeps main's answer.
    [Test]
    procedure SystemMetadataAndVerbose_Raised_Braced()
    var
        EI: ErrorInfo;
    begin
        EI := SystemMetadata();
        EI.Verbosity(Verbosity::Verbose);
        asserterror Error(EI);
        Check(GetLastErrorText(), 'braced');
    end;

    [Test]
    procedure SystemMetadataAndVerbose_Collected_Braced()
    var
        EI: ErrorInfo;
        Collected: ErrorInfo;
    begin
        EI := SystemMetadata();
        EI.Verbosity(Verbosity::Verbose);
        EI.Collectible(true);
        CollectOne(EI, Collected);
        Check(Collected.Message, 'braced');
    end;

    // An enum property with a DetailedMessage, or without a Message: measured on the raised text only.
    [Test]
    procedure SystemMetadataDetailed_Raised_Braced()
    var
        EI: ErrorInfo;
    begin
        EI := SystemMetadata();
        EI.DetailedMessage('neighbor detail');
        asserterror Error(EI);
        Check(GetLastErrorText(), 'braced');
    end;

    [Test]
    procedure VerboseNoMessage_Raised_Braced()
    var
        EI: ErrorInfo;
    begin
        EI.Verbosity(Verbosity::Verbose);
        EI.ErrorType(ErrorType::Internal);
        asserterror Error(EI);
        Check(GetLastErrorText(), 'braced');
    end;

    // An enum property with an open-valued one: Title.
    [Test]
    procedure SystemMetadataAndTitle_Raised_Braced()
    var
        EI: ErrorInfo;
    begin
        EI := SystemMetadata();
        EI.Title('neighbor title');
        asserterror Error(EI);
        Check(GetLastErrorText(), 'braced');
    end;

    // A measured collection whose ErrorInfo then gets a second enum property, raised again: main's answer.
    [Test]
    procedure Collected_VerbositySet_RaisedAgain_Braced()
    var
        EI: ErrorInfo;
        Collected: ErrorInfo;
    begin
        EI := SystemMetadata();
        EI.Collectible(true);
        CollectOne(EI, Collected);
        Collected.Verbosity(Verbosity::Verbose);
        Collected.Collectible(false);
        asserterror Error(Collected);
        Check(GetLastErrorText(), 'braced');
    end;

    // TestField with a collectible ErrorInfo that has no Message: only a measured Internal shape gets the generic text; a Client
    // one and an Internal one with an enum property keep the text the call raises (assumption
    // testfield-errorinfo-empty-message-collected).
    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure TestFieldCollected(EI: ErrorInfo; var Collected: Text)
    var
        Row: Record "ALT Universal";
        Errors: List of [ErrorInfo];
    begin
        Row.Init();
        Row."Entry No." := 1;
        Row.TestField("Text Field", EI);
        Errors := GetCollectedErrors(true);
        if Errors.Count() > 0 then
            Collected := Errors.Get(1).Message;
    end;

    [Test]
    procedure TestField_ClientNoMessage_KeepsFieldText()
    var
        EI: ErrorInfo;
        Collected: Text;
    begin
        EI.Collectible(true);
        TestFieldCollected(EI, Collected);
        if StrPos(Collected, 'must have a value') = 0 then
            Error('collected %1', Collected);
    end;

    [Test]
    procedure TestField_InternalEnumNoMessage_KeepsFieldText()
    var
        EI: ErrorInfo;
        Collected: Text;
    begin
        EI.DataClassification(DataClassification::SystemMetadata);
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(true);
        TestFieldCollected(EI, Collected);
        if StrPos(Collected, 'must have a value') = 0 then
            Error('collected %1', Collected);
    end;

    // GetLastErrorText(true) at the end of a collecting procedure: only a measured Internal collection has the measured text.
    [Test]
    procedure SystemMetadata_ScopeEnd_LastErrorTextTrue()
    var
        EI: ErrorInfo;
    begin
        EI := SystemMetadata();
        EI.Collectible(true);
        asserterror CollectAndLeave(EI);
        if GetLastErrorText(true) <> 'Message not shown because the NavBaseException constructor was used without privacy classification' then
            Error('text %1', GetLastErrorText(true));
    end;

    [Test]
    procedure Client_ScopeEnd_LastErrorTextTrue_Refused()
    var
        EI: ErrorInfo;
    begin
        EI.Message('neighbor client');
        EI.Collectible(true);
        asserterror CollectAndLeave(EI);
        if GetLastErrorText(true) = '' then
            Error('no text');
    end;

    [Test]
    procedure MessageChanged_ScopeEnd_LastErrorTextTrue_Refused()
    var
        EI: ErrorInfo;
        Collected: ErrorInfo;
    begin
        EI := SystemMetadata();
        EI.Collectible(true);
        CollectOne(EI, Collected);
        Collected.Message('changed by the test');
        asserterror CollectAndLeave(Collected);
        if GetLastErrorText(true) = '' then
            Error('no text');
    end;

    [Test]
    procedure BothEnums_ScopeEnd_LastErrorTextTrue_Refused()
    var
        EI: ErrorInfo;
    begin
        EI := SystemMetadata();
        EI.Verbosity(Verbosity::Verbose);
        EI.Collectible(true);
        asserterror CollectAndLeave(EI);
        if GetLastErrorText(true) = '' then
            Error('no text');
    end;
}
