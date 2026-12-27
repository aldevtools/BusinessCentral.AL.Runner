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
