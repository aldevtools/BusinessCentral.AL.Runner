codeunit 78900 "NB Culture Log"
{
    SingleInstance = true;

    var
        Script: Text;
        Seen: Text;

    procedure Start(NewScript: Text)
    begin
        Script := NewScript;
        Seen := '';
    end;

    procedure Next(NewScript: Text)
    begin
        Script := NewScript;
    end;

    procedure Take(): Text
    begin
        exit(Script);
    end;

    procedure Add(Entry: Text)
    begin
        Seen += Entry + ';';
    end;

    procedure Result(): Text
    begin
        exit(Seen);
    end;
}

// Steps, split at blanks: L<id> language, R<name> region, G region read back, Dec, Long, Month, Bool, Nested.
report 78901 "NB Culture Run"
{
    UsageCategory = None;
    UseRequestPage = false;
    ProcessingOnly = true;

    trigger OnPreReport()
    var
        Log: Codeunit "NB Culture Log";
        Step: Text;
        LanguageId: Integer;
        D: Date;
    begin
        D := DMY2Date(5, 3, 2024);
        foreach Step in Log.Take().Split(' ') do
            case true of
                Step = 'G':
                    Log.Add('[' + CurrReport.FormatRegion + ']');
                Step = 'Dec':
                    Log.Add(Format(1234.5));
                Step = 'Long':
                    Log.Add(Format(D, 0, 4));
                Step = 'Month':
                    Log.Add(Format(D, 0, '<Month Text>'));
                Step = 'Bool':
                    Log.Add(Format(true));
                Step = 'Nested':
                    begin
                        Log.Next('Rde-CH L2055 G Dec');
                        Report.Run(Report::"NB Culture Run", false);
                    end;
                Step.StartsWith('L'):
                    begin
                        Evaluate(LanguageId, Step.Substring(2));
                        CurrReport.Language := LanguageId;
                    end;
                Step.StartsWith('R'):
                    CurrReport.FormatRegion := Step.Substring(2);
            end;
    end;
}

report 78902 "NB Culture Save"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = RDLC;

    dataset
    {
        dataitem(Doc; Integer)
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
            column(DecC; 1234.5) { }
        }
    }

    trigger OnPreReport()
    begin
        CurrReport.Language := 2055;
        CurrReport.FormatRegion := 'de-CH';
    end;
}

codeunit 78903 "NB Culture Tests"
{
    Subtype = Test;

    // Kept as main has it: each test raises what it read, so main and head compare value by value.
    [Test]
    procedure Excluded_1036_frFR()
    begin
        Show('L1036 Rfr-FR G Dec Long');
    end;

    [Test]
    procedure NlBE_1033_NoTriggerLanguage()
    begin
        Show('Rnl-BE G Dec');
    end;

    [Test]
    procedure NlBE_First_Then1033_EnUS()
    begin
        Show('Rnl-BE L1033 Ren-US G');
    end;

    [Test]
    procedure DeCH_First_Then2055_Decimal()
    var
        Log: Codeunit "NB Culture Log";
        Expected: Text;
        Group: Text[1];
    begin
        Group := ' ';
        Group[1] := 8217;
        Log.Start('Rde-CH L2055 G Dec');
        Report.Run(Report::"NB Culture Run", false);
        Expected := '[de-CH];1' + Group + '234.5;';
        if Log.Result() <> Expected then
            Error('%1', Log.Result());
    end;

    [Test]
    procedure DeCH_First_Then2055_LongDate()
    begin
        Show('Rde-CH L2055 Long');
    end;

    [Test]
    procedure DeCH_First_Then2055_Boolean()
    begin
        Show('Rde-CH L2055 Bool');
    end;

    [Test]
    procedure DeDE_After1031_Then2055_LongDate()
    begin
        Show('L1031 Rde-DE L2055 Long');
    end;

    [Test]
    procedure SaveAs_2055_deCH()
    var
        Out: File;
        Stream: OutStream;
    begin
        Out.CreateTempFile();
        Out.CreateOutStream(Stream);
        Report.SaveAs(Report::"NB Culture Save", '', ReportFormat::Xml, Stream);
        Out.Close();
    end;

    // Served: a region set after the language.
    [Test]
    procedure Pair_2067_nlBE()
    begin
        Show('L2067 Rnl-BE G Dec Long Month Bool');
    end;

    [Test]
    procedure NextDocument_LanguageOnly_KeepsRegion()
    begin
        Show('L2067 Rnl-BE L2060 G Dec Long');
    end;

    [Test]
    procedure NestedRun_InnerRegionFirst_OuterKeepsItsPair()
    begin
        Show('L2055 Rde-CH Nested Month');
    end;

    local procedure Show(Script: Text)
    var
        Log: Codeunit "NB Culture Log";
    begin
        Log.Start(Script);
        Report.Run(Report::"NB Culture Run", false);
        Error('%1', Log.Result());
    end;
}
