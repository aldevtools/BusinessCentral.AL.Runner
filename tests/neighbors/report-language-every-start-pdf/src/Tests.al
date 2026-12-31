// One codeunit per row: a refused row must not stop the others. Args: Format, Session, Held, Pre, Global, Region, Static.

codeunit 50110 "P_none"
{
    Subtype = Test;

    [Test]
    procedure T()
    var
        A: Codeunit "N Run";
    begin
        A.Go(ReportFormat::Pdf, 1031, 0, 0, 0, '', false);
    end;
}

codeunit 50111 "P_none_static"
{
    Subtype = Test;

    [Test]
    procedure T()
    var
        A: Codeunit "N Run";
    begin
        A.Go(ReportFormat::Pdf, 1031, 0, 0, 0, '', true);
    end;
}

codeunit 50112 "P_global_keeps"
{
    Subtype = Test;

    [Test]
    procedure T()
    var
        A: Codeunit "N Run";
    begin
        A.Go(ReportFormat::Pdf, 1031, 0, 0, 1031, '', false);
    end;
}

codeunit 50113 "P_region_enus"
{
    Subtype = Test;

    [Test]
    procedure T()
    var
        A: Codeunit "N Run";
    begin
        A.Go(ReportFormat::Pdf, 1031, 0, 0, 0, 'en-US', false);
    end;
}

// A trigger changes a language or the region: keeps main's refusal.
codeunit 50114 "P_global1033"
{
    Subtype = Test;

    [Test]
    procedure T()
    var
        A: Codeunit "N Run";
    begin
        A.Go(ReportFormat::Pdf, 1031, 0, 0, 1033, '', false);
    end;
}

codeunit 50115 "P_global1033_static"
{
    Subtype = Test;

    [Test]
    procedure T()
    var
        A: Codeunit "N Run";
    begin
        A.Go(ReportFormat::Pdf, 1031, 0, 0, 1033, '', true);
    end;
}

codeunit 50116 "P_pre1031"
{
    Subtype = Test;

    [Test]
    procedure T()
    var
        A: Codeunit "N Run";
    begin
        A.Go(ReportFormat::Pdf, 1031, 0, 1031, 0, '', false);
    end;
}

codeunit 50117 "P_pre1033"
{
    Subtype = Test;

    [Test]
    procedure T()
    var
        A: Codeunit "N Run";
    begin
        A.Go(ReportFormat::Pdf, 1031, 0, 1033, 0, '', false);
    end;
}

codeunit 50118 "P_pre3079"
{
    Subtype = Test;

    [Test]
    procedure T()
    var
        A: Codeunit "N Run";
    begin
        A.Go(ReportFormat::Pdf, 1031, 0, 3079, 0, '', false);
    end;
}

codeunit 50119 "P_pre1031_static"
{
    Subtype = Test;

    [Test]
    procedure T()
    var
        A: Codeunit "N Run";
    begin
        A.Go(ReportFormat::Pdf, 1031, 0, 1031, 0, '', true);
    end;
}

codeunit 50120 "P_pre1033_static"
{
    Subtype = Test;

    [Test]
    procedure T()
    var
        A: Codeunit "N Run";
    begin
        A.Go(ReportFormat::Pdf, 1031, 0, 1033, 0, '', true);
    end;
}

codeunit 50121 "P_pre3079_static"
{
    Subtype = Test;

    [Test]
    procedure T()
    var
        A: Codeunit "N Run";
    begin
        A.Go(ReportFormat::Pdf, 1031, 0, 3079, 0, '', true);
    end;
}

codeunit 50122 "P_region"
{
    Subtype = Test;

    [Test]
    procedure T()
    var
        A: Codeunit "N Run";
    begin
        A.Go(ReportFormat::Pdf, 1031, 0, 0, 0, 'de-DE', false);
    end;
}

codeunit 50123 "X_region_sess1"
{
    Subtype = Test;

    [Test]
    procedure T()
    var
        A: Codeunit "N Run";
    begin
        A.Go(ReportFormat::Xml, 3079, 0, 0, 0, 'de-DE', false);
    end;
}

codeunit 50124 "X_region_sess2"
{
    Subtype = Test;

    [Test]
    procedure T()
    var
        A: Codeunit "N Run";
    begin
        A.Go(ReportFormat::Xml, 2057, 0, 0, 0, 'en-GB', false);
    end;
}

// The report's own procedure set the language before the SaveAs.
codeunit 50125 "P_held1031"
{
    Subtype = Test;

    [Test]
    procedure T()
    var
        A: Codeunit "N Run";
    begin
        A.Go(ReportFormat::Pdf, 1031, 1031, 0, 0, '', false);
    end;
}

codeunit 50126 "P_held1033_global1033"
{
    Subtype = Test;

    [Test]
    procedure T()
    var
        A: Codeunit "N Run";
    begin
        A.Go(ReportFormat::Pdf, 1031, 1033, 0, 1033, '', false);
    end;
}

// Other formats in session 1031: refused.
codeunit 50127 "W_word"
{
    Subtype = Test;

    [Test]
    procedure T()
    var
        A: Codeunit "N Run";
    begin
        A.Go(ReportFormat::Word, 1031, 0, 0, 0, '', false);
    end;
}

codeunit 50128 "W_excel"
{
    Subtype = Test;

    [Test]
    procedure T()
    var
        A: Codeunit "N Run";
    begin
        A.Go(ReportFormat::Excel, 1031, 0, 0, 0, '', false);
    end;
}

codeunit 50129 "W_html"
{
    Subtype = Test;

    [Test]
    procedure T()
    var
        A: Codeunit "N Run";
    begin
        A.Go(ReportFormat::Html, 1031, 0, 0, 0, '', false);
    end;
}

// Another language is held by the instance or by the run around the SaveAs: keeps main's refusal.
codeunit 50130 "P_held_saveas2057"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('HandlePage')]
    procedure T()
    var
        A: Codeunit "N Run";
    begin
        A.HeldFromSaveAs();
    end;

    [RequestPageHandler]
    procedure HandlePage(var P: TestRequestPage "N Pdf")
    begin
        P.OK().Invoke();
    end;
}

codeunit 50131 "P_around1033_static"
{
    Subtype = Test;

    [Test]
    procedure T()
    var
        A: Codeunit "N Run";
    begin
        A.InsideRun1033(true);
    end;
}

codeunit 50132 "P_around1033_variable"
{
    Subtype = Test;

    [Test]
    procedure T()
    var
        A: Codeunit "N Run";
    begin
        A.InsideRun1033(false);
    end;
}
