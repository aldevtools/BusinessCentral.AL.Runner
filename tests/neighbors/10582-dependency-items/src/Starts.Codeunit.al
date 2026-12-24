codeunit 50889 "NB Dependency Items Starts"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Row: Record "NB Row";
        Buffer: Record "NB Row" temporary;
        Demand: Report "NB Process";
        Columns: Report "NB Before";
        Modified: Report "NB After";
        Trace: Codeunit "NB Trace";
        Reference: RecordRef;
        Out: OutStream;
        Parameters: Text;

    [Test]
    procedure SaveVariable_ColumnsOnly()
    begin
        Start();
        Columns.SaveAs('', ReportFormat::Xml, Out);
        HasColumn(2);
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure RunModalVariable_Ok()
    begin
        Start();
        Demand.RunModal();
        Same(Trace.Read(), 'BeforePre|own.Pre|AfterPre|BeforeAGR|own.AGR|AfterAGR|BeforeAGR|own.AGR|AfterAGR|BeforePost|own.Post|AfterPost');
    end;

    [Test]
    [HandlerFunctions('PageCancel')]
    procedure RunModalVariable_Cancel()
    begin
        Start();
        Demand.RunModal();
        Same(Trace.Read(), '');
    end;

    [Test]
    [HandlerFunctions('PageCancel')]
    procedure RunVariable_Cancel()
    begin
        Start();
        Demand.Run();
        Same(Trace.Read(), '');
    end;

    [Test]
    [HandlerFunctions('PageError')]
    procedure RunVariable_HandlerError()
    begin
        Start();
        asserterror Demand.Run();
        Same(GetLastErrorText(), 'From the handler');
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure Refuses_RunVariable_Ok()
    begin
        Start();
        Demand.Run();
    end;

    [Test]
    procedure Refuses_RunVariable_WithoutPage()
    begin
        Start();
        Demand.UseRequestPage(false);
        Demand.Run();
    end;

    [Test]
    procedure Refuses_RunModalVariable_WithoutPage()
    begin
        Start();
        Demand.UseRequestPage(false);
        Demand.RunModal();
    end;

    [Test]
    [HandlerFunctions('WholeReport')]
    procedure Refuses_RunVariable_ReportHandler()
    begin
        Start();
        Demand.Run();
    end;

    [Test]
    [HandlerFunctions('PagePreview')]
    procedure Refuses_RunModal_Preview()
    begin
        Start();
        Demand.RunModal();
    end;

    [Test]
    [HandlerFunctions('PagePrint')]
    procedure Refuses_RunModal_Print()
    begin
        Start();
        Demand.RunModal();
    end;

    [Test]
    [HandlerFunctions('PageXml')]
    procedure Refuses_RunModal_SaveAsXmlInTheHandler()
    begin
        Start();
        Demand.RunModal();
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure Refuses_RunById()
    begin
        Start();
        Report.Run(Report::"NB Process");
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure Refuses_RunModalById()
    begin
        Start();
        Report.RunModal(Report::"NB Process");
    end;

    [Test]
    procedure Refuses_ExecuteVariable()
    begin
        Start();
        Demand.Execute('');
    end;

    [Test]
    procedure Refuses_ExecuteById()
    begin
        Start();
        Report.Execute(Report::"NB Process", '');
    end;

    [Test]
    procedure Refuses_PrintVariable()
    begin
        Start();
        Demand.Print('');
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure Refuses_RunRequestPageVariable()
    begin
        Start();
        Parameters := Demand.RunRequestPage();
    end;

    [Test]
    [HandlerFunctions('PageOk')]
    procedure Refuses_RunRequestPageById()
    begin
        Start();
        Parameters := Report.RunRequestPage(Report::"NB Process");
    end;

    [Test]
    procedure Refuses_WordXmlPart()
    begin
        Start();
        Parameters := Columns.WordXmlPart();
    end;

    [Test]
    procedure Refuses_SaveVariable_Modify()
    begin
        Start();
        Modified.SaveAs('', ReportFormat::Xml, Out);
    end;

    [Test]
    procedure Refuses_SaveVariable_Pdf()
    begin
        Start();
        Columns.SaveAs('', ReportFormat::Pdf, Out);
    end;

    local procedure Start()
    begin
        Clear(Demand);
        Trace.Restart();
        Row.DeleteAll();
        Add('ROOT', 1);
        Add('NEST', 1);
        Add('ADD', 1);
        Add('ADD', 2);
        Add('CHILD', 1);
        Commit();
        Buffer.Data.CreateOutStream(Out);
    end;

    local procedure Add(NewKind: Code[10]; Number: Integer)
    begin
        Row.Init();
        Row.Kind := NewKind;
        Row."No." := Number;
        Row.Insert();
    end;

    local procedure HasColumn(Number: Integer)
    var
        Input: InStream;
        Line: Text;
        Xml: Text;
    begin
        Buffer.Data.CreateInStream(Input, TextEncoding::UTF8);
        while not Input.EOS() do begin
            Input.ReadText(Line);
            Xml += Line;
        end;
        if not Xml.Contains(StrSubstNo('<Column name="ExtraNo">%1</Column>', Number)) then
            Error(Xml);
    end;

    local procedure Same(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('%1, expected %2', Actual, Expected);
    end;

    [RequestPageHandler]
    procedure PageOk(var Page: TestRequestPage "NB Process")
    begin
        Page.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure PageCancel(var Page: TestRequestPage "NB Process")
    begin
        Page.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure PageError(var Page: TestRequestPage "NB Process")
    begin
        Error('From the handler');
    end;

    [RequestPageHandler]
    procedure PagePreview(var Page: TestRequestPage "NB Process")
    begin
        Page.Preview().Invoke();
    end;

    [RequestPageHandler]
    procedure PagePrint(var Page: TestRequestPage "NB Process")
    begin
        Page.Print().Invoke();
    end;

    [RequestPageHandler]
    procedure PageXml(var Page: TestRequestPage "NB Process")
    begin
        Page.SaveAsXml('a.xml', 'b.xml');
    end;

    [ReportHandler]
    procedure WholeReport(var Whole: Report "NB Process")
    begin
    end;
}
