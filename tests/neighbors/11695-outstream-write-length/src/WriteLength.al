// The shapes next to OutStream.Write(Text, Length) on a UTF-8 stream (al-runner issue 11695). The expected values are those of
// corpus PR 2817 (codeunit "LT P89 Stream Text"), except where a test says it is not measured.

table 78690 "NWL Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
        field(3; Txt; Text[20]) { }
    }
    keys { key(PK; Id) { } }
}

codeunit 78691 "NWL Helper"
{
    procedure Hex(var Row: Record "NWL Row" temporary) Result: Text
    var
        Ins: InStream;
        B: Byte;
        Digits: Text;
    begin
        Digits := '0123456789ABCDEF';
        Row.Data.CreateInStream(Ins);
        while not Ins.EOS() do begin
            Ins.Read(B);
            Result += CopyStr(Digits, (B div 16) + 1, 1) + CopyStr(Digits, (B mod 16) + 1, 1);
        end;
    end;

    procedure Written(V: Text; Length: Integer; Encoding: TextEncoding): Text
    var
        Row: Record "NWL Row" temporary;
        Out: OutStream;
        N: Integer;
    begin
        Row.Data.CreateOutStream(Out, Encoding);
        N := Out.Write(V, Length);
        exit(Format(N) + ':' + Hex(Row));
    end;

    procedure Equal(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    procedure Pair() V: Text
    begin
        V := 'a--b';
        V[2] := 55357;
        V[3] := 56832;
    end;
}

codeunit 78692 "NWL Whole Text"
{
    Subtype = Test;

    var
        H: Codeunit "NWL Helper";

    [Test]
    procedure Utf8_LengthInside()
    begin
        H.Equal('6:616263646500', H.Written('abcde', 2, TextEncoding::UTF8));
    end;

    [Test]
    procedure Utf8_LengthZero()
    begin
        H.Equal('6:616263646500', H.Written('abcde', 0, TextEncoding::UTF8));
    end;

    [Test]
    procedure Utf16_LengthInside()
    begin
        H.Equal('12:610062006300640065000000', H.Written('abcde', 2, TextEncoding::UTF16));
    end;

    [Test]
    procedure Utf8_NonAscii()
    begin
        H.Equal('8:61C3A9E282AC6200', H.Written('aé€b', 2, TextEncoding::UTF8));
    end;

    [Test]
    procedure Utf8_Pair_LengthBetweenHalves()
    begin
        H.Equal('7:61F09F98806200', H.Written(H.Pair(), 2, TextEncoding::UTF8));
    end;

    [Test]
    procedure Utf8_ZeroCharacterInside()
    var
        Builder: TextBuilder;
    begin
        Builder.Append('ab');
        Builder.Length(4);
        Builder.Append('cd');
        H.Equal('7:61620000636400', H.Written(Builder.ToText(), 3, TextEncoding::UTF8));
    end;

    [Test]
    procedure Utf8_Variant()
    var
        Row: Record "NWL Row" temporary;
        Out: OutStream;
        V: Variant;
    begin
        V := 'abcde';
        Row.Data.CreateOutStream(Out, TextEncoding::UTF8);
        Out.Write(V, 2);
        H.Equal('616263646500', H.Hex(Row));
    end;

    [Test]
    procedure Utf8_TextField()
    var
        Row: Record "NWL Row" temporary;
        Out: OutStream;
    begin
        Row.Txt := 'abcde';
        Row.Data.CreateOutStream(Out, TextEncoding::UTF8);
        Out.Write(Row.Txt, 2);
        H.Equal('616263646500', H.Hex(Row));
    end;

    [Test]
    procedure Utf8_SeveralWrites()
    var
        Row: Record "NWL Row" temporary;
        Out: OutStream;
    begin
        Row.Data.CreateOutStream(Out, TextEncoding::UTF8);
        Out.Write('abc', 2);
        Out.Write('de');
        Out.WriteText('fg');
        Out.Write('hij', 1);
        H.Equal('61626300646500666768696A00', H.Hex(Row));
    end;

    [Test]
    procedure Utf8_InTryFunction_ResultUnused()
    var
        Row: Record "NWL Row" temporary;
        Out: OutStream;
    begin
        Row.Data.CreateOutStream(Out, TextEncoding::UTF8);
        TryWrite(Out);
        H.Equal('616263646500', H.Hex(Row));
    end;

    [TryFunction]
    local procedure TryWrite(var Out: OutStream)
    begin
        Out.Write('abcde', 2);
    end;
}

codeunit 78693 "NWL Code Pages"
{
    Subtype = Test;

    var
        H: Codeunit "NWL Helper";

    [Test]
    procedure Windows_Pair_LengthBetweenHalves()
    begin
        H.Equal('3:613F00', H.Written(H.Pair(), 2, TextEncoding::Windows));
    end;

    [Test]
    procedure MsDos_Pair_LengthAfterPair()
    begin
        H.Equal('4:613F3F00', H.Written(H.Pair(), 3, TextEncoding::MSDos));
    end;

    [Test]
    procedure Default_Pair_LengthBetweenHalves()
    var
        Row: Record "NWL Row" temporary;
        Out: OutStream;
    begin
        Row.Data.CreateOutStream(Out);
        Out.Write(H.Pair(), 2);
        H.Equal('613F00', H.Hex(Row));
    end;
}

codeunit 78694 "NWL As Before"
{
    Subtype = Test;

    var
        H: Codeunit "NWL Helper";

    [Test]
    procedure Windows_LengthInside()
    begin
        H.Equal('3:616200', H.Written('abcde', 2, TextEncoding::Windows));
    end;

    [Test]
    procedure MsDos_LengthZero()
    begin
        H.Equal('1:00', H.Written('abcde', 0, TextEncoding::MSDos));
    end;

    [Test]
    procedure Windows_Pair_LengthBeforePair()
    begin
        H.Equal('2:6100', H.Written(H.Pair(), 1, TextEncoding::Windows));
    end;

    [Test]
    procedure Windows_Pair_LengthOfText()
    begin
        H.Equal('5:613F3F6200', H.Written(H.Pair(), 4, TextEncoding::Windows));
    end;

    [Test]
    procedure Utf8_LengthOfText()
    begin
        H.Equal('6:616263646500', H.Written('abcde', 5, TextEncoding::UTF8));
    end;

    [Test]
    procedure Utf8_NegativeLength()
    begin
        H.Equal('6:616263646500', H.Written('abcde', -1, TextEncoding::UTF8));
    end;

    [Test]
    procedure Utf8_EmptyText()
    begin
        H.Equal('1:00', H.Written('', 0, TextEncoding::UTF8));
    end;

    [Test]
    procedure Code_Utf8_And_Windows()
    var
        Row: Record "NWL Row" temporary;
        Out: OutStream;
        C: Code[10];
    begin
        C := 'ABCDE';
        Row.Data.CreateOutStream(Out, TextEncoding::UTF8);
        Out.Write(C, 2);
        H.Equal('414243444500', H.Hex(Row));
        Clear(Row);
        Row.Data.CreateOutStream(Out, TextEncoding::Windows);
        Out.Write(C, 2);
        H.Equal('414243444500', H.Hex(Row));
    end;

    [Test]
    procedure WriteText_Utf8_And_Windows()
    var
        Row: Record "NWL Row" temporary;
        Out: OutStream;
    begin
        Row.Data.CreateOutStream(Out, TextEncoding::UTF8);
        Out.WriteText('abcde', 2);
        H.Equal('6162636465', H.Hex(Row));
        Clear(Row);
        Row.Data.CreateOutStream(Out, TextEncoding::Windows);
        Out.WriteText('abcde', 2);
        H.Equal('6162', H.Hex(Row));
    end;

    [Test]
    procedure Integer_Utf8()
    var
        Row: Record "NWL Row" temporary;
        Out: OutStream;
        I: Integer;
    begin
        I := 258;
        Row.Data.CreateOutStream(Out, TextEncoding::UTF8);
        Out.Write(I, 4);
        H.Equal('02010000', H.Hex(Row));
    end;

    [Test]
    procedure FileStream_Utf8_KeepsTheCut()
    // Not measured: the value is the one main gives.
    var
        F: File;
        Out: OutStream;
        Name: Text;
    begin
        Name := 'nwl-write-length.txt';
        F.Create(Name, TextEncoding::UTF8);
        F.CreateOutStream(Out);
        Out.Write('abcde', 2);
        H.Equal('3', Format(F.Len()));
        F.Close();
        Erase(Name);
    end;
}

codeunit 78695 "NWL Lone Half"
{
    Subtype = Test;

    var
        H: Codeunit "NWL Helper";

    [Test]
    procedure Utf8_LoneHalf_StaysRefused()
    var
        V: Text;
    begin
        V := 'abc';
        V[2] := 55357;
        H.Equal('6:61EFBFBD6300', H.Written(V, 2, TextEncoding::UTF8));
    end;
}

codeunit 78696 "NWL Accent"
{
    Subtype = Test;

    var
        H: Codeunit "NWL Helper";

    [Test]
    procedure Windows_Accent_StaysRefused()
    var
        V: Text;
    begin
        V := 'abc';
        V[2] := 769;
        H.Equal('3:61B400', H.Written(V, 2, TextEncoding::Windows));
    end;
}

// A Char keeps the answer main gives, which is not BC's: both tests hold BC's value and fail on both sides alike.
codeunit 78697 "NWL Char"
{
    Subtype = Test;

    var
        H: Codeunit "NWL Helper";

    [Test]
    procedure Utf8_Char_KeepsMainsAnswer()
    begin
        H.Equal('E900', WriteChar(1));
    end;

    [Test]
    procedure Utf8_Char_LengthZero_KeepsMainsAnswer()
    begin
        asserterror WriteChar(0);
        H.Equal('InvalidStreamLength', GetLastErrorCode());
    end;

    local procedure WriteChar(Length: Integer): Text
    var
        Row: Record "NWL Row" temporary;
        Out: OutStream;
        C: Char;
    begin
        C := 233;
        Row.Data.CreateOutStream(Out, TextEncoding::UTF8);
        Out.Write(C, Length);
        exit(H.Hex(Row));
    end;
}
