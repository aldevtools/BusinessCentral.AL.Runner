codeunit 78710 "PB Partial Writer"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure PartialFails()
    var
        R: Record "PB Partial Row";
        Id: Integer;
    begin
        StartSession(Id, Codeunit::"PB Quiet Session");
        R.K := 'P';
        R.Insert();
        Commit();
        Error('boom');
    end;
}

codeunit 78711 "PB Whole Writer"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure WholeWrites()
    var
        R: Record "PB Whole Row";
    begin
        R.K := 'W';
        R.Insert();
        Commit();
    end;
}

codeunit 78712 "PB Sequence Writer"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure SequenceMade()
    begin
        NumberSequence.Insert('PB_WHOLE', 5, 1);
        Commit();
    end;
}

// The test fails before StartSession, so no session starts here.
codeunit 78709 "PB Partial Namer"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure PartialNames()
    var
        Named: Record "PB Named Row";
        Id: Integer;
    begin
        if Named.IsEmpty() then;
        Error('named');
        StartSession(Id, Codeunit::"PB Quiet Session");
    end;
}

codeunit 78724 "PB Named Row Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReaderOfATableThePartialCodeunitOnlyReads()
    var
        R: Record "PB Named Row";
    begin
        if R.IsEmpty() then;
    end;
}

codeunit 78720 "PB Whole Row Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReaderOfALaterWholeCodeunitsTable()
    var
        R: Record "PB Whole Row";
    begin
        if R.Count() <> 1 then
            Error('%1 rows', R.Count());
    end;
}

codeunit 78721 "PB Sequence Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReaderOfALaterWholeCodeunitsSequence()
    var
        N: BigInteger;
    begin
        N := NumberSequence.Next('PB_WHOLE');
        if N <> 5 then
            Error('%1', N);
    end;
}

codeunit 78722 "PB Partial Row Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReaderOfThePartialCodeunitsTable()
    var
        R: Record "PB Partial Row";
    begin
        if R.IsEmpty() then;
    end;
}

codeunit 78723 "PB Opened Row Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReaderOfTheStartedSessionsOpenTable()
    var
        R: Record "PB Opened Row";
    begin
        if R.IsEmpty() then;
    end;
}

// It stops before its tests, so the stores its opens can change are not known: an earlier codeunit of the chain changed one. It
// runs after every other codeunit that starts a session, whose open would read a step that is not known, and after the readers of
// what those left.
codeunit 78730 "PB Stopped Chain"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    var
        Step: Record "PB Chain Step";
        Id: Integer;
    begin
        Step.K := 1;
        Step.Insert();
        Commit();
        StartSession(Id, Codeunit::"PB Quiet Session");
        Error('stopped');
    end;

    [Test]
    procedure NeverRuns()
    begin
    end;
}

codeunit 78731 "PB Undone Row Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReaderOfATableAnUndoneOpenWrote()
    var
        R: Record "PB Undone Row";
    begin
        if R.IsEmpty() then;
    end;
}

codeunit 78732 "PB Undone Sequence Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReaderOfASequenceAnUndoneOpenMade()    begin
        if NumberSequence.Exists('PB_UNDONE') then;
    end;
}

codeunit 78733 "PB Undone Key Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Function;

    [Test]
    procedure ReaderOfAKeyAnUndoneOpenSet()
    begin
        if IsolatedStorage.Contains('PB_UNDONE') then;
    end;
}
