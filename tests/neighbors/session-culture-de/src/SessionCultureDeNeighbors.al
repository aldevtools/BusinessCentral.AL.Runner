// The measured de-DE cells of ADR-012 amendment 2026-12-08, run with `flags.txt` (`--culture de-DE`).
codeunit 50510 "NSCD Neighbors"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    [Test]
    procedure Format_Decimal_De()
    begin
        Check(Format(1234.5), '1.234,5');
        Check(Format(-0.5), '-0,5');
        Check(Format(1234.5678, 0, 2), '1234.5678');
        Check(Format(1234.5, 0, 9), '1234.5');
        Check(Format(1.5, 8), '     1,5');
    end;

    [Test]
    procedure Format_Date_De()
    begin
        Check(Format(20240305D), '05.03.24');
        Check(Format(20240305D, 0, 2), '050324D');
        Check(Format(20240305D, 0, 4), '5. März 2024');
        Check(Format(20240305D, 0, 9), '2024-03-05');
        Check(Format(20240305D, 10), '  05.03.24');
    end;

    [Test]
    procedure Format_Time_DateTime_Boolean_De()
    var
        T: Time;
        DT: DateTime;
    begin
        T := 090507T;
        Check(Format(T), '09:05:07');
        Check(Format(T, 0, 2), '090507T');
        DT := CreateDateTime(20240305D, T);
        Check(Format(DT), '05.03.24 09:05');
        Check(Format(true), 'Ja');
        Check(Format(false), 'Nein');
    end;

    [Test]
    procedure Evaluate_Decimal_De()
    var
        D: Decimal;
    begin
        if not Evaluate(D, '-0,5') then
            Error('Evaluate returned false');
        Check(Format(D), '-0,5');
        if not Evaluate(D, '1.234,5') then
            Error('Evaluate returned false');
        Check(Format(D), '1.234,5');
    end;

    [Test]
    procedure Format_DateFormula_MeasuredCell()
    var
        F: DateFormula;
    begin
        Evaluate(F, '<14D>');
        Check(Format(F), '14T');
    end;

    [Test]
    procedure StrSubstNo_Text_AndHashWidth()
    begin
        Check(StrSubstNo('%1.%2', 'NS', 'Nop'), 'NS.Nop');
        Check(StrSubstNo('##1##', 'ABCDEF'), '*****');
    end;

    [Test]
    procedure Option_Caption_SessionStart()
    var
        O: Option "Red","Green";
    begin
        O := O::Red;
        Check(Format(O), 'Red');
    end;

    [Test]
    procedure Evaluate_Invalid_ErrorText()
    var
        D: Date;
    begin
        if Evaluate(D, '00.00.0000') then
            Error('Evaluate returned true');
        if StrPos(GetLastErrorText(), '00.00.0000') = 0 then
            Error('the error text does not name the value: %1', GetLastErrorText());
    end;

    [Test]
    procedure Evaluate_Date_TwoDigitYear_De()
    var
        D: Date;
    begin
        if not Evaluate(D, '01.10.22') then
            Error('Evaluate returned false');
        Check(Format(D), '01.10.22');
        if not Evaluate(D, '01.10.50') then
            Error('Evaluate returned false');
        Check(Format(D), '01.10.50');
        if Evaluate(D, '31.02.22') then
            Error('Evaluate returned true for an invalid date');
    end;

    [Test]
    procedure Format_Unassigned_Time_DateTime()
    var
        T: Time;
        DT: DateTime;
    begin
        Check(Format(T, 0, 0), '');
        Check(Format(T, 0, 2), '');
        Check(Format(T, 0, 9), '');
        Check(Format(T, 5, 0), '     ');
        Check(Format(DT, 0, 0), '');
        Check(Format(DT, 0, 2), '');
        Check(Format(DT, 0, 9), '');
    end;
}

// An Integer placeholder is the measured en-US text (2026-12-12), with percent and hash placeholders.
codeunit 50511 "NSCD Placeholder Integer"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    [Test]
    procedure StrSubstNo_Integer()
    var
        I: Integer;
    begin
        I := 10000;
        Check(StrSubstNo('%1', I), '10000');
        Check(StrSubstNo('##1##', I), '10000');
        Check(StrSubstNo('#1', I), '**');
    end;
}

// A Guid placeholder takes the measured canonical text, and a width the text exceeds gives `*`.
codeunit 50512 "NSCD Placeholder Guid"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    [Test]
    procedure StrSubstNo_Guid()
    var
        G: Guid;
    begin
        G := '11223344-5566-7788-99aa-bbccddeeff00';
        Check(StrSubstNo('%1', G), '{11223344-5566-7788-99AA-BBCCDDEEFF00}');
        Check(StrSubstNo('#1#', G), '***');
    end;
}

// A BigInteger and a Char placeholder are the measured en-US text too (2026-12-12).
codeunit 50516 "NSCD Placeholder Other Kinds"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    [Test]
    procedure StrSubstNo_BigInteger_Char()
    var
        BI: BigInteger;
        C: Char;
    begin
        BI := 10000;
        Check(StrSubstNo('%1', BI), '10000');
        C := 65;
        Check(StrSubstNo('%1', C), 'A');
    end;
}

// `Evaluate` into a Date of `T` (today) is a measured error the head does not serve: refused in a de-DE session.
codeunit 50513 "NSCD Evaluate Today"
{
    Subtype = Test;

    [Test]
    procedure Evaluate_Today_Text()
    var
        D: Date;
    begin
        Evaluate(D, 'T');
    end;
}


// The length is part of a format-string cell (ADR-012 amendment 2026-12-08): the measured `<@5,1@>` cell serves at
// length 0 and at the length of the text it writes.
codeunit 50514 "NSCD Format String Length"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    [Test]
    procedure Format_String_Length_Zero_And_Seven()
    begin
        Check(Format(13.5671, 0, '<@5,1@>'), '00013,6');
        Check(Format(13.5671, 7, '<@5,1@>'), '00013,6');
    end;
}

// Length 10 would write a ten-character text no probe measured; the head refuses it.
codeunit 50515 "NSCD Format String Length 10"
{
    Subtype = Test;

    [Test]
    procedure Format_String_Length_Ten()
    begin
        Format(13.5671, 10, '<@5,1@>');
    end;
}
