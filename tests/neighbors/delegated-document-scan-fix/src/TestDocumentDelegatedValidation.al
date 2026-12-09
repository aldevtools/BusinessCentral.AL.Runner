// BC Documentation: https://learn.microsoft.com/dynamics365/business-central/dev-itpro/developer/methods-auto/testpage/testpage-opennew-method
// Scope: in-scope (Cloud-compatible)
// BC versions: 27.5, 28.5, 29.0
// Fixtures used: local Document pages, header and line tables, and a codeunit that looks up the saved header.

codeunit 69839 "PAG Delegated Scan Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure TestPage_OpenNew_DelegatedValidationFindsStoredHeader()
    var
        Document: TestPage "PAG Delegated Scan Document";
    begin
        Initialize();

        Document.OpenNew();
        Document.Scan.Value('SCANNED');
        AssertStoredScan('DOC-01');
        Document.Close();
    end;

    [Test]
    procedure TestPage_OpenNew_DelegatedValidationWithUpdateFindsStoredHeader()
    var
        Document: TestPage "PAG Delegated Scan Refresh";
    begin
        Initialize();

        Document.OpenNew();
        if Document.Marker.Value() <> '' then
            Error('Expected the new header marker to be blank.');
        Document.Scan.Value('SCANNED');
        AssertStoredScan('DOC-01');
        Document.Close();
    end;

    [Test]
    procedure TestPage_OpenNew_DelegatedValidationWithPartsFindsStoredHeader()
    var
        Document: TestPage "PAG Delegated Scan Linked";
    begin
        Initialize();

        Document.OpenNew();
        Document.Scan.Value('SCANNED');
        AssertStoredScan('DOC-01');
        Document.Close();
    end;

    [Test]
    procedure TestPage_OpenNew_WithPartsAndFieldReadFindsStoredHeaderInValidation()
    var
        Document: TestPage "PAG Delegated Scan Linked";
    begin
        Initialize();

        Document.OpenNew();
        if Document.Marker.Value() <> '' then
            Error('Expected the new header marker to be blank.');
        Document.Scan.Value('SCANNED');
        AssertStoredScan('DOC-01');
        Document.Close();
    end;

    [Test]
    procedure TestPage_OpenEdit_DelegatedValidationUpdatesExistingHeader()
    var
        Header: Record "PAG Delegated Scan Header";
        Document: TestPage "PAG Delegated Scan Document";
    begin
        Initialize();

        Header."No." := 'EXISTING';
        Header.Payload := 'ORIGINAL';
        Header.Insert(true);
        Document.OpenEdit();
        Document.Scan.Value('SCANNED');
        AssertStoredScan('EXISTING');
        Document.Close();
    end;

    [Test]
    procedure TestPage_OpenNew_DelayedInsertDoesNotStoreHeaderBeforeValidation()
    var
        Document: TestPage "PAG Delegated Scan Delayed";
    begin
        Initialize();

        Document.OpenNew();
        asserterror Document.Scan.Value('SCANNED');
        if StrPos(GetLastErrorText(), 'Stored header was missing during validation.') = 0 then
            Error('Expected the delegated lookup to report a missing header. Got %1.', GetLastErrorText());
        Document.Close();
    end;

    local procedure Initialize()
    var
        Header: Record "PAG Delegated Scan Header";
        Line: Record "PAG Delegated Scan Line";
        Extra: Record "PAG Delegated Scan Extra Row";
        Observed: Record "PAG Delegated Scan Event Row";
    begin
        Extra.DeleteAll();
        Observed.DeleteAll();
        Line.DeleteAll();
        Header.DeleteAll();
    end;

    local procedure AssertStoredScan(ExpectedNo: Code[20])
    var
        Header: Record "PAG Delegated Scan Header";
    begin
        Header.Get(ExpectedNo);
        if Header.Payload <> 'SCANNED' then
            Error('Expected the delegated validation to store SCANNED. Got %1.', Header.Payload);
        if Header.Count() <> 1 then
            Error('Expected exactly one stored header.');
    end;

    [Test]
    procedure TestPage_OpenNew_PlainMarkerRead_FindsStoredHeader()
    var
        Document: TestPage "PAG Delegated Scan Document";
    begin
        Initialize();

        Document.OpenNew();
        if Document.Marker.Value() <> '' then
            Error('Expected the new header marker to be blank.');
        Document.Scan.Value('SCANNED');
        AssertStoredScan('DOC-01');
        Document.Close();
    end;

    [Test]
    procedure TestPage_OpenNew_PlainMarkerTwice_FindsStoredHeader()
    var
        Document: TestPage "PAG Delegated Scan Document";
    begin
        Initialize();

        Document.OpenNew();
        if Document.Marker.Value() <> '' then
            Error('Expected the new header marker to be blank.');
        if Document.Marker.Value() <> '' then
            Error('Expected the second read to find a blank marker.');
        Document.Scan.Value('SCANNED');
        AssertStoredScan('DOC-01');
        Document.Close();
    end;

    [Test]
    procedure TestPage_OpenNew_RefreshDirect_FindsStoredHeader()
    var
        Document: TestPage "PAG Delegated Scan Refresh";
    begin
        Initialize();

        Document.OpenNew();
        Document.Scan.Value('SCANNED');
        AssertStoredScan('DOC-01');
        Document.Close();
    end;

    [Test]
    procedure TestPage_OpenNew_RefreshMarkerTwice_FindsStoredHeader()
    var
        Document: TestPage "PAG Delegated Scan Refresh";
    begin
        Initialize();

        Document.OpenNew();
        if Document.Marker.Value() <> '' then
            Error('Expected the new header marker to be blank.');
        if Document.Marker.Value() <> '' then
            Error('Expected the second read to find a blank marker.');
        Document.Scan.Value('SCANNED');
        AssertStoredScan('DOC-01');
        Document.Close();
    end;

    [Test]
    procedure TestPage_OpenNew_LinkedDirect_FindsStoredHeader()
    var
        Document: TestPage "PAG Delegated Scan Parts Only";
    begin
        Initialize();

        Document.OpenNew();
        Document.Scan.Value('SCANNED');
        AssertStoredScan('DOC-01');
        Document.Close();
    end;

    [Test]
    procedure TestPage_OpenNew_LinkedMarkerRead_FindsStoredHeader()
    var
        Document: TestPage "PAG Delegated Scan Parts Only";
    begin
        Initialize();

        Document.OpenNew();
        if Document.Marker.Value() <> '' then
            Error('Expected the new header marker to be blank.');
        Document.Scan.Value('SCANNED');
        AssertStoredScan('DOC-01');
        Document.Close();
    end;

    [Test]
    procedure TestPage_OpenNew_LinkedMarkerTwice_FindsStoredHeader()
    var
        Document: TestPage "PAG Delegated Scan Parts Only";
    begin
        Initialize();

        Document.OpenNew();
        if Document.Marker.Value() <> '' then
            Error('Expected the new header marker to be blank.');
        if Document.Marker.Value() <> '' then
            Error('Expected the second read to find a blank marker.');
        Document.Scan.Value('SCANNED');
        AssertStoredScan('DOC-01');
        Document.Close();
    end;

    [Test]
    procedure TestPage_OpenNew_LinkedRefreshMarkerTwice_FindsStoredHeader()
    var
        Document: TestPage "PAG Delegated Scan Linked";
    begin
        Initialize();

        Document.OpenNew();
        if Document.Marker.Value() <> '' then
            Error('Expected the new header marker to be blank.');
        if Document.Marker.Value() <> '' then
            Error('Expected the second read to find a blank marker.');
        Document.Scan.Value('SCANNED');
        AssertStoredScan('DOC-01');
        Document.Close();
    end;

    [Test]
    procedure TestPage_OpenNew_KeyRead_FindsStoredHeader()
    var
        Document: TestPage "PAG Delegated Scan Document";
    begin
        Initialize();

        Document.OpenNew();
        if Document.DocumentNo.Value() <> '' then
            Error('Expected the draft key to be blank before validation.');
        Document.Scan.Value('SCANNED');
        AssertStoredScan('DOC-01');
        Document.Close();
    end;

    [Test]
    procedure TestPage_OpenNew_ScanFromTestHelper_FindsStoredHeader()
    var
        Document: TestPage "PAG Delegated Scan Document";
    begin
        Initialize();

        Document.OpenNew();
        ScanFromHelper(Document);
        AssertStoredScan('DOC-01');
        Document.Close();
    end;

    [Test]
    procedure TestPage_RunObjectCreateTrapped_ScanFindsStoredHeader()
    var
        Line: Record "PAG Delegated Scan Line";
        Launcher: TestPage "PAG Delegated Scan Launcher";
        Document: TestPage "PAG Delegated Scan Document";
    begin
        Initialize();

        Line."Header No." := 'LAUNCHER';
        Line."Line No." := 1;
        Line.Insert();
        Launcher.OpenView();
        Document.Trap();
        Launcher.CreateDocument.Invoke();
        Document.Scan.Value('SCANNED');
        AssertStoredScan('DOC-01');
        Document.Close();
        Launcher.Close();
    end;

    [Test]
    procedure TestPage_OpenNew_BlankScan_StoresOneHeader()
    var
        Header: Record "PAG Delegated Scan Header";
        Document: TestPage "PAG Delegated Scan Document";
    begin
        Initialize();

        Document.OpenNew();
        Document.Scan.Value('');
        if Header.Count() <> 1 then
            Error('Expected one stored header after typing a blank scan. Got %1.', Header.Count());
        Document.Close();
    end;

    local procedure ScanFromHelper(var Document: TestPage "PAG Delegated Scan Document")
    begin
        Document.Scan.Value('SCANNED');
    end;

    [Test]
    procedure Neighbor_FindFirstLookup()
    var
        Document: TestPage "PAG Delegated Scan FindFirst";
    begin
        Initialize();

        Document.OpenNew();
        Document.Scan.Value('SCANNED');
        Document.Close();
    end;

    [Test]
    procedure Neighbor_ModifyWithTrigger()
    var
        Document: TestPage "PAG Delegated Scan ModifyTrue";
    begin
        Initialize();

        Document.OpenNew();
        Document.Scan.Value('SCANNED');
        Document.Close();
    end;

    [Test]
    procedure Neighbor_UpdateWithSave()
    var
        Document: TestPage "PAG Delegated Scan UpdateTrue";
    begin
        Initialize();

        Document.OpenNew();
        Document.Scan.Value('SCANNED');
        Document.Close();
    end;

    [Test]
    procedure Neighbor_UpdateDefault()
    var
        Document: TestPage "PAG Delegated Scan Update";
    begin
        Initialize();

        Document.OpenNew();
        Document.Scan.Value('SCANNED');
        Document.Close();
    end;

    [Test]
    procedure Neighbor_SingleLinkedPart()
    var
        Document: TestPage "PAG Delegated Scan SinglePart";
    begin
        Initialize();

        Document.OpenNew();
        Document.Scan.Value('SCANNED');
        Document.Close();
    end;

    [Test]
    procedure Neighbor_IntegerMarker()
    var
        Document: TestPage "PAG Delegated Scan IntMarker";
    begin
        Initialize();

        Document.OpenNew();
        Document.Scan.Value('SCANNED');
        Document.Close();
    end;

    [Test]
    procedure Neighbor_InsertWithSecondStatement()
    var
        Document: TestPage "PAG Delegated Scan Extra Page";
    begin
        Initialize();

        Document.OpenNew();
        Document.Scan.Value('SCANNED');
        Document.Close();
    end;

    [Test]
    procedure Neighbor_InsertWithSubscriber()
    var
        Document: TestPage "PAG Delegated Scan Event Page";
    begin
        Initialize();

        Document.OpenNew();
        Document.Scan.Value('SCANNED');
        Document.Close();
    end;

    [Test]
    procedure Neighbor_StoredHeaderBeforeOpenNew()
    var
        Document: TestPage "PAG Delegated Scan Document";
        Header: Record "PAG Delegated Scan Header";
    begin
        Initialize();

        Header."No." := 'EXISTING';
        Header.Insert(false);
        Document.OpenNew();
        Document.Scan.Value('SCANNED');
        Document.Close();
    end;

    [Test]
    procedure Neighbor_LinkedRowForAnotherHeader()
    var
        Document: TestPage "PAG Delegated Scan Linked";
        Line: Record "PAG Delegated Scan Line";
    begin
        Initialize();

        Line."Header No." := 'OTHER';
        Line."Line No." := 1;
        Line.Insert();
        Document.OpenNew();
        Document.Scan.Value('SCANNED');
        Document.Close();
    end;

    [Test]
    procedure Neighbor_AssertErrorAroundScan()
    var
        Document: TestPage "PAG Delegated Scan Document";
    begin
        Initialize();

        Document.OpenNew();
        asserterror Document.Scan.Value('SCANNED');
        if StrPos(GetLastErrorText(), 'Stored header was missing during validation.') = 0 then
            Error('Expected the missing-header validation error. Got %1.', GetLastErrorText());
        Document.Close();
    end;

    [Test]
    procedure Neighbor_ReadAfterScan()
    var
        Document: TestPage "PAG Delegated Scan Document";
    begin
        Initialize();

        Document.OpenNew();
        Document.Scan.Value('SCANNED');
        if Document.DocumentNo.Value() <> 'DOC-01' then
            Error('Expected the header number after the scan.');
        Document.Close();
    end;
}
