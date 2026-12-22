// The session-culture neighbour shapes of ADR-012 amendment 2026-12-08 the reviewer listed, run with `flags.txt`
// (`--culture de-DE`). Each test calls one shape. A served cell asserts its text; a shape the head refuses is reported
// not run with the typed refusal, and gets a codeunit of its own so it marks no other test.
// local object: the table and the Card page whose Decimal and Date controls the test page reads
table 50730 "NSCG Entry"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Integer) { }
        field(2; Amount; Decimal) { }
        field(3; WorkDate; Date) { }
        field(4; TextCode; Code[20]) { }
        field(5; WorkStamp; DateTime) { }
        field(6; Amount2; Decimal) { }
        field(7; Kind; Enum "NSCG Enum") { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

// local object: the Enum whose filter texts and typed values set the Enum filter route.
enum 50762 "NSCG Enum"
{
    Extensible = false;

    value(0; Alpha) { }
    value(1; Beta) { }
}

// local object: the Enum primary key for the SetRecFilter cell.
table 50763 "NSCG Enum Key Entry"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Kind; Enum "NSCG Enum") { }
        field(2; "No."; Integer) { }
    }

    keys
    {
        key(PK; Kind) { Clustered = true; }
    }
}

page 50731 "NSCG Card"
{
    PageType = Card;
    SourceTable = "NSCG Entry";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(NoCtl; Rec."No.") { ApplicationArea = All; }
            field(AmountCtl; Rec.Amount) { ApplicationArea = All; }
            field(WorkDateCtl; Rec.WorkDate) { ApplicationArea = All; }
            field(CodeCtl; Rec.TextCode) { ApplicationArea = All; }
        }
    }
}

// The served cells: SetFilter and GetFilter of a Decimal, a Date and a Code field.
codeunit 50732 "NSCG Served"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    [Test]
    procedure SetFilter_GetFilter_Decimal()
    var
        R: Record "NSCG Entry";
    begin
        R.SetFilter(Amount, '>1,5');
        Check(R.GetFilter(Amount), '>1,5');
    end;

    [Test]
    procedure SetFilter_GetFilter_Date()
    var
        R: Record "NSCG Entry";
    begin
        R.SetFilter(WorkDate, '01.04.2024');
        Check(R.GetFilter(WorkDate), '01.04.24');
    end;

    [Test]
    procedure SetFilter_GetFilter_Code()
    var
        R: Record "NSCG Entry";
    begin
        R.SetFilter(TextCode, 'ABC|DEF');
        Check(R.GetFilter(TextCode), 'ABC|DEF');
    end;

}

// TestPage SetValue of a Decimal control (the open refuses first, with the test page value).
codeunit 50733 "NSCG SetValue Decimal"
{
    Subtype = Test;

    [Test]
    procedure TestPage_SetValue_Decimal()
    var
        TP: TestPage "NSCG Card";
    begin
        TP.OpenEdit();
        TP.AmountCtl.SetValue(12.5);
        TP.Close();
    end;
}

// TestPage Value of a Decimal control (the open refuses first, with the test page value).
codeunit 50734 "NSCG Value Decimal"
{
    Subtype = Test;

    [Test]
    procedure TestPage_Value_Decimal()
    var
        TP: TestPage "NSCG Card";
    begin
        TP.OpenEdit();
        TP.AmountCtl.SetValue(12.5);
        TP.AmountCtl.Value();
        TP.Close();
    end;
}

// TestPage SetValue of a Date control (the open refuses first, with the test page value).
codeunit 50735 "NSCG SetValue Date"
{
    Subtype = Test;

    [Test]
    procedure TestPage_SetValue_Date()
    var
        TP: TestPage "NSCG Card";
    begin
        TP.OpenEdit();
        TP.WorkDateCtl.SetValue(20240401D);
        TP.Close();
    end;
}

