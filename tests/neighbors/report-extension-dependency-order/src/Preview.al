// Review round 2 of runner pull request 12486, HIGH 2, HIGH 3 and MED 1: `Preview.Visible`. Every expected value is
// what a standalone app answered on a local BC (the 28 series, minor 5) under Report.Run and Report.RunModal.
report 61891 "NB PV OwnProperty"
{
    RDLCLayout = './l/own.rdlc';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

reportextension 61891 "NB PV OwnProperty x" extends "NB PV OwnProperty"
{
    rendering { layout(NbPvPropertyL) { Type = RDLC; LayoutFile = './l/ext.rdlc'; } }
}

report 61892 "NB PV OwnRendering"
{
    DefaultRenderingLayout = NbPvOwnL;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
    rendering { layout(NbPvOwnL) { Type = RDLC; LayoutFile = './l/own.rdlc'; } }
}

reportextension 61892 "NB PV OwnRendering x" extends "NB PV OwnRendering"
{
    rendering { layout(NbPvRenderingL) { Type = RDLC; LayoutFile = './l/ext.rdlc'; } }
}

report 61893 "NB PV NoLayoutExtWord"
{
    UseRequestPage = false;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

reportextension 61893 "NB PV NoLayoutExtWord x" extends "NB PV NoLayoutExtWord"
{
    WordLayout = './l/ext.docx';

    trigger OnPreReport()
    begin
    end;
}

report 61894 "NB PV NoLayoutExtRdlc"
{
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

reportextension 61894 "NB PV NoLayoutExtRdlc x" extends "NB PV NoLayoutExtRdlc"
{
    RDLCLayout = './l/ext.rdlc';
}

codeunit 61899 "NB Preview Tests"
{
    Subtype = Test;

    var
        Seen: Boolean;

    local procedure Expect(Wanted: Boolean)
    begin
        if Seen <> Wanted then
            Error('Preview.Visible is %1, expected %2', Seen, Wanted);
    end;

    [Test]
    [HandlerFunctions('OwnPropertyPage')]
    procedure OwnRdlcPropertyAndExtRenderingRdlc_RunModal()
    begin
        Commit();
        Report.RunModal(Report::"NB PV OwnProperty");
        Expect(true);
    end;

    [Test]
    [HandlerFunctions('OwnRenderingPage')]
    procedure OwnRenderingRdlcAndExtRenderingRdlc_RunModal()
    begin
        Commit();
        Report.RunModal(Report::"NB PV OwnRendering");
        Expect(true);
    end;

    [Test]
    [HandlerFunctions('ExtWordPage')]
    procedure NoLayoutExtWordAndTrigger_VariableRunModal()
    var
        Rep: Report "NB PV NoLayoutExtWord";
    begin
        Commit();
        Rep.UseRequestPage(true);
        Rep.RunModal();
        Expect(false);
    end;

    [Test]
    [HandlerFunctions('ExtRdlcPage')]
    procedure NoLayoutExtRdlc_RunModal()
    begin
        Commit();
        Report.RunModal(Report::"NB PV NoLayoutExtRdlc");
        Expect(true);
    end;

    [RequestPageHandler]
    procedure OwnPropertyPage(var P: TestRequestPage "NB PV OwnProperty")
    begin
        Seen := P.Preview().Visible();
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure OwnRenderingPage(var P: TestRequestPage "NB PV OwnRendering")
    begin
        Seen := P.Preview().Visible();
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure ExtWordPage(var P: TestRequestPage "NB PV NoLayoutExtWord")
    begin
        Seen := P.Preview().Visible();
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure ExtRdlcPage(var P: TestRequestPage "NB PV NoLayoutExtRdlc")
    begin
        Seen := P.Preview().Visible();
        P.Cancel().Invoke();
    end;
}
