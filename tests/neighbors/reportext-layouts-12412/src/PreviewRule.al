// Review round 5: the declarations where the default kind and the RDLC layout come from two places. One report per
// declaration; each test opens the request page from a report variable and from the static run.
// Visible = Yes exactly for an RDLC default kind with an RDLC layout, Enabled = Yes (BC 28.5, standalone app).

report 50240 "Pr ExcelProp"
{
    ExcelLayout = './l/pr240.xlsx';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}
reportextension 50240 "x Pr ExcelProp" extends "Pr ExcelProp"
{
    rendering { layout(Pr240) { Type = Excel; LayoutFile = './l/pr240x.xlsx'; } }
}

report 50241 "Pr DWord Word"
{
    DefaultLayout = Word;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}
reportextension 50241 "x Pr DWord Word" extends "Pr DWord Word"
{
    rendering { layout(Pr241) { Type = Word; LayoutFile = './l/pr241.docx'; } }
}

report 50242 "Pr DWord Excel"
{
    DefaultLayout = Word;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}
reportextension 50242 "x Pr DWord Excel" extends "Pr DWord Excel"
{
    rendering { layout(Pr242) { Type = Excel; LayoutFile = './l/pr242.xlsx'; } }
}

report 50243 "Pr DRdlc Word"
{
    DefaultLayout = RDLC;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}
reportextension 50243 "x Pr DRdlc Word" extends "Pr DRdlc Word"
{
    rendering { layout(Pr243) { Type = Word; LayoutFile = './l/pr243.docx'; } }
}

report 50244 "Pr DRdlc Rdlc"
{
    DefaultLayout = RDLC;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}
reportextension 50244 "x Pr DRdlc Rdlc" extends "Pr DRdlc Rdlc"
{
    rendering { layout(Pr244) { Type = RDLC; LayoutFile = './l/pr244.rdlc'; } }
}

report 50245 "Pr DWord Rdlc"
{
    DefaultLayout = Word;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}
reportextension 50245 "x Pr DWord Rdlc" extends "Pr DWord Rdlc"
{
    rendering { layout(Pr245) { Type = RDLC; LayoutFile = './l/pr245.rdlc'; } }
}

report 50246 "Pr WordOnly Rdlc"
{
    WordLayout = './l/pr246.docx';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}
reportextension 50246 "x Pr WordOnly Rdlc" extends "Pr WordOnly Rdlc"
{
    rendering { layout(Pr246) { Type = RDLC; LayoutFile = './l/pr246.rdlc'; } }
}

report 50247 "Pr DRdlcWord Rdlc"
{
    DefaultLayout = RDLC;
    WordLayout = './l/pr247.docx';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}
reportextension 50247 "x Pr DRdlcWord Rdlc" extends "Pr DRdlcWord Rdlc"
{
    rendering { layout(Pr247) { Type = RDLC; LayoutFile = './l/pr247.rdlc'; } }
}

report 50248 "Pr None Both"
{
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}
reportextension 50248 "x Pr None Both" extends "Pr None Both"
{
    rendering
    {
        layout(Pr248a) { Type = RDLC; LayoutFile = './l/pr248.rdlc'; }
        layout(Pr248b) { Type = Word; LayoutFile = './l/pr248.docx'; }
    }
}