// TestPage Value of a Date control (the open refuses first, with the test page value).
codeunit 50736 "NSCG Value Date"
{
    Subtype = Test;

    [Test]
    procedure TestPage_Value_Date()
    var
        TP: TestPage "NSCG Card";
    begin
        TP.OpenEdit();
        TP.WorkDateCtl.SetValue(20240401D);
        TP.WorkDateCtl.Value();
        TP.Close();
    end;
}

// Format of a Duration.
codeunit 50737 "NSCG Format Duration"
{
    Subtype = Test;

    [Test]
    procedure Format_Duration()
    var
        D: Duration;
    begin
        D := 93794005;
        Format(D);
    end;
}

// Format of an Integer in standard format 3: the format number does not exist for the type, and the head refuses its
// error text, which no probe pins.
codeunit 50738 "NSCG Integer Format 3"
{
    Subtype = Test;

    [Test]
    procedure Format_Integer_Standard_3()
    var
        I: Integer;
    begin
        I := 1234;
        Format(I, 0, 3);
    end;
}

// Format of an Integer in standard format 4: the format number does not exist for the type, and the head refuses its
// error text, which no probe pins.
codeunit 50739 "NSCG Integer Format 4"
{
    Subtype = Test;

    [Test]
    procedure Format_Integer_Standard_4()
    var
        I: Integer;
    begin
        I := 1234;
        Format(I, 0, 4);
    end;
}

// Format of an Integer in standard format 1: no probe measured it under a culture; the head refuses with the typed
// refusal.
codeunit 50741 "NSCG Integer Format 1"
{
    Subtype = Test;

    [Test]
    procedure Format_Integer_Standard_1()
    var
        I: Integer;
    begin
        I := 1234;
        Format(I, 0, 1);
    end;
}

// Format of an Integer in standard format 2: no probe measured it under a culture; the head refuses with the typed
// refusal.
codeunit 50742 "NSCG Integer Format 2"
{
    Subtype = Test;

    [Test]
    procedure Format_Integer_Standard_2()
    var
        I: Integer;
    begin
        I := 1234;
        Format(I, 0, 2);
    end;
}

// Evaluate into a Duration.
codeunit 50740 "NSCG Evaluate Duration"
{
    Subtype = Test;

    [Test]
    procedure Evaluate_Duration()
    var
        D: Duration;
    begin
        if not Evaluate(D, '1 day') then
            Error('Evaluate returned false');
    end;
}

// The de-DE DateTime filter forms the head rejects or serves: a real day is served, a day the month does not have is the
// date-format error, and a clock part with a sign is refused.
codeunit 50752 "NSCG DateTime Served"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    [Test]
    procedure SetFilter_GetFilter_28Feb()
    var
        R: Record "NSCG Entry";
    begin
        R.SetFilter(WorkStamp, '28.02.2026');
        Check(R.GetFilter(WorkStamp), '28.02.26 00:00..28.02.26 23:59:59');
    end;

    [Test]
    procedure SetFilter_GetFilter_LeapDay()
    var
        R: Record "NSCG Entry";
    begin
        R.SetFilter(WorkStamp, '29.02.2024');
        Check(R.GetFilter(WorkStamp), '29.02.24 00:00..29.02.24 23:59:59');
    end;

    [Test]
    procedure SetFilter_GetFilter_Clock()
    var
        R: Record "NSCG Entry";
    begin
        R.SetFilter(WorkStamp, '01.04.2026 12:00');
        Check(R.GetFilter(WorkStamp), '01.04.26 12:00');
    end;
}

