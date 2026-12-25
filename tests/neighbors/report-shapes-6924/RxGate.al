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
    procedure NoFile_SaveAsPdf_Code()
    begin
        Seed(98772, '', '');
        Assert.IsTrue(not Save(98772, ReportFormat::Pdf), 'saved');
        Assert.AreEqual('ReportNoLayout', GetLastErrorCode(), 'code');
    end;

    local procedure SeedCustomRow(Code: Code[20]; Mode: Text)
    var
        Company: Record "Report Layout Selection";
    begin
        Seed(98770, '', Mode);
        Company.Init();
        Company."Report ID" := 98770;
        Company."Company Name" := CopyStr(CompanyName(), 1, MaxStrLen(Company."Company Name"));
        Company.Type := Company.Type::"Custom Layout";
        Company."Custom Report Layout Code" := Code;
        Company.Insert();
        Commit();
        Log.Reset(Mode);
    end;

    [Test]
    procedure Custom_CustomCodeRow_Pdf_Calls()
    begin
        // main's answer: a "Custom Layout" row with a code is a row of another layout, so no format expression runs
        SeedCustomRow('98770-000001', '');
        Assert.IsTrue(Save(98770, ReportFormat::Pdf), GetLastErrorText());
        Assert.AreEqual('src;src;', Log.Get(), 'calls');
    end;

    [Test]
    procedure Custom_CustomCodeRow_Pdf_ColumnError()
    begin
        SeedCustomRow('98770-000001', 'SRC');
        Assert.IsTrue(not Save(98770, ReportFormat::Pdf), 'saved');
        Assert.AreEqual('ReportSourceExpression', GetLastErrorCode(), 'code');
    end;

    [Test]
    procedure Custom_CustomCodeRow_Xml_Calls()
    begin
        SeedCustomRow('98770-000001', '');
        Assert.IsTrue(Save(98770, ReportFormat::Xml), GetLastErrorText());
        Assert.AreEqual('src;fmt;src;fmt;', Log.Get(), 'calls');
    end;

    [Test]
    procedure Custom_CustomEmptyRow_Pdf_Calls()
    begin
        SeedCustomRow('', '');
        Assert.IsTrue(Save(98770, ReportFormat::Pdf), GetLastErrorText());
        Assert.AreEqual('src;fmt;src;fmt;', Log.Get(), 'calls');
    end;

    [Test]
    procedure Custom_CustomEmptyRow_Pdf_ColumnError()
    begin
        SeedCustomRow('', 'SRC');
        Assert.IsTrue(not Save(98770, ReportFormat::Pdf), 'saved');
        Assert.AreEqual('ReportSourceExpression', GetLastErrorCode(), 'code');
    end;
}

codeunit 98774 "RX Gate Merger"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, OnCustomDocumentMergerEx, '', true, true)]
    local procedure OnMerge(ObjectID: Integer; var DocumentStream: OutStream; var IsHandled: Boolean)
    begin
        if ObjectID <> 98770 then
            exit;
        DocumentStream.WriteText('RENDERED');
        IsHandled := true;
    end;
}
