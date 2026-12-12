// Neighbors of the result type of `div` and `mod` (al-runner issue 10643, assumption div-mod-result-type). The first group is the served
// pairs and sources (head differs from main, flagged); the second group keeps main's answer, which is the same type.
enum 72997 "NB10643 Kind"
{
    value(0; A) { }
    value(1; B) { }
}

table 72998 "NB10643 Amount"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Amount; Decimal) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 72999 "NB10643 Div Neighbors"
{
    Subtype = Test;

    var
        GlobalDec: Decimal;
        GlobalV: Variant;

    local procedure Kind(V: Variant): Text
    begin
        if V.IsDecimal() then exit('Decimal,' + Format(V));
        if V.IsInteger() then exit('Integer,' + Format(V));
        if V.IsBigInteger() then exit('BigInteger,' + Format(V));
        exit('Other');
    end;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    local procedure ParamDiv(a: Decimal; b: Integer): Variant
    var
        V: Variant;
    begin
        V := a div b;
        exit(V);
    end;

    local procedure SevenDecimal(): Decimal
    begin
        exit(7);
    end;

    [Test]
    procedure Div_DecVar_IntVar_Variant()
    var
        a: Decimal;
        b: Integer;
        V: Variant;
    begin
        a := 7; b := 2; V := a div b;
        Expect('Decimal,3', Kind(V));
    end;

    [Test]
    procedure Div_DecVar_DecVar_Variant()
    var
        a: Decimal;
        b: Decimal;
        V: Variant;
    begin
        a := 7.5; b := 2; V := a div b;
        Expect('Decimal,3', Kind(V));
    end;

    [Test]
    procedure Div_IntVar_LitDec_Variant()
    var
        a: Integer;
        V: Variant;
    begin
        a := 7; V := a div 2.0;
        Expect('Decimal,3', Kind(V));
    end;

    [Test]
    procedure Div_DecVar_ByteVar_Variant()
    var
        a: Decimal;
        b: Byte;
        V: Variant;
    begin
        a := 7; b := 2; V := a div b;
        Expect('Decimal,3', Kind(V));
    end;

    [Test]
    procedure Div_DecVar_CharVar_Variant()
    var
        a: Decimal;
        b: Char;
        V: Variant;
    begin
        a := 7; b := 2; V := a div b;
        Expect('Decimal,3', Kind(V));
    end;

    [Test]
    procedure Div_DecVar_BigVar_Variant()
    var
        a: Decimal;
        b: BigInteger;
        V: Variant;
    begin
        a := 7; b := 2; V := a div b;
        Expect('Decimal,3', Kind(V));
    end;

    [Test]
    procedure Div_DecPastInteger_Variant()
    var
        a: Decimal;
        V: Variant;
    begin
        a := 3000000000.0; V := a div 1;
        Expect('Decimal,3,000,000,000', Kind(V));
    end;

    [Test]
    procedure Div_DecPastInteger_DecVar()
    var
        a: Decimal;
        d: Decimal;
    begin
        a := 3000000000.0; d := a div 1;
        Expect('3000000000', Format(d, 0, 9));
    end;

    [Test]
    procedure Div_DecFraction_IntSink()
    var
        a: Decimal;
        i: Integer;
    begin
        a := 7.5; i := a div 2;
        Expect('3', Format(i));
    end;

    [Test]
    procedure Div_DecVar_DecLit_Format()
    var
        a: Decimal;
    begin
        a := 7.5;
        Expect('3', Format(a div 2));
    end;

    [Test]
    procedure Div_DecVar_Zero_Raises()
    var
        a: Decimal;
        b: Integer;
        V: Variant;
    begin
        a := 7; b := 0; asserterror V := a div b;
        Expect('Attempted to divide by zero.', GetLastErrorText());
    end;

    [Test]
    procedure Div_DecField_Variant()
    var
        a: Record "NB10643 Amount" temporary;
        b: Integer;
        V: Variant;
    begin
        a.Amount := 7; b := 2; V := a.Amount div b;
        Expect('Decimal,3', Kind(V));
    end;

    [Test]
    procedure Div_DecParam_Variant()
    var
        V: Variant;
    begin
        V := ParamDiv(7, 2);
        Expect('Decimal,3', Kind(V));
    end;

    [Test]
    procedure Div_DecGlobal_Variant()
    var
        b: Integer;
        V: Variant;
    begin
        GlobalDec := 7; b := 2; V := GlobalDec div b;
        Expect('Decimal,3', Kind(V));
    end;

    [Test]
    procedure Div_DecCallResult_Variant()
    var
        b: Integer;
        V: Variant;
    begin
        b := 2; V := SevenDecimal() div b;
        Expect('Decimal,3', Kind(V));
    end;

    [Test]
    procedure Div_DecVarParam_Variant()
    var
        a: Decimal;
        V: Variant;
    begin
        a := 7; VarParamDiv(a, V);
        Expect('Decimal,3', Kind(V));
    end;

    local procedure VarParamDiv(var a: Decimal; var V: Variant)
    var
        b: Integer;
    begin
        b := 2; V := a div b;
    end;

    [Test]
    procedure Div_DecArrayElement_Variant()
    var
        a: array[2] of Decimal;
        b: Integer;
        V: Variant;
    begin
        a[2] := 7; b := 2; V := a[2] div b;
        Expect('Decimal,3', Kind(V));
    end;

    [Test]
    procedure Mod_IntVar_DecFieldRight_Variant()
    var
        a: Integer;
        b: Record "NB10643 Amount" temporary;
        V: Variant;
    begin
        a := 7; b.Amount := 2; V := a mod b.Amount;
        Expect('Decimal,1', Kind(V));
    end;

    [Test]
    procedure Div_DecVar_IntVar_GlobalVariant()
    var
        a: Decimal;
        b: Integer;
    begin
        a := 7; b := 2; GlobalV := a div b;
        Expect('Decimal,3', Kind(GlobalV));
    end;

    [Test]
    procedure Div_IntVar_IntVar_Variant()
    var
        a: Integer;
        b: Integer;
        V: Variant;
    begin
        a := 7; b := 2; V := a div b;
        Expect('Integer,3', Kind(V));
    end;

    [Test]
    procedure Div_BigVar_IntVar_Variant()
    var
        a: BigInteger;
        b: Integer;
        V: Variant;
    begin
        a := 7; b := 2; V := a div b;
        Expect('BigInteger,3', Kind(V));
    end;

    [Test]
    procedure Div_ByteVar_IntVar_Variant()
    var
        a: Byte;
        b: Integer;
        V: Variant;
    begin
        a := 7; b := 2; V := a div b;
        Expect('Integer,3', Kind(V));
    end;

    [Test]
    procedure Div_DurVar_IntVar_Variant()
    var
        a: Duration;
        b: Integer;
        V: Variant;
    begin
        a := 7; b := 2; V := a div b;
        Expect('Decimal,3', Kind(V));
    end;

    [Test]
    procedure Div_DurVar_DurVar_Variant()
    var
        a: Duration;
        b: Duration;
        V: Variant;
    begin
        a := 7; b := 2; V := a div b;
        Expect('BigInteger,3', Kind(V));
    end;

    [Test]
    procedure Mod_DecVar_IntVar_Variant()
    var
        a: Decimal;
        b: Integer;
        V: Variant;
    begin
        a := 7.5; b := 2; V := a mod b;
        Expect('Decimal,1.5', Kind(V));
    end;

    [Test]
    procedure Mod_DurVar_IntVar_Variant()
    var
        a: Duration;
        b: Integer;
        V: Variant;
    begin
        a := 7; b := 2; V := a mod b;
        Expect('BigInteger,1', Kind(V));
    end;

    [Test]
    procedure Mod_IntVar_IntVar_Variant()
    var
        a: Integer;
        b: Integer;
        V: Variant;
    begin
        a := 7; b := 2; V := a mod b;
        Expect('Integer,1', Kind(V));
    end;

    [Test]
    procedure Div_VariantOperand_Decimal()
    var
        a: Decimal;
        V: Variant;
        W: Variant;
    begin
        a := 7; V := a; W := V div 2;
        Expect('Integer,3', Kind(W));
    end;

    [Test]
    procedure Div_IntVar_IntVar_Zero_Raises()
    var
        a: Integer;
        b: Integer;
        V: Variant;
    begin
        a := 7; b := 0; asserterror V := a div b;
        Expect('Attempted to divide by zero.', GetLastErrorText());
    end;
    // An Enum beside an Integer, an Option or another Enum compiles and gives an Integer, as on main (corpus pull request 2110,
    // DivEnum.al and ModEnum.al). Its pairs with a BigInteger, a Decimal or a Duration are AL0175 and cannot sit in this app
    // (a compile refusal ends the whole app): crates/al-sema/src/check/tests.rs covers them.
    [Test]
    procedure Div_EnumVar_IntVar_Variant()
    var
        a: Enum "NB10643 Kind";
        b: Integer;
        V: Variant;
    begin
        a := a::B; b := 1; V := a div b;
        Expect('Integer,1', Kind(V));
    end;

    [Test]
    procedure Mod_EnumVar_EnumVar_Variant()
    var
        a: Enum "NB10643 Kind";
        V: Variant;
    begin
        a := a::B; V := a mod a;
        Expect('Integer,0', Kind(V));
    end;
}
