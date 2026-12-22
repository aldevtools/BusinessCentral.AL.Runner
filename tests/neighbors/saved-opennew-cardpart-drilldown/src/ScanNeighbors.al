// Corpus PR 2373 measures the successful read-only calls before the drilldown. Other writes still end the sequence.
codeunit 59100 "Scan Neighbors"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure SetValueFirst()
    var
        Document: TestPage "PAG ON Refresh Document";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.SetValue('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure TwoEarlierScans()
    var
        Document: TestPage "PAG ON Refresh Document";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-0');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure OtherControlFirst()
    var
        Document: TestPage "PAG ON Refresh Document";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Description.Value('OTHER');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure NoEarlierScan()
    var
        Document: TestPage "PAG ON Refresh Document";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure SetValueSecond()
    var
        Document: TestPage "PAG ON Refresh Document";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.SetValue('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure SecondDrilldown()
    var
        Document: TestPage "PAG ON Refresh Document";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure DescriptionBetween()
    var
        Document: TestPage "PAG ON Refresh Document";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Description.Value('CHANGED');
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure EditExisting()
    var
        Document: TestPage "PAG ON Refresh Document";
    begin
        Initialize();
        OpenExisting(Document);
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure HostLogsAfterGet()
    var
        Document: TestPage "Scan Host 59109";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure NoCurrentRowTrigger()
    var
        Document: TestPage "Scan Host 59110";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure MissingSecondLines()
    var
        Document: TestPage "Scan Host 59111";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure ThirdLines()
    var
        Document: TestPage "Scan Host 59112";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure ValidationWithoutRecord()
    var
        Document: TestPage "Scan Host 59113";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure ValidationWithoutUpdate()
    var
        Document: TestPage "Scan Host 59114";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure FailedFirstScan()
    var
        Document: TestPage "Scan Host 59115";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        asserterror Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure BoundedTextScan()
    var
        Document: TestPage "Scan Host 59116";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure CodeScan()
    var
        Document: TestPage "Scan Host 59117";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure NoValidation()
    var
        Document: TestPage "Scan Host 59118";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure ReadOnlyScan()
    var
        Document: TestPage "Scan Host 59119";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure DisabledScan()
    var
        Document: TestPage "Scan Host 59120";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure InvisibleScan()
    var
        Document: TestPage "Scan Host 59121";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        asserterror Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        asserterror Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure AdditionalField()
    var
        Document: TestPage "Scan Host 59122";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure AdditionalPart()
    var
        Document: TestPage "Scan Host 59123";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure ExtensionValidation()
    var
        Document: TestPage "Scan Host 59124";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure ExtensionAction()
    var
        Document: TestPage "Scan Host 59125";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure HeaderModifyTrigger()
    var
        Document: TestPage "Scan Host 59126";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure HeaderSubscriber()
    var
        Document: TestPage "Scan Host 59127";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure ExtendedCue()
    var
        Document: TestPage "Scan Host 59128";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure OtherFieldChanged()
    var
        Document: TestPage "Scan Host 59129";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure IntegerKey()
    var
        Document: TestPage "Scan Host 59130";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue(1);
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    [HandlerFunctions('HandleModal')]
    procedure ModalRoute()
    var
        Header: Record "PAG ON Refresh Header";
    begin
        Initialize();
        Header."No." := 'HOST';
        Header.Insert(true);
        Page.RunModal(Page::"PAG ON Refresh Document", Header);
    end;

    [ModalPageHandler]
    procedure HandleModal(var Document: TestPage "PAG ON Refresh Document")
    begin
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.OK().Invoke();
    end;

    [Test]
    procedure NoPackageAssertion()
    var
        Document: TestPage "PAG ON Refresh Document";
        Header: Record "PAG ON Refresh Header";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Header.Get('HOST');
        Header.TestField("Scanned Package", 'SECOND');
        Document.Close();
    end;

    [Test]
    procedure TwoPackageAssertions()
    var
        Document: TestPage "PAG ON Refresh Document";
        Header: Record "PAG ON Refresh Header";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Header.Get('HOST');
        Header.TestField("Scanned Package", 'SECOND');
        Document.Close();
    end;

    [Test]
    procedure DifferentAssertion()
    var
        Document: TestPage "PAG ON Refresh Document";
        Header: Record "PAG ON Refresh Header";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.Description.AssertEquals('READY');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Header.Get('HOST');
        Header.TestField("Scanned Package", 'SECOND');
        Document.Close();
    end;

    [Test]
    procedure FailedPackageAssertion()
    var
        Document: TestPage "PAG ON Refresh Document";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        asserterror Document.PackageCode.AssertEquals('SECOND');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure ValueBeforeDrilldown()
    var
        Header: Record "PAG ON Refresh Header";
        Document: TestPage "PAG ON Refresh Document";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.Description.Value('CHANGED');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Header.Get('HOST');
        Header.TestField("Scanned Package", 'FIRST');
        Document.Close();
    end;

    [Test]
    procedure SetValueBeforeDrilldown()
    var
        Header: Record "PAG ON Refresh Header";
        Document: TestPage "PAG ON Refresh Document";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.Description.SetValue('CHANGED');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Header.Get('HOST');
        Header.TestField("Scanned Package", 'FIRST');
        Document.Close();
    end;

    [Test]
    procedure FirstBeforeDrilldown()
    var
        Header: Record "PAG ON Refresh Header";
        Document: TestPage "PAG ON Refresh Document";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.First();
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Header.Get('HOST');
        Header.TestField("Scanned Package", 'SECOND');
        Document.Close();
    end;

    [Test]
    procedure InvokeBeforeDrilldown()
    var
        Document: TestPage "Scan Host 59125";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.Extra.Invoke();
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure OtherPartBeforeDrilldown()
    var
        Document: TestPage "PAG ON Refresh Document";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.FirstLines.First();
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Document.Close();
    end;

    [Test]
    procedure ReadAfterDrilldown()
    var
        Document: TestPage "PAG ON Refresh Document";
        Header: Record "PAG ON Refresh Header";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        Document.PackageActions.NewPackage.DrillDown();
        if Document.Description.Value() <> 'READY' then
            Error('Description changed.');
        Document.Scan.Value('ORDER-2');
        Header.Get('HOST');
        Header.TestField("Scanned Package", 'FIRST');
        Document.Close();
    end;

    [Test]
    procedure ScanReads1()
    var
        Document: TestPage "PAG ON Refresh Document";
        Index: Integer;
        Observed: Text;
        Header: Record "PAG ON Refresh Header";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        for Index := 1 to 1 do
            Observed := Document.Scan.Value();
        if Observed <> '' then
            Error('Unexpected field value.');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Header.Get('HOST');
        Header.TestField("Scanned Package", 'SECOND');
        Document.Close();
    end;

    [Test]
    procedure ScanReads2()
    var
        Document: TestPage "PAG ON Refresh Document";
        Index: Integer;
        Observed: Text;
        Header: Record "PAG ON Refresh Header";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        for Index := 1 to 2 do
            Observed := Document.Scan.Value();
        if Observed <> '' then
            Error('Unexpected field value.');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Header.Get('HOST');
        Header.TestField("Scanned Package", 'SECOND');
        Document.Close();
    end;

    [Test]
    procedure ScanReads256()
    var
        Document: TestPage "PAG ON Refresh Document";
        Index: Integer;
        Observed: Text;
        Header: Record "PAG ON Refresh Header";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        for Index := 1 to 256 do
            Observed := Document.Scan.Value();
        if Observed <> '' then
            Error('Unexpected field value.');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Header.Get('HOST');
        Header.TestField("Scanned Package", 'SECOND');
        Document.Close();
    end;

    [Test]
    procedure ScanReads257()
    var
        Document: TestPage "PAG ON Refresh Document";
        Index: Integer;
        Observed: Text;
        Header: Record "PAG ON Refresh Header";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        for Index := 1 to 257 do
            Observed := Document.Scan.Value();
        if Observed <> '' then
            Error('Unexpected field value.');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Header.Get('HOST');
        Header.TestField("Scanned Package", 'SECOND');
        Document.Close();
    end;

    [Test]
    procedure DescriptionReads1()
    var
        Document: TestPage "PAG ON Refresh Document";
        Index: Integer;
        Observed: Text;
        Header: Record "PAG ON Refresh Header";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        for Index := 1 to 1 do
            Observed := Document.Description.Value();
        if Observed <> 'READY' then
            Error('Unexpected field value.');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Header.Get('HOST');
        Header.TestField("Scanned Package", 'SECOND');
        Document.Close();
    end;

    [Test]
    procedure DescriptionReads2()
    var
        Document: TestPage "PAG ON Refresh Document";
        Index: Integer;
        Observed: Text;
        Header: Record "PAG ON Refresh Header";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        for Index := 1 to 2 do
            Observed := Document.Description.Value();
        if Observed <> 'READY' then
            Error('Unexpected field value.');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Header.Get('HOST');
        Header.TestField("Scanned Package", 'SECOND');
        Document.Close();
    end;

    [Test]
    procedure DescriptionReads256()
    var
        Document: TestPage "PAG ON Refresh Document";
        Index: Integer;
        Observed: Text;
        Header: Record "PAG ON Refresh Header";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        for Index := 1 to 256 do
            Observed := Document.Description.Value();
        if Observed <> 'READY' then
            Error('Unexpected field value.');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Header.Get('HOST');
        Header.TestField("Scanned Package", 'SECOND');
        Document.Close();
    end;

    [Test]
    procedure ScanAfterManyReads()
    var
        Document: TestPage "PAG ON Refresh Document";
        Index: Integer;
        Observed: Text;
        Header: Record "PAG ON Refresh Header";
    begin
        Initialize();
        Document.OpenNew();
        Document.No.SetValue('HOST');
        Document.Description.SetValue('READY');
        Document.Scan.Value('ORDER-1');
        Document.PackageCode.AssertEquals('FIRST');
        for Index := 1 to 257 do
            Observed := Document.Description.Value();
        if Observed <> 'READY' then
            Error('Unexpected field value.');
        Document.PackageActions.NewPackage.DrillDown();
        Document.Scan.Value('ORDER-2');
        Header.Get('HOST');
        Header.TestField("Scanned Package", 'SECOND');
        Document.Close();
    end;

    local procedure OpenExisting(var Document: TestPage "PAG ON Refresh Document")
    var
        Header: Record "PAG ON Refresh Header";
    begin
        Header."No." := 'HOST';
        Header.Insert(true);
        Document.OpenEdit();
    end;

    local procedure Initialize()
    var
        Header: Record "PAG ON Refresh Header";
        Line: Record "PAG ON Refresh Line";
    begin
        Line.DeleteAll();
        Header.DeleteAll();
    end;
}
