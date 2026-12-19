codeunit 97610 "NBR Tests"
{
    Subtype = Test;

    local procedure Xml(ReportId: Integer): Text
    var
        TempBlob: Codeunit "Temp Blob";
        OutS: OutStream;
        InS: InStream;
        Text: Text;
        Line: Text;
    begin
        TempBlob.CreateOutStream(OutS);
        Report.SaveAs(ReportId, '', ReportFormat::Xml, OutS);
        TempBlob.CreateInStream(InS);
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
        if StrPos(Xml(Report::"NBR ExtImg Renders"), '<NumCol>1</NumCol>') = 0 then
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
        Report.Run(Report::"NBR ExtImg Renders");
    end;

    [Test]
    procedure PaperSource_SaveAsXml()
    begin
        if StrPos(Xml(Report::"NBR PaperSource"), '<NumCol>1</NumCol>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure PdfFontEmbedding_SaveAsXml()
    begin
        if StrPos(Xml(Report::"NBR PdfFont"), '<NumCol>1</NumCol>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure ExtRdlc_SaveAsXml()
    begin
        if StrPos(Xml(Report::"NBR Base Rdlc"), '<NumCol>1</NumCol>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure ExtRdlc_LayoutList()
    begin
        if LayoutRows(Report::"NBR Base Rdlc") <> 1 then
            Error('rows');
    end;

    [Test]
    procedure ExtRdlc_Run()
    begin
        Report.Run(Report::"NBR Base Rdlc");
    end;

    [Test]
    procedure ExtRdlc_DefaultLayout()
    begin
        if Report.DefaultLayout(Report::"NBR Base Rdlc") <> ReportLayoutType::RDLC then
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
        if StrPos(Xml(Report::"NBR Base Word"), '<NumCol>1</NumCol>') = 0 then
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
        if StrPos(Xml(Report::"NBR Base Plain"), '<NumCol>1</NumCol>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure Plain_LayoutList()
    begin
        if LayoutRows(Report::"NBR Base Plain") <> 0 then
            Error('rows');
    end;
}
