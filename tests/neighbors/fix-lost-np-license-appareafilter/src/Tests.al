// Neighbors of the List of [Enum] login cache gate (assumption partner-login-enum-list-cache): each test reads one cache of
// NL Partner as its login left it. The expected values are the ones the runner gives; only UntouchedList's and FilledList's
// shapes are measured on BC (probe branch probe-login-cache-unchanged-list-9699).
codeunit 61530 "NL Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
    end;
}

codeunit 61531 "NL Cache Tests"
{
    Subtype = Test;

    // The probe's shape: one Boolean set, the list untouched (cell Filter).
    [Test]
    procedure UntouchedList()
    var
        C: Codeunit "NL Untouched";
    begin
        if C.State() <> 'No,No,Yes,0' then
            Error('state %1', C.State());
    end;

    // The list filled at login, of an extensible enum (cell Filled).
    [Test]
    procedure FilledList()
    var
        C: Codeunit "NL Filled";
    begin
        if C.State() <> 'No,No,Yes,1' then
            Error('state %1', C.State());
    end;

    // A list of an enum of another app.
    [Test]
    procedure ForeignEnumList()
    var
        C: Codeunit "NL Foreign Enum";
    begin
        if C.State() <> 'No,No,Yes,0' then
            Error('state %1', C.State());
    end;

    // A list of an enum that an enumextension of this app extends.
    [Test]
    procedure ExtendedEnumList()
    var
        C: Codeunit "NL Extended Enum";
    begin
        if C.State() <> 'No,No,Yes,0' then
            Error('state %1', C.State());
    end;

    // An Integer next to the list.
    [Test]
    procedure IntegerNextToList()
    var
        C: Codeunit "NL Integer Too";
    begin
        if C.State() <> 'No,No,Yes,0' then
            Error('state %1', C.State());
    end;

    // A Label with a Comment instead of Locked = true.
    [Test]
    procedure CommentLabel()
    var
        C: Codeunit "NL Comment Label";
    begin
        if C.State() <> 'No,No,Yes,0' then
            Error('state %1', C.State());
    end;

    // The Boolean changed in the insert raise of the login's write.
    [Test]
    procedure ChangedInInsertRaise()
    var
        C: Codeunit "NL Insert Raise";
    begin
        if C.State() <> 'No,No,Yes,0' then
            Error('state %1', C.State());
    end;

    // Two login subscribers of the app changed it.
    [Test]
    procedure TwoSubscribers()
    var
        C: Codeunit "NL Two Subs";
    begin
        if C.State() <> 'No,No,Yes,1' then
            Error('state %1', C.State());
    end;

    // A test that reads no cache.
    [Test]
    procedure ReadsNothing()
    begin
    end;
}

codeunit 61532 "NL Cache Tests B"
{
    Subtype = Test;

    // A reader of the mark in a second test codeunit (probe test UlB_T1_SecondCodeunit).
    [Test]
    procedure UntouchedListSecondCodeunit()
    var
        C: Codeunit "NL Untouched";
    begin
        if C.State() <> 'No,No,Yes,0' then
            Error('state %1', C.State());
    end;
}

enumextension 61533 "NL Extended Module Ext" extends "NL Extended Module"
{
    value(61533; Extra) { }
}
