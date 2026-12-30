// Every expected value is main's answer: the kept length of a text may change none of them (al-runner issue 12082).
codeunit 77340 "Text Length Neighbors"
{
    Subtype = Test;

    var
        R: Text;

    [Test]
    procedure BuilderAppendHalves()
    var
        B: TextBuilder;
        Hi: Text;
        Lo: Text;
        I: Integer;
    begin
        Halves(Hi, Lo);
        R := '';
        for I := 1 to 15 do
            B.Append('ä');
        Note(B);
        B.Append(Hi);
        Note(B);
        B.Append(Lo);
        Note(B);
        B.Append(Lo);
        Note(B);
        B.Append(Hi);
        Note(B);
        B.AppendLine(Lo);
        Note(B);
        Check('15/true 16/true 17/true 18/true 19/true 22/true ');
    end;

    [Test]
    procedure BuilderRewritesWithHalves()
    var
        B: TextBuilder;
        Hi: Text;
        Lo: Text;
    begin
        Halves(Hi, Lo);
        R := '';
        B.Append('ääääääää');
        B.Append(Hi);
        Note(B);
        B.Insert(1, Lo);
        Note(B);
        B.Replace('ä', '😀');
        Note(B);
        B.Append('ä');
        Note(B);
        B.Append(Lo);
        Note(B);
        B.Append('€');
        Note(B);
        B.Clear();
        B.Append(Hi);
        Note(B);
        Check('9/true 10/true 18/true 19/true 20/true 21/true 1/true ');
    end;

    [Test]
    procedure BuilderLengthAfterToTextAndCopy()
    var
        B: TextBuilder;
        C: TextBuilder;
        T: Text;
    begin
        R := '';
        B.Append('äöü');
        Note(B);
        T := B.ToText();
        C := B;
        B.Append('€€');
        Note(B);
        Note(C);
        R += Format(StrLen(T), 0, 9) + ' ';
        T += 'ß';
        R += Format(StrLen(T), 0, 9) + ' ';
        R += Format(StrLen(B.ToText()), 0, 9) + ' ';
        B.Remove(2, 2);
        Note(B);
        B.Capacity(40);
        R += Format(B.Capacity(), 0, 9) + ' ';
        Check('3/true 5/true 5/true 3 4 5 3/true 40 ');
    end;

    [Test]
    procedure TextAppendAndLengthWithHalves()
    var
        T: Text;
        Hi: Text;
        Lo: Text;
        Bounded: Text[8];
        I: Integer;
    begin
        Halves(Hi, Lo);
        R := '';
        T := 'ää';
        R += Format(StrLen(T), 0, 9) + ' ';
        for I := 1 to 3 do
            T += 'ä';
        R += Format(StrLen(T), 0, 9) + ' ';
        T += Hi;
        R += Format(StrLen(T), 0, 9) + ' ';
        T += Lo;
        R += Format(StrLen(T), 0, 9) + ' ';
        T += 'é';
        R += Format(StrLen(T), 0, 9) + ' ';
        T[1] := 'a';
        R += Format(StrLen(T), 0, 9) + ' ';
        Bounded := 'ä';
        Bounded += 'ää';
        R += Format(StrLen(Bounded), 0, 9) + '/' + Format(MaxStrLen(Bounded), 0, 9) + ' ';
        Check('2 5 6 7 8 8 3/8 ');
    end;

    local procedure Halves(var Hi: Text; var Lo: Text)
    var
        Pair: Text;
    begin
        Pair := '😀';
        Hi := CopyStr(Pair, 1, 1);
        Lo := CopyStr(Pair, 2, 1);
    end;

    local procedure Note(var B: TextBuilder)
    begin
        R += Format(B.Length(), 0, 9) + '/' + Format(B.MaxCapacity() > 0, 0, 9) + ' ';
    end;

    local procedure Check(Expected: Text)
    begin
        if R <> Expected then
            Error('%1', R);
    end;
}
