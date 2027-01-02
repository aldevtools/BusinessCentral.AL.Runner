table 78622 "IK Listed"
{
    fields
    {
        field(1; K; Code[10]) { }
    }
    keys
    {
        key(PK; K) { }
    }
}

codeunit 78630 "IK Case" implements ITestContext
{
}

codeunit 78631 "IK Source" implements ITestDataSource
{
    procedure ListTestCases(DataSetIdentifier: Text; context: DataSourceContext): List of [Text]
    var
        Listed: Record "IK Listed";
        Cases: List of [Text];
    begin
        Listed.K := 'LIST';
        Listed.Insert();
        Cases.Add('one');
        exit(Cases);
    end;

    procedure GetTestCase(DataSetIdentifier: Text; TestCaseIndex: Integer; TestCaseIdentifier: Text; context: DataSourceContext): Interface ITestContext
    var
        TestCase: Codeunit "IK Case";
    begin
        exit(TestCase);
    end;
}

/// Reads "IK Listed", which only its data source writes, and stops before its data-driven test.
codeunit 78632 "IK Stops With Source"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Reads()
    var
        Listed: Record "IK Listed";
    begin
        if Listed.Count() > 1 then
            Error('rows');
    end;

    [Test]
    procedure Stops_Fails()
    var
        Gate: Record "IK Gate";
    begin
        Gate.FindFirst();
    end;

    [TestDataSource(78631, 'Set')]
    procedure Rows(Context: Interface ITestContext)
    begin
    end;
}

codeunit 78633 "IK Reads Listed"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RowsOfASource_MainAnswer()
    var
        Listed: Record "IK Listed";
    begin
        if Listed.Count() > 1 then
            Error('rows');
    end;
}

table 78623 "IK Gate"
{
    fields
    {
        field(1; K; Code[10]) { }
    }
    keys
    {
        key(PK; K) { }
    }
}
