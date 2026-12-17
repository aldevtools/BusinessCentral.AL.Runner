// Neighbors of corpus pull request 2328 (RXRvwRaiseTests.Codeunit.al): the shapes next to its 35 cells. Each test saves the report and
// expects the save to fail (an error or the answer false); it is no pin, it shows which shapes the runner serves and which keep main's answer.
codeunit 96898 "RX Rvw Neighbor Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "RX Rvw Lib";

    // Form: 0 the answer used, 1 a statement, 2 the answer used on a report variable, 3 a statement to a file, 4 the answer used with parameters, 5 a statement on a report variable, 6 the answer used on a variable of the decl report.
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
            5:
                if not TryVariableStatement(ReportId, Format, OutS, RecRef) then
                    Ok := false;
            6:
                Ok := ViaDeclVariable(ReportId, Format, OutS, RecRef);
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

    [TryFunction]
    local procedure TryVariableStatement(ReportId: Integer; Format: ReportFormat; var OutS: OutStream; var RecRef: RecordRef)
    var
        Rep: Report "RX Rvw Fan Legacy";
    begin
        Rep.SaveAs('', Format, OutS, RecRef);
    end;

    local procedure ViaDeclVariable(ReportId: Integer; Format: ReportFormat; var OutS: OutStream; var RecRef: RecordRef): Boolean
    var
        Rep: Report "RX Rvw Decl";
    begin
        exit(Rep.SaveAs('', Format, OutS, RecRef));
    end;

    local procedure ViaVariable(ReportId: Integer; Format: ReportFormat; var OutS: OutStream; var RecRef: RecordRef): Boolean
    var
        Rep: Report "RX Rvw Fan Legacy";
    begin
        exit(Rep.SaveAs('', Format, OutS, RecRef));
    end;

    [Test]
    procedure NoItem_Used_Pdf_Decl()
    begin
        if not Failed(Report::"RX Rvw Decl", ReportFormat::Pdf, 0, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::TenantLayout, "RX Rvw Stored"::None) then
            Error('the save did not fail');
    end;

    [Test]
    procedure NoItem_Used_Variable_Decl_Html()
    begin
        if not Failed(Report::"RX Rvw Decl", ReportFormat::Html, 6, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::TenantLayout, "RX Rvw Stored"::None) then
            Error('the save did not fail');
    end;

    [Test]
    procedure NoItem_Used_RenderExtra_Html()
    begin
        if not Failed(Report::"RX Rvw Fan RenderExtraRdlc", ReportFormat::Html, 0, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::None) then
            Error('the save did not fail');
    end;

    [Test]
    procedure NoItem_Used_FanRender_Pdf()
    begin
        if not Failed(Report::"RX Rvw Fan Render", ReportFormat::Pdf, 0, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::None) then
            Error('the save did not fail');
    end;

    [Test]
    procedure NoItem_Used_StoredWord_Pdf()
    begin
        if not Failed(Report::"RX Rvw Fan Legacy", ReportFormat::Pdf, 0, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::WordCompany) then
            Error('the save did not fail');
    end;

    [Test]
    procedure NoItem_Used_StoredWord_Decl_Html()
    begin
        if not Failed(Report::"RX Rvw Decl", ReportFormat::Html, 0, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::TenantLayout, "RX Rvw Stored"::WordCompany) then
            Error('the save did not fail');
    end;

    [Test]
    procedure NoItem_Used_Variable_Pdf()
    begin
        if not Failed(Report::"RX Rvw Fan Legacy", ReportFormat::Pdf, 2, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::None) then
            Error('the save did not fail');
    end;

    [Test]
    procedure NoItem_Statement_Variable_Html()
    begin
        if not Failed(Report::"RX Rvw Fan Legacy", ReportFormat::Html, 5, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::None) then
            Error('the save did not fail');
    end;

    [Test]
    procedure NoItem_Statement_Excel()
    begin
        if not Failed(Report::"RX Rvw Fan Legacy", ReportFormat::Excel, 1, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::None) then
            Error('the save did not fail');
    end;

    [Test]
    procedure NoItem_Used_StoredRdlc_Pdf()
    begin
        if not Failed(Report::"RX Rvw Fan Legacy", ReportFormat::Pdf, 0, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::RdlcCompany) then
            Error('the save did not fail');
    end;

    [Test]
    procedure NoItem_Statement_Pdf()
    begin
        if not Failed(Report::"RX Rvw Fan Legacy", ReportFormat::Pdf, 1, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::None) then
            Error('the save did not fail');
    end;

    [Test]
    procedure NoItem_Statement_Decl_Html()
    begin
        if not Failed(Report::"RX Rvw Decl", ReportFormat::Html, 1, "RX Rvw Rec"::ChildUnfiltered, "RX Rvw Temp"::TenantLayout, "RX Rvw Stored"::None) then
            Error('the save did not fail');
    end;

    [Test]
    procedure HeadFiltered_Used_Html_Renders()
    begin
        if Failed(Report::"RX Rvw Fan Legacy", ReportFormat::Html, 0, "RX Rvw Rec"::HeadFiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::None) then
            Error('the save failed');
    end;

    [Test]
    procedure HeadUnfiltered_Used_Html_Renders()
    begin
        if Failed(Report::"RX Rvw Fan Legacy", ReportFormat::Html, 0, "RX Rvw Rec"::HeadUnfiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::None) then
            Error('the save failed');
    end;

    [Test]
    procedure StoredRdlc_Used_Decl_Html()
    begin
        if not Failed(Report::"RX Rvw Decl", ReportFormat::Html, 0, "RX Rvw Rec"::HeadFiltered, "RX Rvw Temp"::TenantLayout, "RX Rvw Stored"::RdlcCompany) then
            Error('the save did not fail');
    end;

    [Test]
    procedure StoredRdlc_Used_RenderExtra_Html()
    begin
        if not Failed(Report::"RX Rvw Fan RenderExtraRdlc", ReportFormat::Html, 0, "RX Rvw Rec"::HeadFiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::RdlcCompany) then
            Error('the save did not fail');
    end;

    [Test]
    procedure StoredRdlc_Statement_RenderExtra_Pdf()
    begin
        if not Failed(Report::"RX Rvw Fan RenderExtraRdlc", ReportFormat::Pdf, 1, "RX Rvw Rec"::HeadFiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::RdlcCompany) then
            Error('the save did not fail');
    end;

    [Test]
    procedure StoredWord_Statement_Fan_Html()
    begin
        if not Failed(Report::"RX Rvw Fan Legacy", ReportFormat::Html, 1, "RX Rvw Rec"::HeadFiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::WordCompany) then
            Error('the save did not fail');
    end;

    [Test]
    procedure StoredWord_Used_Fan_Html()
    begin
        if not Failed(Report::"RX Rvw Fan Legacy", ReportFormat::Html, 0, "RX Rvw Rec"::HeadFiltered, "RX Rvw Temp"::EmptySelection, "RX Rvw Stored"::WordCompany) then
            Error('the save did not fail');
    end;
}
