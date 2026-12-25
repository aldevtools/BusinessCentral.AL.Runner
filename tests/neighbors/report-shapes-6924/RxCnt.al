// How often a column's AutoFormatExpression is evaluated per save route and rendering layout, and what a failing source or
// format expression leaves. Cells: BC 28.5, standalone app (review round 5).
codeunit 98760 "RX Cnt Log"
{
    SingleInstance = true;

    var
        All: TextBuilder;
        Mode: Text;

    procedure Reset(NewMode: Text)
    begin
        All.Clear();
        Mode := NewMode;
    end;

    procedure Get(): Text
    begin
        exit(All.ToText());
    end;

    procedure Src(): Decimal
    var
        A: array[3] of Integer;
        I: Integer;
        T: Text;
        D: Date;
    begin
        All.Append('src;');
        case Mode of
            'IDX':
                if A[I] = 1 then;
            'COPY':
                T := CopyStr('abc', I, 3);
            'DMY':
                begin
                    I := 32;
                    D := DMY2Date(I, 1, 2026);
                end;
            'SRC':
                Error('SRC ERR');
        end;
        exit(2.5);
    end;

    procedure Fmt(): Text
    var
        I: Integer;
        D: Date;
    begin
        All.Append('fmt;');
        case Mode of
            'FMT':
                Error('FMT ERR');
            'FMTDMY':
                begin
                    I := 32;
                    D := DMY2Date(I, 1, 2026);
                end;
        end;
        exit('EUR');
    end;
}

report 98760 "RX Cnt Word"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RXAfpOrder.docx';
    dataset
    {
        dataitem(Head; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(ColA; Log.Src()) { AutoFormatType = 1; AutoFormatExpression = Log.Fmt(); }
        }
    }
    
    var
        Log: Codeunit "RX Cnt Log";
}

report 98761 "RX Cnt Rdlc"
{
    UsageCategory = None;
    DefaultLayout = RDLC;
    RDLCLayout = './reports/html-email-body/RxCnt.rdl';
    dataset
    {
        dataitem(Head; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(ColA; Log.Src()) { AutoFormatType = 1; AutoFormatExpression = Log.Fmt(); }
        }
    }
    
    var
        Log: Codeunit "RX Cnt Log";
}

report 98762 "RX Cnt None"
{
    UsageCategory = None;
    
    dataset
    {
        dataitem(Head; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(ColA; Log.Src()) { AutoFormatType = 1; AutoFormatExpression = Log.Fmt(); }
        }
    }
    
    var
        Log: Codeunit "RX Cnt Log";
}

report 98763 "RX Cnt Rendering"
{
    UsageCategory = None;
    DefaultRenderingLayout = R;
    dataset
    {
        dataitem(Head; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));
            column(ColA; Log.Src()) { AutoFormatType = 1; AutoFormatExpression = Log.Fmt(); }
        }
    }
    rendering { layout(R) { Type = RDLC; LayoutFile = './reports/html-email-body/RxCnt.rdl'; } }
    var
        Log: Codeunit "RX Cnt Log";
}

