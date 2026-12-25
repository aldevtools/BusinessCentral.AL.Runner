codeunit 97693 "NBR Rows Tests"
{
    Subtype = Test;

    var
        Util: Codeunit "NBR Util";

    [Test]
    procedure NoneExtRdlcOnly_Rows()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.Rows(Report::"NBR None Ext Rdlc Only") <> 1 then
            Error('rows %1', Util.Rows(Report::"NBR None Ext Rdlc Only"));
    end;

    [Test]
    procedure NoneExtRdlcTrig_Rows()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.Rows(Report::"NBR None Ext Rdlc Trig") <> 1 then
            Error('rows %1', Util.Rows(Report::"NBR None Ext Rdlc Trig"));
    end;


    [Test]
    procedure NoneExtWordTrig_Rows()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.Rows(Report::"NBR None Ext Word Trig") <> 1 then
            Error('rows %1', Util.Rows(Report::"NBR None Ext Word Trig"));
    end;


    [Test]
    procedure NoneExtExcelTrig_Rows()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.Rows(Report::"NBR None Ext Excel Trig") <> 1 then
            Error('rows %1', Util.Rows(Report::"NBR None Ext Excel Trig"));
    end;

    [Test]
    procedure NoneTwoExtRdlc_Rows()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.Rows(Report::"NBR None Two Ext Rdlc") <> 2 then
            Error('rows %1', Util.Rows(Report::"NBR None Two Ext Rdlc"));
    end;

    [Test]
    procedure RdlcExtRdlc_Rows()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.Rows(Report::"NBR Rdlc Ext Rdlc") <> 2 then
            Error('rows %1', Util.Rows(Report::"NBR Rdlc Ext Rdlc"));
    end;
}

codeunit 97694 "NBR Unserved Rows Tests"
{
    Subtype = Test;

    var
        Util: Codeunit "NBR Util";

    [Test]
    procedure UNSERVED_NoneExtRdlcAndWord_Rows()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.Rows(Report::"NBR None Ext Rdlc And Word") <> 2 then
            Error('rows %1', Util.Rows(Report::"NBR None Ext Rdlc And Word"));
    end;

    [Test]
    procedure UNSERVED_WordExtRdlc_Rows()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.Rows(Report::"NBR Word Ext Rdlc") <> 2 then
            Error('rows %1', Util.Rows(Report::"NBR Word Ext Rdlc"));
    end;

    [Test]
    procedure UNSERVED_RequestPageExtRdlc_Rows()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.Rows(Report::"NBR Page Ext Rdlc") <> 0 then
            Error('rows %1', Util.Rows(Report::"NBR Page Ext Rdlc"));
    end;

    [Test]
    procedure UNSERVED_ProcOnlyExtRdlc_Rows()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.Rows(Report::"NBR ProcOnly Ext Rdlc") <> 0 then
            Error('rows %1', Util.Rows(Report::"NBR ProcOnly Ext Rdlc"));
    end;

    [Test]
    procedure UNSERVED_NoneExtRdlcExtWord_Rows()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.Rows(Report::"NBR None Ext Rdlc Ext Word") <> 2 then
            Error('rows %1', Util.Rows(Report::"NBR None Ext Rdlc Ext Word"));
    end;

    [Test]
    procedure UNSERVED_DefaultWordExtRdlc_Rows()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.Rows(Report::"NBR DefLayout Word Ext Rdlc") <> 0 then
            Error('rows %1', Util.Rows(Report::"NBR DefLayout Word Ext Rdlc"));
    end;
}

codeunit 97695 "NBR Neutral Tests"
{
    Subtype = Test;

    var
        Util: Codeunit "NBR Util";

    [Test]
    procedure BaseRdlcAlone_Rows()
    var
        Seen: Codeunit "NBR Seen";
    begin
        if Util.Rows(Report::"NBR Base Rdlc Alone") <> 1 then
            Error('rows');
    end;

    [Test]
    procedure OtherAppBaseExtRdlc_Rows()
    begin
        if Util.Rows(Report::"NBR Other App Base") <> 0 then
            Error('rows %1', Util.Rows(Report::"NBR Other App Base"));
    end;
}
