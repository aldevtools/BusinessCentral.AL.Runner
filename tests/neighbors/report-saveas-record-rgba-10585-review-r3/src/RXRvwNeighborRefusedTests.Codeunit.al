// Neighbors of corpus pull request 2328 (RXRvwRaiseTests.Codeunit.al): the shapes next to its 45 cells. Each test saves the report and
// expects the save to fail (an error or the answer false); it is no pin, it shows which shapes the runner serves and which keep main's answer.
codeunit 96899 "RX Rvw Neighbor Refused Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "RX Rvw Lib";

    // Form: 0 the answer used, 1 a statement, 2 the answer used on a report variable, 3 a statement to a file, 4 the answer used with parameters.
    local procedure Failed(ReportId: Integer; Format: ReportFormat; Form: Integer; Rec: Enum "RX Rvw Rec"; Temp: Enum "RX Rvw Temp"; Stored: Enum "RX Rvw Stored"): Boolean
    var
        TempBlob: Codeunit "Temp Blob";
        RecRef: RecordRef;
        OutS: OutStream;
        Ok: Boolean;
    begin
        Lib.Rows(2);
        Lib.Cleanup(ReportId);
        Lib.Store(ReportId, Stored.AsInteger());
        Lib.SetTemp(ReportId, Temp.AsInteger());
        ClearLastError();
        Lib.Record_(RecRef, Rec.AsInteger());
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        Ok := true;
        case Form of
            0:
                Ok := Report.SaveAs(ReportId, '', Format, OutS, RecRef);
            1:
                if not TryStatement(ReportId, Format, OutS, RecRef) then
                    Ok := false;
            2:
                Ok := ViaVariable(ReportId, Format, OutS, RecRef);
            3:
                if not TryFile(ReportId, RecRef) then
                    Ok := false;
            4:
                Ok := Report.SaveAs(ReportId, '<?xml version="1.0" standalone="yes"?><ReportParameters/>', Format, OutS, RecRef);
        end;
        Lib.Cleanup(ReportId);
        exit(not Ok);
    end;

    [TryFunction]
    local procedure TryStatement(ReportId: Integer; Format: ReportFormat; var OutS: OutStream; var RecRef: RecordRef)
    begin
        Report.SaveAs(ReportId, '', Format, OutS, RecRef);
    end;

    [TryFunction]
    local procedure TryFile(ReportId: Integer; var RecRef: RecordRef)
    begin
        Report.SaveAsHtml(ReportId, 'neighbor.html', RecRef);
    end;

    local procedure ViaVariable(ReportId: Integer; Format: ReportFormat; var OutS: OutStream; var RecRef: RecordRef): Boolean
    var
        Rep: Report "RX Rvw Fan Legacy";
    begin
        exit(Rep.SaveAs('', Format, OutS, RecRef));
    end;

    [Test]
    procedure NoItem_Statement_File_Html()
    begin
        if not Failed(Report::"RX Rvw Fan Legacy", ReportFormat::Html, 3, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::None) then
            Error('the save did not fail');
    end;

    [Test]
    procedure NoItem_Used_Parameters_Html()
    begin
        if not Failed(Report::"RX Rvw Fan Legacy", ReportFormat::Html, 4, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::None) then
            Error('the save did not fail');
    end;

    [Test]
    procedure StoredRdlc_Statement_File_Html()
    begin
        if not Failed(Report::"RX Rvw Fan Legacy", ReportFormat::Html, 3, "RX Rvw Rec"::HeadFiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::RdlcCompany) then
            Error('the save did not fail');
    end;

    [Test]
    procedure NoItem_Used_StoredRdlc_Html()
    begin
        if not Failed(Report::"RX Rvw Fan Legacy", ReportFormat::Html, 0, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::RdlcCompany) then
            Error('the save did not fail');
    end;

    [Test]
    procedure HeadNoRow_Used_Decl_Html()
    begin
        if not Failed(Report::"RX Rvw Decl", ReportFormat::Html, 0, "RX Rvw Rec"::HeadNoRow, "RX Rvw Temp"::TenantLayout, "RX Rvw Stored"::None) then
            Error('the save did not fail');
    end;

    [Test]
    procedure HeadNoRow_Used_Pdf()
    begin
        if not Failed(Report::"RX Rvw Fan Legacy", ReportFormat::Pdf, 0, "RX Rvw Rec"::HeadNoRow, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::None) then
            Error('the save did not fail');
    end;

    [Test]
    procedure HeadNoRow_Statement_Pdf()
    begin
        if not Failed(Report::"RX Rvw Fan Legacy", ReportFormat::Pdf, 1, "RX Rvw Rec"::HeadNoRow, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::None) then
            Error('the save did not fail');
    end;

    [Test]
    procedure HeadNoRow_Used_Variable_Html()
    begin
        if not Failed(Report::"RX Rvw Fan Legacy", ReportFormat::Html, 2, "RX Rvw Rec"::HeadNoRow, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::None) then
            Error('the save did not fail');
    end;

    [Test]
    procedure HeadNoRow_Used_FanRender_Html()
    begin
        if not Failed(Report::"RX Rvw Fan Render", ReportFormat::Html, 0, "RX Rvw Rec"::HeadNoRow, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::None) then
            Error('the save did not fail');
    end;

    [Test]
    procedure StoredRdlc_Used_ChildRecord_Html()
    begin
        if not Failed(Report::"RX Rvw Fan Legacy", ReportFormat::Html, 0, "RX Rvw Rec"::ChildFiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::RdlcCompany) then
            Error('the save did not fail');
    end;

    [Test]
    procedure StoredRdlc_Used_Pdf()
    begin
        if not Failed(Report::"RX Rvw Fan Legacy", ReportFormat::Pdf, 0, "RX Rvw Rec"::HeadFiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::RdlcCompany) then
            Error('the save did not fail');
    end;

    [Test]
    procedure StoredRdlc_Statement_Word()
    begin
        if not Failed(Report::"RX Rvw Fan Legacy", ReportFormat::Word, 1, "RX Rvw Rec"::HeadFiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::RdlcCompany) then
            Error('the save did not fail');
    end;

    [Test]
    procedure StoredRdlc_Used_Variable_Html()
    begin
        if not Failed(Report::"RX Rvw Fan Legacy", ReportFormat::Html, 2, "RX Rvw Rec"::HeadFiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::RdlcCompany) then
            Error('the save did not fail');
    end;

    [Test]
    procedure StoredRdlc_Used_FanRender_Html()
    begin
        if not Failed(Report::"RX Rvw Fan Render", ReportFormat::Html, 0, "RX Rvw Rec"::HeadFiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::RdlcCompany) then
            Error('the save did not fail');
    end;

    [Test]
    procedure StoredRdlc_Statement_RenderExtra_FanRender()
    begin
        if not Failed(Report::"RX Rvw Fan Render", ReportFormat::Html, 1, "RX Rvw Rec"::HeadFiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::RdlcCompany) then
            Error('the save did not fail');
    end;

    [Test]
    procedure NoItem_Used_StoredWord_Decl_Pdf()
    begin
        if not Failed(Report::"RX Rvw Decl", ReportFormat::Pdf, 0, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::WordCompany) then
            Error('the save did not fail');
    end;

    [Test]
    procedure NoItem_Statement_StoredWord_Decl_Pdf()
    begin
        if not Failed(Report::"RX Rvw Decl", ReportFormat::Pdf, 1, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::WordCompany) then
            Error('the save did not fail');
    end;

    [Test]
    procedure NoItem_Used_StoredWord_DeclTrigger_Html()
    begin
        if not Failed(Report::"RX Rvw Decl Trigger", ReportFormat::Html, 0, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::WordCompany) then
            Error('the save did not fail');
    end;

    [Test]
    procedure NoItem_Used_StoredWord_DeclVar_Html()
    begin
        if not Failed(Report::"RX Rvw Decl Var", ReportFormat::Html, 0, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::WordCompany) then
            Error('the save did not fail');
    end;

    [Test]
    procedure NoItem_Used_StoredWordOtherCompany_Decl_Html()
    begin
        if not Failed(Report::"RX Rvw Decl", ReportFormat::Html, 0, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::WordOtherCompany) then
            Error('the save did not fail');
    end;

    [Test]
    procedure NoItem_Used_StoredTenantRow_Decl_Html()
    begin
        if not Failed(Report::"RX Rvw Decl", ReportFormat::Html, 0, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::TenantRow) then
            Error('the save did not fail');
    end;

    [Test]
    procedure NoItem_Used_DeclTrigger_Html()
    begin
        if not Failed(Report::"RX Rvw Decl Trigger", ReportFormat::Html, 0, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::TenantLayout, "RX Rvw Stored"::None) then
            Error('the save did not fail');
    end;

    [Test]
    procedure NoItem_Used_DeclVar_Html()
    begin
        if not Failed(Report::"RX Rvw Decl Var", ReportFormat::Html, 0, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::TenantLayout, "RX Rvw Stored"::None) then
            Error('the save did not fail');
    end;

    [Test]
    procedure NoItem_Statement_DeclTrigger_Html()
    begin
        if not Failed(Report::"RX Rvw Decl Trigger", ReportFormat::Html, 1, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::TenantLayout, "RX Rvw Stored"::None) then
            Error('the save did not fail');
    end;

    [Test]
    procedure NoItem_Used_Pdf_WordOtherCompany_Fan()
    begin
        if not Failed(Report::"RX Rvw Fan Legacy", ReportFormat::Pdf, 0, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::WordOtherCompany) then
            Error('the save did not fail');
    end;

    [Test]
    procedure NoItem_Used_Excel_RdlcEmptyCompany_Decl()
    begin
        if not Failed(Report::"RX Rvw Decl", ReportFormat::Excel, 0, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::RdlcEmptyCompany) then
            Error('the save did not fail');
    end;

    [Test]
    procedure NoItem_Used_TenantLayout_WordOtherCompany_Decl_Html()
    begin
        if not Failed(Report::"RX Rvw Decl", ReportFormat::Html, 0, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::TenantLayout, "RX Rvw Stored"::WordOtherCompany) then
            Error('the save did not fail');
    end;

    [Test]
    procedure NoItem_Used_RdlcBoth_Fan_Html()
    begin
        if not Failed(Report::"RX Rvw Fan Legacy", ReportFormat::Html, 0, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::RdlcBoth) then
            Error('the save did not fail');
    end;

    [Test]
    procedure NoItem_Used_Variable_WordOtherCompany_Fan_Html()
    begin
        if not Failed(Report::"RX Rvw Fan Legacy", ReportFormat::Html, 2, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::WordOtherCompany) then
            Error('the save did not fail');
    end;

    [Test]
    procedure NoItem_Used_FanRender_WordOtherCompany_Html()
    begin
        if not Failed(Report::"RX Rvw Fan Render", ReportFormat::Html, 0, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::WordOtherCompany) then
            Error('the save did not fail');
    end;

    [Test]
    procedure NoItem_Statement_WordOtherCompany_Fan_Html()
    begin
        if not Failed(Report::"RX Rvw Fan Legacy", ReportFormat::Html, 1, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::WordOtherCompany) then
            Error('the save did not fail');
    end;
}
