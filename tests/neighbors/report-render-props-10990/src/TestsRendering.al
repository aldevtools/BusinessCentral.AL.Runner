codeunit 97740 "NBR Rendering Tests"
{
    Subtype = Test;

    var
        Util: Codeunit "NBR Util";

    [Test]
    procedure RenderingExtRdlc_Rows()
    begin
        if Util.Rows(Report::"NBR Rend Ext Rdlc") <> 2 then
            Error('rows %1', Util.Rows(Report::"NBR Rend Ext Rdlc"));
    end;

    [Test]
    procedure RenderingExtTwo_Rows()
    begin
        if Util.Rows(Report::"NBR Rend Ext Two") <> 3 then
            Error('rows %1', Util.Rows(Report::"NBR Rend Ext Two"));
    end;

    [Test]
    procedure MissingBaseRdlc_Runs()
    begin
        Report.RunModal(Report::"NBR Missing Base Rdlc", false);
    end;

    [Test]
    procedure MissingExtRdlc_Runs()
    begin
        Report.RunModal(Report::"NBR Missing Ext Rdlc", false);
    end;

    [Test]
    procedure MissingExtWord_Runs()
    begin
        // Corpus PR 2674, MissingLayoutFile_ExtWordProperty_SameAsExistingFile: BC raises ReportNoLayout.
        asserterror Report.RunModal(Report::"NBR Missing Ext Word", false);
        if StrPos(GetLastErrorText(), 'does not have a valid layout') = 0 then
            Error('other error: %1', GetLastErrorText());
    end;

    [Test]
    procedure MissingExtRdlc_Rows()
    begin
        if Util.Rows(Report::"NBR Missing Ext Rdlc") <> 1 then
            Error('rows %1', Util.Rows(Report::"NBR Missing Ext Rdlc"));
    end;
}
