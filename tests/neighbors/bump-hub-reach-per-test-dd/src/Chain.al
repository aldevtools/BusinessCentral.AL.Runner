// A data-driven codeunit after a chain member that changed isolated storage (BC 29, runtime 18): ListTestCases reads
// the key the carry left. The read belongs to no test, so the whole codeunit is refused as on main
// (carry_after.rs `PerTest::note_loose`).
codeunit 55400 "HRD B Sets Key"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure B_SetsKey()
    begin
        IsolatedStorage.Set('HRK', 'v', DataScope::Module);
        Commit();
    end;
}

// Data-driven source (BC 29): ListTestCases reads the isolated storage key the carry left, the test calls nothing. The
// read belongs to no test, so it refuses the whole codeunit as on main (carry_after.rs `PerTest::note_loose`).
codeunit 55406 "HR F Case"
implements ITestContext
{
}

codeunit 55407 "HR F Source"
implements ITestDataSource
{
    procedure ListTestCases(DataSetIdentifier: Text; context: DataSourceContext): List of [Text]
    var
        V: Text;
        Cases: List of [Text];
    begin
        if IsolatedStorage.Get('HRK', DataScope::Module, V) then;
        Cases.Add('one');
        exit(Cases);
    end;

    procedure GetTestCase(DataSetIdentifier: Text; TestCaseIndex: Integer; TestCaseIdentifier: Text; context: DataSourceContext): Interface ITestContext
    var
        TestCase: Codeunit "HR F Case";
    begin
        exit(TestCase);
    end;
}

codeunit 55408 "HR F Data Driven"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure F1_PlainNoCall()
    begin
    end;

    [TestDataSource(55407, 'Set')]
    procedure F2_Rows(Context: Interface ITestContext)
    begin
    end;
}
