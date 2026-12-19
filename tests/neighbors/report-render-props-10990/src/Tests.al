codeunit 97690 "NBR Tests"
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

    local procedure Rows(ReportId: Integer): Integer
    var
        Layout: Record "Report Layout List";
    begin
        Layout.SetRange("Report ID", ReportId);
        exit(Layout.Count());
    end;

    local procedure RunLog(ReportId: Integer): Text
    var
        Seen: Codeunit "NBR Seen";
    begin
        Seen.Reset();
        Report.Run(ReportId);
        exit(Seen.Text());
    end;

    local procedure NoLayoutError(ReportId: Integer)
    begin
        asserterror Report.Run(ReportId);
        if GetLastErrorCode() <> 'ReportNoLayout' then
            Error('error %1', GetLastErrorCode());
    end;

    [Test]
    procedure NoneExtRdlcOnly_Run()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if RunLog(Report::"NBR None Ext Rdlc Only") = '' then
            Error('no trigger');
    end;

    [Test]
    procedure NoneExtRdlcOnly_SaveAsXml()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if StrPos(Xml(Report::"NBR None Ext Rdlc Only"), '<Column name="NumCol">2</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure NoneExtRdlcOnly_Rows()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Rows(Report::"NBR None Ext Rdlc Only") <> 1 then
            Error('rows %1', Rows(Report::"NBR None Ext Rdlc Only"));
    end;

    [Test]
    procedure NoneExtRdlcTrig_Run()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if RunLog(Report::"NBR None Ext Rdlc Trig") = '' then
            Error('no trigger');
    end;

    [Test]
    procedure NoneExtRdlcTrig_SaveAsXml()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if StrPos(Xml(Report::"NBR None Ext Rdlc Trig"), '<Column name="NumCol">2</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure NoneExtRdlcTrig_Rows()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Rows(Report::"NBR None Ext Rdlc Trig") <> 1 then
            Error('rows %1', Rows(Report::"NBR None Ext Rdlc Trig"));
    end;


    [Test]
    procedure NoneExtWordTrig_SaveAsXml()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if StrPos(Xml(Report::"NBR None Ext Word Trig"), '<Column name="NumCol">2</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure NoneExtWordTrig_Rows()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Rows(Report::"NBR None Ext Word Trig") <> 1 then
            Error('rows %1', Rows(Report::"NBR None Ext Word Trig"));
    end;


    [Test]
    procedure NoneExtExcelTrig_SaveAsXml()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if StrPos(Xml(Report::"NBR None Ext Excel Trig"), '<Column name="NumCol">2</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure NoneExtExcelTrig_Rows()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Rows(Report::"NBR None Ext Excel Trig") <> 1 then
            Error('rows %1', Rows(Report::"NBR None Ext Excel Trig"));
    end;

    [Test]
    procedure NoneTwoExtRdlc_Run()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if RunLog(Report::"NBR None Two Ext Rdlc") = '' then
            Error('no trigger');
    end;

    [Test]
    procedure NoneTwoExtRdlc_SaveAsXml()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if StrPos(Xml(Report::"NBR None Two Ext Rdlc"), '<Column name="NumCol">2</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure NoneTwoExtRdlc_Rows()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Rows(Report::"NBR None Two Ext Rdlc") <> 2 then
            Error('rows %1', Rows(Report::"NBR None Two Ext Rdlc"));
    end;

    [Test]
    procedure RdlcExtRdlc_Run()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if RunLog(Report::"NBR Rdlc Ext Rdlc") = '' then
            Error('no trigger');
    end;

    [Test]
    procedure RdlcExtRdlc_SaveAsXml()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if StrPos(Xml(Report::"NBR Rdlc Ext Rdlc"), '<Column name="NumCol">2</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure RdlcExtRdlc_Rows()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Rows(Report::"NBR Rdlc Ext Rdlc") <> 2 then
            Error('rows %1', Rows(Report::"NBR Rdlc Ext Rdlc"));
    end;

    [Test]
    procedure UNSERVED_NoneExtRdlcAndWord_Run()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if RunLog(Report::"NBR None Ext Rdlc And Word") = '' then
            Error('no trigger');
    end;

    [Test]
    procedure UNSERVED_NoneExtRdlcAndWord_SaveAsXml()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if StrPos(Xml(Report::"NBR None Ext Rdlc And Word"), '<Column name="NumCol">2</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure UNSERVED_NoneExtRdlcAndWord_Rows()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Rows(Report::"NBR None Ext Rdlc And Word") <> 2 then
            Error('rows %1', Rows(Report::"NBR None Ext Rdlc And Word"));
    end;

    [Test]
    procedure UNSERVED_WordExtRdlc_Run()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if RunLog(Report::"NBR Word Ext Rdlc") = '' then
            Error('no trigger');
    end;

    [Test]
    procedure UNSERVED_WordExtRdlc_SaveAsXml()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if StrPos(Xml(Report::"NBR Word Ext Rdlc"), '<Column name="NumCol">2</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure UNSERVED_WordExtRdlc_Rows()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Rows(Report::"NBR Word Ext Rdlc") <> 2 then
            Error('rows %1', Rows(Report::"NBR Word Ext Rdlc"));
    end;

    [Test]
    procedure UNSERVED_RequestPageExtRdlc_Run()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if RunLog(Report::"NBR Page Ext Rdlc") = '' then
            Error('no trigger');
    end;

    [Test]
    procedure UNSERVED_RequestPageExtRdlc_SaveAsXml()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if StrPos(Xml(Report::"NBR Page Ext Rdlc"), '<Column name="NumCol">2</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure UNSERVED_RequestPageExtRdlc_Rows()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Rows(Report::"NBR Page Ext Rdlc") <> 0 then
            Error('rows %1', Rows(Report::"NBR Page Ext Rdlc"));
    end;

    [Test]
    procedure UNSERVED_ProcOnlyExtRdlc_Run()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if RunLog(Report::"NBR ProcOnly Ext Rdlc") = '' then
            Error('no trigger');
    end;

    [Test]
    procedure UNSERVED_ProcOnlyExtRdlc_SaveAsXml()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if StrPos(Xml(Report::"NBR ProcOnly Ext Rdlc"), '<Column name="NumCol">2</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure UNSERVED_ProcOnlyExtRdlc_Rows()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Rows(Report::"NBR ProcOnly Ext Rdlc") <> 0 then
            Error('rows %1', Rows(Report::"NBR ProcOnly Ext Rdlc"));
    end;

    [Test]
    procedure UNSERVED_NoneExtRdlcExtWord_Run()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if RunLog(Report::"NBR None Ext Rdlc Ext Word") = '' then
            Error('no trigger');
    end;

    [Test]
    procedure UNSERVED_NoneExtRdlcExtWord_SaveAsXml()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if StrPos(Xml(Report::"NBR None Ext Rdlc Ext Word"), '<Column name="NumCol">2</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure UNSERVED_NoneExtRdlcExtWord_Rows()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Rows(Report::"NBR None Ext Rdlc Ext Word") <> 2 then
            Error('rows %1', Rows(Report::"NBR None Ext Rdlc Ext Word"));
    end;

    [Test]
    procedure UNSERVED_DefaultWordExtRdlc_Run()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if RunLog(Report::"NBR DefLayout Word Ext Rdlc") = '' then
            Error('no trigger');
    end;

    [Test]
    procedure UNSERVED_DefaultWordExtRdlc_SaveAsXml()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if StrPos(Xml(Report::"NBR DefLayout Word Ext Rdlc"), '<Column name="NumCol">2</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure UNSERVED_DefaultWordExtRdlc_Rows()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Rows(Report::"NBR DefLayout Word Ext Rdlc") <> 0 then
            Error('rows %1', Rows(Report::"NBR DefLayout Word Ext Rdlc"));
    end;

    [Test]
    procedure NoneExtWordTrig_ReportNoLayout()
    var
        Seen: Codeunit "NBR Seen";
    begin
        NoLayoutError(Report::"NBR None Ext Word Trig");
    end;

    [Test]
    procedure NoneExtExcelTrig_ReportNoLayout()
    var
        Seen: Codeunit "NBR Seen";
    begin
        NoLayoutError(Report::"NBR None Ext Excel Trig");
    end;

    [Test]
    procedure ExtImgNone_Run_ReportNoLayout()
    var
        Seen: Codeunit "NBR Seen";
    begin
        NoLayoutError(Report::"NBR ExtImg None");
    end;

    [Test]
    procedure ExtImgRdlc_Run()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if RunLog(Report::"NBR ExtImg Rdlc") <> 'Pre,Row,Row,Post,' then
            Error('log');
    end;

    [Test]
    procedure ExtImgRdlc_Execute()
    var
        Seen: Codeunit "NBR Seen";
    begin
        Report.Execute(Report::"NBR ExtImg Rdlc", '');
    end;

    [Test]
    procedure ExtImgRdlc_SaveAsXml()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if StrPos(Xml(Report::"NBR ExtImg Rdlc"), '<Column name="NumCol">2</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure ExtImgProcOnly_Run()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if RunLog(Report::"NBR ExtImg ProcOnly") <> 'Pre,Row,Row,Post,' then
            Error('log');
    end;

    [Test]
    procedure ExtImgRendering_SaveAsXml()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if StrPos(Xml(Report::"NBR ExtImg Rendering"), '<Column name="NumCol">1</Column>') = 0 then
            Error('column missing');
    end;


    [Test]
    procedure BaseRdlcAlone_Rows()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Rows(Report::"NBR Base Rdlc Alone") <> 1 then
            Error('rows');
    end;
}
