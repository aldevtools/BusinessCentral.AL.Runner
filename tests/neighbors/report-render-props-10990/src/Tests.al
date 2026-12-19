codeunit 97610 "NBR Tests"
{
    Subtype = Test;

    local procedure Xml(ReportId: Integer): Text
    var
        Buffer: Record "NBR Buffer" temporary;
        OutS: OutStream;
        InS: InStream;
        Text: Text;
        Line: Text;
    begin
        Buffer.Data.CreateOutStream(OutS);
        Report.SaveAs(ReportId, '', ReportFormat::Xml, OutS);
        Buffer.Data.CreateInStream(InS);
        while not InS.EOS() do begin
            InS.ReadText(Line);
            Text += Line;
        end;
        exit(Text);
    end;

    local procedure LayoutRows(ReportId: Integer): Integer
    var
        Layout: Record "Report Layout List";
    begin
        Layout.SetRange("Report ID", ReportId);
        exit(Layout.Count());
    end;

    [Test]
    procedure ExtImg_SaveAsXml()
    begin
        if StrPos(Xml(Report::"NBR ExtImg Renders"), '<Column name="NumCol">1</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure ExtImg_Metadata()
    var
        Meta: Record "Report Metadata";
    begin
        Meta.Get(Report::"NBR ExtImg Renders");
        if not Meta.EnableExternalImages then
            Error('flag lost');
        Meta.Get(Report::"NBR Base Plain");
        if Meta.EnableExternalImages then
            Error('flag invented');
    end;

    [Test]
    procedure ExtImg_ProcessingOnly_Run()
    var
        Seen: Codeunit "NBR Seen";
    begin
        Seen.Reset();
        Report.Run(Report::"NBR ExtImg Processing");
        if not Seen.WasPosted() then
            Error('data item did not run');
    end;

    [Test]
    procedure ExtImg_Renders_Run()
    begin
        asserterror Report.Run(Report::"NBR ExtImg Renders");
        if GetLastErrorCode() <> 'ReportNoLayout' then
            Error('code %1', GetLastErrorCode());
    end;

    [Test]
    procedure PaperSource_SaveAsXml()
    begin
        if StrPos(Xml(Report::"NBR PaperSource"), '<Column name="NumCol">1</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure PdfFontEmbedding_SaveAsXml()
    begin
        if StrPos(Xml(Report::"NBR PdfFont"), '<Column name="NumCol">1</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure ExtRdlc_SaveAsXml()
    begin
        if StrPos(Xml(Report::"NBR Base Rdlc"), '<Column name="NumCol">1</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure ExtRdlc_LayoutList()
    begin
        if LayoutRows(Report::"NBR Base Rdlc") <> 1 then
            Error('rows');
    end;

    [Test]
    procedure ExtRdlc_DefaultLayout()
    begin
        if Report.DefaultLayout(Report::"NBR Base Rdlc") <> DefaultLayout::RDLC then
            Error('default layout');
    end;

    [Test]
    procedure ExtRdlc_LayoutStream()
    var
        InS: InStream;
    begin
        Report.RdlcLayout(Report::"NBR Base Rdlc", InS);
    end;

    [Test]
    procedure ExtWord_SaveAsXml()
    begin
        if StrPos(Xml(Report::"NBR Base Word"), '<Column name="NumCol">1</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure ExtWord_LayoutList()
    begin
        if LayoutRows(Report::"NBR Base Word") <> 1 then
            Error('rows');
    end;

    [Test]
    procedure Plain_SaveAsXml()
    begin
        if StrPos(Xml(Report::"NBR Base Plain"), '<Column name="NumCol">1</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure Plain_LayoutList()
    begin
        if LayoutRows(Report::"NBR Base Plain") <> 0 then
            Error('rows');
    end;

    [Test]
    procedure ExtRdlcWithCode_SaveAsXml()
    begin
        if StrPos(Xml(Report::"NBR Base Rdlc Code"), '<Column name="NumCol">1</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure ExtRdlcWithCode_TriggerRuns()
    var
        Seen: Codeunit "NBR Seen";
    begin
        Seen.Reset();
        Xml(Report::"NBR Base Rdlc Code");
        if not Seen.WasPosted() then
            Error('OnPreReport did not run');
    end;

    [Test]
    procedure ExtRdlcWithCode_LayoutList()
    begin
        if LayoutRows(Report::"NBR Base Rdlc Code") <> 1 then
            Error('rows');
    end;

    [Test]
    procedure ExtRdlcWithCode_Run()
    begin
        Report.Run(Report::"NBR Base Rdlc Code");
    end;

    [Test]
    procedure ExtWordWithCode_SaveAsXml()
    begin
        if StrPos(Xml(Report::"NBR Base Word Code"), '<Column name="NumCol">1</Column>') = 0 then
            Error('column missing');
    end;
}
