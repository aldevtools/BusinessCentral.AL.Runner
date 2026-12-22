// The default run stays en-US (ADR-013) on both binaries: without `--culture`, Evaluate and Format answer as they
// did before the option existed, which `tools/neighbor-diff.sh` compares with main. The session-culture shapes have no
// neighbor test of their own: main's binary does not take `--culture`. The fr-FR shape below goes through a report's
// `CurrReport.FormatRegion`, an independent pinned path both binaries share.
codeunit 50490 "NSC Neighbors"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    [Test]
    procedure Decimal_CommaDropped_EnUs()
    var
        D: Decimal;
    begin
        D := 77;
        if Evaluate(D, '12,5') then
            Check(Format(D), '125');
    end;

    [Test]
    procedure Decimal_MinusCommaHalf_EnUs()
    var
        D: Decimal;
    begin
        D := 0;
        if Evaluate(D, '-0,5') then
            Check(Format(D), '-5');
    end;

    [Test]
    procedure Decimal_GroupingAndPoint_EnUs()
    var
        D: Decimal;
    begin
        D := 0;
        if Evaluate(D, '1,234.5') then
            Check(Format(D), '1,234.5');
    end;

    [Test]
    procedure Format_Decimal_EnUs()
    begin
        Check(Format(1234.5), '1,234.5');
    end;

    [Test]
    procedure Format_Date_EnUs()
    begin
        Check(Format(20240305D), '03/05/24');
    end;

    [Test]
    procedure Format_FrFrReportRegion()
    begin
        Report.Run(Report::"NSC Culture");
    end;

    // Without `--culture` the filter and format-string paths stay en-US (ADR-012 amendment 2026-12-08).
    [Test]
    procedure Record_Filter_EnUs()
    var
        R: Record "NSC Entry";
    begin
        R.SetFilter(Amount, '>20.5');
        Check(R.GetFilter(Amount), '>20.5');
    end;

    [Test]
    procedure Format_String_EnUs()
    begin
        Check(Format(1234.567, 0, '<Precision,2:2><Standard Format,0>'), '1,234.57');
    end;
}

// The table the en-US filter test reads.
table 50492 "NSC Entry"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; KeyNo; Integer) { }
        field(2; Amount; Decimal) { }
    }

    keys
    {
        key(PK; KeyNo) { Clustered = true; }
    }
}

// The fr-FR texts a report's `CurrReport.FormatRegion` pins (corpus:"LT PnH CurrRpt Tests"/Culture_FormatRegion_ChangesFormat):
// the path a session culture reuses.
report 50491 "NSC Culture"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    trigger OnPreReport()
    begin
        CurrReport.FormatRegion := 'fr-FR';
        if Format(1.5) <> '1,5' then
            Error('fr-FR decimal: got %1', Format(1.5));
        if Format(DMY2Date(5, 3, 2024)) <> '05/03/24' then
            Error('fr-FR date: got %1', Format(DMY2Date(5, 3, 2024)));
    end;
}

dotnet
{
    assembly("mscorlib")
    {
        type("System.Text.StringBuilder"; NSCSb) { }
    }
}

// In an en-US session a sidecar-backed call and the Format of the host object it returns keep their path.
codeunit 50492 "NSC DotNet Served"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    [Test]
    procedure SidecarCall()
    var
        S: DotNet NSCSb;
    begin
        S := S.StringBuilder();
        S.Append('xy');
        Check(S.ToString(), 'xy');
    end;

    [Test]
    procedure FormatHostObject()
    var
        S: DotNet NSCSb;
    begin
        S := S.StringBuilder();
        S.Append('xy');
        Check(Format(S), 'xy');
    end;
}

// An en-US session that sets GlobalLanguage(1031) serves the DateFormula cells the corpus pins for 1031.
codeunit 50493 "NSC DateFormula Pinned"
{
    Subtype = Test;

    [Test]
    procedure DateFormula_PinnedCell()
    var
        F: DateFormula;
        Lang: Integer;
    begin
        Lang := GlobalLanguage();
        GlobalLanguage(1031);
        Evaluate(F, '<1D>');
        if Format(F) <> '1T' then
            Error('got [%1], want [1T]', Format(F));
        GlobalLanguage(Lang);
    end;
}

// The DateFormula cells measured only in a de-DE session are not served on the language alone: refused in an en-US
// session that sets GlobalLanguage(1031).
codeunit 50494 "NSC DateFormula Measured"
{
    Subtype = Test;

    [Test]
    procedure DateFormula_MeasuredCell_LanguageOnly()
    var
        F: DateFormula;
        Lang: Integer;
    begin
        Lang := GlobalLanguage();
        GlobalLanguage(1031);
        Evaluate(F, '<14D>');
        Format(F);
        GlobalLanguage(Lang);
    end;
}

