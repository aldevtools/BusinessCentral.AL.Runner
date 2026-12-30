// Review round 7. A rendering default of type RDLC or Word beside a layout property of an extension in another app than
// the report: Visible of Preview follows the Type of the rendering default. Measured cells of corpus pull request 3053,
// codeunit 60703 "XLPX Preview Tests" (RenderingRdlc_OtherAppLayoutProperty, RenderingWord_OtherAppLayoutProperty).

reportextension 50280 "x RLN RR ExtRdlc" extends "RLN RR ExtRdlc" { RDLCLayout = './l/e280.rdlc'; }
reportextension 50281 "x RLN RR ExtWord" extends "RLN RR ExtWord" { WordLayout = './l/e281.docx'; }
reportextension 50282 "x RLN RR ExtExcel" extends "RLN RR ExtExcel" { ExcelLayout = './l/e282.xlsx'; }
reportextension 50283 "x RLN RW ExtRdlc" extends "RLN RW ExtRdlc" { RDLCLayout = './l/e283.rdlc'; }
reportextension 50284 "x RLN RW ExtWord" extends "RLN RW ExtWord" { WordLayout = './l/e284.docx'; }
reportextension 50285 "x RLN RW ExtExcel" extends "RLN RW ExtExcel" { ExcelLayout = './l/e285.xlsx'; }
reportextension 50286 "x RLN DW OwnRdlc" extends "RLN DW OwnRdlc" { ExcelLayout = './l/e286.xlsx'; }
reportextension 50287 "x RLN DR OwnWord" extends "RLN DR OwnWord" { RDLCLayout = './l/e287.rdlc'; }

codeunit 50280 "RLN Preview R7 Tests"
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
    [HandlerFunctions('H420')]
    procedure RenderingRdlc_ExtPropertyRdlc()
    var
        Rep: Report "RLN RR ExtRdlc";
    begin
        Start();
        Rep.Run();
        Clear(Rep);
        Rep.RunModal();
        Report.Run(Report::"RLN RR ExtRdlc");
        R.Same('Yes,Yes;Yes,Yes;Yes,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H421')]
    procedure RenderingRdlc_ExtPropertyWord()
    var
        Rep: Report "RLN RR ExtWord";
    begin
        Start();
        Rep.Run();
        Clear(Rep);
        Rep.RunModal();
        Report.Run(Report::"RLN RR ExtWord");
        R.Same('Yes,Yes;Yes,Yes;Yes,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H422')]
    procedure RenderingRdlc_ExtPropertyExcel()
    var
        Rep: Report "RLN RR ExtExcel";
    begin
        Start();
        Rep.Run();
        Clear(Rep);
        Rep.RunModal();
        Report.Run(Report::"RLN RR ExtExcel");
        R.Same('Yes,Yes;Yes,Yes;Yes,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H423')]
    procedure RenderingWord_ExtPropertyRdlc()
    var
        Rep: Report "RLN RW ExtRdlc";
    begin
        Start();
        Rep.Run();
        Clear(Rep);
        Rep.RunModal();
        Report.Run(Report::"RLN RW ExtRdlc");
        R.Same('No,Yes;No,Yes;No,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H424')]
    procedure RenderingWord_ExtPropertyWord()
    var
        Rep: Report "RLN RW ExtWord";
    begin
        Start();
        Rep.Run();
        Clear(Rep);
        Rep.RunModal();
        Report.Run(Report::"RLN RW ExtWord");
        R.Same('No,Yes;No,Yes;No,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H425')]
    procedure RenderingWord_ExtPropertyExcel()
    var
        Rep: Report "RLN RW ExtExcel";
    begin
        Start();
        Rep.Run();
        Clear(Rep);
        Rep.RunModal();
        Report.Run(Report::"RLN RW ExtExcel");
        R.Same('No,Yes;No,Yes;No,Yes;', Seen);
    end;

    // No cell: the read of Visible stays refused, as on main.
    [Test]
    [HandlerFunctions('H426')]
    procedure UnmeasuredWordDefaultOwnRdlc_ExtPropertyExcel()
    var
        Rep: Report "RLN DW OwnRdlc";
    begin
        Start();
        Rep.Run();
        R.Same('No,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H427')]
    procedure UnmeasuredRdlcDefaultOwnWord_ExtPropertyRdlc()
    var
        Rep: Report "RLN DR OwnWord";
    begin
        Start();
        Rep.Run();
        R.Same('Yes,Yes;', Seen);
    end;

    [RequestPageHandler]
    procedure H420(var P: TestRequestPage "RLN RR ExtRdlc") begin See(P.Preview().Visible(), P.Preview().Enabled()); P.Cancel().Invoke(); end;

    [RequestPageHandler]
    procedure H421(var P: TestRequestPage "RLN RR ExtWord") begin See(P.Preview().Visible(), P.Preview().Enabled()); P.Cancel().Invoke(); end;

    [RequestPageHandler]
    procedure H422(var P: TestRequestPage "RLN RR ExtExcel") begin See(P.Preview().Visible(), P.Preview().Enabled()); P.Cancel().Invoke(); end;

    [RequestPageHandler]
    procedure H423(var P: TestRequestPage "RLN RW ExtRdlc") begin See(P.Preview().Visible(), P.Preview().Enabled()); P.Cancel().Invoke(); end;

    [RequestPageHandler]
    procedure H424(var P: TestRequestPage "RLN RW ExtWord") begin See(P.Preview().Visible(), P.Preview().Enabled()); P.Cancel().Invoke(); end;

    [RequestPageHandler]
    procedure H425(var P: TestRequestPage "RLN RW ExtExcel") begin See(P.Preview().Visible(), P.Preview().Enabled()); P.Cancel().Invoke(); end;

    [RequestPageHandler]
    procedure H426(var P: TestRequestPage "RLN DW OwnRdlc") begin See(P.Preview().Visible(), P.Preview().Enabled()); P.Cancel().Invoke(); end;

    [RequestPageHandler]
    procedure H427(var P: TestRequestPage "RLN DR OwnWord") begin See(P.Preview().Visible(), P.Preview().Enabled()); P.Cancel().Invoke(); end;

    // Review round 8: a property of another kind from the report's own app, beside another app's. No cell.
    [Test]
    [HandlerFunctions('H428')]
    procedure UnmeasuredWordDefaultSameAppRdlc_ExtPropertyWord()
    var
        Rep: Report "RLN RW SameRdlc";
    begin
        Start();
        Rep.Run();
        R.Same('No,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H429')]
    procedure UnmeasuredRdlcDefaultSameAppWord_ExtPropertyRdlc()
    var
        Rep: Report "RLN RR SameWord";
    begin
        Start();
        Rep.Run();
        R.Same('Yes,Yes;', Seen);
    end;

    [RequestPageHandler]
    procedure H428(var P: TestRequestPage "RLN RW SameRdlc") begin See(P.Preview().Visible(), P.Preview().Enabled()); P.Cancel().Invoke(); end;

    [RequestPageHandler]
    procedure H429(var P: TestRequestPage "RLN RR SameWord") begin See(P.Preview().Visible(), P.Preview().Enabled()); P.Cancel().Invoke(); end;
}

reportextension 50288 "x RLN RW SameRdlc" extends "RLN RW SameRdlc" { WordLayout = './l/e288.docx'; }
reportextension 50289 "x RLN RR SameWord" extends "RLN RR SameWord" { RDLCLayout = './l/e289.rdlc'; }
