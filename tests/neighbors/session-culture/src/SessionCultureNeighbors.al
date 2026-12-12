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
