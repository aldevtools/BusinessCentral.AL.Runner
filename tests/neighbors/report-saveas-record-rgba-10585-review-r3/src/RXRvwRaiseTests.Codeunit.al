// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/report/report-saveas-method
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); tables, enums, reports and codeunit RX Rvw Lib of RxRvwFixtures.al (96862 - 96895)
// Probe (al-runner issue 10585): the cells of RXRvwBodyTests.Codeunit.al that do not produce a body. Report.SaveAs as Html with a RecordRef
//   raises (the statement) or returns false (the answer used) when the RecordRef is of a table no data item of the report reads
//   (ReportNoDataItem), when the head table is filtered to a row that does not exist (ReportResultEmpty), and when a stored Report Layout
//   Selection row of type RDLC (built-in) of the company names a layout the report does not have (ReportNoLayout) or has as an RDLC
//   rendering layout (ReportUnsupportedFormat). Each test asserts the text and the code of the error, or the answer (No) and what
//   GetLastErrorText and GetLastErrorCode hold after it. The same three results hold when the RecordRef is filtered or not, when no temporary
//   layout selection was set at all (no SetTempLayoutSelectedName call) instead of an empty one, when the head table is filtered to no row
//   under a stored RDLC row, for the Pdf, Word and Excel formats, through a Report variable, for a report with a rendering layout, and
//   under a stored Word (built-in) row, also for the report with a declared Word layout (RX Rvw Decl) under an empty, a tenant or no
//   temporary layout selection, with the statement and with the answer used, filtered or not.
//   A stored Report Layout Selection row of ANOTHER company or of an EMPTY company name, Word or RDLC (built-in), changes nothing for a RecordRef of a table
//   no data item reads: the answer used is No with ReportNoDataItem, for RX Rvw Fan Legacy and RX Rvw Decl, under an empty or no temporary layout selection.
// BC versions: 27, 28, 29 (same values on all three)

