// Lone <Standard Format,N> formats and FieldRef reads of AutoFormat fields; the expected texts are BC's (corpus PR 3028).
codeunit 59811 "DFFS Lone Tests"
{
    Subtype = Test;

    [Test]
    procedure UnitAmountLoneStandardInALength()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.AF2 := 12;
        Check('               12.00', Format(Qty.AF2, 20, '<Standard Format,0>'));
    end;

    [Test]
    procedure UnitAmountLoneStandardInAShortLength()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.AF2 := 12;
        Check('12.0', Format(Qty.AF2, 4, '<Standard Format,1>'));
    end;

    [Test]
    procedure UnitAmountOtherSpelling()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.AF2 := 12;
        Check('12.00', Format(Qty.AF2, 0, '<standard format,0>'));
    end;

    // The Length cuts the added zeros off: the text is the variable's, clean on main and on the head.
    [Test]
    procedure UnitAmountOtherSpellingCutToTheVariablesText()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.AF2 := 1234;
        Check('1,234', Format(Qty.AF2, 5, '<standard format,0>'));
    end;

    [Test]
    procedure ExpressionFieldLoneStandardInALength()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.AFX := -0.000001;
        Check('-0.000', Format(Qty.AFX, -20, '<Standard Format,9>'));
    end;

    [Test]
    procedure ExpressionFieldOtherSpelling()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.AFX := 1234.5678;
        Check('           1,234.568', Format(Qty.AFX, 20, '<standard format,0>'));
    end;

    [Test]
    procedure AmountLoneStandard()
    var
        Qty: Record "DFFS Qty";
    begin
        Qty.AF1 := 12;
        Check('12.00', Format(Qty.AF1, 0, '<Standard Format,0>'));
    end;

    [Test]
    procedure FieldRefUnitAmountKeepsEveryDigit()
    var
        Qty: Record "DFFS Qty";
        RecRef: RecordRef;
        FRef: FieldRef;
    begin
        Qty.AF2 := 1234.5678;
        RecRef.GetTable(Qty);
        FRef := RecRef.Field(Qty.FieldNo(AF2));
        Check('1,234.5678', Format(FRef, 0, '<Standard Format,0>'));
        Check('1,234.5678', Format(FRef.Value, 0, '<Standard Format,0>'));
    end;

    [Test]
    procedure UnitAmountDotAsSeparatorStaysRejected()
    var
        Qty: Record "DFFS Qty";
        Out: Text;
    begin
        Qty.AF2 := 1234.5678;
        asserterror Out := Format(Qty.AF2, 0, '<1000Character,.><Integer Thousand>');
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected "%1", got "%2"', Expected, Actual);
    end;
}
