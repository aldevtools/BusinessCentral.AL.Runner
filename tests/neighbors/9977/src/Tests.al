// One test per shape of a cache the login of NB9977 Core fills (al-runner issue 9977). Each test reads one cache once.
codeunit 72060 "NB 9977 Login Tests"
{
    Subtype = Test;

    [Test]
    procedure NestedBoolMemoOfTheHigherApp()
    var
        Memo: Codeunit "NB Nested Bool Memo";
    begin
        if Memo.Raw() <> 'Yes:1' then
            Error('%1', Memo.Raw());
    end;

    [Test]
    procedure NestedDictMemoReporterShape()
    var
        Memo: Codeunit "NB Nested Dict Memo";
    begin
        if Memo.Raw() <> '1' then
            Error('%1', Memo.Raw());
    end;

    [Test]
    procedure DirectDictMemoOfTheSubscribersApp()
    var
        Memo: Codeunit "NB Direct Dict Memo";
    begin
        if Memo.Raw() <> '1:1' then
            Error('%1', Memo.Raw());
    end;

    [Test]
    procedure NestedTypedDictionaries()
    var
        Memo: Codeunit "NB Typed Memo";
    begin
        if Memo.Raw() <> '111' then
            Error('%1', Memo.Raw());
    end;

    [Test]
    procedure NestedDictOfIntegerTextRefuses()
    var
        Memo: Codeunit "NB Other Type Memo";
    begin
        if Memo.Raw() <> '1' then
            Error('%1', Memo.Raw());
    end;

    [Test]
    procedure NestedFromAHelperProcedureRefuses()
    var
        Memo: Codeunit "NB Helper Memo";
    begin
        if Memo.Raw() <> '1' then
            Error('%1', Memo.Raw());
    end;

    [Test]
    procedure NestedEventWithParameterRefuses()
    var
        Memo: Codeunit "NB Param Memo";
    begin
        if Memo.Raw() <> '1' then
            Error('%1', Memo.Raw());
    end;

    [Test]
    procedure NestedBusinessEventRefuses()
    var
        Memo: Codeunit "NB Business Memo";
    begin
        if Memo.Raw() <> '1' then
            Error('%1', Memo.Raw());
    end;

    [Test]
    procedure NestedSubscriberSkipFalseRefuses()
    var
        Memo: Codeunit "NB Skip Memo";
    begin
        if Memo.Raw() <> '1' then
            Error('%1', Memo.Raw());
    end;

    [Test]
    procedure DeeperSubscriberCallRefuses()
    var
        Memo: Codeunit "NB Deeper Memo";
    begin
        if Memo.Raw() <> '1' then
            Error('%1', Memo.Raw());
    end;

    [Test]
    procedure MemoWithALabelRefuses()
    var
        Memo: Codeunit "NB Label Memo";
    begin
        if Memo.Raw() <> '1tag' then
            Error('%1', Memo.Raw());
    end;

    [Test]
    procedure ReporterMemoReadInTheSetupAsk()
    var
        Memo: Codeunit "NB Reporter Memo";
    begin
        if Memo.Raw() <> '1' then
            Error('%1', Memo.Raw());
    end;

    [Test]
    procedure NestedDictMemoOfTheLowerApp()
    var
        Memo: Codeunit "NB Core Dict Memo";
    begin
        if Memo.RawCount() <> 1 then
            Error('%1', Memo.RawCount());
    end;

    [Test]
    procedure MemoOfAThirdAppRefuses()
    var
        Memo: Codeunit "NB Base Memo";
    begin
        if Memo.RawFills() <> 1 then
            Error('%1', Memo.RawFills());
    end;

    [Test]
    [HandlerFunctions('ReadInHandler')]
    procedure ReadInAHandlerFunctionRefuses()
    begin
        Message('x');
    end;

    [MessageHandler]
    procedure ReadInHandler(Text: Text[1024])
    var
        Memo: Codeunit "NB Nested Dict Memo";
    begin
        if Memo.Raw() <> '1' then
            Error('%1', Memo.Raw());
    end;

    [Test]
    procedure CoreInstallDoesNotSeeTheLaterPage()
    begin
        CheckLog('later page', 'No');
    end;

    [Test]
    procedure CoreInstallSeesItsOwnPage()
    begin
        CheckLog('own page', 'Yes');
    end;

    [Test]
    procedure CoreInstallGroupCountsItsOwnPageOnly()
    begin
        CheckLog('group count', '1');
    end;

    [Test]
    procedure CoreInstallRegisteredItsOwnPageOnly()
    var
        FieldSetup: Record "NB Core Field Setup";
    begin
        if FieldSetup.Count() <> 1 then
            Error('%1', FieldSetup.Count());
    end;

    [Test]
    procedure ProductInstallSeesTheEarlierPage()
    begin
        CheckLog('product sees earlier page', 'Yes');
    end;

    [Test]
    procedure ProductInstallSeesItsOwnPage()
    begin
        CheckLog('product sees own page', 'Yes');
    end;

    [Test]
    procedure TestSessionSeesBothPages()
    var
        PageMetadata: Record "Page Metadata";
    begin
        PageMetadata.SetRange(APIPublisher, 'nb9977');
        if PageMetadata.Count() <> 2 then
            Error('%1', PageMetadata.Count());
    end;

    local procedure CheckLog(Name: Text[50]; Expected: Text)
    var
        L: Record "NB Core Install Log";
    begin
        if not L.Get(Name) then
            Error('no log %1', Name);
        if L.Value <> Expected then
            Error('%1: %2', Name, L.Value);
    end;
}

// The test codeunit's OnRun is one of the test runner's steps: a read there of a cache kept through the new entry refuses.
codeunit 72061 "NB 9977 OnRun Reads"
{
    Subtype = Test;

    trigger OnRun()
    var
        Memo: Codeunit "NB Nested Dict Memo";
    begin
        if Memo.Raw() <> '1' then
            Error('%1', Memo.Raw());
    end;

    [Test]
    procedure ReadInTheOnRunRefuses()
    begin
    end;
}

// The next test codeunit reads what its own login left.
codeunit 72062 "NB 9977 Next Codeunit"
{
    Subtype = Test;

    [Test]
    procedure NextCodeunitReadsTheReporterShape()
    var
        Memo: Codeunit "NB Nested Dict Memo";
    begin
        if Memo.Raw() <> '1' then
            Error('%1', Memo.Raw());
    end;
}
