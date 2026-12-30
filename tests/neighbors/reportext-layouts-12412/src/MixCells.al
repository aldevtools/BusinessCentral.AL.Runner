// Review round 3: an extension layout property next to a rendering layout of an extension. No cell asks Preview on this
// mix, so Visible is refused under every way to run, as on main. No test here passes.
report 50170 "Mx Rdlc Rdlc"
{
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

reportextension 50170 "x Mx Rdlc Rdlc" extends "Mx Rdlc Rdlc"
{
    RDLCLayout = './l/mx170.rdlc';
    trigger OnPreReport() begin end;
}

reportextension 50171 "y Mx Rdlc Rdlc" extends "Mx Rdlc Rdlc"
{
    rendering { layout(Mx170) { Type = RDLC; LayoutFile = './l/mx170b.rdlc'; } }
}

report 50172 "Mx Word Word"
{
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

reportextension 50172 "x Mx Word Word" extends "Mx Word Word"
{
    WordLayout = './l/mx172.docx';
    trigger OnPreReport() begin end;
}

reportextension 50173 "y Mx Word Word" extends "Mx Word Word"
{
    rendering { layout(Mx172) { Type = Word; LayoutFile = './l/mx172b.docx'; } }
}

report 50174 "Mx Rdlc Word"
{
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

reportextension 50174 "x Mx Rdlc Word" extends "Mx Rdlc Word"
{
    RDLCLayout = './l/mx174.rdlc';
    trigger OnPreReport() begin end;
}

reportextension 50175 "y Mx Rdlc Word" extends "Mx Rdlc Word"
{
    rendering { layout(Mx174) { Type = Word; LayoutFile = './l/mx174b.docx'; } }
}

report 50176 "Mx In One"
{
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

reportextension 50176 "x Mx In One" extends "Mx In One"
{
    RDLCLayout = './l/mx176.rdlc';
    rendering { layout(Mx176) { Type = RDLC; LayoutFile = './l/mx176b.rdlc'; } }
    trigger OnPreReport() begin end;
}

report 50177 "Mx Quiet"
{
    dataset { dataitem(Row; Integer) { DataItemTableView = where(Number = const(1)); column(Number; Number) { } } }
}

reportextension 50177 "x Mx Quiet" extends "Mx Quiet"
{
    RDLCLayout = './l/mx177.rdlc';
}

reportextension 50178 "y Mx Quiet" extends "Mx Quiet"
{
    rendering { layout(Mx177) { Type = RDLC; LayoutFile = './l/mx177b.rdlc'; } }
}

codeunit 50170 "RLN Mix Tests"
{
    Subtype = Test;

    var
        R: Codeunit "RLN Routes";
        Seen: Text;

    [Test]
    [HandlerFunctions('RdlcRdlc')]
    procedure Mix_RdlcRdlc_Run()
    begin
        Commit();
        Report.Run(Report::"Mx Rdlc Rdlc");
        R.Same('not measured', Seen);
    end;

    [Test]
    [HandlerFunctions('RdlcRdlc')]
    procedure Mix_RdlcRdlc_RunModal()
    begin
        Commit();
        Report.RunModal(Report::"Mx Rdlc Rdlc");
        R.Same('not measured', Seen);
    end;

    [Test]
    [HandlerFunctions('RdlcRdlc')]
    procedure Mix_RdlcRdlc_VariableRun()
    var
        Rep: Report "Mx Rdlc Rdlc";
    begin
        Commit();
        Rep.Run();
        R.Same('not measured', Seen);
    end;

    [Test]
    [HandlerFunctions('RdlcRdlc')]
    procedure Mix_RdlcRdlc_VariableRunModal()
    var
        Rep: Report "Mx Rdlc Rdlc";
    begin
        Commit();
        Rep.RunModal();
        R.Same('not measured', Seen);
    end;

    [Test]
    [HandlerFunctions('WordWord')]
    procedure Mix_WordWord_Run()
    begin
        Commit();
        Report.Run(Report::"Mx Word Word");
        R.Same('not measured', Seen);
    end;

    [Test]
    [HandlerFunctions('WordWord')]
    procedure Mix_WordWord_VariableRunModal()
    var
        Rep: Report "Mx Word Word";
    begin
        Commit();
        Rep.RunModal();
        R.Same('not measured', Seen);
    end;

    [Test]
    [HandlerFunctions('RdlcWord')]
    procedure Mix_RdlcWord_RunModal()
    begin
        Commit();
        Report.RunModal(Report::"Mx Rdlc Word");
        R.Same('not measured', Seen);
    end;

    [Test]
    [HandlerFunctions('RdlcWord')]
    procedure Mix_RdlcWord_VariableRun()
    var
        Rep: Report "Mx Rdlc Word";
    begin
        Commit();
        Rep.Run();
        R.Same('not measured', Seen);
    end;

    [Test]
    [HandlerFunctions('InOne')]
    procedure Mix_InOne_Run()
    begin
        Commit();
        Report.Run(Report::"Mx In One");
        R.Same('not measured', Seen);
    end;

    [Test]
    [HandlerFunctions('InOne')]
    procedure Mix_InOne_VariableRun()
    var
        Rep: Report "Mx In One";
    begin
        Commit();
        Rep.Run();
        R.Same('not measured', Seen);
    end;

    [Test]
    [HandlerFunctions('Quiet')]
    procedure Mix_Quiet_Run()
    begin
        Commit();
        Report.Run(Report::"Mx Quiet");
        R.Same('not measured', Seen);
    end;

    [Test]
    [HandlerFunctions('Quiet')]
    procedure Mix_Quiet_VariableRunModal()
    var
        Rep: Report "Mx Quiet";
    begin
        Commit();
        Rep.RunModal();
        R.Same('not measured', Seen);
    end;

    [RequestPageHandler]
    procedure RdlcRdlc(var P: TestRequestPage "Mx Rdlc Rdlc")
    begin
        Seen := Format(P.Preview().Visible());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure WordWord(var P: TestRequestPage "Mx Word Word")
    begin
        Seen := Format(P.Preview().Visible());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure RdlcWord(var P: TestRequestPage "Mx Rdlc Word")
    begin
        Seen := Format(P.Preview().Visible());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure InOne(var P: TestRequestPage "Mx In One")
    begin
        Seen := Format(P.Preview().Visible());
        P.Cancel().Invoke();
    end;

    [RequestPageHandler]
    procedure Quiet(var P: TestRequestPage "Mx Quiet")
    begin
        Seen := Format(P.Preview().Visible());
        P.Cancel().Invoke();
    end;
}
