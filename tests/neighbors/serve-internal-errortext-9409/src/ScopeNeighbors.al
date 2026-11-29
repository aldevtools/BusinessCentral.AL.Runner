// Neighbors of the Internal ErrorInfo text in collecting scopes (al-runner issue 9409). The probes (corpus PR 1666 and
// corpus PR 1674, ErrorInfoInternalTextScopes.al) measured collections with the scopes as (open, held, held Internal)
// (1, 0, 0), (1, 1, 0) and (2, 0, 0), raises outside a scope and while one scope holds a Client error, and an ErrorInfo
// collected again with its Message unchanged. Each test below changes one of those facts; every such shape keeps main's
// braced id. The measured shapes are the probe copy ErrorInfoInternalTextScopes.al in this app.
codeunit 77412 "NB EIT Scope Neighbors"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Internal(Collectible: Boolean): ErrorInfo
    var
        EI: ErrorInfo;
    begin
        EI.Message('scope internal');
        EI.ErrorType(ErrorType::Internal);
        EI.Collectible(Collectible);
        exit(EI);
    end;

    local procedure Client(): ErrorInfo
    var
        EI: ErrorInfo;
    begin
        EI.Message('scope client');
        EI.Collectible(true);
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

    local procedure CheckText(What: Text; T: Text; Expected: Text)
    begin
        if IdForm(T) <> Expected then
            Error('%1: id form %2, expected %3', What, IdForm(T), Expected);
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
    local procedure Outer(EI: ErrorInfo; var InnerMessage: Text)
    begin
        Inner(EI, InnerMessage);
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure Inner(EI: ErrorInfo; var InnerMessage: Text)
    var
        Errors: List of [ErrorInfo];
        Collected: ErrorInfo;
    begin
        Error(EI);
        Errors := GetCollectedErrors(false);
        Errors.Get(Errors.Count(), Collected);
        InnerMessage := Collected.Message;
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure RaiseInEmptyScope(EI: ErrorInfo)
    begin
        Error(EI);
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure CollectAgain(EI: ErrorInfo; var AgainMessage: Text)
    var
        Errors: List of [ErrorInfo];
        Collected: ErrorInfo;
    begin
        Error(EI);
        Errors := GetCollectedErrors(true);
        Errors.Get(1, Collected);
        AgainMessage := Collected.Message;
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure CollectAfterClear(EI: ErrorInfo; var AfterClearMessage: Text)
    var
        Errors: List of [ErrorInfo];
        Collected: ErrorInfo;
    begin
        Error(Client());
        ClearCollectedErrors();
        Error(EI);
        Errors := GetCollectedErrors(true);
        Errors.Get(1, Collected);
        AfterClearMessage := Collected.Message;
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure Outer3(EI: ErrorInfo; var InnerMessage: Text)
    begin
        Outer(EI, InnerMessage);
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure OuterHolding(EI: ErrorInfo; var InnerMessage: Text)
    begin
        Error(Client());
        Inner(EI, InnerMessage);
        ClearCollectedErrors();
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure CollectAfterInternal(EI: ErrorInfo; var SecondMessage: Text)
    var
        Errors: List of [ErrorInfo];
        Collected: ErrorInfo;
    begin
        Error(Internal(true));
        Error(EI);
        Errors := GetCollectedErrors(true);
        Errors.Get(2, Collected);
        SecondMessage := Collected.Message;
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure CollectThird(EI: ErrorInfo; var ThirdMessage: Text)
    var
        Errors: List of [ErrorInfo];
        Collected: ErrorInfo;
    begin
        Error(Client());
        Error(Client());
        Error(EI);
        Errors := GetCollectedErrors(true);
        Errors.Get(3, Collected);
        ThirdMessage := Collected.Message;
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure RaiseAfterTwoCollected(EI: ErrorInfo)
    begin
        Error(Client());
        Error(Client());
        Error(EI);
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure RaiseNested(EI: ErrorInfo)
    begin
        RaiseInEmptyScope(EI);
    end;

    // One scope that held an error and was cleared: it holds no error now (corpus PR 1674 ErrorInfoInternalTextScopes.al:506).
    [Test]
    procedure AfterClear_CollectedMessage_Bare()
    var
        AfterClearMessage: Text;
    begin
        CollectAfterClear(Internal(true), AfterClearMessage);
        CheckText('collected message after clear', AfterClearMessage, 'bare');
    end;

    // Properties set explicitly to the value a fresh ErrorInfo has (corpus PR 1674 ErrorInfoInternalTextScopes.al:481).
    [Test]
    procedure ExplicitDefaults_Bare()
    var
        EI: ErrorInfo;
    begin
        EI := Internal(false);
        EI.Title('');
        EI.Verbosity(Verbosity::Error);
        EI.DataClassification(DataClassification::CustomerContent);
        EI.ControlName('');
        asserterror Error(EI);
        CheckText('raised text', GetLastErrorText(), 'bare');
    end;

    // A non-collectible Internal raised in a scope that holds no error (1, 0, 0): not measured, main's braced id.
    [Test]
    procedure NonCollectible_EmptyScope_Braced()
    begin
        asserterror RaiseInEmptyScope(Internal(false));
        CheckText('raised text', GetLastErrorText(), 'braced');
    end;

    // A non-collectible Internal raised in two nested scopes (2, 0, 0): not measured, main's braced id.
    [Test]
    procedure NonCollectible_Nested_Braced()
    begin
        asserterror RaiseNested(Internal(false));
        CheckText('raised text', GetLastErrorText(), 'braced');
    end;

    // A non-collectible Internal raised while the scope holds two Client errors (1, 2, 0): not measured, main's braced id.
    [Test]
    procedure NonCollectible_AfterTwoCollected_Braced()
    begin
        asserterror RaiseAfterTwoCollected(Internal(false));
        CheckText('raised text', GetLastErrorText(), 'braced');
    end;

    // Three nested scopes (3, 0, 0): not measured, main's braced id.
    [Test]
    procedure Nested3_CollectedMessage_Braced()
    var
        InnerMessage: Text;
    begin
        asserterror Outer3(Internal(true), InnerMessage);
        CheckText('collected message', InnerMessage, 'braced');
    end;

    // Two nested scopes that hold a Client error (2, 1, 0): not measured, main's braced id.
    [Test]
    procedure NestedHolding_CollectedMessage_Braced()
    var
        InnerMessage: Text;
    begin
        OuterHolding(Internal(true), InnerMessage);
        CheckText('collected message', InnerMessage, 'braced');
    end;

    // A second Internal collected after an Internal one (1, 1, 1): not measured, main's braced id.
    [Test]
    procedure AfterInternal_CollectedMessage_Braced()
    var
        SecondMessage: Text;
    begin
        CollectAfterInternal(Internal(true), SecondMessage);
        CheckText('second collected message', SecondMessage, 'braced');
    end;

    // A third collected error after two Client ones (1, 2, 0): not measured, main's braced id.
    [Test]
    procedure ThirdCollected_Message_Braced()
    var
        ThirdMessage: Text;
    begin
        CollectThird(Internal(true), ThirdMessage);
        CheckText('third collected message', ThirdMessage, 'braced');
    end;

    // A collected Internal ErrorInfo whose Message the test changed, collected again: not measured, main's new braced id.
    [Test]
    procedure MessageSet_CollectedAgain_Braced()
    var
        Collected: ErrorInfo;
        AgainMessage: Text;
    begin
        CollectOne(Internal(true), Collected);
        Collected.Message('changed');
        CollectAgain(Collected, AgainMessage);
        CheckText('collected again message', AgainMessage, 'braced');
    end;

    // A collected Internal ErrorInfo whose Message the test changed, raised again not collectible: not measured, braced.
    [Test]
    procedure MessageSet_RaisedAgain_Braced()
    var
        Collected: ErrorInfo;
    begin
        CollectOne(Internal(true), Collected);
        Collected.Message('changed');
        Collected.Collectible(false);
        asserterror Error(Collected);
        CheckText('raised again text', GetLastErrorText(), 'braced');
    end;
}
