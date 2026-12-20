codeunit 97691 "NBR Unserved Tests"
{
    Subtype = Test;

    var
        Util: Codeunit "NBR Util";

    [Test]
    procedure UNSERVED_NoneExtRdlcAndWord_Run()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.RunLog(Report::"NBR None Ext Rdlc And Word") = '' then
            Error('no trigger');
    end;

    [Test]
    procedure UNSERVED_NoneExtRdlcAndWord_SaveAsXml()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if StrPos(Util.Xml(Report::"NBR None Ext Rdlc And Word"), '<Column name="NumCol">2</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure UNSERVED_WordExtRdlc_Run()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.RunLog(Report::"NBR Word Ext Rdlc") = '' then
            Error('no trigger');
    end;

    [Test]
    procedure UNSERVED_WordExtRdlc_SaveAsXml()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if StrPos(Util.Xml(Report::"NBR Word Ext Rdlc"), '<Column name="NumCol">2</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure UNSERVED_RequestPageExtRdlc_Run()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.RunLog(Report::"NBR Page Ext Rdlc") = '' then
            Error('no trigger');
    end;

    [Test]
    procedure UNSERVED_RequestPageExtRdlc_SaveAsXml()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if StrPos(Util.Xml(Report::"NBR Page Ext Rdlc"), '<Column name="NumCol">2</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure UNSERVED_ProcOnlyExtRdlc_Run()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.RunLog(Report::"NBR ProcOnly Ext Rdlc") = '' then
            Error('no trigger');
    end;

    [Test]
    procedure UNSERVED_ProcOnlyExtRdlc_SaveAsXml()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if StrPos(Util.Xml(Report::"NBR ProcOnly Ext Rdlc"), '<Column name="NumCol">2</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure UNSERVED_NoneExtRdlcExtWord_Run()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.RunLog(Report::"NBR None Ext Rdlc Ext Word") = '' then
            Error('no trigger');
    end;

    [Test]
    procedure UNSERVED_NoneExtRdlcExtWord_SaveAsXml()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if StrPos(Util.Xml(Report::"NBR None Ext Rdlc Ext Word"), '<Column name="NumCol">2</Column>') = 0 then
            Error('column missing');
    end;

    [Test]
    procedure UNSERVED_DefaultWordExtRdlc_Run()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.RunLog(Report::"NBR DefLayout Word Ext Rdlc") = '' then
            Error('no trigger');
    end;

    [Test]
    procedure UNSERVED_DefaultWordExtRdlc_SaveAsXml()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if StrPos(Util.Xml(Report::"NBR DefLayout Word Ext Rdlc"), '<Column name="NumCol">2</Column>') = 0 then
            Error('column missing');
    end;
}
