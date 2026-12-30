// <Sign> before a standard format (corpus PR 3028, "LT Dec Field Fmt Codes Tests"), and the sources that keep main's answer.
codeunit 59815 "DFFS Sign Tests"
{
    Subtype = Test;

    [Test]
    procedure SignFormat2OnAFieldIsTheControlCharacter()
    var
        Row: Record "DFFS Qty";
        Two: Char;
    begin
        Two := 2;
        Row.D22 := -1234.5;
        Check('  -' + Format(Two), Format(Row.D22, 0, '<Sign,3><Standard Format,2>'));
    end;

    [Test]
    procedure SignFormat0OnAVariableRaises()
    var
        D: Decimal;
        Out: Text;
    begin
        D := 1234.5;
        asserterror Out := Format(D, 0, '<sign,1><standard format,0>');
        Check('Index was outside the bounds of the array.', GetLastErrorText());
    end;

    [Test]
    procedure SignOnAUnitAmountFieldKeepsMain()
    var
        Row: Record "DFFS Qty";
    begin
        Row.AF2 := 1234.5;
        Check(' 1234.5', Format(Row.AF2, 0, '<Sign,1><Standard Format,2>'));
    end;

    [Test]
    procedure SignFormat1OnAFieldKeepsMain()
    var
        Row: Record "DFFS Qty";
    begin
        Row.D22 := 1234.5;
        Check('', Format(Row.D22, 0, '<Sign,1><Standard Format,1>'));
    end;

    [Test]
    procedure SignOnAFieldRefKeepsMain()
    var
        Row: Record "DFFS Qty";
        RecRef: RecordRef;
        FRef: FieldRef;
    begin
        Row.D22 := 1234.5;
        RecRef.GetTable(Row);
        FRef := RecRef.Field(Row.FieldNo(D22));
        Check('', Format(FRef, 0, '<Sign,1><Standard Format,2>'));
    end;

    local procedure Check(Want: Text; Got: Text)
    begin
        if Got <> Want then
            Error('expected "%1", got "%2"', Want, Got);
    end;
}
