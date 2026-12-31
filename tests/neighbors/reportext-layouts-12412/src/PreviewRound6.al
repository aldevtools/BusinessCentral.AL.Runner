// Review round 6 (BC 28.5, two standalone apps). Visible = Yes exactly for an RDLC default kind with an RDLC layout,
// Enabled = Yes; the four starts answered alike. First a layout property of an extension in another app than the report.

reportextension 50260 "x RLN DR ExtRdlc" extends "RLN DR ExtRdlc" { RDLCLayout = './l/e260.rdlc'; }
reportextension 50261 "x RLN DR ExtWord" extends "RLN DR ExtWord" { WordLayout = './l/e261.docx'; }
reportextension 50262 "x RLN DR ExtExcel" extends "RLN DR ExtExcel" { ExcelLayout = './l/e262.xlsx'; }
reportextension 50263 "x RLN DW ExtRdlc" extends "RLN DW ExtRdlc" { RDLCLayout = './l/e263.rdlc'; }
reportextension 50264 "x RLN DW ExtWord" extends "RLN DW ExtWord" { WordLayout = './l/e264.docx'; }
reportextension 50265 "x RLN DW ExtExcel" extends "RLN DW ExtExcel" { ExcelLayout = './l/e265.xlsx'; }
reportextension 50266 "x RLN No ExtRdlc" extends "RLN No ExtRdlc" { RDLCLayout = './l/e266.rdlc'; }
reportextension 50267 "x RLN Excel ExtRdlc" extends "RLN Excel ExtRdlc" { RDLCLayout = './l/e267.rdlc'; }

// DefaultLayout = Excel next to an RDLC or Word layout, in one app.
report 50270 "Pr6 ExRendRdlc"
{
    DefaultLayout = Excel;
    ExcelLayout = './l/pr270.xlsx';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}
reportextension 50270 "x Pr6 ExRendRdlc" extends "Pr6 ExRendRdlc"
{
    rendering { layout(Pr270) { Type = RDLC; LayoutFile = './l/pr270.rdlc'; } }
}

