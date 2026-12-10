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