codeunit 98764 "RX Cnt Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "RX AFP Assert";
        Log: Codeunit "RX Cnt Log";
        Route: Text;

    local procedure Save(Id: Integer; F: ReportFormat; Mode: Text): Boolean
    var
        Blob: Record "RX Cnt Blob" temporary;
        O: OutStream;
    begin
        ClearLastError();
        Log.Reset(Mode);
        Blob.Data.CreateOutStream(O);
        exit(Report.SaveAs(Id, '', F, O));
    end;

    local procedure SaveFails(F: ReportFormat; Mode: Text; Message: Text)
    begin
        Assert.IsFalse(Save(Report::"RX Cnt None", F, Mode), 'saved');
        Assert.AreEqual('ReportSourceExpression', GetLastErrorCode(), 'code');
        Assert.AreEqual('The SourceExpr for report control ''ColA'' is not valid. The following error occurred: ' + Message, GetLastErrorText(), 'text');
    end;

    [Test]
    procedure SaveAs_Rdlc_Pdf_Calls()
    begin
        Assert.IsTrue(Save(Report::"RX Cnt Rdlc", ReportFormat::Pdf, ''), 'saved');
        Assert.AreEqual('src;fmt;fmt;src;fmt;fmt;', Log.Get(), 'calls');
    end;

    [Test]
    procedure SaveAs_Rdlc_Word_Calls()
    begin
        Assert.IsTrue(Save(Report::"RX Cnt Rdlc", ReportFormat::Word, ''), 'saved');
        Assert.AreEqual('src;fmt;fmt;src;fmt;fmt;', Log.Get(), 'calls');
    end;

    [Test]
    procedure SaveAs_Rdlc_Excel_Calls()
    begin
        Assert.IsTrue(Save(Report::"RX Cnt Rdlc", ReportFormat::Excel, ''), 'saved');
        Assert.AreEqual('src;fmt;fmt;src;fmt;fmt;', Log.Get(), 'calls');
    end;

    [Test]
    procedure SaveAs_Word_Pdf_Calls()
    begin
        Assert.IsTrue(Save(Report::"RX Cnt Word", ReportFormat::Pdf, ''), 'saved');
        Assert.AreEqual('src;fmt;src;fmt;', Log.Get(), 'calls');
    end;

    [Test]
    procedure SaveAs_Word_Word_Calls()
    begin
        Assert.IsTrue(Save(Report::"RX Cnt Word", ReportFormat::Word, ''), 'saved');
        Assert.AreEqual('src;fmt;src;fmt;', Log.Get(), 'calls');
    end;

    [Test]
    procedure SaveAs_Rendering_Pdf_Calls()
    begin
        Assert.IsTrue(Save(Report::"RX Cnt Rendering", ReportFormat::Pdf, ''), 'saved');
        Assert.AreEqual('src;fmt;fmt;src;fmt;fmt;', Log.Get(), 'calls');
    end;

    [Test]
    [HandlerFunctions('HRdlc')]
    procedure Request_Rdlc_Pdf_Calls()
    begin
        Log.Reset('');
        Route := 'Pdf';
        Report.Run(Report::"RX Cnt Rdlc", true);
        Assert.AreEqual('src;fmt;fmt;src;fmt;fmt;', Log.Get(), 'calls');
    end;

    [Test]
    [HandlerFunctions('HRdlc')]
    procedure Request_Rdlc_Excel_Calls()
    begin
        Log.Reset('');
        Route := 'Excel';
        Report.Run(Report::"RX Cnt Rdlc", true);
        Assert.AreEqual('src;fmt;fmt;src;fmt;fmt;', Log.Get(), 'calls');
    end;

    [Test]
    [HandlerFunctions('HWord')]
    procedure Request_Word_Pdf_Calls()
    begin
        Log.Reset('');
        Route := 'Pdf';
        Report.Run(Report::"RX Cnt Word", true);
        Assert.AreEqual('src;fmt;src;fmt;', Log.Get(), 'calls');
    end;

    [Test]
    [HandlerFunctions('HRendering')]
    procedure Request_Rendering_Pdf_Calls()
    begin
        Log.Reset('');
        Route := 'Pdf';
        Report.Run(Report::"RX Cnt Rendering", true);
        Assert.AreEqual('src;fmt;fmt;src;fmt;fmt;', Log.Get(), 'calls');
    end;

    [Test]
    [HandlerFunctions('HRdlc')]
    procedure Request_Rdlc_Pdf_FMT_Fails()
    begin
        Log.Reset('FMT');
        Route := 'Pdf';
        asserterror Report.Run(Report::"RX Cnt Rdlc", true);
        Assert.AreEqual('ReportSourceExpression', GetLastErrorCode(), 'code');
        Assert.ExpectedError('The SourceExpr for report control ''ColA'' is not valid. The following error occurred: FMT ERR');
    end;

    [Test]
    [HandlerFunctions('HRdlc')]
    procedure Request_Rdlc_Excel_SRC_Fails()
    begin
        Log.Reset('SRC');
        Route := 'Excel';
        asserterror Report.Run(Report::"RX Cnt Rdlc", true);
        Assert.AreEqual('ReportSourceExpression', GetLastErrorCode(), 'code');
        Assert.ExpectedError('The SourceExpr for report control ''ColA'' is not valid. The following error occurred: SRC ERR');
    end;

    [Test]
    [HandlerFunctions('HWord')]
    procedure Request_Word_Pdf_FMT_Fails()
    begin
        Log.Reset('FMT');
        Route := 'Pdf';
        asserterror Report.Run(Report::"RX Cnt Word", true);
        Assert.AreEqual('ReportSourceExpression', GetLastErrorCode(), 'code');
        Assert.ExpectedError('The SourceExpr for report control ''ColA'' is not valid. The following error occurred: FMT ERR');
    end;

    [Test]
    [HandlerFunctions('HNone')]
    procedure Request_None_Xml_SRC_Fails()
    begin
        Log.Reset('SRC');
        Route := 'Xml';
        asserterror Report.Run(Report::"RX Cnt None", true);
        Assert.AreEqual('ReportSourceExpression', GetLastErrorCode(), 'code');
        Assert.ExpectedError('The SourceExpr for report control ''ColA'' is not valid. The following error occurred: SRC ERR');
    end;

    [Test]
    [HandlerFunctions('HNone')]
    procedure Request_None_Xml_FMTDMY_Fails()
    begin
        Log.Reset('FMTDMY');
        Route := 'Xml';
        asserterror Report.Run(Report::"RX Cnt None", true);
        Assert.AreEqual('ReportSourceExpression', GetLastErrorCode(), 'code');
        Assert.ExpectedError('The SourceExpr for report control ''ColA'' is not valid. The following error occurred: The value of DMY2Date parameter 1 is outside of the permitted range. The current value is: 32. The permitted range is: from 1 to 31.');
    end;

    [Test]
    [HandlerFunctions('HRendering')]
    procedure Request_Rendering_Pdf_SRC_Fails()
    begin
        Log.Reset('SRC');
        Route := 'Pdf';
        asserterror Report.Run(Report::"RX Cnt Rendering", true);
        Assert.AreEqual('ReportSourceExpression', GetLastErrorCode(), 'code');
        Assert.ExpectedError('The SourceExpr for report control ''ColA'' is not valid. The following error occurred: SRC ERR');
    end;

    [Test]
    [HandlerFunctions('HCatch')]
    procedure Request_HandlerCatchesColumnError()
    begin
        Log.Reset('SRC');
        Report.Run(Report::"RX Cnt None", true);
    end;

    [Test]
    procedure SaveAs_Xml_IDX_Fails()
    begin
        SaveFails(ReportFormat::Xml, 'IDX', 'Index out of bounds.');
    end;

    [Test]
    procedure SaveAs_Xml_COPY_Fails()
    begin
        SaveFails(ReportFormat::Xml, 'COPY', 'The value of COPYSTR parameter 2 is outside of the permitted range. The current value is: 0. The permitted range is: from 1 to 2,147,483,647.');
    end;

    [Test]
    procedure SaveAs_Xml_DMY_Fails()
    begin
        SaveFails(ReportFormat::Xml, 'DMY', 'The value of DMY2Date parameter 1 is outside of the permitted range. The current value is: 32. The permitted range is: from 1 to 31.');
    end;

    [Test]
    procedure SaveAs_Xml_FMTDMY_Fails()
    begin
        SaveFails(ReportFormat::Xml, 'FMTDMY', 'The value of DMY2Date parameter 1 is outside of the permitted range. The current value is: 32. The permitted range is: from 1 to 31.');
    end;

    [RequestPageHandler]
    procedure HWord(var P: TestRequestPage "RX Cnt Word")
    begin
        case Route of
            'Xml':
                P.SaveAsXml(TemporaryPath() + 'c.xml', TemporaryPath() + 'd.xml');
            'Pdf':
                P.SaveAsPdf(TemporaryPath() + 'c.pdf');
            'Excel':
                P.SaveAsExcel(TemporaryPath() + 'c.xlsx');
        end;
    end;

    [RequestPageHandler]
    procedure HRdlc(var P: TestRequestPage "RX Cnt Rdlc")
    begin
        case Route of
            'Xml':
                P.SaveAsXml(TemporaryPath() + 'c.xml', TemporaryPath() + 'd.xml');
            'Pdf':
                P.SaveAsPdf(TemporaryPath() + 'c.pdf');
            'Excel':
                P.SaveAsExcel(TemporaryPath() + 'c.xlsx');
        end;
    end;

    [RequestPageHandler]
    procedure HNone(var P: TestRequestPage "RX Cnt None")
    begin
        case Route of
            'Xml':
                P.SaveAsXml(TemporaryPath() + 'c.xml', TemporaryPath() + 'd.xml');
            'Pdf':
                P.SaveAsPdf(TemporaryPath() + 'c.pdf');
            'Excel':
                P.SaveAsExcel(TemporaryPath() + 'c.xlsx');
        end;
    end;

    [RequestPageHandler]
    procedure HRendering(var P: TestRequestPage "RX Cnt Rendering")
    begin
        case Route of
            'Xml':
                P.SaveAsXml(TemporaryPath() + 'c.xml', TemporaryPath() + 'd.xml');
            'Pdf':
                P.SaveAsPdf(TemporaryPath() + 'c.pdf');
            'Excel':
                P.SaveAsExcel(TemporaryPath() + 'c.xlsx');
        end;
    end;

    [RequestPageHandler]
    procedure HCatch(var P: TestRequestPage "RX Cnt None")
    begin
        asserterror P.SaveAsXml(TemporaryPath() + 'c.xml', TemporaryPath() + 'd.xml');
    end;
}

table 98765 "RX Cnt Blob"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}
