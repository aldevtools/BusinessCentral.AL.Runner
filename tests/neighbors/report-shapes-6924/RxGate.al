// The layout-row gates of review round 6 (al-runner 6924). Each expected value is a BC 28.5 cell of the standalone column matrix.
report 98769 "RX Gate Excel"
{
    UsageCategory = None;
    DefaultRenderingLayout = E;

    dataset
    {
        dataitem(Head; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));

            column(Number; Number) { }
            column(ColA; Log.Src()) { AutoFormatType = 1; AutoFormatExpression = Log.Fmt(); }
        }
    }

    rendering
    {
        layout(R) { Type = RDLC; LayoutFile = './reports/html-email-body/RxCnt.rdl'; }
        layout(W) { Type = Word; LayoutFile = './reports/html-email-body/RXAfpOrder.docx'; }
        layout(E) { Type = Excel; LayoutFile = './reports/html-email-body/x.xlsx'; }
    }

    var
        Log: Codeunit "RX Cnt Log";
}

report 98770 "RX Gate Custom"
{
    UsageCategory = None;
    DefaultRenderingLayout = C;

    dataset
    {
        dataitem(Head; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));

            column(ColA; Log.Src()) { AutoFormatType = 1; AutoFormatExpression = Log.Fmt(); }
        }
    }

    rendering
    {
        layout(R) { Type = RDLC; LayoutFile = './reports/html-email-body/RxCnt.rdl'; }
        layout(W) { Type = Word; LayoutFile = './reports/html-email-body/RXAfpOrder.docx'; }
        layout(C) { Type = Custom; MimeType = 'application/xml'; LayoutFile = './reports/html-email-body/c.xml'; }
    }

    var
        Log: Codeunit "RX Cnt Log";
}

report 98771 "RX Gate None"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Head; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));

            column(Number; Number) { }
        }
    }
}

report 98772 "RX Gate No File"
{
    UsageCategory = None;
    DefaultLayout = RDLC;

    dataset
    {
        dataitem(Head; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));

            column(Number; Number) { }
        }
    }
}

