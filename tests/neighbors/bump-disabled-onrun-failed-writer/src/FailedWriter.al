// What a later codeunit finds of isolated storage when a test of a writer with OnRun (runner 130450,
// RequiredTestIsolation = Disabled) changed a key and then passed or failed. BC 28.5: every change a test made is rolled
// back, after a pass, a failure and a Commit alike, so the reader finds what Setup and OnRun left. The writers that fail
// here fail on BC too.
codeunit 78680 "OK F Setup"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    begin
        IsolatedStorage.Set('OK-F-S-DEL', 'setup', DataScope::Module);
        IsolatedStorage.Set('OK-F-S-VAL', 'setup', DataScope::Module);
    end;

    [Test]
    procedure Setup()
    begin
    end;
}

codeunit 78681 "OK F Set Pass"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    begin
        IsolatedStorage.Set('OK-F-A-ON', 'onrun', DataScope::Module);
    end;

    [Test]
    procedure SetsAndPasses()
    begin
        IsolatedStorage.Set('OK-F-A-BODY', 'test', DataScope::Module);
    end;
}

codeunit 78682 "OK F Set Fail"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    begin
        IsolatedStorage.Set('OK-F-B-ON', 'onrun', DataScope::Module);
    end;

    [Test]
    procedure SetsAndFails()
    begin
        IsolatedStorage.Set('OK-F-B-BODY', 'test', DataScope::Module);
        Error('fails on purpose');
    end;
}

codeunit 78683 "OK F Set Commit Fail"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    begin
        IsolatedStorage.Set('OK-F-C-ON', 'onrun', DataScope::Module);
    end;

    [Test]
    procedure SetsCommitsAndFails()
    begin
        IsolatedStorage.Set('OK-F-C-BODY', 'test', DataScope::Module);
        Commit();
        Error('fails on purpose');
    end;
}

codeunit 78684 "OK F Delete Fail"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    begin
        IsolatedStorage.Set('OK-F-D-ON', 'onrun', DataScope::Module);
    end;

    [Test]
    procedure DeletesAndFails()
    begin
        IsolatedStorage.Delete('OK-F-D-ON', DataScope::Module);
        Error('fails on purpose');
    end;
}

codeunit 78685 "OK F Delete Pass"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    begin
        IsolatedStorage.Set('OK-F-E-ON', 'onrun', DataScope::Module);
    end;

    [Test]
    procedure DeletesAndPasses()
    begin
        IsolatedStorage.Delete('OK-F-E-ON', DataScope::Module);
    end;
}

codeunit 78686 "OK F Delete Commit Fail"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    begin
        IsolatedStorage.Set('OK-F-F-ON', 'onrun', DataScope::Module);
    end;

    [Test]
    procedure DeletesCommitsAndFails()
    begin
        IsolatedStorage.Delete('OK-F-F-ON', DataScope::Module);
        Commit();
        Error('fails on purpose');
    end;
}

codeunit 78687 "OK F Earlier Key Fail"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    begin
        IsolatedStorage.Set('OK-F-G-ON', 'onrun', DataScope::Module);
    end;

    [Test]
    procedure ChangesEarlierKeysAndFails()
    begin
        IsolatedStorage.Delete('OK-F-S-DEL', DataScope::Module);
        IsolatedStorage.Set('OK-F-S-VAL', 'test', DataScope::Module);
        Error('fails on purpose');
    end;
}

codeunit 78688 "OK F Reader"
{
    Subtype = Test;

    [Test]
    procedure SetPass_BodyKeyAbsent()
    begin
        Absent('OK-F-A-BODY');
    end;

    [Test]
    procedure SetFail_BodyKeyAbsent()
    begin
        Absent('OK-F-B-BODY');
    end;

    [Test]
    procedure SetCommitFail_BodyKeyAbsent()
    begin
        Absent('OK-F-C-BODY');
    end;

    [Test]
    procedure DeleteFail_OnRunKeyStays()
    begin
        Holds('OK-F-D-ON', 'onrun');
    end;

    [Test]
    procedure DeletePass_OnRunKeyStays()
    begin
        Holds('OK-F-E-ON', 'onrun');
    end;

    [Test]
    procedure DeleteCommitFail_OnRunKeyStays()
    begin
        Holds('OK-F-F-ON', 'onrun');
    end;

    [Test]
    procedure EarlierKeyDeletedByAFailedTestStays()
    begin
        Holds('OK-F-S-DEL', 'setup');
    end;

    [Test]
    procedure EarlierKeyOverwrittenByAFailedTestStays()
    begin
        Holds('OK-F-S-VAL', 'setup');
    end;

    local procedure Absent(Name: Text)
    begin
        if IsolatedStorage.Contains(Name, DataScope::Module) then
            Error('%1 is there', Name);
    end;

    local procedure Holds(Name: Text; Expected: Text)
    var
        Found: Text;
    begin
        if not IsolatedStorage.Get(Name, DataScope::Module, Found) then
            Error('%1 is absent', Name);
        if Found <> Expected then
            Error('%1 = %2', Name, Found);
    end;
}