codeunit 50753 "NSCG DateTime Invalid Day"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    [Test]
    procedure SetFilter_29Feb_CommonYear_RaisesTheDateError()
    var
        R: Record "NSCG Entry";
    begin
        asserterror R.SetFilter(WorkStamp, '29.02.2026');
        Check(GetLastErrorCode(), 'Filter:CSide');
        if StrPos(GetLastErrorText(), '29.02.2026') = 0 then
            Error('the error text does not name the value: %1', GetLastErrorText());
    end;

    [Test]
    procedure SetFilter_31Feb_RaisesTheDateError_AndKeepsTheOldFilter()
    var
        R: Record "NSCG Entry";
    begin
        R.SetFilter(WorkStamp, '01.04.2026 12:00');
        asserterror R.SetFilter(WorkStamp, '31.02.2026');
        Check(GetLastErrorCode(), 'Filter:CSide');
        if StrPos(GetLastErrorText(), '31.02.2026') = 0 then
            Error('the error text does not name the value: %1', GetLastErrorText());
        Check(R.GetFilter(WorkStamp), '01.04.26 12:00');
    end;

    [Test]
    procedure SetFilter_Date_31Feb_RaisesTheDateError_AndKeepsTheOldFilter()
    var
        R: Record "NSCG Entry";
    begin
        R.SetFilter(WorkDate, '01.04.2026');
        asserterror R.SetFilter(WorkDate, '31.02.2026');
        Check(GetLastErrorCode(), 'Filter:CSide');
        if StrPos(GetLastErrorText(), '31.02.2026') = 0 then
            Error('the error text does not name the value: %1', GetLastErrorText());
        Check(R.GetFilter(WorkDate), '01.04.26');
    end;

    // A text with two dots but no dotted date is a wrong grammar, not an impossible calendar day: the head refuses it
    // instead of raising the date-format error (review round 4).
    [Test]
    procedure SetFilter_NonNumeric_GrammarError()
    var
        R: Record "NSCG Entry";
    begin
        R.SetFilter(WorkStamp, 'aa.bb.cc');
    end;

    // A clock part of one digit is not the measured two-digit width: the head refuses the text (review round 4).
    [Test]
    procedure SetFilter_ShortWidthClock_Refused()
    var
        R: Record "NSCG Entry";
    begin
        R.SetFilter(WorkStamp, '01.04.2026 1:2:3');
    end;
}

// A clock part with a sign is no clock part: the head refuses the text.
codeunit 50754 "NSCG DateTime Signed Clock"
{
    Subtype = Test;

    [Test]
    procedure SetFilter_SignedHour()
    var
        R: Record "NSCG Entry";
    begin
        R.SetFilter(WorkStamp, '01.04.2026 -1:00');
    end;
}

// A DateFormula cell measured in a de-DE session is served there.
codeunit 50755 "NSCG DateFormula Served"
{
    Subtype = Test;

    [Test]
    procedure DateFormula_MeasuredCell()
    var
        F: DateFormula;
    begin
        Evaluate(F, '<14D>');
        if Format(F) <> '14T' then
            Error('got [%1], want [14T]', Format(F));
    end;
}

// A DateFormula text no probe measured refuses, also in a de-DE session.
codeunit 50756 "NSCG DateFormula Unmeasured"
{
    Subtype = Test;

    [Test]
    procedure DateFormula_UnmeasuredCell()
    var
        F: DateFormula;
    begin
        Evaluate(F, '<2D>');
        Format(F);
    end;
}

dotnet
{
    assembly("mscorlib")
    {
        type("System.Text.StringBuilder"; NSCGSb) { }
    }
}

// A sidecar-backed .NET call: no probe measured it under a culture, so a de-DE session refuses it.
codeunit 50757 "NSCG DotNet Call"
{
    Subtype = Test;

    [Test]
    procedure SidecarCall()
    var
        S: DotNet NSCGSb;
    begin
        S := S.StringBuilder();
        S.Append('xy');
        if S.ToString() <> 'xy' then
            Error('StringBuilder gave %1', S.ToString());
    end;
}

// `Format` of a host object is its sidecar `ToString()`: refused in a de-DE session.
codeunit 50758 "NSCG DotNet Format"
{
    Subtype = Test;

    [Test]
    procedure FormatHostObject()
    var
        S: DotNet NSCGSb;
    begin
        S := S.StringBuilder();
        S.Append('xy');
        if Format(S) <> 'xy' then
            Error('Format gave %1', Format(S));
    end;
}


