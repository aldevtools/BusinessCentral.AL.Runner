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

    [Test]
    procedure TestPage_OpenNew_WithPartsAndTwoFieldReads()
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


    local procedure Initialize()
    var
        Header: Record "PAG Delegated Scan Header";
        Line: Record "PAG Delegated Scan Line";
    begin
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
}