report 50249 "Pr DRdlc"
{
    DefaultLayout = RDLC;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

report 50250 "Pr DWord"
{
    DefaultLayout = Word;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

report 50251 "Pr DRdlc PropRdlc"
{
    DefaultLayout = RDLC;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}
reportextension 50251 "x Pr DRdlc PropRdlc" extends "Pr DRdlc PropRdlc"
{
    RDLCLayout = './l/pr251.rdlc';
}

report 50252 "Pr DRdlc PropWord"
{
    DefaultLayout = RDLC;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}
reportextension 50252 "x Pr DRdlc PropWord" extends "Pr DRdlc PropWord"
{
    WordLayout = './l/pr252.docx';
}

report 50253 "Pr DRdlc PropExcel"
{
    DefaultLayout = RDLC;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}
reportextension 50253 "x Pr DRdlc PropExcel" extends "Pr DRdlc PropExcel"
{
    ExcelLayout = './l/pr253.xlsx';
}

report 50254 "Pr DWord PropWord"
{
    DefaultLayout = Word;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}
reportextension 50254 "x Pr DWord PropWord" extends "Pr DWord PropWord"
{
    WordLayout = './l/pr254.docx';
}

report 50255 "Pr DWord PropExcel"
{
    DefaultLayout = Word;
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}
reportextension 50255 "x Pr DWord PropExcel" extends "Pr DWord PropExcel"
{
    ExcelLayout = './l/pr255.xlsx';
}

reportextension 50256 "x RLN Other NoFile" extends "RLN Other NoFile"
{
    rendering { layout(Pr256) { Type = RDLC; LayoutFile = './l/pr256.rdlc'; } }
}

codeunit 50240 "RLN Preview Rule Tests"
{
    Subtype = Test;

    var
        R: Codeunit "RLN Routes";
        Seen: Text;

    local procedure Start()
    begin
        Seen := '';
        Commit();
    end;

    local procedure See(Visible: Boolean; Enabled: Boolean)
    begin
        Seen += Format(Visible) + ',' + Format(Enabled) + ';';
    end;

    [Test]
    [HandlerFunctions('H240')]
    procedure OwnExcelNoDefault_ExtRenderingExcel()
    var
        Rep: Report "Pr ExcelProp";
    begin
        Start();
        Rep.Run();
        Report.RunModal(Report::"Pr ExcelProp");
        R.Same('No,Yes;No,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H241')]
    procedure DefaultWordNoFile_ExtRenderingWord()
    var
        Rep: Report "Pr DWord Word";
    begin
        Start();
        Rep.Run();
        Report.RunModal(Report::"Pr DWord Word");
        R.Same('No,Yes;No,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H242')]
    procedure DefaultWordNoFile_ExtRenderingExcel()
    var
        Rep: Report "Pr DWord Excel";
    begin
        Start();
        Rep.RunModal();
        Report.Run(Report::"Pr DWord Excel");
        R.Same('No,Yes;No,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H243')]
    procedure DefaultRdlcNoFile_ExtRenderingWord()
    var
        Rep: Report "Pr DRdlc Word";
    begin
        Start();
        Rep.Run();
        Report.RunModal(Report::"Pr DRdlc Word");
        R.Same('No,Yes;No,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H244')]
    procedure DefaultRdlcNoFile_ExtRenderingRdlc()
    var
        Rep: Report "Pr DRdlc Rdlc";
    begin
        Start();
        Rep.Run();
        Report.RunModal(Report::"Pr DRdlc Rdlc");
        R.Same('Yes,Yes;Yes,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H245')]
    procedure DefaultWordNoFile_ExtRenderingRdlc()
    var
        Rep: Report "Pr DWord Rdlc";
    begin
        Start();
        Rep.RunModal();
        Report.Run(Report::"Pr DWord Rdlc");
        R.Same('No,Yes;No,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H246')]
    procedure WordLayoutOnly_ExtRenderingRdlc()
    var
        Rep: Report "Pr WordOnly Rdlc";
    begin
        Start();
        Rep.Run();
        Report.RunModal(Report::"Pr WordOnly Rdlc");
        R.Same('Yes,Yes;Yes,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H247')]
    procedure DefaultRdlcWordLayout_ExtRenderingRdlc()
    var
        Rep: Report "Pr DRdlcWord Rdlc";
    begin
        Start();
        Rep.RunModal();
        Report.Run(Report::"Pr DRdlcWord Rdlc");
        R.Same('Yes,Yes;Yes,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H248')]
    procedure NoLayout_ExtRenderingRdlcAndWord()
    var
        Rep: Report "Pr None Both";
    begin
        Start();
        Rep.Run();
        Report.RunModal(Report::"Pr None Both");
        R.Same('Yes,Yes;Yes,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H249')]
    procedure DefaultRdlcNoFile_NoExtension()
    var
        Rep: Report "Pr DRdlc";
    begin
        Start();
        Rep.Run();
        Report.RunModal(Report::"Pr DRdlc");
        R.Same('No,Yes;No,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H250')]
    procedure DefaultWordNoFile_NoExtension()
    var
        Rep: Report "Pr DWord";
    begin
        Start();
        Rep.RunModal();
        Report.Run(Report::"Pr DWord");
        R.Same('No,Yes;No,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H251')]
    procedure DefaultRdlcNoFile_ExtPropertyRdlc()
    var
        Rep: Report "Pr DRdlc PropRdlc";
    begin
        Start();
        Rep.Run();
        Report.RunModal(Report::"Pr DRdlc PropRdlc");
        R.Same('Yes,Yes;Yes,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H252')]
    procedure DefaultRdlcNoFile_ExtPropertyWord()
    var
        Rep: Report "Pr DRdlc PropWord";
    begin
        Start();
        Rep.Run();
        Report.RunModal(Report::"Pr DRdlc PropWord");
        R.Same('No,Yes;No,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H253')]
    procedure DefaultRdlcNoFile_ExtPropertyExcel()
    var
        Rep: Report "Pr DRdlc PropExcel";
    begin
        Start();
        Rep.RunModal();
        Report.Run(Report::"Pr DRdlc PropExcel");
        R.Same('No,Yes;No,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H254')]
    procedure DefaultWordNoFile_ExtPropertyWord()
    var
        Rep: Report "Pr DWord PropWord";
    begin
        Start();
        Rep.Run();
        Report.RunModal(Report::"Pr DWord PropWord");
        R.Same('No,Yes;No,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H255')]
    procedure DefaultWordNoFile_ExtPropertyExcel()
    var
        Rep: Report "Pr DWord PropExcel";
    begin
        Start();
        Rep.Run();
        Report.RunModal(Report::"Pr DWord PropExcel");
        R.Same('No,Yes;No,Yes;', Seen);
    end;

    // The extension is in another app than the report: a report without its layout file keeps the refusal.
    [Test]
    [HandlerFunctions('H256')]
    procedure OtherAppNoFile_ExtRenderingRdlc()
    begin
        Start();
        Report.Run(Report::"RLN Other NoFile");
        R.Same('not measured', Seen);
    end;

    [RequestPageHandler]
    procedure H240(var P: TestRequestPage "Pr ExcelProp")
    begin
        See(P.Preview().Visible(), P.Preview().Enabled());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure H241(var P: TestRequestPage "Pr DWord Word")
    begin
        See(P.Preview().Visible(), P.Preview().Enabled());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure H242(var P: TestRequestPage "Pr DWord Excel")
    begin
        See(P.Preview().Visible(), P.Preview().Enabled());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure H243(var P: TestRequestPage "Pr DRdlc Word")
    begin
        See(P.Preview().Visible(), P.Preview().Enabled());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure H244(var P: TestRequestPage "Pr DRdlc Rdlc")
    begin
        See(P.Preview().Visible(), P.Preview().Enabled());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure H245(var P: TestRequestPage "Pr DWord Rdlc")
    begin
        See(P.Preview().Visible(), P.Preview().Enabled());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure H246(var P: TestRequestPage "Pr WordOnly Rdlc")
    begin
        See(P.Preview().Visible(), P.Preview().Enabled());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure H247(var P: TestRequestPage "Pr DRdlcWord Rdlc")
    begin
        See(P.Preview().Visible(), P.Preview().Enabled());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure H248(var P: TestRequestPage "Pr None Both")
    begin
        See(P.Preview().Visible(), P.Preview().Enabled());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure H249(var P: TestRequestPage "Pr DRdlc")
    begin
        See(P.Preview().Visible(), P.Preview().Enabled());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure H250(var P: TestRequestPage "Pr DWord")
    begin
        See(P.Preview().Visible(), P.Preview().Enabled());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure H251(var P: TestRequestPage "Pr DRdlc PropRdlc")
    begin
        See(P.Preview().Visible(), P.Preview().Enabled());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure H252(var P: TestRequestPage "Pr DRdlc PropWord")
    begin
        See(P.Preview().Visible(), P.Preview().Enabled());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure H253(var P: TestRequestPage "Pr DRdlc PropExcel")
    begin
        See(P.Preview().Visible(), P.Preview().Enabled());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure H254(var P: TestRequestPage "Pr DWord PropWord")
    begin
        See(P.Preview().Visible(), P.Preview().Enabled());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure H255(var P: TestRequestPage "Pr DWord PropExcel")
    begin
        See(P.Preview().Visible(), P.Preview().Enabled());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure H256(var P: TestRequestPage "RLN Other NoFile")
    begin
        See(P.Preview().Visible(), P.Preview().Enabled());
        P.Cancel().Invoke();
    end;
}
