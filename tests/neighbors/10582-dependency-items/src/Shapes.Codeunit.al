codeunit 50888 "NB Dependency Items Shapes"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Row: Record "NB Row";
        Buffer: Record "NB Row" temporary;
        Trace: Codeunit "NB Trace";
        Reference: RecordRef;
        Out: OutStream;
        Parameters: Text;

    [Test]
    procedure SaveById_AddAfter_ModifyAndColumn()
    begin
        Start();
        Report.SaveAs(Report::"NB After", '', ReportFormat::Xml, Out);
        Same(Trace.Read(), 'BeforePre|own.Pre|AfterPre|BeforeAGR|own.AGR|AfterAGR|BeforeAGR|own.AGR|AfterAGR|BeforePost|own.Post|AfterPost');
        HasColumn(2);
    end;

    [Test]
    procedure SaveById_AddBefore_Modify()
    begin
        Start();
        Report.SaveAs(Report::"NB Before Modify", '', ReportFormat::Xml, Out);
        Same(Trace.Read(), 'BeforePre|own.Pre|AfterPre|BeforeAGR|own.AGR|AfterAGR|BeforeAGR|own.AGR|AfterAGR|BeforePost|own.Post|AfterPost');
    end;

    [Test]
    procedure SaveById_AddBefore_Column()
    begin
        Start();
        Report.SaveAs(Report::"NB Before", '', ReportFormat::Xml, Out);
        HasColumn(2);
    end;

    [Test]
    procedure SaveById_ModifyOfAnItemWithAChild()
    begin
        Start();
        Report.SaveAs(Report::"NB Parent", '', ReportFormat::Xml, Out);
        Same(Trace.Read(), 'BeforePre|own.Pre|AfterPre|BeforeAGR|own.AGR|AfterAGR|child.AGR|BeforeAGR|own.AGR|AfterAGR|child.AGR|BeforePost|own.Post|AfterPost');
    end;

    [Test]
    procedure SaveById_LowerIdInTheOtherApp_NothingInCommon()
    begin
        Start();
        Report.SaveAs(Report::"NB Inverted Apart", '', ReportFormat::Xml, Out);
        Same(Trace.Read(), 'BeforePre|own.Pre|AfterPre|BeforeAGR|own.AGR|AfterAGR|BeforeAGR|own.AGR|AfterAGR|BeforePost|own.Post|AfterPost');
    end;

    [Test]
    procedure Refuses_AddAfterTheItem()
    begin
        Start();
        Report.SaveAs(Report::"NB Item After", '', ReportFormat::Xml, Out);
    end;

    [Test]
    procedure Refuses_AddBeforeTheItem()
    begin
        Start();
        Report.SaveAs(Report::"NB Item Before", '', ReportFormat::Xml, Out);
    end;

    [Test]
    procedure Refuses_AddInsideTheItem()
    begin
        Start();
        Report.SaveAs(Report::"NB Item Inside", '', ReportFormat::Xml, Out);
    end;

    [Test]
    procedure Refuses_RequestFilterFields()
    begin
        Start();
        Report.SaveAs(Report::"NB Filter Fields", '', ReportFormat::Xml, Out);
    end;

    [Test]
    procedure Refuses_TwoModifies()
    begin
        Start();
        Report.SaveAs(Report::"NB Two Modifies", '', ReportFormat::Xml, Out);
    end;

    [Test]
    procedure Refuses_ModifyOfAChildOfTheItem()
    begin
        Start();
        Report.SaveAs(Report::"NB Child", '', ReportFormat::Xml, Out);
    end;

    [Test]
    procedure Refuses_ItemBesideATopItem()
    begin
        Start();
        Report.SaveAs(Report::"NB Top", '', ReportFormat::Xml, Out);
    end;

    [Test]
    procedure Refuses_TemporaryItem()
    begin
        Start();
        Report.SaveAs(Report::"NB Temporary", '', ReportFormat::Xml, Out);
    end;

    [Test]
    procedure Refuses_LowerIdInTheOtherApp_OneItem()
    begin
        Start();
        Report.SaveAs(Report::"NB Inverted Item", '', ReportFormat::Xml, Out);
    end;

    [Test]
    procedure Refuses_LowerIdInTheOtherApp_OneAnchor()
    begin
        Start();
        Report.SaveAs(Report::"NB Inverted Anchor", '', ReportFormat::Xml, Out);
    end;

    [Test]
    procedure Refuses_LowerIdInTheOtherApp_OneReportTrigger()
    begin
        Start();
        Report.SaveAs(Report::"NB Inverted Trigger", '', ReportFormat::Xml, Out);
    end;

    [Test]
    procedure Refuses_SaveById_Pdf()
    begin
        Start();
        Report.SaveAs(Report::"NB After", '', ReportFormat::Pdf, Out);
    end;

    [Test]
    procedure Refuses_SaveById_RecordRef()
    begin
        Start();
        Row.FindFirst();
        Reference.GetTable(Row);
        Report.SaveAs(Report::"NB After", '', ReportFormat::Xml, Out, Reference);
    end;

    [Test]
    procedure Refuses_SaveById_Parameters()
    begin
        Start();
        Report.SaveAs(Report::"NB After", '<ReportParameters/>', ReportFormat::Xml, Out);
    end;

    local procedure Start()
    begin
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
}
