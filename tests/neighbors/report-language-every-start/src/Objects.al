codeunit 50100 "M1 Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        SetWhere: Integer;
        SetLanguage: Integer;

    procedure Reset(NewWhere: Integer; NewLanguage: Integer)
    begin
        Entries := '';
        SetWhere := NewWhere;
        SetLanguage := NewLanguage;
    end;

    procedure GetWhere(): Integer
    begin
        exit(SetWhere);
    end;

    procedure GetLanguage(): Integer
    begin
        exit(SetLanguage);
    end;

    procedure Get(): Text
    begin
        exit(Entries);
    end;

    procedure Add(Tag: Text)
    var
        D: Date;
    begin
        D := DMY2Date(25, 3, 2026);
        Entries += '{' + Tag + ' g=' + Format(GlobalLanguage()) + ' d=' + Format(D) + ' d4=' + Format(D, 0, 4) +
            ' t=' + Format(true) + ' f=' + Format(false) + ' t1=' + Format(true, 0, 1) + ' f1=' + Format(false, 0, 1) + '}';
    end;
}

report 50101 "M1 Rdlc"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = Rdlc;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
            column(TextC; TextC) { }

            trigger OnAfterGetRecord()
            begin
                SetAt(3);
                Log.Add('get');
                TextC := 'x';
            end;
        }
    }

    rendering
    {
        layout(Rdlc)
        {
            Type = RDLC;
            LayoutFile = './M1Rdlc.rdlc';
        }
    }

    var
        Log: Codeunit "M1 Log";
        TextC: Text;

    trigger OnInitReport()
    begin
        SetAt(1);
        Log.Add('init');
    end;

    trigger OnPreReport()
    begin
        SetAt(2);
        Log.Add('pre');
    end;

    trigger OnPostReport()
    begin
        Log.Add('post');
    end;

    local procedure SetAt(Here: Integer)
    begin
        if (Log.GetWhere() = Here) and (Log.GetLanguage() <> 0) then
            CurrReport.Language := Log.GetLanguage();
    end;
}

report 50102 "M1 Word"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = Word;

    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
            column(TextC; TextC) { }

            trigger OnAfterGetRecord()
            begin
                SetAt(3);
                Log.Add('get');
                TextC := 'x';
            end;
        }
    }

    rendering
    {
        layout(Word)
        {
            Type = Word;
            LayoutFile = './M1Word.docx';
        }
    }

    var
        Log: Codeunit "M1 Log";
        TextC: Text;

    trigger OnInitReport()
    begin
        SetAt(1);
        Log.Add('init');
    end;

    trigger OnPreReport()
    begin
        SetAt(2);
        Log.Add('pre');
    end;

    trigger OnPostReport()
    begin
        Log.Add('post');
    end;

    local procedure SetAt(Here: Integer)
    begin
        if (Log.GetWhere() = Here) and (Log.GetLanguage() <> 0) then
            CurrReport.Language := Log.GetLanguage();
    end;
}

