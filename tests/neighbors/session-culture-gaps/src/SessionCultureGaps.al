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
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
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