// Evaluate into a Decimal with format number 0, a digits amount: the measured cell is served.
codeunit 50743 "NSCG Eval Decimal Fmt0"
{
    Subtype = Test;

    [Test]
    procedure Evaluate_Decimal_Format0_Digits()
    var
        D: Decimal;
    begin
        D := 0;
        if not Evaluate(D, '125') then
            Error('Evaluate returned false');
        if D <> 125 then
            Error('got %1, want 125', D);
    end;
}

// Evaluate into a Decimal with format number 0, a comma amount: the measured cell is served, the comma is the
// decimal separator.
codeunit 50744 "NSCG Eval Decimal Comma"
{
    Subtype = Test;

    [Test]
    procedure Evaluate_Decimal_Format0_Comma()
    var
        D: Decimal;
    begin
        D := 0;
        if not Evaluate(D, '12,5') then
            Error('Evaluate returned false');
        if D <> 12.5 then
            Error('got %1, want 12.5', D);
    end;
}

// Evaluate into a Decimal with format number 9, a digits amount: no probe measured that cell, so the head refuses
// it (the format check comes before the culture-free digits path).
codeunit 50745 "NSCG Eval Decimal Fmt9"
{
    Subtype = Test;

    [Test]
    procedure Evaluate_Decimal_Format9_Digits()
    var
        D: Decimal;
    begin
        Evaluate(D, '125', 9);
    end;
}

// Evaluate into a Decimal with format number 9, a comma amount: no probe measured that cell, so the head refuses it.
codeunit 50746 "NSCG Eval Decimal Comma9"
{
    Subtype = Test;

    [Test]
    procedure Evaluate_Decimal_Format9_Comma()
    var
        D: Decimal;
    begin
        Evaluate(D, '12,5', 9);
    end;
}

// The measured malformed input `1,5.5`: with the result used it is false and leaves the pinned German Decimal text
// as the last error, and as a statement it raises the same text; the variable stays as it was in both forms.
codeunit 50747 "NSCG Eval Decimal Malformed"
{
    Subtype = Test;

    [TryFunction]
    local procedure TryEval(var D: Decimal; Txt: Text)
    begin
        Evaluate(D, Txt);
    end;

    [Test]
    procedure Evaluate_Decimal_Malformed()
    var
        D: Decimal;
        Ok: Boolean;
    begin
        D := 77;
        Ok := Evaluate(D, '1,5.5');
        if Ok then
            Error('Evaluate returned true');
        if D <> 77 then
            Error('the used form changed the variable to %1', D);
        if GetLastErrorText() <> 'Der Wert „1,5.5“ kann nicht in Typ Decimal ausgewertet werden.' then
            Error('the used form left the last error [%1]', GetLastErrorText());
        D := 77;
        if TryEval(D, '1,5.5') then
            Error('the statement form returned true');
        if D <> 77 then
            Error('the statement form changed the variable to %1', D);
        if GetLastErrorText() <> 'Der Wert „1,5.5“ kann nicht in Typ Decimal ausgewertet werden.' then
            Error('the statement form raised [%1]', GetLastErrorText());
    end;

    // A fractional part with two misplaced separators is outside the measured malformed shape; the head refuses it
    // instead of raising the German text (review round 4).
    [Test]
    procedure Evaluate_Decimal_DoublePoint()
    var
        D: Decimal;
    begin
        Evaluate(D, '1,5..5');
    end;

    // A currency-prefixed mantissa is no numeric mantissa; the head refuses it instead of raising the German text.
    [Test]
    procedure Evaluate_Decimal_DollarComma()
    var
        D: Decimal;
    begin
        Evaluate(D, '$5,0.0');
    end;
}

// Evaluate into a Decimal of the empty text: no probe measured it, so the head refuses the used form.
codeunit 50748 "NSCG Eval Decimal Empty"
{
    Subtype = Test;

    [Test]
    procedure Evaluate_Decimal_Empty_Used()
    var
        D: Decimal;
        Ok: Boolean;
    begin
        Ok := Evaluate(D, '');
        if Ok then
            Error('Evaluate returned true');
    end;
}

