// Neighbors of al-runner issue 11351: ErrorInfo.AddAction with a method name that the codeunit declares itself, and next to it the
// names that reach a member of the platform's codeunit class. Every expected value was measured on a local BC 28.5.
codeunit 78620 "NB AddAction Tests"
{
    Subtype = Test;

    [Test]
    procedure Reported_SecondActionNamedRun()
    var
        Info: ErrorInfo;
    begin
        Info.Message := 'm';
        Info.AddAction('Fix it', Codeunit::"NB AA Own Run", 'FixIt');
        Info.AddAction('Run it', Codeunit::"NB AA Own Run", 'Run');
    end;

    [Test]
    procedure OwnRun()
    begin
        Check(Codeunit::"NB AA Own Run", 'Run', '', '');
    end;

    [Test]
    procedure OwnRun_UpperCase()
    begin
        Check(Codeunit::"NB AA Own Run", 'RUN', '', '');
    end;

    [Test]
    procedure OwnRun_WithDescription()
    begin
        Check(Codeunit::"NB AA Own Run", 'Run', 'Why', '');
    end;

    [Test]
    procedure OwnRun_OtherMethod()
    begin
        Check(Codeunit::"NB AA Own Run", 'FixIt', '', '');
    end;

    [Test]
    procedure OwnRun_LowerCaseVariant()
    begin
        Check(Codeunit::"NB AA Lower Variant", 'Run', '', '');
    end;

    [Test]
    procedure OwnRun_Internal()
    begin
        Check(Codeunit::"NB AA Internal", 'Run', '', '');
    end;

    [Test]
    procedure OwnRun_Local()
    begin
        Check(Codeunit::"NB AA Local", 'Run', '', 'The type Microsoft.Dynamics.Nav.Types.DataError is unknown.');
    end;

    [Test]
    procedure OwnRun_TwoParameters()
    begin
        Check(Codeunit::"NB AA Two", 'Run', '', 'The type Microsoft.Dynamics.Nav.Types.DataError is unknown.');
    end;

    [Test]
    procedure OwnRun_OtherTypes()
    begin
        Check(Codeunit::"NB AA Types", 'Run', '', 'The type Microsoft.Dynamics.Nav.Types.DataError is unknown.');
    end;

    [Test]
    procedure Overloads_TextThenErrorInfo()
    begin
        Check(Codeunit::"NB AA Text First", 'Run', '', '');
    end;

    [Test]
    procedure Overloads_ArrayThenErrorInfo()
    begin
        Check(Codeunit::"NB AA Array First", 'Run', '', 'The type Microsoft.Dynamics.Nav.Runtime.NavArray`1[System.Int32] is unknown.');
    end;

    [Test]
    procedure Overloads_ErrorInfoThenArray()
    begin
        Check(Codeunit::"NB AA Info First", 'Run', '', '');
    end;

    [Test]
    procedure LongerName_Space()
    begin
        Check(Codeunit::"NB AA Longer", 'Run', '', '');
    end;

    [Test]
    procedure LongerName_Glued()
    begin
        Check(Codeunit::"NB AA Glued", 'Run', '', 'The type Microsoft.Dynamics.Nav.Types.DataError is unknown.');
    end;

    [Test]
    procedure OwnRun_TestRunner()
    begin
        Check(Codeunit::"NB AA Runner Own", 'Run', '', '');
    end;

    [Test]
    procedure Names_OrdinalOrder()
    begin
        Check(Codeunit::"NB AA Names", 'Aa', '', '');
    end;

    [Test]
    procedure Names_TextParameter()
    begin
        Check(Codeunit::"NB AA Names", 'OfText', '', '');
    end;

    [Test]
    procedure Names_OptionParameter()
    begin
        Check(Codeunit::"NB AA Names", 'OfOption', '', '');
    end;

    [Test]
    procedure Names_None()
    begin
        Check(Codeunit::"NB AA Names", 'NoSuchMethod', '', '');
    end;

    [Test]
    procedure Members_ToStringOwn()
    begin
        Check(Codeunit::"NB AA Members", 'ToString', '', '');
    end;

    [Test]
    procedure Members_CompareToText()
    begin
        Check(Codeunit::"NB AA Members", 'CompareTo', '', 'The type Microsoft.Dynamics.Nav.Runtime.NavValue is unknown.');
    end;

    [Test]
    procedure Members_LowerCase()
    begin
        Check(Codeunit::"NB AA Bare", 'tostring', '', 'The type Microsoft.Dynamics.Nav.Runtime.NavSession is unknown.');
    end;

    [Test]
    procedure Members_WithDescription()
    begin
        Check(Codeunit::"NB AA Bare", 'RunAsync', 'Why', 'The type Microsoft.Dynamics.Nav.Types.DataError is unknown.');
    end;

    [Test]
    procedure Members_OnRunCodeunit()
    begin
        Check(Codeunit::"NB AA On Run", 'CreateHandle', '', 'The type Microsoft.Dynamics.Nav.Runtime.ITreeObject is unknown.');
    end;

    [Test]
    procedure Members_ToStringPublisher()
    begin
        Check(Codeunit::"NB AA Events", 'ToString', '', '');
    end;

    [Test]
    procedure Members_CompareToLocalPublisher()
    begin
        Check(Codeunit::"NB AA Events", 'CompareTo', '', 'The type Microsoft.Dynamics.Nav.Runtime.NavValue is unknown.');
    end;

    [Test]
    procedure Run_Bare()
    begin
        Check(Codeunit::"NB AA Bare", 'Run', '', 'The type Microsoft.Dynamics.Nav.Types.DataError is unknown.');
    end;

    [Test]
    procedure Run_UpperCase()
    begin
        Check(Codeunit::"NB AA Bare", 'RUN', '', 'The type Microsoft.Dynamics.Nav.Types.DataError is unknown.');
    end;

    [Test]
    procedure Run_OnRunCodeunit()
    begin
        Check(Codeunit::"NB AA On Run", 'Run', '', 'The type Microsoft.Dynamics.Nav.Types.DataError is unknown.');
    end;

    [Test]
    procedure Run_TestRunner()
    begin
        Check(Codeunit::"NB AA Runner", 'Run', '', 'The type Microsoft.Dynamics.Nav.Types.DataError is unknown.');
    end;

    [Test]
    procedure Run_SubtypeNormal()
    begin
        Check(Codeunit::"NB AA Normal", 'Run', '', 'The type Microsoft.Dynamics.Nav.Types.DataError is unknown.');
    end;

    [Test]
    procedure Run_TrailingSpace()
    begin
        Check(Codeunit::"NB AA Bare", 'Run ', '', '');
    end;

    [Test]
    procedure Run_NegativeId()
    begin
        Check(-1, 'Run', '', '');
    end;

    [Test]
    procedure Run_IdZero()
    begin
        Check(0, 'Run', '', '');
    end;

    [Test]
    procedure Run_MissingId()
    begin
        Check(78659, 'Run', '', '');
    end;

    [Test]
    procedure Names_VerbosityParameter()
    begin
        Check(Codeunit::"NB AA Names", 'OfVerbosity', '', 'The type Microsoft.Dynamics.Nav.Types.ALVerbosity is unknown.');
    end;

    [Test]
    procedure Names_OptionWithVerbosityMembers()
    begin
        Check(Codeunit::"NB AA Names", 'OfUserVerbosity', '', '');
    end;

    [Test]
    procedure Names_ActionParameter()
    begin
        Check(Codeunit::"NB AA Names", 'OfAction', '', 'The type Microsoft.Dynamics.Nav.Types.FormResult is unknown.');
    end;

    [Test]
    procedure Names_TransactionModelParameter()
    begin
        Check(Codeunit::"NB AA Names", 'OfModel', '', 'The type Microsoft.Dynamics.Nav.Runtime.TestTransactionModel is unknown.');
    end;

    [Test]
    procedure Names_BooleanArray()
    begin
        Check(Codeunit::"NB AA Names", 'OfBooleans', '', 'The type Microsoft.Dynamics.Nav.Runtime.NavArray`1[System.Boolean] is unknown.');
    end;

    [Test]
    procedure Names_ArrayOfTwoDimensions()
    begin
        Check(Codeunit::"NB AA Names", 'OfPlane', '', 'The type Microsoft.Dynamics.Nav.Runtime.NavArray`1[System.Int32] is unknown.');
    end;

    [Test]
    procedure OwnRun_Test()
    begin
        Check(Codeunit::"NB AA Test Own", 'Run', '', '');
    end;

    [Test]
    procedure OwnRun_Install()
    begin
        Check(Codeunit::"NB AA Install Own", 'Run', '', '');
    end;

    [Test]
    procedure OwnRun_SingleInternalManual()
    begin
        Check(Codeunit::"NB AA Single Own", 'Run', '', '');
    end;

    [Test]
    procedure Overloads_UpperCaseFirst()
    begin
        Check(Codeunit::"NB AA Letter Case", 'Run', '', '');
    end;

    local procedure Check(CodeunitId: Integer; Method: Text; Description: Text; Expected: Text)
    var
        Actual: Text;
    begin
        ClearLastError();
        if not TryAdd(CodeunitId, Method, Description) then
            Actual := GetLastErrorText();
        if Actual <> Expected then
            Error('expected "%1", got "%2"', Expected, Actual);
    end;

    [TryFunction]
    local procedure TryAdd(CodeunitId: Integer; Method: Text; Description: Text)
    var
        Info: ErrorInfo;
    begin
        Info.Message := 'm';
        if Description = '' then
            Info.AddAction('Fix it', CodeunitId, Method)
        else
            Info.AddAction('Fix it', CodeunitId, Method, Description);
    end;
}

