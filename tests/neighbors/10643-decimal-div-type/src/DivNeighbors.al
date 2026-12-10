// Neighbors of `V := Dec div 1` (corpus PR 2099 Variant_DecimalDiv, al-runner issue 10643). Only the first test is the measured
// shape; the others keep main's answer (an Integer in the Variant) and say so: a test that sees another kind raises an error.
codeunit 72999 "NB10643 Div Neighbors"
{
    Subtype = Test;

    var
        GlobalDec: Decimal;
        GlobalV: Variant;

    local procedure Kind(V: Variant): Text
    begin
        if V.IsDecimal() then
            exit('Decimal');
        if V.IsInteger() then
            exit('Integer');
        if V.IsBigInteger() then
            exit('BigInteger');
        exit('Other');
    end;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    [Test]
    procedure LocalDecimal_DivIntegerLiteral_LocalVariant()
    var
        Dec: Decimal;
        V: Variant;
    begin
        Dec := 1;
        V := Dec div 1;
        Expect('Decimal', Kind(V));
        Expect('1', Format(V));
    end;

    [Test]
    procedure LocalDecimal_DivIntegerLiteral_Fraction()
    var
        Dec: Decimal;
        V: Variant;
    begin
        Dec := 7.5;
        V := Dec div 2;
        Expect('Decimal', Kind(V));
        Expect('3', Format(V));
    end;

    [Test]
    procedure LocalDecimal_DivIntegerVariable_KeepsMain()
    var
        Dec: Decimal;
        I: Integer;
        V: Variant;
    begin
        Dec := 1;
        I := 1;
        V := Dec div I;
        Expect('Integer', Kind(V));
    end;

    [Test]
    procedure LocalDecimal_DivDecimalLiteral_KeepsMain()
    var
        Dec: Decimal;
        V: Variant;
    begin
        Dec := 1;
        V := Dec div 1.0;
        Expect('Integer', Kind(V));
    end;

    [Test]
    procedure IntegerLiteral_DivLocalDecimal_KeepsMain()
    var
        Dec: Decimal;
        V: Variant;
    begin
        Dec := 1;
        V := 7 div Dec;
        Expect('Integer', Kind(V));
    end;

    [Test]
    procedure GlobalDecimal_DivIntegerLiteral_KeepsMain()
    var
        V: Variant;
    begin
        GlobalDec := 1;
        V := GlobalDec div 1;
        Expect('Integer', Kind(V));
    end;

    [Test]
    procedure LocalDecimal_DivIntegerLiteral_GlobalVariant_KeepsMain()
    var
        Dec: Decimal;
    begin
        Dec := 1;
        GlobalV := Dec div 1;
        Expect('Integer', Kind(GlobalV));
    end;

    [Test]
    procedure LocalDecimal_DivIntegerLiteral_VariantArgument_KeepsMain()
    var
        Dec: Decimal;
    begin
        Dec := 1;
        Expect('Integer', Kind(Dec div 1));
    end;

    [Test]
    procedure LocalDecimal_DivIntegerLiteral_Parenthesized_KeepsMain()
    var
        Dec: Decimal;
        V: Variant;
    begin
        Dec := 1;
        V := (Dec div 1);
        Expect('Integer', Kind(V));
    end;

    [Test]
    procedure LocalDecimal_DivIntegerLiteral_ThenPlusOne_KeepsMain()
    var
        Dec: Decimal;
        V: Variant;
    begin
        Dec := 1;
        V := Dec div 1 + 1;
        Expect('Integer', Kind(V));
    end;

    [Test]
    procedure LocalDecimal_ModIntegerLiteral_AlreadyDecimal()
    var
        Dec: Decimal;
        V: Variant;
    begin
        Dec := 1;
        V := Dec mod 1;
        Expect('Decimal', Kind(V));
    end;

    [Test]
    procedure LocalDecimal_SlashIntegerLiteral_AlreadyDecimal()
    var
        Dec: Decimal;
        V: Variant;
    begin
        Dec := 1;
        V := Dec / 1;
        Expect('Decimal', Kind(V));
    end;

    [Test]
    procedure LocalInteger_DivIntegerLiteral_KeepsInteger()
    var
        I: Integer;
        V: Variant;
    begin
        I := 7;
        V := I div 2;
        Expect('Integer', Kind(V));
    end;

    [Test]
    procedure LocalByte_DivIntegerLiteral_KeepsMain()
    var
        B: Byte;
        V: Variant;
    begin
        B := 7;
        V := B div 2;
        Expect('Integer', Kind(V));
    end;

    [Test]
    procedure LocalBigInteger_DivIntegerLiteral_KeepsMain()
    var
        B: BigInteger;
        V: Variant;
    begin
        B := 7;
        V := B div 2;
        Expect('BigInteger', Kind(V));
    end;

    [Test]
    procedure LocalDecimal_DivIntegerLiteral_IntoInteger_SameValue()
    var
        Dec: Decimal;
        I: Integer;
    begin
        Dec := 7.5;
        I := Dec div 2;
        Expect('3', Format(I));
    end;

    [Test]
    procedure LocalDecimal_DivZero_Raises()
    var
        Dec: Decimal;
        V: Variant;
    begin
        Dec := 1;
        asserterror V := Dec div 0;
        Expect('Attempted to divide by zero.', GetLastErrorText());
    end;
}
