// Isolated storage that something other than a test changes after OnRun, and a writer that does not declare
// RequiredTestIsolation = Disabled. None of these shapes is measured on BC: a later codeunit that reads a key such a
// call changed answers as main does.

codeunit 78640 "SK Setup"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    begin
        IsolatedStorage.Set('SK-EARLIER', 'v', DataScope::Module);
        IsolatedStorage.Set('SK-OUTSIDE', 'v', DataScope::Module);
    end;

    [Test]
    procedure Sets()
    begin
    end;
}

codeunit 78641 "SK Case" implements ITestContext
{
}

codeunit 78642 "SK Probe"
{
    procedure Expect(K: Text; Want: Text)
    var
        Found: Text;
    begin
        if not IsolatedStorage.Get(K, DataScope::Module, Found) then
            Found := 'absent';
        if Found <> Want then
            Error('%1 is %2, not %3', K, Found, Want);
    end;
}

codeunit 78643 "SK Source Sets" implements ITestDataSource
{
    procedure ListTestCases(DataSetIdentifier: Text; context: DataSourceContext): List of [Text]
    var
        Cases: List of [Text];
    begin
        IsolatedStorage.Set('SK-LISTED', 'l', DataScope::Module);
        Cases.Add('one');
        exit(Cases);
    end;

    procedure GetTestCase(DataSetIdentifier: Text; TestCaseIndex: Integer; TestCaseIdentifier: Text; context: DataSourceContext): Interface ITestContext
    var
        TestCase: Codeunit "SK Case";
    begin
        exit(TestCase);
    end;
}

codeunit 78644 "SK Source Deletes Own" implements ITestDataSource
{
    procedure ListTestCases(DataSetIdentifier: Text; context: DataSourceContext): List of [Text]
    var
        Cases: List of [Text];
    begin
        IsolatedStorage.Delete('SK-ON2', DataScope::Module);
        Cases.Add('one');
        exit(Cases);
    end;

    procedure GetTestCase(DataSetIdentifier: Text; TestCaseIndex: Integer; TestCaseIdentifier: Text; context: DataSourceContext): Interface ITestContext
    var
        TestCase: Codeunit "SK Case";
    begin
        exit(TestCase);
    end;
}

codeunit 78645 "SK Source Deletes Earlier" implements ITestDataSource
{
    procedure ListTestCases(DataSetIdentifier: Text; context: DataSourceContext): List of [Text]
    var
        Cases: List of [Text];
    begin
        IsolatedStorage.Delete('SK-EARLIER', DataScope::Module);
        Cases.Add('one');
        exit(Cases);
    end;

    procedure GetTestCase(DataSetIdentifier: Text; TestCaseIndex: Integer; TestCaseIdentifier: Text; context: DataSourceContext): Interface ITestContext
    var
        TestCase: Codeunit "SK Case";
    begin
        exit(TestCase);
    end;
}

codeunit 78646 "SK Get Case Sets" implements ITestDataSource
{
    procedure ListTestCases(DataSetIdentifier: Text; context: DataSourceContext): List of [Text]
    var
        Cases: List of [Text];
    begin
        Cases.Add('one');
        exit(Cases);
    end;

    procedure GetTestCase(DataSetIdentifier: Text; TestCaseIndex: Integer; TestCaseIdentifier: Text; context: DataSourceContext): Interface ITestContext
    var
        TestCase: Codeunit "SK Case";
    begin
        IsolatedStorage.Set('SK-GOT', 'g', DataScope::Module);
        exit(TestCase);
    end;
}

codeunit 78650 "SK W Source Sets"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    begin
        IsolatedStorage.Set('SK-ON1', 'onrun', DataScope::Module);
    end;

    [TestDataSource(78643, 'Set')]
    procedure Rows(Context: Interface ITestContext)
    begin
    end;
}

codeunit 78651 "SK R Source Sets"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Probe: Codeunit "SK Probe";

    [Test]
    procedure Listed()
    begin
        Probe.Expect('SK-LISTED', 'absent');
    end;

    [Test]
    procedure OnRunKey()
    begin
        Probe.Expect('SK-ON1', 'onrun');
    end;
}

codeunit 78647 "SK W Source Deletes Own"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    begin
        IsolatedStorage.Set('SK-ON2', 'onrun', DataScope::Module);
    end;

    [TestDataSource(78644, 'Set')]
    procedure Rows(Context: Interface ITestContext)
    begin
    end;
}

codeunit 78648 "SK R Source Deletes Own"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Probe: Codeunit "SK Probe";

    [Test]
    procedure OnRunKey()
    begin
        Probe.Expect('SK-ON2', 'absent');
    end;
}