codeunit 98773 "RX Gate Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "RX Cnt Log";
        Assert: Codeunit "RX AFP Assert";

    local procedure Seed(Id: Integer; Row: Text; Mode: Text)
    var
        Company: Record "Report Layout Selection";
    begin
        Company.SetRange("Report ID", 98769, 98772);
        Company.DeleteAll();
        if Row <> '' then begin
            Company.Init();
            Company."Report ID" := Id;
            Company."Company Name" := CopyStr(CompanyName(), 1, MaxStrLen(Company."Company Name"));
            if Row = 'CW' then
                Company.Type := Company.Type::"Word (built-in)"
            else
                Company.Type := Company.Type::"RDLC (built-in)";
            Company.Insert();
        end;
        Commit();
        ClearLastError();
        Log.Reset(Mode);
    end;

    local procedure Save(Id: Integer; F: ReportFormat): Boolean
    var
        Blob: Record "RX Cnt Blob" temporary;
        O: OutStream;
    begin
        Blob.Data.CreateOutStream(O);
        exit(Report.SaveAs(Id, '', F, O));
    end;

    local procedure SaveFails(Id: Integer; Row: Text; F: ReportFormat; Expected: Text)
    begin
        Seed(Id, Row, 'SRC');
        Assert.IsTrue(not Save(Id, F), 'saved');
        Assert.AreEqual(Expected, GetLastErrorCode(), 'code');
    end;

    [Test]
    procedure ExcelDefault_WordRow_Pdf()
    begin
        Seed(98769, 'CW', '');
        Assert.IsTrue(Save(98769, ReportFormat::Pdf), GetLastErrorText());
        Assert.AreEqual('src;fmt;src;fmt;', Log.Get(), 'calls');
    end;

    [Test]
    procedure ExcelDefault_RdlcRow_Word()
    begin
        Seed(98769, 'CR', '');
        Assert.IsTrue(Save(98769, ReportFormat::Word), GetLastErrorText());
        Assert.AreEqual('src;fmt;fmt;src;fmt;fmt;', Log.Get(), 'calls');
    end;

    [Test]
    procedure ExcelDefault_WordRow_ColumnError()
    begin
        SaveFails(98769, 'CW', ReportFormat::Pdf, 'ReportSourceExpression');
    end;

    [Test]
    procedure ExcelDefault_WordRow_Html_ColumnError()
    begin
        SaveFails(98769, 'CW', ReportFormat::Html, 'ReportSourceExpression');
    end;

    [Test]
    procedure Custom_WordRow_Pdf_ColumnError()
    begin
        SaveFails(98770, 'CW', ReportFormat::Pdf, 'ReportSourceExpression');
    end;

    [Test]
    procedure Custom_WordRow_Excel_ColumnError()
    begin
        SaveFails(98770, 'CW', ReportFormat::Excel, 'ReportUnsupportedFormat');
    end;

    [Test]
    procedure Custom_RdlcRow_Html_ColumnError()
    begin
        SaveFails(98770, 'CR', ReportFormat::Html, 'ReportUnsupportedFormat');
    end;

    [Test]
    procedure None_WordRow_RequestXml()
    begin
        Seed(98771, 'CW', '');
        asserterror Report.Run(98771, true);
        Assert.AreEqual('ReportNoLayout', GetLastErrorCode(), 'code');
    end;

    [Test]
    procedure None_WordRow_Run_NoPage()
    begin
        Seed(98771, 'CW', '');
        asserterror Report.Run(98771, false);
        Assert.AreEqual('Report 98771 does not have a layout of type Word.', GetLastErrorText(), 'text');
        Assert.AreEqual('ReportNoLayout', GetLastErrorCode(), 'code');
    end;

    [Test]
    procedure None_RdlcRow_RunModal()
    begin
        Seed(98771, 'CR', '');
        asserterror Report.RunModal(98771, true);
        Assert.AreEqual('Report 98771 does not have a layout of type Rdlc.', GetLastErrorText(), 'text');
        Assert.AreEqual('ReportNoLayout', GetLastErrorCode(), 'code');
    end;

    [Test]
    procedure None_WordRow_Execute()
    begin
        Seed(98771, 'CW', '');
        asserterror Report.Execute(98771, '');
        Assert.AreEqual('Report 98771 does not have a layout of type Word.', GetLastErrorText(), 'text');
        Assert.AreEqual('ReportNoLayout', GetLastErrorCode(), 'code');
    end;

    [Test]
    procedure None_RdlcRow_SaveAsPdf_Text()
    begin
        Seed(98771, 'CR', '');
        Assert.IsTrue(not Save(98771, ReportFormat::Pdf), 'saved');
        Assert.AreEqual('Report 98771 does not have a layout of type Rdlc.', GetLastErrorText(), 'text');
        Assert.AreEqual('ReportNoLayout', GetLastErrorCode(), 'code');
    end;

    [Test]
    procedure None_WordRow_SaveAsXml_ReadsNoRow()
    begin
        Seed(98771, 'CW', '');
        Assert.IsTrue(Save(98771, ReportFormat::Xml), GetLastErrorText());
    end;

    [Test]
    [HandlerFunctions('HNoneCancel')]
    procedure None_WordRow_RunRequestPage_ReadsNoRow()
    begin
        Seed(98771, 'CW', '');
        Assert.AreEqual('', Report.RunRequestPage(98771), 'parameters');
    end;

    [Test]
    procedure NoFile_RdlcRow_RunModal()
    begin
        Seed(98772, 'CR', '');
        asserterror Report.RunModal(98772, false);
        Assert.AreEqual('Report 98772 does not have a layout of type Rdlc.', GetLastErrorText(), 'text');
        Assert.AreEqual('ReportNoLayout', GetLastErrorCode(), 'code');
    end;

    [Test]
    procedure NoFile_SaveAsPdf_Code()
    begin
        Seed(98772, '', '');
        Assert.IsTrue(not Save(98772, ReportFormat::Pdf), 'saved');
        Assert.AreEqual('ReportNoLayout', GetLastErrorCode(), 'code');
    end;

    [RequestPageHandler]
    procedure HNone(var P: TestRequestPage "RX Gate None")
    begin
        P.SaveAsXml(TemporaryPath() + 'g1.xml', TemporaryPath() + 'g2.xml');
    end;

    [RequestPageHandler]
    procedure HNoneCancel(var P: TestRequestPage "RX Gate None")
    begin
        P.Cancel().Invoke();
    end;
}