codeunit 78621 "NB AA Own Run"
{
    procedure Run(Info: ErrorInfo)
    begin
    end;
    procedure FixIt(Info: ErrorInfo)
    begin
    end;
}

codeunit 78622 "NB AA Lower Variant"
{
    procedure run(var V: Variant)
    begin
    end;
}

codeunit 78623 "NB AA Internal"
{
    internal procedure Run(Info: ErrorInfo)
    begin
    end;
}

codeunit 78624 "NB AA Local"
{
    local procedure Run(Info: ErrorInfo)
    begin
    end;
}

codeunit 78625 "NB AA Two"
{
    procedure Run(Info: ErrorInfo; N: Integer)
    begin
    end;
}

codeunit 78626 "NB AA Types"
{
    procedure Run(V: Text)
    begin
    end;
    procedure Run(V: List of [ErrorInfo])
    begin
    end;
    procedure Run(V: ErrorType)
    begin
    end;
}

codeunit 78627 "NB AA Text First"
{
    procedure Run(V: Text)
    begin
    end;
    procedure Run(Info: ErrorInfo)
    begin
    end;
}

codeunit 78628 "NB AA Array First"
{
    procedure Run(V: array[2] of Integer)
    begin
    end;
    procedure Run(Info: ErrorInfo)
    begin
    end;
}