report 50271 "Pr6 ExOwnRdlc"
{
    DefaultLayout = Excel;
    ExcelLayout = './l/pr271.xlsx';
    RDLCLayout = './l/pr271.rdlc';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

report 50272 "Pr6 ExPropRdlc"
{
    DefaultLayout = Excel;
    ExcelLayout = './l/pr272.xlsx';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}
reportextension 50272 "x Pr6 ExPropRdlc" extends "Pr6 ExPropRdlc" { RDLCLayout = './l/pr272x.rdlc'; }

report 50273 "Pr6 ExRendWord"
{
    DefaultLayout = Excel;
    ExcelLayout = './l/pr273.xlsx';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}
reportextension 50273 "x Pr6 ExRendWord" extends "Pr6 ExRendWord"
{
    rendering { layout(Pr273) { Type = Word; LayoutFile = './l/pr273.docx'; } }
}

report 50274 "Pr6 ExOwnWord"
{
    DefaultLayout = Excel;
    ExcelLayout = './l/pr274.xlsx';
    WordLayout = './l/pr274.docx';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

report 50275 "Pr6 ExPropWord"
{
    DefaultLayout = Excel;
    ExcelLayout = './l/pr275.xlsx';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}
reportextension 50275 "x Pr6 ExPropWord" extends "Pr6 ExPropWord" { WordLayout = './l/pr275x.docx'; }

codeunit 50260 "RLN Preview R6 Tests"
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
    [HandlerFunctions('H411')]
    procedure OtherAppDefaultRdlcNoFile_ExtPropertyRdlc()
    var
        Rep: Report "RLN DR ExtRdlc";
    begin
        Start();
        Rep.Run();
        Clear(Rep);
        Rep.RunModal();
        Report.Run(Report::"RLN DR ExtRdlc");
        R.Same('Yes,Yes;Yes,Yes;Yes,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H412')]
    procedure OtherAppDefaultRdlcNoFile_ExtPropertyWord()
    var
        Rep: Report "RLN DR ExtWord";
    begin
        Start();
        Rep.Run();
        Clear(Rep);
        Rep.RunModal();
        Report.Run(Report::"RLN DR ExtWord");
        R.Same('No,Yes;No,Yes;No,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H413')]
    procedure OtherAppDefaultRdlcNoFile_ExtPropertyExcel()
    var
        Rep: Report "RLN DR ExtExcel";
    begin
        Start();
        Rep.Run();
        Clear(Rep);
        Rep.RunModal();
        Report.Run(Report::"RLN DR ExtExcel");
        R.Same('No,Yes;No,Yes;No,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H414')]
    procedure OtherAppDefaultWordNoFile_ExtPropertyRdlc()
    var
        Rep: Report "RLN DW ExtRdlc";
    begin
        Start();
        Rep.Run();
        Clear(Rep);
        Rep.RunModal();
        Report.Run(Report::"RLN DW ExtRdlc");
        R.Same('No,Yes;No,Yes;No,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H415')]
    procedure OtherAppDefaultWordNoFile_ExtPropertyWord()
    var
        Rep: Report "RLN DW ExtWord";
    begin
        Start();
        Rep.Run();
        Clear(Rep);
        Rep.RunModal();
        Report.Run(Report::"RLN DW ExtWord");
        R.Same('No,Yes;No,Yes;No,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H416')]
    procedure OtherAppDefaultWordNoFile_ExtPropertyExcel()
    var
        Rep: Report "RLN DW ExtExcel";
    begin
        Start();
        Rep.Run();
        Clear(Rep);
        Rep.RunModal();
        Report.Run(Report::"RLN DW ExtExcel");
        R.Same('No,Yes;No,Yes;No,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H417')]
    procedure OtherAppNoLayout_ExtPropertyRdlc()
    var
        Rep: Report "RLN No ExtRdlc";
    begin
        Start();
        Rep.Run();
        Clear(Rep);
        Rep.RunModal();
        Report.Run(Report::"RLN No ExtRdlc");
        R.Same('Yes,Yes;Yes,Yes;Yes,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H418')]
    procedure OtherAppDefaultExcel_ExtPropertyRdlc()
    var
        Rep: Report "RLN Excel ExtRdlc";
    begin
        Start();
        Rep.Run();
        Clear(Rep);
        Rep.RunModal();
        Report.Run(Report::"RLN Excel ExtRdlc");
        R.Same('No,Yes;No,Yes;No,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H270')]
    procedure DefaultExcel_ExtRenderingRdlc()
    var
        Rep: Report "Pr6 ExRendRdlc";
    begin
        Start();
        Rep.Run();
        Clear(Rep);
        Rep.RunModal();
        Report.Run(Report::"Pr6 ExRendRdlc");
        R.Same('No,Yes;No,Yes;No,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H271')]
    procedure DefaultExcel_OwnRdlcProperty()
    var
        Rep: Report "Pr6 ExOwnRdlc";
    begin
        Start();
        Rep.Run();
        Clear(Rep);
        Rep.RunModal();
        Report.Run(Report::"Pr6 ExOwnRdlc");
        R.Same('No,Yes;No,Yes;No,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H272')]
    procedure DefaultExcel_ExtPropertyRdlc()
    var
        Rep: Report "Pr6 ExPropRdlc";
    begin
        Start();
        Rep.Run();
        Clear(Rep);
        Rep.RunModal();
        Report.Run(Report::"Pr6 ExPropRdlc");
        R.Same('No,Yes;No,Yes;No,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H273')]
    procedure DefaultExcel_ExtRenderingWord()
    var
        Rep: Report "Pr6 ExRendWord";
    begin
        Start();
        Rep.Run();
        Clear(Rep);
        Rep.RunModal();
        Report.Run(Report::"Pr6 ExRendWord");
        R.Same('No,Yes;No,Yes;No,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H274')]
    procedure DefaultExcel_OwnWordProperty()
    var
        Rep: Report "Pr6 ExOwnWord";
    begin
        Start();
        Rep.Run();
        Clear(Rep);
        Rep.RunModal();
        Report.Run(Report::"Pr6 ExOwnWord");
        R.Same('No,Yes;No,Yes;No,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H275')]
    procedure DefaultExcel_ExtPropertyWord()
    var
        Rep: Report "Pr6 ExPropWord";
    begin
        Start();
        Rep.Run();
        Clear(Rep);
        Rep.RunModal();
        Report.Run(Report::"Pr6 ExPropWord");
        R.Same('No,Yes;No,Yes;No,Yes;', Seen);
    end;

    [RequestPageHandler]
    procedure H411(var P: TestRequestPage "RLN DR ExtRdlc") begin See(P.Preview().Visible(), P.Preview().Enabled()); P.Cancel().Invoke(); end;

    [RequestPageHandler]
    procedure H412(var P: TestRequestPage "RLN DR ExtWord") begin See(P.Preview().Visible(), P.Preview().Enabled()); P.Cancel().Invoke(); end;

    [RequestPageHandler]
    procedure H413(var P: TestRequestPage "RLN DR ExtExcel") begin See(P.Preview().Visible(), P.Preview().Enabled()); P.Cancel().Invoke(); end;

    [RequestPageHandler]
    procedure H414(var P: TestRequestPage "RLN DW ExtRdlc") begin See(P.Preview().Visible(), P.Preview().Enabled()); P.Cancel().Invoke(); end;

    [RequestPageHandler]
    procedure H415(var P: TestRequestPage "RLN DW ExtWord") begin See(P.Preview().Visible(), P.Preview().Enabled()); P.Cancel().Invoke(); end;

    [RequestPageHandler]
    procedure H416(var P: TestRequestPage "RLN DW ExtExcel") begin See(P.Preview().Visible(), P.Preview().Enabled()); P.Cancel().Invoke(); end;

    [RequestPageHandler]
    procedure H417(var P: TestRequestPage "RLN No ExtRdlc") begin See(P.Preview().Visible(), P.Preview().Enabled()); P.Cancel().Invoke(); end;

    [RequestPageHandler]
    procedure H418(var P: TestRequestPage "RLN Excel ExtRdlc") begin See(P.Preview().Visible(), P.Preview().Enabled()); P.Cancel().Invoke(); end;

    [RequestPageHandler]
    procedure H270(var P: TestRequestPage "Pr6 ExRendRdlc") begin See(P.Preview().Visible(), P.Preview().Enabled()); P.Cancel().Invoke(); end;

    [RequestPageHandler]
    procedure H271(var P: TestRequestPage "Pr6 ExOwnRdlc") begin See(P.Preview().Visible(), P.Preview().Enabled()); P.Cancel().Invoke(); end;

    [RequestPageHandler]
    procedure H272(var P: TestRequestPage "Pr6 ExPropRdlc") begin See(P.Preview().Visible(), P.Preview().Enabled()); P.Cancel().Invoke(); end;

    [RequestPageHandler]
    procedure H273(var P: TestRequestPage "Pr6 ExRendWord") begin See(P.Preview().Visible(), P.Preview().Enabled()); P.Cancel().Invoke(); end;

    [RequestPageHandler]
    procedure H274(var P: TestRequestPage "Pr6 ExOwnWord") begin See(P.Preview().Visible(), P.Preview().Enabled()); P.Cancel().Invoke(); end;

    [RequestPageHandler]
    procedure H275(var P: TestRequestPage "Pr6 ExPropWord") begin See(P.Preview().Visible(), P.Preview().Enabled()); P.Cancel().Invoke(); end;
}