// Evaluate into a Decimal of the empty text as a statement: no probe measured it, so the head refuses it too.
codeunit 50749 "NSCG Eval Decimal Empty Stmt"
{
    Subtype = Test;

    [Test]
    procedure Evaluate_Decimal_Empty_Statement()
    var
        D: Decimal;
    begin
        Evaluate(D, '');
    end;
}

// Evaluate into a Decimal of `$5`: no probe measured it, so the head refuses the used form.
codeunit 50750 "NSCG Eval Decimal Dollar"
{
    Subtype = Test;

    [Test]
    procedure Evaluate_Decimal_Dollar_Used()
    var
        D: Decimal;
        Ok: Boolean;
    begin
        Ok := Evaluate(D, '$5');
        if Ok then
            Error('Evaluate returned true');
    end;
}

// Evaluate into a Decimal of `$5` as a statement: no probe measured it, so the head refuses it too.
codeunit 50751 "NSCG Eval Decimal Dollar Stmt"
{
    Subtype = Test;

    [Test]
    procedure Evaluate_Decimal_Dollar_Statement()
    var
        D: Decimal;
    begin
        Evaluate(D, '$5');
    end;
}

// The calendar-boundary DateTime filter cells: only a month 1 to 12, a year 1000 to 9999 and a day 1 to 31 the
// month lacks raises the measured German date-format error; values outside those ranges refuse; a valid leap day
// serves. Each cell sets a prior filter.
codeunit 50760 "NSCG DateTime Calendar Cells"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    local procedure Prior(var R: Record "NSCG Entry")
    begin
        R.SetFilter(WorkStamp, '01.04.2026 12:00');
    end;

    local procedure RaisesDateError(Text: Text)
    var
        R: Record "NSCG Entry";
    begin
        Prior(R);
        asserterror R.SetFilter(WorkStamp, Text);
        Check(GetLastErrorCode(), 'Filter:CSide');
        if StrPos(GetLastErrorText(), Text) = 0 then
            Error('the error text does not name the value: %1', GetLastErrorText());
        Check(R.GetFilter(WorkStamp), '01.04.26 12:00');
    end;

    local procedure Refused(Text: Text)
    var
        R: Record "NSCG Entry";
    begin
        Prior(R);
        R.SetFilter(WorkStamp, Text);
        Error('the shape was served');
    end;

    [Test]
    procedure SetFilter_31Apr_RaisesTheDateError_AndKeepsTheOldFilter()
    begin
        RaisesDateError('31.04.2026 12:00');
    end;

    [Test]
    procedure SetFilter_29Feb_CommonYear_RaisesTheDateError_AndKeepsTheOldFilter()
    begin
        RaisesDateError('29.02.2025 12:00');
    end;

    [Test]
    procedure SetFilter_29Feb_LeapDay_Served()
    var
        R: Record "NSCG Entry";
    begin
        Prior(R);
        R.SetFilter(WorkStamp, '29.02.2024 12:00');
        Check(R.GetFilter(WorkStamp), '29.02.24 12:00');
    end;

    [Test]
    procedure SetFilter_32Jan_Refused()
    begin
        Refused('32.01.2026 12:00');
    end;

    [Test]
    procedure SetFilter_00Jan_Refused()
    begin
        Refused('00.01.2026 12:00');
    end;

    [Test]
    procedure SetFilter_13Month_Refused()
    begin
        Refused('01.13.2026 12:00');
    end;

    [Test]
    procedure SetFilter_00Month_Refused()
    begin
        Refused('01.00.2026 12:00');
    end;

    [Test]
    procedure SetFilter_NonNumeric_GrammarError_WithClock()
    begin
        Refused('aa.bb.cc 12:00');
    end;
}