codeunit 96897 "RX Rvw Raise Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "RX Rvw Lib";

    local procedure Prepare(ReportId: Integer; Temp: Enum "RX Rvw Temp"; Stored: Enum "RX Rvw Stored")
    begin
        Lib.Rows(2);
        Lib.Cleanup(ReportId);
        Lib.Store(ReportId, Stored.AsInteger());
        Lib.SetTemp(ReportId, Temp.AsInteger());
    end;

    [Test]
    procedure FanLegacy_StatementRecord_ChildUnfiltered_NoDataItem()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
    begin
        Prepare(Report::"RX Rvw Fan Legacy", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::None);
        ClearLastError();
        asserterror Lib.Save(Report::"RX Rvw Fan Legacy", "RX Rvw Form"::StatementRecord.AsInteger(), "RX Rvw Rec"::ChildUnfiltered.AsInteger(), TempBlob);
        Observer.ObserveError('e');
        Observer.Expect('e|text', 'The RX Rvw Fan Legacy report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan Legacy");
    end;

    [Test]
    procedure FanLegacy_StatementRecord_ChildFiltered_NoDataItem()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
    begin
        Prepare(Report::"RX Rvw Fan Legacy", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::None);
        ClearLastError();
        asserterror Lib.Save(Report::"RX Rvw Fan Legacy", "RX Rvw Form"::StatementRecord.AsInteger(), "RX Rvw Rec"::ChildFiltered.AsInteger(), TempBlob);
        Observer.ObserveError('e');
        Observer.Expect('e|text', 'The RX Rvw Fan Legacy report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan Legacy");
    end;

    [Test]
    procedure Decl_StatementRecord_ChildUnfiltered_NoDataItem()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
    begin
        Prepare(Report::"RX Rvw Decl", "RX Rvw Temp"::TenantLayout, "RX Rvw Stored"::None);
        ClearLastError();
        asserterror Lib.Save(Report::"RX Rvw Decl", "RX Rvw Form"::StatementRecord.AsInteger(), "RX Rvw Rec"::ChildUnfiltered.AsInteger(), TempBlob);
        Observer.ObserveError('e');
        Observer.Expect('e|text', 'The RX Rvw Decl report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Decl");
    end;

    [Test]
    procedure FanLegacy_UsedRecord_ChildUnfiltered_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Fan Legacy", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::None);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildUnfiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Fan Legacy", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Fan Legacy report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan Legacy");
    end;

    [Test]
    procedure Decl_UsedRecord_ChildUnfiltered_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Decl", "RX Rvw Temp"::TenantLayout, "RX Rvw Stored"::None);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildUnfiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Decl", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Decl report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Decl");
    end;

    [Test]
    procedure FanLegacy_StatementRecord_HeadNoRow_Empty()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
    begin
        Prepare(Report::"RX Rvw Fan Legacy", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::None);
        ClearLastError();
        asserterror Lib.Save(Report::"RX Rvw Fan Legacy", "RX Rvw Form"::StatementRecord.AsInteger(), "RX Rvw Rec"::HeadNoRow.AsInteger(), TempBlob);
        Observer.ObserveError('e');
        Observer.Expect('e|text', 'The report couldn’t be generated, because it was empty. Adjust your filters and try again.');
        Observer.Expect('e|code', 'ReportResultEmpty');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan Legacy");
    end;

    [Test]
    procedure Decl_StatementRecord_HeadNoRow_Empty()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
    begin
        Prepare(Report::"RX Rvw Decl", "RX Rvw Temp"::TenantLayout, "RX Rvw Stored"::None);
        ClearLastError();
        asserterror Lib.Save(Report::"RX Rvw Decl", "RX Rvw Form"::StatementRecord.AsInteger(), "RX Rvw Rec"::HeadNoRow.AsInteger(), TempBlob);
        Observer.ObserveError('e');
        Observer.Expect('e|text', 'The report couldn’t be generated, because it was empty. Adjust your filters and try again.');
        Observer.Expect('e|code', 'ReportResultEmpty');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Decl");
    end;

    [Test]
    procedure FanKidLink_StatementRecord_HeadNoRow_Empty()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
    begin
        Prepare(Report::"RX Rvw Fan KidLink", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::None);
        ClearLastError();
        asserterror Lib.Save(Report::"RX Rvw Fan KidLink", "RX Rvw Form"::StatementRecord.AsInteger(), "RX Rvw Rec"::HeadNoRow.AsInteger(), TempBlob);
        Observer.ObserveError('e');
        Observer.Expect('e|text', 'The report couldn’t be generated, because it was empty. Adjust your filters and try again.');
        Observer.Expect('e|code', 'ReportResultEmpty');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan KidLink");
    end;

    [Test]
    procedure FanLegacy_UsedRecord_HeadNoRow_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Fan Legacy", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::None);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::HeadNoRow.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Fan Legacy", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The report couldn’t be generated, because it was empty. Adjust your filters and try again.');
        Observer.Expect('e|code', 'ReportResultEmpty');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan Legacy");
    end;

    [Test]
    procedure FanLegacy_StatementRecord_StoredRdlcCompany_NoLayout()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
    begin
        Prepare(Report::"RX Rvw Fan Legacy", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::RdlcCompany);
        ClearLastError();
        asserterror Lib.Save(Report::"RX Rvw Fan Legacy", "RX Rvw Form"::StatementRecord.AsInteger(), "RX Rvw Rec"::HeadFiltered.AsInteger(), TempBlob);
        Observer.ObserveError('e');
        Observer.Expect('e|text', 'Report 96873 does not have a layout of type Rdlc.');
        Observer.Expect('e|code', 'ReportNoLayout');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan Legacy");
    end;

    [Test]
    procedure FanLegacy_StatementRecord_StoredRdlcBoth_NoLayout()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
    begin
        Prepare(Report::"RX Rvw Fan Legacy", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::RdlcBoth);
        ClearLastError();
        asserterror Lib.Save(Report::"RX Rvw Fan Legacy", "RX Rvw Form"::StatementRecord.AsInteger(), "RX Rvw Rec"::HeadFiltered.AsInteger(), TempBlob);
        Observer.ObserveError('e');
        Observer.Expect('e|text', 'Report 96873 does not have a layout of type Rdlc.');
        Observer.Expect('e|code', 'ReportNoLayout');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan Legacy");
    end;

    [Test]
    procedure FanLegacy_UsedRecord_StoredRdlcCompany_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Fan Legacy", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::RdlcCompany);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::HeadFiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Fan Legacy", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'Report 96873 does not have a layout of type Rdlc.');
        Observer.Expect('e|code', 'ReportNoLayout');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan Legacy");
    end;

    [Test]
    procedure FanRenderExtraRdlc_StatementRecord_StoredRdlcCompany_UnsupportedFormat()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
    begin
        Prepare(Report::"RX Rvw Fan RenderExtraRdlc", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::RdlcCompany);
        ClearLastError();
        asserterror Lib.Save(Report::"RX Rvw Fan RenderExtraRdlc", "RX Rvw Form"::StatementRecord.AsInteger(), "RX Rvw Rec"::HeadFiltered.AsInteger(), TempBlob);
        Observer.ObserveError('e');
        Observer.Expect('e|text', 'The Html output format is not supported by the current report layout format.');
        Observer.Expect('e|code', 'ReportUnsupportedFormat');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan RenderExtraRdlc");
    end;

    [Test]
    procedure FanRenderExtraRdlc_StatementRecord_StoredRdlcBoth_UnsupportedFormat()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
    begin
        Prepare(Report::"RX Rvw Fan RenderExtraRdlc", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::RdlcBoth);
        ClearLastError();
        asserterror Lib.Save(Report::"RX Rvw Fan RenderExtraRdlc", "RX Rvw Form"::StatementRecord.AsInteger(), "RX Rvw Rec"::HeadFiltered.AsInteger(), TempBlob);
        Observer.ObserveError('e');
        Observer.Expect('e|text', 'The Html output format is not supported by the current report layout format.');
        Observer.Expect('e|code', 'ReportUnsupportedFormat');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan RenderExtraRdlc");
    end;

    [Test]
    procedure FanLegacy_UsedRecord_ChildFiltered_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Fan Legacy", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::None);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildFiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Fan Legacy", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Fan Legacy report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan Legacy");
    end;

    [Test]
    procedure Decl_UsedRecord_ChildFiltered_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Decl", "RX Rvw Temp"::TenantLayout, "RX Rvw Stored"::None);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildFiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Decl", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Decl report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Decl");
    end;

    [Test]
    procedure FanLegacy_StatementRecord_ChildUnfiltered_NoTempSelection_NoDataItem()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
    begin
        Prepare(Report::"RX Rvw Fan Legacy", "RX Rvw Temp"::None, "RX Rvw Stored"::None);
        ClearLastError();
        asserterror Lib.Save(Report::"RX Rvw Fan Legacy", "RX Rvw Form"::StatementRecord.AsInteger(), "RX Rvw Rec"::ChildUnfiltered.AsInteger(), TempBlob);
        Observer.ObserveError('e');
        Observer.Expect('e|text', 'The RX Rvw Fan Legacy report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan Legacy");
    end;

    [Test]
    procedure FanLegacy_StatementRecord_ChildFiltered_NoTempSelection_NoDataItem()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
    begin
        Prepare(Report::"RX Rvw Fan Legacy", "RX Rvw Temp"::None, "RX Rvw Stored"::None);
        ClearLastError();
        asserterror Lib.Save(Report::"RX Rvw Fan Legacy", "RX Rvw Form"::StatementRecord.AsInteger(), "RX Rvw Rec"::ChildFiltered.AsInteger(), TempBlob);
        Observer.ObserveError('e');
        Observer.Expect('e|text', 'The RX Rvw Fan Legacy report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan Legacy");
    end;

    [Test]
    procedure FanLegacy_UsedRecord_ChildUnfiltered_NoTempSelection_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Fan Legacy", "RX Rvw Temp"::None, "RX Rvw Stored"::None);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildUnfiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Fan Legacy", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Fan Legacy report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan Legacy");
    end;

    [Test]
    procedure FanLegacy_UsedRecord_ChildFiltered_NoTempSelection_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Fan Legacy", "RX Rvw Temp"::None, "RX Rvw Stored"::None);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildFiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Fan Legacy", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Fan Legacy report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan Legacy");
    end;

    [Test]
    procedure Decl_StatementRecord_ChildUnfiltered_NoTempSelection_NoDataItem()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
    begin
        Prepare(Report::"RX Rvw Decl", "RX Rvw Temp"::None, "RX Rvw Stored"::None);
        ClearLastError();
        asserterror Lib.Save(Report::"RX Rvw Decl", "RX Rvw Form"::StatementRecord.AsInteger(), "RX Rvw Rec"::ChildUnfiltered.AsInteger(), TempBlob);
        Observer.ObserveError('e');
        Observer.Expect('e|text', 'The RX Rvw Decl report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Decl");
    end;

    [Test]
    procedure Decl_StatementRecord_ChildFiltered_NoTempSelection_NoDataItem()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
    begin
        Prepare(Report::"RX Rvw Decl", "RX Rvw Temp"::None, "RX Rvw Stored"::None);
        ClearLastError();
        asserterror Lib.Save(Report::"RX Rvw Decl", "RX Rvw Form"::StatementRecord.AsInteger(), "RX Rvw Rec"::ChildFiltered.AsInteger(), TempBlob);
        Observer.ObserveError('e');
        Observer.Expect('e|text', 'The RX Rvw Decl report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Decl");
    end;

    [Test]
    procedure Decl_UsedRecord_ChildUnfiltered_NoTempSelection_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Decl", "RX Rvw Temp"::None, "RX Rvw Stored"::None);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildUnfiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Decl", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Decl report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Decl");
    end;

    [Test]
    procedure Decl_UsedRecord_ChildFiltered_NoTempSelection_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Decl", "RX Rvw Temp"::None, "RX Rvw Stored"::None);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildFiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Decl", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Decl report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Decl");
    end;

    [Test]
    procedure FanKidLink_UsedRecord_HeadNoRow_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Fan KidLink", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::None);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::HeadNoRow.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Fan KidLink", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The report couldn’t be generated, because it was empty. Adjust your filters and try again.');
        Observer.Expect('e|code', 'ReportResultEmpty');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan KidLink");
    end;

    [Test]
    procedure FanKidLink_UsedRecord_HeadNoRow_NoTempSelection_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Fan KidLink", "RX Rvw Temp"::None, "RX Rvw Stored"::None);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::HeadNoRow.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Fan KidLink", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The report couldn’t be generated, because it was empty. Adjust your filters and try again.');
        Observer.Expect('e|code', 'ReportResultEmpty');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan KidLink");
    end;

    [Test]
    procedure FanLegacy_StatementRecord_HeadNoRow_StoredRdlcCompany_NoLayout()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
    begin
        Prepare(Report::"RX Rvw Fan Legacy", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::RdlcCompany);
        ClearLastError();
        asserterror Lib.Save(Report::"RX Rvw Fan Legacy", "RX Rvw Form"::StatementRecord.AsInteger(), "RX Rvw Rec"::HeadNoRow.AsInteger(), TempBlob);
        Observer.ObserveError('e');
        Observer.Expect('e|text', 'Report 96873 does not have a layout of type Rdlc.');
        Observer.Expect('e|code', 'ReportNoLayout');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan Legacy");
    end;

    [Test]
    procedure FanLegacy_UsedRecord_HeadNoRow_StoredRdlcCompany_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Fan Legacy", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::RdlcCompany);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::HeadNoRow.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Fan Legacy", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'Report 96873 does not have a layout of type Rdlc.');
        Observer.Expect('e|code', 'ReportNoLayout');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan Legacy");
    end;

    [Test]
    procedure FanLegacy_StatementRecord_HeadNoRow_StoredRdlcBoth_NoLayout()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
    begin
        Prepare(Report::"RX Rvw Fan Legacy", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::RdlcBoth);
        ClearLastError();
        asserterror Lib.Save(Report::"RX Rvw Fan Legacy", "RX Rvw Form"::StatementRecord.AsInteger(), "RX Rvw Rec"::HeadNoRow.AsInteger(), TempBlob);
        Observer.ObserveError('e');
        Observer.Expect('e|text', 'Report 96873 does not have a layout of type Rdlc.');
        Observer.Expect('e|code', 'ReportNoLayout');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan Legacy");
    end;

    [Test]
    procedure FanLegacy_UsedRecord_ChildUnfiltered_Pdf_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Fan Legacy", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::None);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildUnfiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Fan Legacy", '', ReportFormat::Pdf, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Fan Legacy report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan Legacy");
    end;

    [Test]
    procedure FanLegacy_UsedRecord_ChildUnfiltered_Word_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Fan Legacy", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::None);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildUnfiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Fan Legacy", '', ReportFormat::Word, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Fan Legacy report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan Legacy");
    end;

    [Test]
    procedure FanLegacy_UsedRecord_ChildUnfiltered_Excel_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Fan Legacy", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::None);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildUnfiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Fan Legacy", '', ReportFormat::Excel, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Fan Legacy report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan Legacy");
    end;

    [Test]
    procedure FanLegacy_ReportVariable_UsedRecord_ChildUnfiltered_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
        Rep: Report "RX Rvw Fan Legacy";
    begin
        Prepare(Report::"RX Rvw Fan Legacy", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::None);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildUnfiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Rep.SaveAs('', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Fan Legacy report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan Legacy");
    end;

    [Test]
    procedure FanRender_UsedRecord_ChildUnfiltered_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Fan Render", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::None);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildUnfiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Fan Render", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Fan Render report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan Render");
    end;

    [Test]
    procedure FanLegacy_UsedRecord_ChildUnfiltered_StoredWordCompany_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Fan Legacy", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::WordCompany);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildUnfiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Fan Legacy", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Fan Legacy report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan Legacy");
    end;

    [Test]
    procedure Decl_StatementRecord_ChildUnfiltered_StoredWordCompany_EmptySelection_NoDataItem()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
    begin
        Prepare(Report::"RX Rvw Decl", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::WordCompany);
        ClearLastError();
        asserterror Lib.Save(Report::"RX Rvw Decl", "RX Rvw Form"::StatementRecord.AsInteger(), "RX Rvw Rec"::ChildUnfiltered.AsInteger(), TempBlob);
        Observer.ObserveError('e');
        Observer.Expect('e|text', 'The RX Rvw Decl report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Decl");
    end;

    [Test]
    procedure Decl_StatementRecord_ChildFiltered_StoredWordCompany_EmptySelection_NoDataItem()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
    begin
        Prepare(Report::"RX Rvw Decl", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::WordCompany);
        ClearLastError();
        asserterror Lib.Save(Report::"RX Rvw Decl", "RX Rvw Form"::StatementRecord.AsInteger(), "RX Rvw Rec"::ChildFiltered.AsInteger(), TempBlob);
        Observer.ObserveError('e');
        Observer.Expect('e|text', 'The RX Rvw Decl report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Decl");
    end;

    [Test]
    procedure Decl_UsedRecord_ChildUnfiltered_StoredWordCompany_EmptySelection_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Decl", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::WordCompany);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildUnfiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Decl", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Decl report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Decl");
    end;

    [Test]
    procedure Decl_UsedRecord_ChildFiltered_StoredWordCompany_EmptySelection_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Decl", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::WordCompany);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildFiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Decl", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Decl report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Decl");
    end;

    [Test]
    procedure Decl_StatementRecord_ChildUnfiltered_StoredWordCompany_NoTempSelection_NoDataItem()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
    begin
        Prepare(Report::"RX Rvw Decl", "RX Rvw Temp"::None, "RX Rvw Stored"::WordCompany);
        ClearLastError();
        asserterror Lib.Save(Report::"RX Rvw Decl", "RX Rvw Form"::StatementRecord.AsInteger(), "RX Rvw Rec"::ChildUnfiltered.AsInteger(), TempBlob);
        Observer.ObserveError('e');
        Observer.Expect('e|text', 'The RX Rvw Decl report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Decl");
    end;

    [Test]
    procedure Decl_StatementRecord_ChildFiltered_StoredWordCompany_NoTempSelection_NoDataItem()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
    begin
        Prepare(Report::"RX Rvw Decl", "RX Rvw Temp"::None, "RX Rvw Stored"::WordCompany);
        ClearLastError();
        asserterror Lib.Save(Report::"RX Rvw Decl", "RX Rvw Form"::StatementRecord.AsInteger(), "RX Rvw Rec"::ChildFiltered.AsInteger(), TempBlob);
        Observer.ObserveError('e');
        Observer.Expect('e|text', 'The RX Rvw Decl report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Decl");
    end;

    [Test]
    procedure Decl_UsedRecord_ChildUnfiltered_StoredWordCompany_NoTempSelection_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Decl", "RX Rvw Temp"::None, "RX Rvw Stored"::WordCompany);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildUnfiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Decl", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Decl report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Decl");
    end;

    [Test]
    procedure Decl_UsedRecord_ChildFiltered_StoredWordCompany_NoTempSelection_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Decl", "RX Rvw Temp"::None, "RX Rvw Stored"::WordCompany);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildFiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Decl", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Decl report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Decl");
    end;

    [Test]
    procedure Decl_StatementRecord_ChildUnfiltered_StoredWordCompany_TenantLayout_NoDataItem()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
    begin
        Prepare(Report::"RX Rvw Decl", "RX Rvw Temp"::TenantLayout, "RX Rvw Stored"::WordCompany);
        ClearLastError();
        asserterror Lib.Save(Report::"RX Rvw Decl", "RX Rvw Form"::StatementRecord.AsInteger(), "RX Rvw Rec"::ChildUnfiltered.AsInteger(), TempBlob);
        Observer.ObserveError('e');
        Observer.Expect('e|text', 'The RX Rvw Decl report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Decl");
    end;

    [Test]
    procedure Decl_UsedRecord_ChildUnfiltered_StoredWordCompany_TenantLayout_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Decl", "RX Rvw Temp"::TenantLayout, "RX Rvw Stored"::WordCompany);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildUnfiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Decl", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Decl report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Decl");
    end;

    [Test]
    procedure FanLegacy_UsedRecord_ChildUnfiltered_WordOtherCompany_NoTempSelection_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Fan Legacy", "RX Rvw Temp"::None, "RX Rvw Stored"::WordOtherCompany);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildUnfiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Fan Legacy", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Fan Legacy report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan Legacy");
    end;

    [Test]
    procedure FanLegacy_UsedRecord_ChildUnfiltered_WordOtherCompany_EmptySelection_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Fan Legacy", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::WordOtherCompany);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildUnfiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Fan Legacy", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Fan Legacy report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan Legacy");
    end;

    [Test]
    procedure FanLegacy_UsedRecord_ChildUnfiltered_WordEmptyCompany_NoTempSelection_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Fan Legacy", "RX Rvw Temp"::None, "RX Rvw Stored"::WordEmptyCompany);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildUnfiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Fan Legacy", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Fan Legacy report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan Legacy");
    end;

    [Test]
    procedure FanLegacy_UsedRecord_ChildUnfiltered_WordEmptyCompany_EmptySelection_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Fan Legacy", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::WordEmptyCompany);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildUnfiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Fan Legacy", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Fan Legacy report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan Legacy");
    end;

    [Test]
    procedure FanLegacy_UsedRecord_ChildUnfiltered_RdlcOtherCompany_NoTempSelection_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Fan Legacy", "RX Rvw Temp"::None, "RX Rvw Stored"::RdlcOtherCompany);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildUnfiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Fan Legacy", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Fan Legacy report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan Legacy");
    end;

    [Test]
    procedure FanLegacy_UsedRecord_ChildUnfiltered_RdlcOtherCompany_EmptySelection_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Fan Legacy", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::RdlcOtherCompany);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildUnfiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Fan Legacy", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Fan Legacy report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan Legacy");
    end;

    [Test]
    procedure FanLegacy_UsedRecord_ChildUnfiltered_RdlcEmptyCompany_NoTempSelection_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Fan Legacy", "RX Rvw Temp"::None, "RX Rvw Stored"::RdlcEmptyCompany);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildUnfiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Fan Legacy", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Fan Legacy report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan Legacy");
    end;

    [Test]
    procedure FanLegacy_UsedRecord_ChildUnfiltered_RdlcEmptyCompany_EmptySelection_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Fan Legacy", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::RdlcEmptyCompany);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildUnfiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Fan Legacy", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Fan Legacy report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Fan Legacy");
    end;

    [Test]
    procedure Decl_UsedRecord_ChildUnfiltered_WordOtherCompany_NoTempSelection_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Decl", "RX Rvw Temp"::None, "RX Rvw Stored"::WordOtherCompany);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildUnfiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Decl", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Decl report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Decl");
    end;

    [Test]
    procedure Decl_UsedRecord_ChildUnfiltered_WordOtherCompany_EmptySelection_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Decl", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::WordOtherCompany);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildUnfiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Decl", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Decl report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Decl");
    end;

    [Test]
    procedure Decl_UsedRecord_ChildUnfiltered_WordEmptyCompany_NoTempSelection_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Decl", "RX Rvw Temp"::None, "RX Rvw Stored"::WordEmptyCompany);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildUnfiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Decl", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Decl report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Decl");
    end;

    [Test]
    procedure Decl_UsedRecord_ChildUnfiltered_WordEmptyCompany_EmptySelection_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Decl", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::WordEmptyCompany);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildUnfiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Decl", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Decl report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Decl");
    end;

    [Test]
    procedure Decl_UsedRecord_ChildUnfiltered_RdlcOtherCompany_NoTempSelection_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Decl", "RX Rvw Temp"::None, "RX Rvw Stored"::RdlcOtherCompany);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildUnfiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Decl", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Decl report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Decl");
    end;

    [Test]
    procedure Decl_UsedRecord_ChildUnfiltered_RdlcOtherCompany_EmptySelection_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Decl", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::RdlcOtherCompany);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildUnfiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Decl", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Decl report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Decl");
    end;

    [Test]
    procedure Decl_UsedRecord_ChildUnfiltered_RdlcEmptyCompany_NoTempSelection_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Decl", "RX Rvw Temp"::None, "RX Rvw Stored"::RdlcEmptyCompany);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildUnfiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Decl", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Decl report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Decl");
    end;

    [Test]
    procedure Decl_UsedRecord_ChildUnfiltered_RdlcEmptyCompany_EmptySelection_ReturnsFalse()
    var
        Observer: Codeunit "Probe Observer";
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Prepare(Report::"RX Rvw Decl", "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::RdlcEmptyCompany);
        ClearLastError();
        Lib.Record_(RecRef, "RX Rvw Rec"::ChildUnfiltered.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := Report.SaveAs(Report::"RX Rvw Decl", '', ReportFormat::Html, OutS, RecRef);
        Observer.Observe('answer', Format(Ok));
        Observer.ObserveError('e');
        Observer.Expect('answer', 'No');
        Observer.Expect('e|text', 'The RX Rvw Decl report does not have a DataItem that uses the table (Table 96863 RX Rvw Kid) specified in the function SetTableView.');
        Observer.Expect('e|code', 'ReportNoDataItem');
        Observer.Verify();
        Lib.Cleanup(Report::"RX Rvw Decl");
    end;
}
