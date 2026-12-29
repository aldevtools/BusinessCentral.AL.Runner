codeunit 50115 "RLN Preview Tests"
{
    Subtype = Test;

    var
        R: Codeunit "RLN Routes";
        Seen: Text;

    [Test]
    [HandlerFunctions('OwnRdlc')]
    procedure Preview_OwnRdlc()
    begin
        Commit();
        Report.Run(Report::"Pv Own Rdlc");
        R.Same('Yes', Seen);
    end;

    [Test]
    [HandlerFunctions('ExtRdlc')]
    procedure Preview_ExtRdlcAndTrigger()
    begin
        Commit();
        Report.Run(Report::"Pv Ext Rdlc");
        R.Same('Yes', Seen);
    end;

    [Test]
    [HandlerFunctions('ExtWord')]
    procedure Preview_ExtWord()
    begin
        Commit();
        Report.Run(Report::"Pv Ext Word");
        R.Same('No', Seen);
    end;

    [Test]
    [HandlerFunctions('ExtExcel')]
    procedure Preview_ExtExcelRendering()
    begin
        Commit();
        Report.Run(Report::"Pv Ext Excel");
        R.Same('No', Seen);
    end;

    [Test]
    [HandlerFunctions('OwnExcel')]
    procedure Preview_ExcelDefault()
    begin
        Commit();
        Report.Run(Report::"Pv Own Excel");
        R.Same('No', Seen);
    end;

    [Test]
    [HandlerFunctions('TwoKinds')]
    procedure Preview_TwoKinds()
    begin
        Commit();
        Report.Run(Report::"Pv Two Kinds");
        R.Same('not measured', Seen);
    end;

    [Test]
    [HandlerFunctions('RunModalRdlc')]
    procedure Preview_RunModal()
    begin
        Commit();
        Report.RunModal(Report::"Pv Own Rdlc");
        R.Same('not measured', Seen);
    end;

    [Test]
    [HandlerFunctions('PrintExcel')]
    procedure ExcelDefault_PrintFromThePage()
    begin
        Commit();
        R.Same('Run=ReportUnsupportedOperation(Init)', R.Route(Report::"Pv Own Excel", 'Run'));
    end;

    [Test]
    procedure ExcelDefault_SplitRun()
    begin
        Commit();
        R.Same('Run=ReportUnsupportedOperation()', R.Route(Report::"Pv Split No Init", 'Run'));
    end;

    [Test]
    procedure ExcelDefault_SplitExecute()
    begin
        Commit();
        R.Same('Execute=ReportUnsupportedOperation()', R.Route(Report::"Pv Split No Init", 'Execute'));
    end;

    [RequestPageHandler]
    procedure OwnRdlc(var P: TestRequestPage "Pv Own Rdlc")
    begin
        Seen := Format(P.Preview().Visible());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure ExtRdlc(var P: TestRequestPage "Pv Ext Rdlc")
    begin
        Seen := Format(P.Preview().Visible());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure ExtWord(var P: TestRequestPage "Pv Ext Word")
    begin
        Seen := Format(P.Preview().Visible());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure ExtExcel(var P: TestRequestPage "Pv Ext Excel")
    begin
        Seen := Format(P.Preview().Visible());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure OwnExcel(var P: TestRequestPage "Pv Own Excel")
    begin
        Seen := Format(P.Preview().Visible());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure TwoKinds(var P: TestRequestPage "Pv Two Kinds")
    begin
        Seen := Format(P.Preview().Visible());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure RunModalRdlc(var P: TestRequestPage "Pv Own Rdlc")
    begin
        Seen := Format(P.Preview().Visible());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure PrintExcel(var P: TestRequestPage "Pv Own Excel")
    begin
        P.Print().Invoke();
    end;
}
