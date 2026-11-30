// Neighbors of the wrapper cache gate (assumption partner-login-wrapper-empty-cache): each test reads one cache of NW Partner
// as its login left it. The expected values are the ones the runner gives; only EmptyCacheThroughWrapper's are measured on
// BC (corpus PR 1571 cells L1 and G3, wrapper probe cell W1).
codeunit 61480 "NW Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
    end;
}

codeunit 61481 "NW Wrapper Tests"
{
    Subtype = Test;

    // The measured shape (corpus PR 1571 cells L1 and G3, wrapper probe cell W1).
    [Test]
    procedure EmptyCacheThroughWrapper()
    var
        C: Codeunit "NW Empty Cache";
    begin
        if C.State() <> 'Yes,No,Yes,No;0;0;Company Name: ''''' then
            Error('state %1', C.State());
    end;

    // A row in a temporary record.
    [Test]
    procedure RowInSetupCopy()
    var
        C: Codeunit "NW Row Cache";
    begin
        if C.State() <> 'Yes,No,Yes,No;1;0;Company Name: ''''' then
            Error('state %1', C.State());
    end;

    // Another filter.
    [Test]
    procedure OtherFilter()
    var
        C: Codeunit "NW Filter Cache";
    begin
        if C.State() <> 'Yes,No,Yes,No;0;0;Company Name: <>''''' then
            Error('state %1', C.State());
    end;

    // An Integer global changed by the load.
    [Test]
    procedure IntegerNotesLoadTable()
    var
        C: Codeunit "NW Integer Cache";
    begin
        if C.State() <> 'Yes,No,Yes,No;0;0;Company Name: ''''61402' then
            Error('state %1', C.State());
    end;

    // Loaded on the modify event.
    [Test]
    procedure LoadedOnModify()
    var
        C: Codeunit "NW Modify Cache";
    begin
        if C.State() <> 'Yes,No,Yes,No;0;0;Company Name: ''''' then
            Error('state %1', C.State());
    end;

    // No wrapper: codeunit 49's events directly.
    [Test]
    procedure DirectSubscriberNoWrapper()
    var
        C: Codeunit "NW Direct Cache";
    begin
        if C.State() <> 'Yes,No,Yes,No;0;0;Company Name: ''''' then
            Error('state %1', C.State());
    end;

    // A SingleInstance wrapper.
    [Test]
    procedure SingleInstanceWrapper()
    var
        C: Codeunit "NW Single Wrapper Cache";
    begin
        if C.State() <> 'Yes,No,Yes,No;0;0;Company Name: ''''' then
            Error('state %1', C.State());
    end;

    // A manual wrapper bound by the login subscriber.
    [Test]
    procedure ManualWrapperBoundLocally()
    var
        C: Codeunit "NW Manual Wrapper Cache";
    begin
        if C.State() <> 'Yes,No,Yes,No;0;0;Company Name: ''''' then
            Error('state %1', C.State());
    end;

    // A wrapper subscriber that does more than hand the ask on.
    [Test]
    procedure WrapperWithExtraStatement()
    var
        C: Codeunit "NW Busy Wrapper Cache";
    begin
        if C.State() <> 'Yes,No,Yes,No;0;0;Company Name: ''''' then
            Error('state %1', C.State());
    end;

    // A Text global.
    [Test]
    procedure TextGlobalUnchanged()
    var
        C: Codeunit "NW Text Cache";
    begin
        if C.State() <> 'Yes,No,Yes,No;0;0;Company Name: ''''' then
            Error('state %1', C.State());
    end;

    // A second login subscriber changed it.
    [Test]
    procedure SecondLoginSubscriberTouches()
    var
        C: Codeunit "NW Touched Cache";
    begin
        if C.State() <> 'Yes,No,Yes,Yes;0;0;Company Name: ''''' then
            Error('state %1', C.State());
    end;

    // The filter in filter group 2.
    [Test]
    procedure FilterInGroupTwo()
    var
        C: Codeunit "NW Clear Cache";
    begin
        if C.State() <> 'Yes,No,Yes,No;0;0;' then
            Error('state %1', C.State());
    end;

    [Test]
    procedure ReadsNothing()
    begin
    end;
}