codeunit 50103 "M1 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "M1 Log";

    // One refused start can leave a language behind in the session, so the Run and Execute cases come first and the cases
    // that a dataset header or a format refuses come last.
    // a) a report variable with its own Language, OnInitReport also sets CurrReport.Language
    [Test]
    procedure VarRun_S1033_V1031_I0() begin Go(1033, 1031, 1, 0, 2); end;

    [Test]
    procedure VarRun_S1033_V1031_I1031() begin Go(1033, 1031, 1, 1031, 2); end;

    [Test]
    procedure VarRun_S1033_V1031_I1033() begin Go(1033, 1031, 1, 1033, 2); end;

    [Test]
    procedure VarRun_S1033_V1031_I2057() begin Go(1033, 1031, 1, 2057, 2); end;

    [Test]
    procedure VarExec_S1033_V1031_I0() begin Go(1033, 1031, 1, 0, 3); end;

    [Test]
    procedure VarExec_S1033_V1031_I1031() begin Go(1033, 1031, 1, 1031, 3); end;

    [Test]
    procedure VarExec_S1033_V1031_I1033() begin Go(1033, 1031, 1, 1033, 3); end;

    [Test]
    procedure VarExec_S1033_V1031_I2057() begin Go(1033, 1031, 1, 2057, 3); end;

    [Test]
    procedure Run_S1033_P3079() begin Go(1033, 0, 2, 3079, 10); end;

    [Test]
    procedure Run_S1033_P2057() begin Go(1033, 0, 2, 2057, 10); end;

    [Test]
    procedure Run_S1033_P1031() begin Go(1033, 0, 2, 1031, 10); end;

    // b) OnInitReport sets a language, saved in each format
    [Test]
    procedure Pdf_S1033_I1031() begin Go(1033, 0, 1, 1031, 5); end;

    [Test]
    procedure Word_S1033_I1031() begin Go(1033, 0, 1, 1031, 6); end;

    [Test]
    procedure Excel_S1033_I1031() begin Go(1033, 0, 1, 1031, 7); end;

    [Test]
    procedure WordHtml_S1033_I1031() begin Go(1033, 0, 1, 1031, 8); end;

    [Test]
    procedure WordWord_S1033_I1031() begin Go(1033, 0, 1, 1031, 9); end;

    [Test]
    procedure Xml_S1031_I1033() begin Go(1031, 0, 1, 1033, 4); end;

    [Test]
    procedure Pdf_S1031_I1033() begin Go(1031, 0, 1, 1033, 5); end;

    [Test]
    procedure Word_S1031_I1033() begin Go(1031, 0, 1, 1033, 6); end;

    [Test]
    procedure Excel_S1031_I1033() begin Go(1031, 0, 1, 1033, 7); end;

    [Test]
    procedure WordHtml_S1031_I1033() begin Go(1031, 0, 1, 1033, 8); end;

    [Test]
    procedure WordWord_S1031_I1033() begin Go(1031, 0, 1, 1033, 9); end;

    // c) Boolean texts, and the Xml datasets in another language
    [Test]
    procedure Xml_S1033_I1031() begin Go(1033, 0, 1, 1031, 4); end;

    [Test]
    procedure Xml_S1033_P3079() begin Go(1033, 0, 2, 3079, 4); end;

    [Test]
    procedure Xml_S1033_P2057() begin Go(1033, 0, 2, 2057, 4); end;

    [Test]
    procedure Xml_S1033_P1031() begin Go(1033, 0, 2, 1031, 4); end;

    [Test]
    procedure VarXml_S1033_V1031_I0() begin Go(1033, 1031, 1, 0, 1); end;

    [Test]
    procedure VarXml_S1033_V1031_I1031() begin Go(1033, 1031, 1, 1031, 1); end;

    [Test]
    procedure VarXml_S1033_V1031_I1033() begin Go(1033, 1031, 1, 1033, 1); end;

    [Test]
    procedure VarXml_S1033_V1031_I2057() begin Go(1033, 1031, 1, 2057, 1); end;

    local procedure Go(Session: Integer; VarLanguage: Integer; SetWhere: Integer; SetLanguage: Integer; How: Integer)
    var
        TempBlob: Codeunit "Temp Blob";
        Rdlc: Report "M1 Rdlc";
        OutStr: OutStream;
        Previous: Integer;
        Ok: Boolean;
    begin
        Previous := GlobalLanguage();
        GlobalLanguage(Session);
        Log.Reset(SetWhere, SetLanguage);
        TempBlob.CreateOutStream(OutStr);
        Ok := true;
        if VarLanguage <> 0 then
            Rdlc.Language := VarLanguage;
        case How of
            1:
                Ok := Rdlc.SaveAs('', ReportFormat::Xml, OutStr);
            2:
                Rdlc.Run();
            3:
                Rdlc.Execute('');
            4:
                Ok := Report.SaveAs(Report::"M1 Rdlc", '', ReportFormat::Xml, OutStr);
            5:
                Ok := Report.SaveAs(Report::"M1 Rdlc", '', ReportFormat::Pdf, OutStr);
            6:
                Ok := Report.SaveAs(Report::"M1 Rdlc", '', ReportFormat::Word, OutStr);
            7:
                Ok := Report.SaveAs(Report::"M1 Rdlc", '', ReportFormat::Excel, OutStr);
            8:
                Ok := Report.SaveAs(Report::"M1 Word", '', ReportFormat::Html, OutStr);
            9:
                Ok := Report.SaveAs(Report::"M1 Word", '', ReportFormat::Word, OutStr);
            10:
                Report.Run(Report::"M1 Rdlc", false);
        end;
        Log.Add('after');
        GlobalLanguage(Previous);
        if not Ok then
            Error('R|ok=false|%1|%2', Log.Get(), GetLastErrorText());
        Error('R|ok=true|%1', Log.Get());
    end;
}
