// Evaluate of a short US date with a text after it into a Date or DateTime variable (al-builtins `evaluate/short_us_date.rs`).

codeunit 50102 "NBR Date Helper"
{
    procedure IsEqual(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected [%1], got [%2]', Expected, Actual);
    end;
}

codeunit 50103 "NBR Date Pinned"
{
    Subtype = Test;

    var
        H: Codeunit "NBR Date Helper";

    [Test]
    procedure Date_Used_Noon()
    var
        D: Date;
    begin
        if not Evaluate(D, '01/04/25 noon') then
            Error('not evaluated');
        H.IsEqual('2025-01-04', Format(D, 0, 9));
    end;

    [Test]
    procedure Date_Used_OneDigit()
    var
        D: Date;
    begin
        if not Evaluate(D, '1/4/25 1:20 AM') then
            Error('not evaluated');
        H.IsEqual('2025-01-04', Format(D, 0, 9));
    end;

    [Test]
    procedure Date_Used_FourDigitYear()
    var
        D: Date;
    begin
        if not Evaluate(D, '01/04/2025 12:00 PM') then
            Error('not evaluated');
        H.IsEqual('2025-01-04', Format(D, 0, 9));
    end;

    [Test]
    procedure Date_Statement_Pm1200()
    var
        D: Date;
    begin
        Evaluate(D, '01/04/25 12:00 PM');
        H.IsEqual('2025-01-04', Format(D, 0, 9));
    end;

    [Test]
    procedure Date_Rejected_Day30()
    var
        D: Date;
    begin
        ClearLastError();
        if Evaluate(D, '02/30/25') then
            Error('evaluated');
        H.IsEqual('Evaluate', GetLastErrorCode());
    end;

    [Test]
    procedure Date_Rejected_Month13_WithTime()
    var
        D: Date;
    begin
        ClearLastError();
        if Evaluate(D, '13/04/25 12:00 PM') then
            Error('evaluated');
        H.IsEqual('Evaluate', GetLastErrorCode());
    end;

    [Test]
    procedure DateTime_Used_T1200()
    var
        DT: DateTime;
    begin
        if not Evaluate(DT, '01/04/25T12:00') then
            Error('not evaluated');
        H.IsEqual('2025-01-04', Format(DT2Date(DT), 0, 9));
    end;

    [Test]
    procedure DateTime_Rejected_Pm1300()
    var
        DT: DateTime;
    begin
        ClearLastError();
        if Evaluate(DT, '01/04/25 13:00 PM') then
            Error('evaluated');
        H.IsEqual('DateInvalid', GetLastErrorCode());
    end;

    [Test]
    procedure DateTime_Rejected_Month00()
    var
        DT: DateTime;
    begin
        ClearLastError();
        if Evaluate(DT, '00/01/25') then
            Error('evaluated');
        H.IsEqual('Evaluate', GetLastErrorCode());
    end;
}

codeunit 50104 "NBR Date Open"
{
    Subtype = Test;

    var
        H: Codeunit "NBR Date Helper";

    [Test]
    procedure Date_Used_OneDigit_Pm1200()
    var
        D: Date;
    begin
        if not Evaluate(D, '1/4/25 12:00 PM') then
            Error('not evaluated');
        H.IsEqual('2025-01-04', Format(D, 0, 9));
    end;

    [Test]
    procedure Date_Statement_Am0120()
    var
        D: Date;
    begin
        Evaluate(D, '01/04/25 1:20 AM');
        H.IsEqual('2025-01-04', Format(D, 0, 9));
    end;

    [Test]
    procedure Date_Statement_OneDigit()
    var
        D: Date;
    begin
        Evaluate(D, '1/4/25 1:20 AM');
        H.IsEqual('2025-01-04', Format(D, 0, 9));
    end;

    [Test]
    procedure Date_Rejected_Day30_WithTime()
    var
        D: Date;
    begin
        ClearLastError();
        if Evaluate(D, '02/30/25 12:00 PM') then
            Error('evaluated');
        H.IsEqual('Evaluate', GetLastErrorCode());
    end;

    [Test]
    procedure DateTime_Rejected_Month00_WithTime()
    var
        DT: DateTime;
    begin
        ClearLastError();
        if Evaluate(DT, '00/01/25 12:00 PM') then
            Error('evaluated');
        H.IsEqual('Evaluate', GetLastErrorCode());
    end;

    [Test]
    procedure DateTime_Statement_T1200()
    var
        DT: DateTime;
    begin
        Evaluate(DT, '01/04/25T12:00');
        H.IsEqual('2025-01-04', Format(DT2Date(DT), 0, 9));
    end;

    [Test]
    procedure DateTime_Statement_Pm1300()
    var
        DT: DateTime;
    begin
        asserterror Evaluate(DT, '01/04/25 13:00 PM');
        H.IsEqual('DateInvalid', GetLastErrorCode());
    end;

    [Test]
    procedure Date_Rejected_TextRead()
    var
        D: Date;
    begin
        if Evaluate(D, '02/30/25') then;
        H.IsEqual('The format of the Date', CopyStr(GetLastErrorText(), 1, 22));
    end;

    [Test]
    procedure Date_Used_Day32_Text()
    var
        D: Date;
    begin
        ClearLastError();
        if Evaluate(D, '01/32/25') then
            Error('evaluated');
        H.IsEqual('Evaluate', GetLastErrorCode());
        H.IsEqual('The format of the Date ''01/32/25''', CopyStr(GetLastErrorText(), 1, 33));
    end;

    [Test]
    procedure Date_Used_Month13_Noon()
    var
        D: Date;
    begin
        ClearLastError();
        if Evaluate(D, '13/04/25 noon') then
            Error('evaluated');
        H.IsEqual('Evaluate', GetLastErrorCode());
        H.IsEqual('The format of the Date ''13/04/25 noon''', CopyStr(GetLastErrorText(), 1, 38));
    end;

    [Test]
    procedure DateTime_Used_Month13_Noon()
    var
        DT: DateTime;
    begin
        ClearLastError();
        if Evaluate(DT, '13/04/25 noon') then
            Error('evaluated');
        H.IsEqual('Evaluate', GetLastErrorCode());
        H.IsEqual('The format of the Date ''13/04/25''', CopyStr(GetLastErrorText(), 1, 33));
    end;

    [Test]
    procedure DateTime_Used_H2500_Text()
    var
        DT: DateTime;
    begin
        ClearLastError();
        if Evaluate(DT, '01/04/25 25:00') then
            Error('evaluated');
        H.IsEqual('Evaluate', GetLastErrorCode());
        H.IsEqual('The value " 25:00" can''t be evaluated into type Time.', CopyStr(GetLastErrorText(), 1, 53));
    end;

    [Test]
    procedure DateTime_Used_OneDigit_Pm1300()
    var
        DT: DateTime;
    begin
        ClearLastError();
        if Evaluate(DT, '1/4/25 13:00 PM') then
            Error('evaluated');
        H.IsEqual('DateInvalid', GetLastErrorCode());
        H.IsEqual('The date is not valid.', CopyStr(GetLastErrorText(), 1, 22));
    end;

    [Test]
    procedure Date_Used_OneDigit_Noon()
    var
        D: Date;
    begin
        if not Evaluate(D, '1/4/25 noon') then
            Error('not evaluated');
        H.IsEqual('2025-01-04', Format(D, 0, 9));
    end;

    [Test]
    procedure Date_Used_OtherMinute()
    var
        D: Date;
    begin
        if not Evaluate(D, '01/04/25 11:59 PM') then
            Error('not evaluated');
        H.IsEqual('2025-01-04', Format(D, 0, 9));
    end;

    [Test]
    procedure Date_Used_FourDigitYear_Month13()
    var
        D: Date;
    begin
        if Evaluate(D, '13/04/2025 noon') then
            Error('evaluated');
    end;

    [Test]
    procedure DateTime_Used_Noon_NoLastError()
    var
        DT: DateTime;
    begin
        ClearLastError();
        if Evaluate(DT, '01/04/25 noon') then
            Error('evaluated');
        H.IsEqual('', GetLastErrorText());
    end;

    [Test]
    procedure Date_Used_Am0120()
    var
        D: Date;
    begin
        if not Evaluate(D, '01/04/25 1:20 AM') then
            Error('not evaluated');
        H.IsEqual('2025-01-04', Format(D, 0, 9));
    end;

    [Test]
    procedure Date_Used_Month13_Noon_Code()
    var
        D: Date;
    begin
        ClearLastError();
        if Evaluate(D, '13/04/25 noon') then
            Error('evaluated');
        H.IsEqual('Evaluate', GetLastErrorCode());
    end;

    [Test]
    procedure DateTime_Used_Month13_T1200_Code()
    var
        DT: DateTime;
    begin
        ClearLastError();
        if Evaluate(DT, '13/04/25T12:00') then
            Error('evaluated');
        H.IsEqual('Evaluate', GetLastErrorCode());
    end;

    [Test]
    procedure Date_Statement_Month13_Noon()
    var
        D: Date;
    begin
        asserterror Evaluate(D, '13/04/25 noon');
        H.IsEqual('Evaluate', GetLastErrorCode());
    end;

    [Test]
    procedure DateTime_Statement_Month13_Noon()
    var
        DT: DateTime;
    begin
        asserterror Evaluate(DT, '13/04/25 noon');
        H.IsEqual('Evaluate', GetLastErrorCode());
    end;

    [Test]
    procedure DateTime_Used_OneDigit_H2500_Code()
    var
        DT: DateTime;
    begin
        ClearLastError();
        if Evaluate(DT, '1/4/25 25:00') then
            Error('evaluated');
        H.IsEqual('Evaluate', GetLastErrorCode());
    end;

    [Test]
    procedure Date_Used_Year1700()
    var
        D: Date;
    begin
        if Evaluate(D, '01/04/1700 noon') then
            H.IsEqual('1700-01-04', Format(D, 0, 9));
    end;

    [Test]
    procedure Date_Used_Year1899_Noon()
    var
        D: Date;
    begin
        if not Evaluate(D, '01/04/1899 noon') then
            Error('not evaluated');
        H.IsEqual('1899-01-04', Format(D, 0, 9));
    end;

    [Test]
    procedure DateTime_Used_Year2100_T1200()
    var
        D: DateTime;
    begin
        if not Evaluate(D, '01/04/2100T12:00') then
            Error('not evaluated');
        H.IsEqual('2100-01-04', Format(DT2Date(D), 0, 9));
    end;

    [Test]
    procedure Date_Used_Year1898_Noon()
    var
        D: Date;
    begin
        if not Evaluate(D, '01/04/1898 noon') then
            Error('not evaluated');
        H.IsEqual('1898-01-04', Format(D, 0, 9));
    end;

    [Test]
    procedure DateTime_Used_Year2101_T1200()
    var
        D: DateTime;
    begin
        if not Evaluate(D, '01/04/2101T12:00') then
            Error('not evaluated');
        H.IsEqual('2101-01-04', Format(DT2Date(D), 0, 9));
    end;

    [Test]
    procedure Date_Used_Day99_Noon()
    var
        D: Date;
    begin
        ClearLastError();
        if Evaluate(D, '01/99/25 noon') then
            Error('evaluated');
        H.IsEqual('Evaluate', GetLastErrorCode());
    end;

    [Test]
    procedure DateTime_Used_Month99_T1200()
    var
        D: DateTime;
    begin
        ClearLastError();
        if Evaluate(D, '99/04/25T12:00') then
            Error('evaluated');
        H.IsEqual('Evaluate', GetLastErrorCode());
    end;

    [Test]
    procedure DateTime_Used_Month13Day32_H2500_Code()
    var
        D: DateTime;
    begin
        ClearLastError();
        if Evaluate(D, '13/32/25 25:00') then
            Error('evaluated');
        H.IsEqual('Evaluate', GetLastErrorCode());
    end;

    [Test]
    procedure DateTime_Used_Day00_Pm1300_Code()
    var
        D: DateTime;
    begin
        ClearLastError();
        if Evaluate(D, '01/00/25 13:00 PM') then
            Error('evaluated');
        H.IsEqual('Evaluate', GetLastErrorCode());
    end;

    [Test]
    procedure Date_Used_Month13_Noon_Number1()
    var
        D: Date;
    begin
        ClearLastError();
        if Evaluate(D, '13/04/25 noon', 1) then
            Error('evaluated');
        H.IsEqual('Evaluate', GetLastErrorCode());
    end;

    [Test]
    procedure DateTime_Used_Year2100_T1200_Number2()
    var
        D: DateTime;
    begin
        if not Evaluate(D, '01/04/2100T12:00', 2) then
            Error('not evaluated');
        H.IsEqual('2100-01-04', Format(DT2Date(D), 0, 9));
    end;

    [Test]
    procedure Date_Used_Month13_Number1_Code()
    var
        D: Date;
    begin
        ClearLastError();
        if Evaluate(D, '13/04/25', 1) then
            Error('evaluated');
        H.IsEqual('Evaluate', GetLastErrorCode());
    end;
}

codeunit 50107 "NBR Date Rejected"
{
    Subtype = Test;

    [Test]
    procedure Date_Used_Day32()
    var
        D: Date;
    begin
        if Evaluate(D, '01/32/25') then
            Error('evaluated');
    end;

    [Test]
    procedure Date_Used_Day00()
    var
        D: Date;
    begin
        if Evaluate(D, '01/00/25') then
            Error('evaluated');
    end;

    [Test]
    procedure Date_Used_Month13_H2500()
    var
        D: Date;
    begin
        if Evaluate(D, '13/04/25 25:00') then
            Error('evaluated');
    end;

    [Test]
    procedure DateTime_Used_Day32()
    var
        D: DateTime;
    begin
        if Evaluate(D, '01/32/25') then
            Error('evaluated');
    end;

    [Test]
    procedure DateTime_Used_Month13_Noon()
    var
        D: DateTime;
    begin
        if Evaluate(D, '13/04/25 noon') then
            Error('evaluated');
    end;

    [Test]
    procedure DateTime_Used_Day32_Pm1200()
    var
        D: DateTime;
    begin
        if Evaluate(D, '01/32/25 12:00 PM') then
            Error('evaluated');
    end;

    [Test]
    procedure DateTime_Used_OneDigit_H2500()
    var
        D: DateTime;
    begin
        if Evaluate(D, '1/4/25 25:00') then
            Error('evaluated');
    end;

    [Test]
    procedure DateTime_Used_OneDigit_Pm1300()
    var
        D: DateTime;
    begin
        if Evaluate(D, '1/4/25 13:00 PM') then
            Error('evaluated');
    end;

    [Test]
    procedure DateTime_Used_FourDigitYear_H2500()
    var
        D: DateTime;
    begin
        if Evaluate(D, '01/04/2025 25:00') then
            Error('evaluated');
    end;

    [Test]
    procedure Date_Statement_Month13_H2500()
    var
        D: Date;
    begin
        asserterror Evaluate(D, '13/04/25 25:00');
        if StrPos(GetLastErrorText(), 'The format of the Date ') <> 1 then
            Error('got [%1]', GetLastErrorText());
    end;

    [Test]
    procedure DateTime_Statement_Month13_Noon()
    var
        D: DateTime;
    begin
        asserterror Evaluate(D, '13/04/25 noon');
        if StrPos(GetLastErrorText(), 'The value "') <> 1 then
            Error('got [%1]', GetLastErrorText());
    end;

    [Test]
    procedure DateTime_Statement_OneDigit_H2500()
    var
        D: DateTime;
    begin
        asserterror Evaluate(D, '1/4/25 25:00');
        if StrPos(GetLastErrorText(), 'The value "') <> 1 then
            Error('got [%1]', GetLastErrorText());
    end;

    [Test]
    procedure DateTime_Statement_FourDigitYear_H2500()
    var
        D: DateTime;
    begin
        asserterror Evaluate(D, '01/04/2025 25:00');
        if StrPos(GetLastErrorText(), 'The value "') <> 1 then
            Error('got [%1]', GetLastErrorText());
    end;

    [Test]
    procedure DateTime_Used_Day32_H2500()
    var
        D: DateTime;
    begin
        if Evaluate(D, '01/32/25 25:00') then
            Error('evaluated');
    end;

    [Test]
    procedure DateTime_Statement_Day32_H2500()
    var
        D: DateTime;
    begin
        asserterror Evaluate(D, '01/32/25 25:00');
        if StrPos(GetLastErrorText(), 'The value "') <> 1 then
            Error('got [%1]', GetLastErrorText());
    end;

    [Test]
    procedure DateTime_Used_Day00_Pm1300()
    var
        D: DateTime;
    begin
        if Evaluate(D, '01/00/25 13:00 PM') then
            Error('evaluated');
    end;

    [Test]
    procedure DateTime_Used_Month13_Pm1300()
    var
        D: DateTime;
    begin
        if Evaluate(D, '13/04/25 13:00 PM') then
            Error('evaluated');
    end;

    [Test]
    procedure Date_Used_Month13_H2500_Number1()
    var
        D: Date;
    begin
        if Evaluate(D, '13/04/25 25:00', 1) then
            Error('evaluated');
    end;

    [Test]
    procedure DateTime_Statement_Day32_Pm1300()
    var
        D: DateTime;
    begin
        asserterror Evaluate(D, '01/32/25 13:00 PM');
        if StrPos(GetLastErrorText(), 'The value "') <> 1 then
            Error('got [%1]', GetLastErrorText());
    end;
}