// The malformed-decimal matrix: `1,5.5` is the measured error; the other shapes and the same texts in a Decimal
// SetFilter are outside the measured shape and refuse. Each used/statement cell has a prior last error and a nonzero
// destination.
codeunit 50761 "NSCG Eval Decimal Matrix"
{
    Subtype = Test;

    local procedure German(Txt: Text): Text
    begin
        exit('Der Wert „' + Txt + '“ kann nicht in Typ Decimal ausgewertet werden.');
    end;

    local procedure Prior(var D: Decimal)
    begin
        D := 77;
        asserterror Error('prior');
    end;

    local procedure UsedRefused(Txt: Text)
    var
        D: Decimal;
        Ok: Boolean;
    begin
        Prior(D);
        Ok := Evaluate(D, Txt);
        Error('the shape was served: %1|%2', Format(Ok), Format(D));
    end;

    local procedure StatementRefused(Txt: Text)
    var
        D: Decimal;
    begin
        Prior(D);
        Evaluate(D, Txt);
        Error('the shape was served');
    end;

    local procedure SetFilterCell(Txt: Text)
    var
        R: Record "NSCG Entry";
    begin
        R.SetFilter(Amount, Txt);
        Error('the shape was served');
    end;

    [Test]
    procedure Evaluate_Decimal_1_5_5_Used_WithPriorError()
    var
        D: Decimal;
        Ok: Boolean;
    begin
        Prior(D);
        Ok := Evaluate(D, '1,5.5');
        if Ok then
            Error('Evaluate returned true');
        if D <> 77 then
            Error('the used form changed the variable to %1', D);
        if GetLastErrorText() <> German('1,5.5') then
            Error('the used form left the last error [%1]', GetLastErrorText());
    end;

    [Test]
    procedure Evaluate_Decimal_1_5_5_Statement_WithPriorError()
    var
        D: Decimal;
    begin
        Prior(D);
        asserterror Evaluate(D, '1,5.5');
        if D <> 77 then
            Error('the statement form changed the variable to %1', D);
        if GetLastErrorText() <> German('1,5.5') then
            Error('the statement form raised [%1]', GetLastErrorText());
    end;

    [Test]
    procedure Evaluate_Decimal_Minus_Used()
    begin
        UsedRefused('-1,5.5');
    end;

    [Test]
    procedure Evaluate_Decimal_Minus_Statement()
    begin
        StatementRefused('-1,5.5');
    end;

    [Test]
    procedure Evaluate_Decimal_Plus_Used()
    begin
        UsedRefused('+1,5.5');
    end;

    [Test]
    procedure Evaluate_Decimal_Plus_Statement()
    begin
        StatementRefused('+1,5.5');
    end;

    [Test]
    procedure Evaluate_Decimal_Grouped_Used()
    begin
        UsedRefused('1.234,5.5');
    end;

    [Test]
    procedure Evaluate_Decimal_Grouped_Statement()
    begin
        StatementRefused('1.234,5.5');
    end;

    [Test]
    procedure Evaluate_Decimal_LeadingPoint_Used()
    begin
        UsedRefused('.1,5.5');
    end;

    [Test]
    procedure Evaluate_Decimal_LeadingPoint_Statement()
    begin
        StatementRefused('.1,5.5');
    end;

    [Test]
    procedure Evaluate_Decimal_DoublePoint_Used()
    begin
        UsedRefused('1..2,5.5');
    end;

    [Test]
    procedure Evaluate_Decimal_DoublePoint_Statement()
    begin
        StatementRefused('1..2,5.5');
    end;

    [Test]
    procedure Evaluate_Decimal_TwoPoints_Used()
    begin
        UsedRefused('1,5.5.5');
    end;

    [Test]
    procedure Evaluate_Decimal_TwoPoints_Statement()
    begin
        StatementRefused('1,5.5.5');
    end;

    [Test]
    procedure SetFilter_Decimal_1_5_5()
    begin
        SetFilterCell('1,5.5');
    end;

    [Test]
    procedure SetFilter_Decimal_Minus()
    begin
        SetFilterCell('-1,5.5');
    end;

    [Test]
    procedure SetFilter_Decimal_Plus()
    begin
        SetFilterCell('+1,5.5');
    end;

    [Test]
    procedure SetFilter_Decimal_Grouped()
    begin
        SetFilterCell('1.234,5.5');
    end;

    [Test]
    procedure SetFilter_Decimal_LeadingPoint()
    begin
        SetFilterCell('.1,5.5');
    end;

    [Test]
    procedure SetFilter_Decimal_DoublePoint()
    begin
        SetFilterCell('1..2,5.5');
    end;

    [Test]
    procedure SetFilter_Decimal_TwoPoints()
    begin
        SetFilterCell('1,5.5.5');
    end;

    [Test]
    procedure Evaluate_Decimal_1_55_5_Used()
    begin
        UsedRefused('1,55.5');
    end;

    [Test]
    procedure Evaluate_Decimal_1_55_5_Statement()
    begin
        StatementRefused('1,55.5');
    end;

    [Test]
    procedure Evaluate_Decimal_1_55555_5_Used()
    begin
        UsedRefused('1,55555.5');
    end;

    [Test]
    procedure Evaluate_Decimal_1_55555_5_Statement()
    begin
        StatementRefused('1,55555.5');
    end;

    [Test]
    procedure Evaluate_Decimal_12_5_5_Used()
    begin
        UsedRefused('12,5.5');
    end;

    [Test]
    procedure Evaluate_Decimal_12_5_5_Statement()
    begin
        StatementRefused('12,5.5');
    end;

    [Test]
    procedure Evaluate_Decimal_12345_5_5_Used()
    begin
        UsedRefused('12345,5.5');
    end;

    [Test]
    procedure Evaluate_Decimal_12345_5_5_Statement()
    begin
        StatementRefused('12345,5.5');
    end;

    [Test]
    procedure Evaluate_Decimal_1_5_55_Used()
    begin
        UsedRefused('1,5.55');
    end;

    [Test]
    procedure Evaluate_Decimal_1_5_55_Statement()
    begin
        StatementRefused('1,5.55');
    end;

    [Test]
    procedure Evaluate_Decimal_1_5_55555_Used()
    begin
        UsedRefused('1,5.55555');
    end;

    [Test]
    procedure Evaluate_Decimal_1_5_55555_Statement()
    begin
        StatementRefused('1,5.55555');
    end;

    [Test]
    procedure SetFilter_Decimal_1_55_5()
    begin
        SetFilterCell('1,55.5');
    end;

    [Test]
    procedure SetFilter_Decimal_1_55555_5()
    begin
        SetFilterCell('1,55555.5');
    end;

    [Test]
    procedure SetFilter_Decimal_12_5_5()
    begin
        SetFilterCell('12,5.5');
    end;

    [Test]
    procedure SetFilter_Decimal_12345_5_5()
    begin
        SetFilterCell('12345,5.5');
    end;

    [Test]
    procedure SetFilter_Decimal_1_5_55()
    begin
        SetFilterCell('1,5.55');
    end;

    [Test]
    procedure SetFilter_Decimal_1_5_55555()
    begin
        SetFilterCell('1,5.55555');
    end;
}

// The Enum filter shapes: a typed Enum value of SetRange refuses with the Enum reason, and SetRecFilter on an Enum
// primary key refuses naming the Enum key field.
codeunit 50764 "NSCG Enum Filter Shapes"
{
    Subtype = Test;

    [Test]
    procedure SetRange_Enum_Typed()
    var
        R: Record "NSCG Entry";
    begin
        R.Kind := R.Kind::Beta;
        R.SetRange(Kind, R.Kind);
    end;

    [Test]
    procedure SetRecFilter_EnumKey()
    var
        R: Record "NSCG Enum Key Entry";
    begin
        R.Kind := R.Kind::Beta;
        R.SetRecFilter();
    end;
}
