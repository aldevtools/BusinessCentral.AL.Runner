// Review round 9. Codeunit 60703 "XLPX Preview Tests" of corpus pull request 3053 has one reportextension per report, of
// one other app: two apps and the triple of own layout properties are refused, the two pairs with ExcelLayout are served.

reportextension 50290 "x RLN R9 TwoWordDef" extends "RLN R9 TwoWordDef" { RDLCLayout = './l/e290.rdlc'; }
reportextension 50291 "x RLN R9 TwoOwnRdlc" extends "RLN R9 TwoOwnRdlc" { WordLayout = './l/e291.docx'; }
reportextension 50292 "x RLN R9 Triple" extends "RLN R9 Triple" { WordLayout = './l/e292.docx'; }
reportextension 50293 "x RLN R9 RdlcExcel" extends "RLN R9 RdlcExcel" { WordLayout = './l/e293.docx'; }
reportextension 50294 "x RLN R9 WordExcel" extends "RLN R9 WordExcel" { RDLCLayout = './l/e294.rdlc'; }

codeunit 50281 "RLN Preview R9 Tests"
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
    [HandlerFunctions('H432')]
    procedure TwoApps_RenderingWord_ExtPropertyRdlc()
    var
        Rep: Report "RLN R9 TwoWordDef";
    begin
        Start();
        Rep.Run();
        Clear(Rep);
        Rep.RunModal();
        Report.Run(Report::"RLN R9 TwoWordDef");
        R.Same('No,Yes;No,Yes;No,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H433')]
    procedure TwoApps_OwnRdlc_ExtPropertyWord()
    var
        Rep: Report "RLN R9 TwoOwnRdlc";
    begin
        Start();
        Rep.Run();
        Clear(Rep);
        Rep.RunModal();
        Report.Run(Report::"RLN R9 TwoOwnRdlc");
        R.Same('Yes,Yes;Yes,Yes;Yes,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H434')]
    procedure Triple_ExtPropertyWord()
    var
        Rep: Report "RLN R9 Triple";
    begin
        Start();
        Rep.Run();
        Clear(Rep);
        Rep.RunModal();
        Report.Run(Report::"RLN R9 Triple");
        R.Same('Yes,Yes;Yes,Yes;Yes,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H435')]
    procedure OwnRdlcOwnExcel_ExtPropertyWord()
    var
        Rep: Report "RLN R9 RdlcExcel";
    begin
        Start();
        Rep.Run();
        Clear(Rep);
        Rep.RunModal();
        Report.Run(Report::"RLN R9 RdlcExcel");
        R.Same('Yes,Yes;Yes,Yes;Yes,Yes;', Seen);
    end;

    [Test]
    [HandlerFunctions('H436')]
    procedure OwnWordOwnExcel_ExtPropertyRdlc()
    var
        Rep: Report "RLN R9 WordExcel";
    begin
        Start();
        Rep.Run();
        Clear(Rep);
        Rep.RunModal();
        Report.Run(Report::"RLN R9 WordExcel");
        R.Same('Yes,Yes;Yes,Yes;Yes,Yes;', Seen);
    end;

    [RequestPageHandler]
    procedure H432(var P: TestRequestPage "RLN R9 TwoWordDef") begin See(P.Preview().Visible(), P.Preview().Enabled()); P.Cancel().Invoke(); end;

    [RequestPageHandler]
    procedure H433(var P: TestRequestPage "RLN R9 TwoOwnRdlc") begin See(P.Preview().Visible(), P.Preview().Enabled()); P.Cancel().Invoke(); end;

    [RequestPageHandler]
    procedure H434(var P: TestRequestPage "RLN R9 Triple") begin See(P.Preview().Visible(), P.Preview().Enabled()); P.Cancel().Invoke(); end;

    [RequestPageHandler]
    procedure H435(var P: TestRequestPage "RLN R9 RdlcExcel") begin See(P.Preview().Visible(), P.Preview().Enabled()); P.Cancel().Invoke(); end;

    [RequestPageHandler]
    procedure H436(var P: TestRequestPage "RLN R9 WordExcel") begin See(P.Preview().Visible(), P.Preview().Enabled()); P.Cancel().Invoke(); end;
}