codeunit 78654 "SK W Source Deletes Earlier"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    begin
        IsolatedStorage.Set('SK-ON3', 'onrun', DataScope::Module);
    end;

    [TestDataSource(78645, 'Set')]
    procedure Rows(Context: Interface ITestContext)
    begin
    end;
}

codeunit 78655 "SK R Source Deletes Earlier"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Probe: Codeunit "SK Probe";

    [Test]
    procedure EarlierKey()
    begin
        Probe.Expect('SK-EARLIER', 'absent');
    end;

    [Test]
    procedure OnRunKey()
    begin
        Probe.Expect('SK-ON3', 'onrun');
    end;
}

codeunit 78656 "SK W Get Case Sets"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    begin
        IsolatedStorage.Set('SK-ON4', 'onrun', DataScope::Module);
    end;

    [TestDataSource(78646, 'Set')]
    procedure Rows(Context: Interface ITestContext)
    begin
    end;
}

codeunit 78657 "SK R Get Case Sets"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Probe: Codeunit "SK Probe";

    [Test]
    procedure Got()
    begin
        Probe.Expect('SK-GOT', 'absent');
    end;

    [Test]
    procedure OnRunKey()
    begin
        Probe.Expect('SK-ON4', 'onrun');
    end;
}

/// A writer on 130450 without RequiredTestIsolation: the second run of its OnRun toggles back (the 28 series, minor 5: a
/// standalone probe app, its cell "PW Toggles").
codeunit 78658 "SK W Undeclared Toggle"
{
    Subtype = Test;

    trigger OnRun()
    begin
        if IsolatedStorage.Contains('SK-OUTSIDE', DataScope::Module) then
            IsolatedStorage.Delete('SK-OUTSIDE', DataScope::Module)
        else
            IsolatedStorage.Set('SK-OUTSIDE', 'v', DataScope::Module);
    end;

    [Test]
    procedure Reads()
    var
        Probe: Codeunit "SK Probe";
    begin
        Probe.Expect('SK-OUTSIDE', 'v');
    end;
}

codeunit 78659 "SK R Undeclared Toggle"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Probe: Codeunit "SK Probe";

    // The writer declares no isolation, so its changes are rolled back with it: the key is as "SK Setup" left it.
    [Test]
    procedure ToggledKey()
    begin
        Probe.Expect('SK-OUTSIDE', 'v');
    end;
}

// The writers on the TestRunnerHub, whose keys are followed one by one: a key that GetTestCase sets is not one of them,
// with or without OnRun.

codeunit 78660 "SK Get Hub OnRun Sets" implements ITestDataSource
{
    procedure ListTestCases(DataSetIdentifier: Text; context: DataSourceContext): List of [Text]
    var
        Cases: List of [Text];
    begin
        Cases.Add('one');
        exit(Cases);
    end;

    procedure GetTestCase(DataSetIdentifier: Text; TestCaseIndex: Integer; TestCaseIdentifier: Text; context: DataSourceContext): Interface ITestContext
    var
        TestCase: Codeunit "SK Case";
    begin
        IsolatedStorage.Set('SK-HUB1', 'g', DataScope::Module);
        exit(TestCase);
    end;
}

codeunit 78661 "SK Get Hub Plain Sets" implements ITestDataSource
{
    procedure ListTestCases(DataSetIdentifier: Text; context: DataSourceContext): List of [Text]
    var
        Cases: List of [Text];
    begin
        Cases.Add('one');
        exit(Cases);
    end;

    procedure GetTestCase(DataSetIdentifier: Text; TestCaseIndex: Integer; TestCaseIdentifier: Text; context: DataSourceContext): Interface ITestContext
    var
        TestCase: Codeunit "SK Case";
    begin
        IsolatedStorage.Set('SK-HUB2', 'g', DataScope::Module);
        exit(TestCase);
    end;
}

codeunit 78662 "SK W Hub OnRun"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    trigger OnRun()
    begin
        IsolatedStorage.Set('SK-ON5', 'onrun', DataScope::Module);
    end;

    [TestDataSource(78660, 'Set')]
    procedure Rows(Context: Interface ITestContext)
    begin
    end;
}

codeunit 78663 "SK R Hub OnRun"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Probe: Codeunit "SK Probe";

    [Test]
    procedure Got()
    begin
        Probe.Expect('SK-HUB1', 'g');
    end;
}

codeunit 78664 "SK W Hub Plain"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Probe: Codeunit "SK Probe";

    // Its case reads the key that "SK W Hub OnRun" set, so that its result is flagged.
    [TestDataSource(78661, 'Set')]
    procedure Rows(Context: Interface ITestContext)
    begin
        Probe.Expect('SK-ON5', 'onrun');
    end;
}

codeunit 78665 "SK R Hub Plain"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    var
        Probe: Codeunit "SK Probe";

    [Test]
    procedure Got()
    begin
        Probe.Expect('SK-HUB2', 'g');
    end;
}
