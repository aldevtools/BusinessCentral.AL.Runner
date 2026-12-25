codeunit 97690 "NBR Tests"
{
    Subtype = Test;

    var
        Util: Codeunit "NBR Util";

    [Test]
    procedure NoneExtRdlcOnly_Run()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.RunLog(Report::"NBR None Ext Rdlc Only") = '' then
            Error('no trigger');
    end;

    [Test]
    procedure NoneExtRdlcOnly_SaveAsXml()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if StrPos(Util.Xml(Report::"NBR None Ext Rdlc Only"), '<Column name="NumCol">2</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure NoneExtRdlcTrig_Run()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.RunLog(Report::"NBR None Ext Rdlc Trig") = '' then
            Error('no trigger');
    end;

    [Test]
    procedure NoneExtRdlcTrig_SaveAsXml()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if StrPos(Util.Xml(Report::"NBR None Ext Rdlc Trig"), '<Column name="NumCol">2</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure NoneExtWordTrig_SaveAsXml()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if StrPos(Util.Xml(Report::"NBR None Ext Word Trig"), '<Column name="NumCol">2</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure NoneExtExcelTrig_SaveAsXml()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if StrPos(Util.Xml(Report::"NBR None Ext Excel Trig"), '<Column name="NumCol">2</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure NoneTwoExtRdlc_Run()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.RunLog(Report::"NBR None Two Ext Rdlc") = '' then
            Error('no trigger');
    end;

    [Test]
    procedure NoneTwoExtRdlc_SaveAsXml()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if StrPos(Util.Xml(Report::"NBR None Two Ext Rdlc"), '<Column name="NumCol">2</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure RdlcExtRdlc_Run()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.RunLog(Report::"NBR Rdlc Ext Rdlc") = '' then
            Error('no trigger');
    end;

    [Test]
    procedure RdlcExtRdlc_SaveAsXml()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if StrPos(Util.Xml(Report::"NBR Rdlc Ext Rdlc"), '<Column name="NumCol">2</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure NoneExtWordTrig_ReportNoLayout()
    var
        Seen: Codeunit "NBR Seen";
    begin
        Util.NoLayoutError(Report::"NBR None Ext Word Trig");
    end;

    [Test]
    procedure NoneExtExcelTrig_ReportNoLayout()
    var
        Seen: Codeunit "NBR Seen";
    begin
        Util.NoLayoutError(Report::"NBR None Ext Excel Trig");
    end;

    [Test]
    procedure ExtImgNone_Run_ReportNoLayout()
    var
        Seen: Codeunit "NBR Seen";
    begin
        Util.NoLayoutError(Report::"NBR ExtImg None");
    end;

    [Test]
    procedure ExtImgRdlc_Run()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.RunLog(Report::"NBR ExtImg Rdlc") <> 'Pre,Row,Row,Post,' then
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
        if StrPos(Util.Xml(Report::"NBR ExtImg Rdlc"), '<Column name="NumCol">2</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure ExtImgProcOnly_Run()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.RunLog(Report::"NBR ExtImg ProcOnly") <> 'Pre,Row,Row,Post,' then
            Error('log');
    end;

    [Test]
    procedure ExtImgRendering_SaveAsXml()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if StrPos(Util.Xml(Report::"NBR ExtImg Rendering"), '<Column name="NumCol">1</Column>') = 0 then
            Error('column missing');
    end;
}
