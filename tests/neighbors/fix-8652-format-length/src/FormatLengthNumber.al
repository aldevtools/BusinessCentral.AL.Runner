codeunit 78650 "Neighbors FmtLen Number Tests"
{
    Subtype = Test;

    local procedure Expect(Want: Text; Got: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    [Test]
    procedure Integer_MeasuredIntegerString_Unchanged()
    var
        I: Integer;
    begin
        I := 123;
        Expect('12', Format(I, 2, '<Integer>'));
    end;

    [Test]
    procedure Integer_LengthZero_Unchanged()
    var
        I: Integer;
    begin
        I := 123;
        Expect('123', Format(I, 0, '<Integer>'));
    end;

    [Test]
    procedure Char_UnlistedString()
    var
        C: Char;
    begin
        C := 65;
        Expect(' A', Format(C, 2, '<Text>'));
    end;

    [Test]
    procedure Integer_UnlistedString_Pads()
    var
        I: Integer;
    begin
        I := 8;
        Expect('M8', Format(I, 2, 'M<Integer>'));
    end;

    [Test]
    procedure BigInteger_NegativeLength_Cuts()
    var
        B: BigInteger;
    begin
        B := 123;
        Expect('12', Format(B, -2, '<Integer>'));
    end;

    [Test]
    procedure Integer_ThroughVariant()
    var
        I: Integer;
        V: Variant;
    begin
        I := -1234;
        V := I;
        Expect('-12', Format(V, 3, '<Sign><Integer>'));
    end;

    [Test]
    procedure Byte_UnlistedString()
    var
        B: Byte;
    begin
        B := 8;
        Expect('8 ', Format(B, 2, '<Integer>'));
    end;

    [Test]
    procedure Date_UnlistedString()
    var
        D: Date;
    begin
        D := DMY2Date(5, 3, 2024);
        Expect('202', Format(D, 3, '<Year4>'));
    end;

    [Test]
    procedure Boolean_UnderString()
    begin
        Expect('  Yes', Format(true, 5, '<Text>'));
    end;

    [Test]
    procedure Integer_CommaStringLongerThanLength()
    var
        I: Integer;
    begin
        I := 1234567;
        Expect('123', Format(I, 3, '<Integer><Comma,.>'));
    end;

    [Test]
    procedure Integer_LoneStandardFormat2()
    var
        I: Integer;
    begin
        I := 1234567;
        Expect('123', Format(I, 3, '<Standard Format,2>'));
    end;
}