codeunit 78629 "NB AA Info First"
{
    procedure Run(Info: ErrorInfo)
    begin
    end;
    procedure Run(V: array[2] of Integer)
    begin
    end;
}

codeunit 78630 "NB AA Longer"
{
    procedure "Run it"(Info: ErrorInfo)
    begin
    end;
}

codeunit 78631 "NB AA Glued"
{
    procedure RunIt(Info: ErrorInfo)
    begin
    end;
}

codeunit 78632 "NB AA Names"
{
    procedure Aa_b(V: array[2] of Integer)
    begin
    end;
    procedure Aa_a(Info: ErrorInfo)
    begin
    end;
    procedure OfVerbosity(V: Verbosity)
    begin
    end;
    procedure OfAction(V: Action)
    begin
    end;
    procedure OfModel(V: TransactionModel)
    begin
    end;
    procedure OfBooleans(V: array[2] of Boolean)
    begin
    end;
    procedure OfPlane(V: array[2, 2] of Integer)
    begin
    end;
    procedure OfText(V: Text)
    begin
    end;
    procedure OfOption(V: Option Red,Green)
    begin
    end;
    procedure OfUserVerbosity(V: Option Critical,Error,Warning,Normal,Verbose)
    begin
    end;
}

codeunit 78633 "NB AA Members"
{
    procedure ToString(Info: ErrorInfo)
    begin
    end;
    procedure CompareTo(V: Text)
    begin
    end;
}

codeunit 78634 "NB AA Bare"
{
}

codeunit 78635 "NB AA On Run"
{
    trigger OnRun()
    begin
    end;
}

codeunit 78636 "NB AA Runner"
{
    Subtype = TestRunner;
}

codeunit 78637 "NB AA Normal"
{
    Subtype = Normal;
}

codeunit 78638 "NB AA Runner Own"
{
    Subtype = TestRunner;
    procedure Run(Info: ErrorInfo)
    begin
    end;
}

codeunit 78639 "NB AA Events"
{
    [IntegrationEvent(false, false)]
    procedure ToString(Info: ErrorInfo)
    begin
    end;
    [IntegrationEvent(false, false)]
    local procedure CompareTo(Info: ErrorInfo)
    begin
    end;
}

codeunit 78640 "NB AA Test Own"
{
    Subtype = Test;
    procedure Run(Info: ErrorInfo)
    begin
    end;
}

codeunit 78641 "NB AA Install Own"
{
    Subtype = Install;
    procedure Run(Info: ErrorInfo)
    begin
    end;
}

codeunit 78642 "NB AA Single Own"
{
    Access = Internal;
    SingleInstance = true;
    EventSubscriberInstance = Manual;
    procedure Run(Info: ErrorInfo)
    begin
    end;
}

codeunit 78643 "NB AA Letter Case"
{
    procedure run(V: array[2] of Integer)
    begin
    end;
    procedure RUN(Info: ErrorInfo)
    begin
    end;
}
