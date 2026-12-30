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

// Steps, split at blanks: L<id> language, R<name> region, G region read back, Dec, Long, Month, Bool, F (false), Nine
// (a date in format 9), Nested. S and C are a format string on a Decimal without and with `<Comma,.>`, I the string of S on
// an Integer, N a grouped Integer. E reads the short date back, E<text> reads that text as a Date.
table 78904 "NB Culture Buf"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Amount; Decimal) { }
    }
    keys
    {
        key(PK; "No.") { }
    }
}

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
        Back: Date;
        Dec: Decimal;
        Int: Integer;
        Ok: Boolean;
        DT: DateTime;
        Number: Decimal;
        Buf: Record "NB Culture Buf";
    begin
        D := DMY2Date(5, 3, 2024);
        Dec := 1234.5;
        Int := 1234567;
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
                Step = 'F':
                    Log.Add(Format(false));
                Step = 'S':
                    Log.Add(Format(Dec, 0, '<Integer Thousand><Decimals>'));
                Step = 'C':
                    Log.Add(Format(Dec, 0, '<Integer Thousand><Decimals><Comma,.>'));
                Step = 'I':
                    Log.Add(Format(Int, 0, '<Integer Thousand><Decimals>'));
                Step = 'N':
                    Log.Add(Format(Int, 0, '<Integer Thousand>'));
                Step = 'Nine':
                    Log.Add(Format(D, 0, 9));
                Step = 'n':
                    Log.Add(Format(Int, 0, '<integer thousand>'));
                Step = 'X':
                    Log.Add(Format(Dec, 0, 9));
                Step = 'W':
                    begin
                        Ok := Evaluate(DT, Format(CreateDateTime(D, 143000T)));
                        if Ok and (DT = CreateDateTime(D, 143000T)) then
                            Log.Add('5 March 14:30')
                        else
                            Log.Add('other');
                    end;
                Step.StartsWith('V'):
                    begin
                        Ok := Evaluate(Number, Step.Substring(2));
                        Log.Add(Format(Ok, 0, 9) + '|' + Format(Number, 0, 9));
                    end;
                // The statement form, without a format number (Z) and with 9 (Q).
                Step.StartsWith('Z'):
                    Evaluate(Number, Step.Substring(2));
                Step.StartsWith('Q'):
                    Evaluate(Number, Step.Substring(2), 9);
                Step.StartsWith('P'):
                    begin
                        Ok := Evaluate(Number, Step.Substring(2), 9);
                        Log.Add(Format(Ok, 0, 9) + '|' + Format(Number, 0, 9));
                    end;
                // A record field as the target.
                Step.StartsWith('H'):
                    begin
                        Ok := Evaluate(Buf.Amount, Step.Substring(2));
                        Log.Add(Format(Ok, 0, 9) + '|' + Format(Buf.Amount, 0, 9));
                    end;
                Step = 'Nested':
                    begin
                        Log.Next('Rde-CH L2055 G Dec');
                        Report.Run(Report::"NB Culture Run", false);
                    end;
                Step = 'E':
                    begin
                        Ok := Evaluate(Back, Format(D));
                        Log.Add(Format(Ok, 0, 9) + '|' + Format(Back, 0, 9));
                    end;
                Step.StartsWith('E'):
                    begin
                        Ok := Evaluate(Back, Step.Substring(2));
                        Log.Add(Format(Ok, 0, 9) + '|' + Format(Back, 0, 9));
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

    // A grouped Integer under a region set first takes the region's separators. These two stand before the first refused
    // test, so that no refusal of another test flags them.
    [Test]
    procedure GroupedInteger_RegionFirst()
    begin
        Show('Rnl-BE L2067 N');
    end;

    [Test]
    procedure InvalidString_1031_NoRegion()
    begin
        Show('L1031 I');
    end;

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

    [Test]
    procedure Words_2060_frBE()
    begin
        Show('L2060 Rfr-BE Bool F');
    end;

    [Test]
    procedure Words_2055_deCH()
    begin
        Show('L2055 Rde-CH Bool F');
    end;

    [Test]
    procedure ReadBack_deCH_Then1033_EnUS()
    begin
        Show('L2055 Rde-CH L1033 Ren-US G');
    end;

    [Test]
    procedure String_2067_nlBE_Then1031()
    begin
        Show('L2067 Rnl-BE L1031 S C');
    end;

    [Test]
    procedure String_2067_nlBE_Then1030()
    begin
        Show('L2067 Rnl-BE L1030 S');
    end;

    [Test]
    procedure GroupedInteger_LanguageFirst()
    begin
        Show('L2067 Rnl-BE N');
    end;

    [Test]
    procedure IntegerDecimals_LanguageFirst()
    begin
        Show('L2067 Rnl-BE I');
    end;

    [Test]
    procedure Evaluate_ShortDate()
    begin
        Show('L2067 Rnl-BE E Nine');
    end;

    [Test]
    procedure Evaluate_AnotherDateText()
    begin
        Show('L2067 Rnl-BE E05.03.24');
    end;

    [Test]
    procedure Evaluate_RegionFirst()
    begin
        Show('Rnl-BE L2067 E05/03/24');
    end;

    [Test]
    procedure ReadBack_EnUS_SetTwice()
    begin
        Show('L2067 Rnl-BE L1033 Ren-US G L1033 Ren-US G');
    end;

    [Test]
    procedure ReadBack_deDE_Then1031_EnUS()
    begin
        Show('L1031 Rde-DE L1031 Ren-US G');
    end;

    [Test]
    procedure GroupedInteger_Lowercase()
    begin
        Show('L2067 Rnl-BE n');
    end;

    // Refused: the language is changed to one that is no pair and keeps no region.
    [Test]
    procedure GroupedInteger_Lowercase_Then1036()
    begin
        Show('L2067 Rnl-BE L1036 n');
    end;

    [Test]
    procedure Evaluate_Decimal()
    begin
        Show('L2067 Rnl-BE V1234,5 V1.234,5 V1234.5');
    end;

    [Test]
    procedure Decimal_Format9()
    begin
        Show('L2067 Rnl-BE X');
    end;

    [Test]
    procedure Evaluate_DateTime_RegionFirst()
    begin
        Show('Rnl-BE L2067 W');
    end;

    [Test]
    procedure Evaluate_DateTime_deDE_NoLanguage()
    begin
        Show('Rde-DE W');
    end;

    [Test]
    procedure Evaluate_Decimal_Statement_Rejected()
    begin
        Show('L2055 Rde-CH Z1’234.5');
    end;

    [Test]
    procedure Evaluate_Decimal_Format9_Used()
    begin
        Show('L2067 Rnl-BE P1234.5 P1234,5 P1’234.5');
    end;

    [Test]
    procedure Evaluate_Decimal_Format9_Statement()
    begin
        Show('L2067 Rnl-BE Q1234,5');
    end;

    [Test]
    procedure Evaluate_Decimal_Field()
    begin
        Show('L2055 Rde-CH H1’234.5 H1234,5');
    end;

    // Any number grouped with U+2019 is rejected in a document, whatever its value.
    [Test]
    procedure Evaluate_Decimal_Grouped_Used()
    begin
        Show('L4108 Rfr-CH V1’000 V12’345.5 V1’234’567.5 V-1’234.5 V1’23.5 P1’000 H1’234’567');
    end;

    [Test]
    procedure Evaluate_Decimal_Grouped_Statement()
    begin
        Show('L2055 Rde-CH L1031 Z1’234’567.5');
    end;

    [Test]
    procedure Evaluate_Decimal_Grouped_NlBE()
    begin
        Show('L2067 Rnl-BE V1.000 V1.234.567,5 V12’345.5');
    end;

    // Kept refusal: a U+2019 group with a comma is not measured.
    [Test]
    procedure Evaluate_Decimal_Grouped_Unmeasured()
    begin
        Show('L2055 Rde-CH V1’234,5');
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
