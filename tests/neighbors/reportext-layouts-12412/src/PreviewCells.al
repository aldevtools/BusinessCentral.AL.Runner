// Review round 2: every way to open the request page, and rendering layouts of extensions without a layout property.
report 50160 "Pc Rend Rdlc"
{
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

reportextension 50160 "x Pc Rend Rdlc" extends "Pc Rend Rdlc"
{
    rendering { layout(PcL0) { Type = RDLC; LayoutFile = './l/pc160.rdlc'; } }
}

report 50190 "Pc Rend Word"
{
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

reportextension 50190 "x Pc Rend Word" extends "Pc Rend Word"
{
    rendering { layout(PcL1) { Type = Word; LayoutFile = './l/pc190.docx'; } }
}

reportextension 50191 "x RLN Other Rend" extends "RLN Other Rend"
{
    rendering { layout(PcL2) { Type = RDLC; LayoutFile = './l/pc191.rdlc'; } }
}

report 50161 "Pc Rdlc Word"
{
    DefaultLayout = RDLC;
    RDLCLayout = './l/pc161.rdlc';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

reportextension 50161 "x Pc Rdlc Word" extends "Pc Rdlc Word"
{
    rendering { layout(PcL1) { Type = Word; LayoutFile = './l/pc161.docx'; } }
}

report 50162 "Pc Word Rdlc"
{
    DefaultLayout = Word;
    WordLayout = './l/pc162.docx';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

reportextension 50162 "x Pc Word Rdlc" extends "Pc Word Rdlc"
{
    rendering { layout(PcL2) { Type = RDLC; LayoutFile = './l/pc162.rdlc'; } }
}

report 50163 "Pc Excel Excel"
{
    DefaultLayout = Excel;
    ExcelLayout = './l/pc163.xlsx';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

reportextension 50163 "x Pc Excel Excel" extends "Pc Excel Excel"
{
    rendering { layout(PcL3) { Type = Excel; LayoutFile = './l/px163.xlsx'; } }
}

// Not measured: an own Word layout without DefaultLayout, and an Excel default without an extension.
report 50164 "Pc Word Plain"
{
    WordLayout = './l/pc164.docx';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

reportextension 50164 "x Pc Word Plain" extends "Pc Word Plain"
{
    rendering { layout(PcL4) { Type = RDLC; LayoutFile = './l/pc164.rdlc'; } }
}

report 50165 "Pc Excel Alone"
{
    DefaultLayout = Excel;
    ExcelLayout = './l/pc165.xlsx';
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

codeunit 50117 "RLN Preview Cell Tests"
{
    Subtype = Test;

    var
        R: Codeunit "RLN Routes";
        Seen: Text;

    [Test]
    [HandlerFunctions('PrintExcel')]
    procedure ExcelDefault_RunModalPrint()
    begin
        Commit();
        asserterror Report.RunModal(Report::"Pv Own Excel");
        R.Same('ReportUnsupportedOperation', GetLastErrorCode());
    end;

    [Test]
    [HandlerFunctions('PreviewExcel')]
    procedure ExcelDefault_VariableRunModalPreview()
    var
        Rep: Report "Pv Own Excel";
    begin
        Commit();
        asserterror Rep.RunModal();
        R.Same('ReportUnsupportedOperation', GetLastErrorCode());
    end;

    [Test]
    [HandlerFunctions('RendRdlc')]
    procedure RendRdlc_Run()
    begin
        Commit();
        Report.Run(Report::"Pc Rend Rdlc");
        R.Same('Yes,Yes', Seen);
    end;

    // A report variable answers as the static run.
    [Test]
    [HandlerFunctions('RendRdlc')]
    procedure RendRdlc_VariableRun()
    var
        Rep: Report "Pc Rend Rdlc";
    begin
        Commit();
        Rep.Run();
        R.Same('Yes,Yes', Seen);
    end;

    [Test]
    [HandlerFunctions('RendRdlc')]
    procedure RendRdlc_VariableRunModal()
    var
        Rep: Report "Pc Rend Rdlc";
    begin
        Commit();
        Rep.RunModal();
        R.Same('Yes,Yes', Seen);
    end;

    [Test]
    [HandlerFunctions('RendWord')]
    procedure RendWord_VariableRunModal()
    var
        Rep: Report "Pc Rend Word";
    begin
        Commit();
        Rep.RunModal();
        R.Same('No,Yes', Seen);
    end;

    [RequestPageHandler]
    procedure RendWord(var P: TestRequestPage "Pc Rend Word")
    begin
        Seen := Format(P.Preview().Visible()) + ',' + Format(P.Preview().Enabled());
        P.Cancel().Invoke();
    end;

    // The extension with the rendering layout is in another app than the report: not measured on a report variable.
    [Test]
    [HandlerFunctions('OtherRend')]
    procedure OtherAppRendRdlc_Run()
    begin
        Commit();
        Report.Run(Report::"RLN Other Rend");
        R.Same('Yes,Yes', Seen);
    end;

    [Test]
    [HandlerFunctions('OtherRend')]
    procedure OtherAppRendRdlc_VariableRun()
    var
        Rep: Report "RLN Other Rend";
    begin
        Commit();
        Rep.Run();
        R.Same('not measured', Seen);
    end;

    [Test]
    [HandlerFunctions('OtherRend')]
    procedure OtherAppRendRdlc_VariableRunModal()
    var
        Rep: Report "RLN Other Rend";
    begin
        Commit();
        Rep.RunModal();
        R.Same('not measured', Seen);
    end;

    // The report declares a layout next to the rendering layout of its app's extension: a variable run answers as the
    // static one.
    [Test]
    [HandlerFunctions('RdlcWord')]
    procedure RdlcWord_VariableRun()
    var
        Rep: Report "Pc Rdlc Word";
    begin
        Commit();
        Rep.Run();
        R.Same('Yes,Yes', Seen);
    end;

    [Test]
    [HandlerFunctions('WordRdlc')]
    procedure WordRdlc_VariableRunModal()
    var
        Rep: Report "Pc Word Rdlc";
    begin
        Commit();
        Rep.RunModal();
        R.Same('No,Yes', Seen);
    end;

    [Test]
    [HandlerFunctions('DrRdlcRdlc')]
    procedure DrRdlcRdlc_VariableRun()
    var
        Rep: Report "Pc Dr Rdlc";
    begin
        Commit();
        Rep.Run();
        R.Same('Yes,Yes', Seen);
    end;

    [RequestPageHandler]
    procedure DrRdlcRdlc(var P: TestRequestPage "Pc Dr Rdlc")
    begin
        Seen := Format(P.Preview().Visible()) + ',' + Format(P.Preview().Enabled());
        P.Cancel().Invoke();
    end;

    [Test]
    [HandlerFunctions('DrExcelRdlc')]
    procedure DrExcelRdlc_VariableRunModal()
    var
        Rep: Report "Pc Dr Excel";
    begin
        Commit();
        Rep.RunModal();
        R.Same('No,Yes', Seen);
    end;

    [RequestPageHandler]
    procedure DrExcelRdlc(var P: TestRequestPage "Pc Dr Excel")
    begin
        Seen := Format(P.Preview().Visible()) + ',' + Format(P.Preview().Enabled());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure OtherRend(var P: TestRequestPage "RLN Other Rend")
    begin
        Seen := Format(P.Preview().Visible()) + ',' + Format(P.Preview().Enabled());
        P.Cancel().Invoke();
    end;

    [Test]
    [HandlerFunctions('RdlcWord')]
    procedure RdlcWord_RunModal()
    begin
        Commit();
        Report.RunModal(Report::"Pc Rdlc Word");
        R.Same('Yes,Yes', Seen);
    end;

    [Test]
    [HandlerFunctions('WordRdlc')]
    procedure WordRdlc_VariableRun()
    var
        Rep: Report "Pc Word Rdlc";
    begin
        Commit();
        Rep.Run();
        R.Same('No,Yes', Seen);
    end;

    [Test]
    [HandlerFunctions('ExcelExcel')]
    procedure ExcelExcel_VariableRunModal()
    var
        Rep: Report "Pc Excel Excel";
    begin
        Commit();
        Rep.RunModal();
        R.Same('No,Yes', Seen);
    end;

    // The same two shapes under Report.Run and Report.RunModal.
    [Test]
    [HandlerFunctions('WordRdlc')]
    procedure WordRdlc_Run()
    begin
        Commit();
        Report.Run(Report::"Pc Word Rdlc");
        R.Same('No,Yes', Seen);
    end;

    [Test]
    [HandlerFunctions('ExcelExcel')]
    procedure ExcelExcel_RunModal()
    begin
        Commit();
        Report.RunModal(Report::"Pc Excel Excel");
        R.Same('No,Yes', Seen);
    end;

    // Measured under all four ways: an Excel rendering layout of an extension on a report that declares no layout.
    [Test]
    [HandlerFunctions('ExtExcelOnly')]
    procedure ExtExcelOnly_VariableRunModal()
    var
        Rep: Report "Pv Ext Excel";
    begin
        Commit();
        Rep.RunModal();
        R.Same('No,Yes', Seen);
    end;

    [RequestPageHandler]
    procedure ExtExcelOnly(var P: TestRequestPage "Pv Ext Excel")
    begin
        Seen := Format(P.Preview().Visible()) + ',' + Format(P.Preview().Enabled());
        P.Cancel().Invoke();
    end;

    [Test]
    [HandlerFunctions('WordPlain')]
    procedure WordPlain_NotMeasured()
    begin
        Commit();
        Report.Run(Report::"Pc Word Plain");
        R.Same('not measured', Seen);
    end;

    [Test]
    [HandlerFunctions('ExcelAlone')]
    procedure ExcelAlone_NotMeasured()
    begin
        Commit();
        Report.Run(Report::"Pc Excel Alone");
        R.Same('not measured', Seen);
    end;

    [Test]
    [HandlerFunctions('ParametersPreview')]
    procedure RunRequestPage_Preview()
    var
        Parameters: Text;
    begin
        Commit();
        Parameters := Report.RunRequestPage(Report::"Pv Own Rdlc");
        R.Same('TestActionNotFound', Seen);
    end;

    [Test]
    [HandlerFunctions('ParametersPrint')]
    procedure RunRequestPage_Print_NotMeasured()
    var
        Parameters: Text;
    begin
        Commit();
        Parameters := Report.RunRequestPage(Report::"Pv Own Rdlc");
        R.Same('not measured', Seen);
    end;

    [Test]
    [HandlerFunctions('ModalRdlcPreview')]
    procedure RdlcDefault_RunModalPreviewAction_NotMeasured()
    begin
        Commit();
        Report.RunModal(Report::"Pv Own Rdlc");
    end;

    [RequestPageHandler]
    procedure PrintExcel(var P: TestRequestPage "Pv Own Excel")
    begin
        P.Print().Invoke();
    end;

    [RequestPageHandler]
    procedure PreviewExcel(var P: TestRequestPage "Pv Own Excel")
    begin
        P.Preview().Invoke();
    end;

    [RequestPageHandler]
    procedure RendRdlc(var P: TestRequestPage "Pc Rend Rdlc")
    begin
        Seen := Format(P.Preview().Visible()) + ',' + Format(P.Preview().Enabled());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure RdlcWord(var P: TestRequestPage "Pc Rdlc Word")
    begin
        Seen := Format(P.Preview().Visible()) + ',' + Format(P.Preview().Enabled());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure WordRdlc(var P: TestRequestPage "Pc Word Rdlc")
    begin
        Seen := Format(P.Preview().Visible()) + ',' + Format(P.Preview().Enabled());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure ExcelExcel(var P: TestRequestPage "Pc Excel Excel")
    begin
        Seen := Format(P.Preview().Visible()) + ',' + Format(P.Preview().Enabled());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure WordPlain(var P: TestRequestPage "Pc Word Plain")
    begin
        Seen := Format(P.Preview().Visible());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure ExcelAlone(var P: TestRequestPage "Pc Excel Alone")
    begin
        Seen := Format(P.Preview().Visible());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure ParametersPreview(var P: TestRequestPage "Pv Own Rdlc")
    var
        Visible: Boolean;
    begin
        asserterror Visible := P.Preview().Visible();
        Seen := GetLastErrorCode();
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure ParametersPrint(var P: TestRequestPage "Pv Own Rdlc")
    begin
        P.Print().Invoke();
    end;

    [RequestPageHandler]
    procedure ModalRdlcPreview(var P: TestRequestPage "Pv Own Rdlc")
    begin
        P.Preview().Invoke();
    end;
}
