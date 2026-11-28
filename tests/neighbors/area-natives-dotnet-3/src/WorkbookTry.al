dotnet
{
    assembly("Microsoft.Dynamics.Nav.OpenXml")
    {
        type("Microsoft.Dynamics.Nav.OpenXml.Spreadsheet.WorkbookReader"; "NB WorkbookReader") { }
    }
}

table 51306 "NB Blob Row"
{
    TableType = Temporary;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Content; Blob) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 51305 "NB Workbook Try Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // The shape of al-runner issue 8251 (measured on BC 29.0 through Excel Buffer.GetSheetsNameListFromStream), with the
    // WorkbookReader.Open call written here: the try function returns false.
    [Test]
    procedure TryFunctionCatchesANonWorkbookStream()
    var
        TempBlob: Record "NB Blob Row";
        OutStream: OutStream;
    begin
        TempBlob.Content.CreateOutStream(OutStream);
        OutStream.WriteText('this is plain text, not a workbook');
        if TryReadSheetNames(TempBlob) then
            Error('Reading the sheet names of a text file should fail.');
    end;

    // Neighbors: one fact changed each; main's refusal stays.
    [Test]
    procedure Neighbor_TryThenReadText()
    var
        TempBlob: Record "NB Blob Row";
    begin
        FillText(TempBlob);
        if TryReadSheetNames(TempBlob) then
            Error('should fail');
        if GetLastErrorText() = '' then
            Error('no text');
    end;

    [Test]
    procedure Neighbor_AssertErrorTextNotRead()
    var
        TempBlob: Record "NB Blob Row";
    begin
        FillText(TempBlob);
        asserterror ReadSheetNames(TempBlob);
    end;

    [Test]
    procedure Neighbor_TryInsideAssertError()
    var
        TempBlob: Record "NB Blob Row";
    begin
        FillText(TempBlob);
        asserterror begin
            if TryReadSheetNames(TempBlob) then;
            Error('after the try');
        end;
    end;

    [Test]
    procedure Neighbor_PlainCall()
    var
        TempBlob: Record "NB Blob Row";
    begin
        FillText(TempBlob);
        ReadSheetNames(TempBlob);
    end;

    [Test]
    procedure Neighbor_TryInsideTry()
    var
        TempBlob: Record "NB Blob Row";
    begin
        FillText(TempBlob);
        if TryOuter(TempBlob) then
            Error('should fail');
    end;

    [Test]
    procedure Neighbor_TryResultNotUsed()
    var
        TempBlob: Record "NB Blob Row";
    begin
        FillText(TempBlob);
        asserterror begin
            TryReadSheetNames(TempBlob);
            Error('after the try');
        end;
    end;

    // The test's own InStream goes into the try; where it stands after the failed Open is not measured: EOS refuses.
    [Test]
    procedure Neighbor_ReadStreamAfterTry()
    var
        TempBlob: Record "NB Blob Row";
        InStream: InStream;
    begin
        FillText(TempBlob);
        TempBlob.Content.CreateInStream(InStream);
        if TryOpen(InStream) then
            Error('should fail');
        if InStream.EOS() then
            Error('never');
    end;

    // The same, read as text after the try (a CSV fallback).
    [Test]
    procedure Neighbor_ReadTextAfterTry()
    var
        TempBlob: Record "NB Blob Row";
        InStream: InStream;
        Line: Text;
    begin
        FillText(TempBlob);
        TempBlob.Content.CreateInStream(InStream);
        if TryOpen(InStream) then
            Error('should fail');
        InStream.ReadText(Line);
        if Line = '' then
            Error('empty');
    end;

    // A new stream on the same Blob after the try is a new stream: it reads from the start.
    [Test]
    procedure Neighbor_NewStreamAfterTry()
    var
        TempBlob: Record "NB Blob Row";
        InStream: InStream;
        Line: Text;
    begin
        FillText(TempBlob);
        TempBlob.Content.CreateInStream(InStream);
        if TryOpen(InStream) then
            Error('should fail');
        TempBlob.Content.CreateInStream(InStream);
        InStream.ReadText(Line);
        if Line <> 'this is plain text, not a workbook' then
            Error('read: %1', Line);
    end;

    // An OutStream sent to Open: the report sends one InStream; main's refusal stays.
    [Test]
    procedure Neighbor_OpenOutStream()
    var
        TempBlob: Record "NB Blob Row";
        OutStream: OutStream;
    begin
        TempBlob.Content.CreateOutStream(OutStream);
        if TryOpenOut(OutStream) then
            Error('should fail');
    end;

    [TryFunction]
    local procedure TryOpen(var InStream: InStream)
    var
        Reader: DotNet "NB WorkbookReader";
    begin
        Reader := Reader.Open(InStream);
    end;

    [TryFunction]
    local procedure TryOpenOut(var OutStream: OutStream)
    var
        Reader: DotNet "NB WorkbookReader";
    begin
        Reader := Reader.Open(OutStream);
    end;

    local procedure FillText(var TempBlob: Record "NB Blob Row")
    var
        OutStream: OutStream;
    begin
        TempBlob.Content.CreateOutStream(OutStream);
        OutStream.WriteText('this is plain text, not a workbook');
    end;

    [TryFunction]
    local procedure TryOuter(var TempBlob: Record "NB Blob Row")
    begin
        if not TryReadSheetNames(TempBlob) then
            Error('inner try failed');
    end;

    [TryFunction]
    local procedure TryReadSheetNames(var TempBlob: Record "NB Blob Row")
    var
        Reader: DotNet "NB WorkbookReader";
        InStream: InStream;
    begin
        TempBlob.Content.CreateInStream(InStream);
        Reader := Reader.Open(InStream);
    end;

    local procedure ReadSheetNames(var TempBlob: Record "NB Blob Row")
    var
        Reader: DotNet "NB WorkbookReader";
        InStream: InStream;
    begin
        TempBlob.Content.CreateInStream(InStream);
        Reader := Reader.Open(InStream);
    end;
}
