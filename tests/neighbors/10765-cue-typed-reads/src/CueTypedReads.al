// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/
//   dev-itpro/developer/methods-auto/testfield/testfield-asinteger-method (and AsDecimal, AsBoolean, AsDate, AsTime, AssertEquals)
// Scope: in-scope (Cloud-compatible)
// Fixtures used: the table 97711 and the cue pages of GetFieldByControlId.al
// BC versions: 27.5+
//
// Area: what TestField.AsInteger, AsDecimal, AsBoolean, AsDate, AsTime and AssertEquals answer for a field control in a cuegroup, where
// Value shows `0` for most types and `999+` for a long Integer (GetFieldByControlId.al, CueTypes_ValueByNameAndById): a field of each type
// in a plain cuegroup, a Code and an Integer in a wide one, on a Card, a CardPart, a ListPart, a List, a Document and a CardPart shown by
// a Card, and each type in a wide cuegroup on a Card; a stored row, a row of blank values and no row.
//
// Left out, because BC then ends the test with an exception no AL code catches (measured on 28.5): AsDateTime of every control, and
// AssertEquals of a value that is no Text on a Boolean, Date, BigInteger, Time, DateTime, Guid or Duration control (an Integer on a Date,
// a Time, a DateTime or a Guid control raises an Evaluate error, which is in the tests).
// local object: page 97781 holds every type in a cuegroup with CuegroupLayout = Wide, which no shared page has
page 97781 "LT CTR Wide Cues"
{
    PageType = Card;
    SourceTable = "LT GFI Cue Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;

                field(CueTextWord; Rec.TextWord) { }
                field(CueTextNumber; Rec.TextNumber) { }
                field(CueCodeWord; Rec.CodeWord) { }
                field(CueCodeNumber; Rec.CodeNumber) { }
                field(CueIntValue; Rec.IntValue) { }
                field(CueIntZero; Rec.IntZero) { }
                field(CueDecValue; Rec.DecValue) { }
                field(CueDecBig; Rec.DecBig) { }
                field(CueBoolValue; Rec.BoolValue) { }
                field(CueDayValue; Rec.DayValue) { }
                field(CueBigValue; Rec.BigValue) { }
                field(CueOptValue; Rec.OptValue) { }
                field(CueAtValue; Rec.AtValue) { }
                field(CueStampValue; Rec.StampValue) { }
                field(CueGuidValue; Rec.GuidValue) { }
                field(CueKindValue; Rec.KindValue) { }
                field(CueSpanValue; Rec.SpanValue) { }
            }
        }
    }
}

codeunit 97782 "LT CTR Cue Typed Reads"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit Assert;

    local procedure Initialize(Stored: Boolean)
    var
        Row: Record "LT GFI Cue Row";
    begin
        Row.DeleteAll();
        Row."No." := 'R1';
        if Stored then begin
            Row.TextWord := 'Alpha';
            Row.TextNumber := '42';
            Row.CodeWord := 'R1';
            Row.CodeNumber := '7';
            Row.IntValue := 5;
            Row.DecValue := 1.5;
            Row.DecBig := 1234.5;
            Row.BoolValue := true;
            Row.DayValue := DMY2Date(3, 3, 2026);
            Row.BigValue := 77;
            Row.OptValue := Row.OptValue::Beta;
            Row.AtValue := 103000T;
            Row.StampValue := CreateDateTime(DMY2Date(3, 3, 2026), 103000T);
            Row.GuidValue := '{0F2E7C52-6E0B-4F51-9C3A-1B2C3D4E5F60}';
            Row.KindValue := Row.KindValue::Beta;
            Row.SpanValue := 90000;
        end;
        Row.Insert();
    end;

    local procedure StoreLongIntegers()
    var
        Row: Record "LT GFI Cue Row";
    begin
        Row.Get('R1');
        Row.IntValue := 1000;
        Row.IntZero := -100;
        Row.Modify();
    end;

    local procedure DeleteRow()
    var
        Row: Record "LT GFI Cue Row";
    begin
        Row.DeleteAll();
    end;

    local procedure Failure(): Text
    begin
        exit('error ' + GetLastErrorCode() + ': ' + GetLastErrorText());
    end;

    // AsInteger of a field of each type in a cuegroup, on a Card (97712).
    [Test]
    procedure Card_AsInteger_EachType()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('0', ReadCard(Pg, 1), 'TextWord');
        Assert.AreEqual('0', ReadCard(Pg, 2), 'TextNumber');
        Assert.AreEqual('0', ReadCard(Pg, 3), 'CodeWord');
        Assert.AreEqual('0', ReadCard(Pg, 4), 'CodeNumber');
        Assert.AreEqual('5', ReadCard(Pg, 5), 'IntValue');
        Assert.AreEqual('0', ReadCard(Pg, 6), 'IntZero');
        Assert.AreEqual('2', ReadCard(Pg, 7), 'DecValue');
        Assert.AreEqual('1234', ReadCard(Pg, 8), 'DecBig');
        Assert.AreEqual('0', ReadCard(Pg, 9), 'BoolValue');
        Assert.AreEqual('0', ReadCard(Pg, 10), 'DayValue');
        Assert.AreEqual('0', ReadCard(Pg, 11), 'BigValue');
        Assert.AreEqual('1', ReadCard(Pg, 12), 'OptValue');
        Assert.AreEqual('0', ReadCard(Pg, 13), 'AtValue');
        Assert.AreEqual('0', ReadCard(Pg, 14), 'StampValue');
        Assert.AreEqual('0', ReadCard(Pg, 15), 'GuidValue');
        Assert.AreEqual('1', ReadCard(Pg, 16), 'KindValue');
        Assert.AreEqual('0', ReadCard(Pg, 17), 'SpanValue');
        Assert.AreEqual('0', ReadCard(Pg, 18), 'WideCodeWord');
        Assert.AreEqual('5', ReadCard(Pg, 19), 'WideIntValue');
        Pg.Close();
    end;

    // AsDecimal of a field of each type in a cuegroup, on a Card (97712).
    [Test]
    procedure Card_AsDecimal_EachType()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('0', ReadCard(Pg, 20), 'TextWord');
        Assert.AreEqual('0', ReadCard(Pg, 21), 'TextNumber');
        Assert.AreEqual('0', ReadCard(Pg, 22), 'CodeWord');
        Assert.AreEqual('0', ReadCard(Pg, 23), 'CodeNumber');
        Assert.AreEqual('5', ReadCard(Pg, 24), 'IntValue');
        Assert.AreEqual('0', ReadCard(Pg, 25), 'IntZero');
        Assert.AreEqual('1.5', ReadCard(Pg, 26), 'DecValue');
        Assert.AreEqual('1234.5', ReadCard(Pg, 27), 'DecBig');
        Assert.AreEqual('0', ReadCard(Pg, 28), 'BoolValue');
        Assert.AreEqual('0', ReadCard(Pg, 29), 'DayValue');
        Assert.AreEqual('0', ReadCard(Pg, 30), 'BigValue');
        Assert.AreEqual('1', ReadCard(Pg, 31), 'OptValue');
        Assert.AreEqual('0', ReadCard(Pg, 32), 'AtValue');
        Assert.AreEqual('0', ReadCard(Pg, 33), 'StampValue');
        Assert.AreEqual('0', ReadCard(Pg, 34), 'GuidValue');
        Assert.AreEqual('1', ReadCard(Pg, 35), 'KindValue');
        Assert.AreEqual('0', ReadCard(Pg, 36), 'SpanValue');
        Assert.AreEqual('0', ReadCard(Pg, 37), 'WideCodeWord');
        Assert.AreEqual('5', ReadCard(Pg, 38), 'WideIntValue');
        Pg.Close();
    end;

    // AsBoolean of a field of each type in a cuegroup, on a Card (97712).
    [Test]
    procedure Card_AsBoolean_EachType()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 39), 'TextWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 40), 'TextNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 41), 'CodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 42), 'CodeNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 43), 'IntValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 44), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.', ReadCard(Pg, 45), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.', ReadCard(Pg, 46), 'DecBig');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 47), 'BoolValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 48), 'DayValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 49), 'BigValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 50), 'OptValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 51), 'AtValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 52), 'StampValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 53), 'GuidValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 54), 'KindValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 55), 'SpanValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 56), 'WideCodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 57), 'WideIntValue');
        Pg.Close();
    end;

    // AsDate of a field of each type that Value shows as 0 in a cuegroup, on a Card (97712).
    [Test]
    procedure Card_AsDate_TypesShownAsZero()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('', ReadCard(Pg, 58), 'TextWord');
        Assert.AreEqual('', ReadCard(Pg, 59), 'TextNumber');
        Assert.AreEqual('', ReadCard(Pg, 60), 'CodeWord');
        Assert.AreEqual('', ReadCard(Pg, 61), 'CodeNumber');
        Assert.AreEqual('', ReadCard(Pg, 62), 'BoolValue');
        Assert.AreEqual('', ReadCard(Pg, 63), 'DayValue');
        Assert.AreEqual('', ReadCard(Pg, 64), 'BigValue');
        Assert.AreEqual('', ReadCard(Pg, 65), 'AtValue');
        Assert.AreEqual('', ReadCard(Pg, 66), 'StampValue');
        Assert.AreEqual('', ReadCard(Pg, 67), 'GuidValue');
        Assert.AreEqual('', ReadCard(Pg, 68), 'SpanValue');
        Assert.AreEqual('', ReadCard(Pg, 69), 'WideCodeWord');
        Pg.Close();
    end;

    // AsDate of an Integer, a Decimal, an Option and an Enum field in a cuegroup, on a Card (97712).
    [Test]
    procedure Card_AsDate_Numbers()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error DateInvalid: The date is not valid.', ReadCard(Pg, 70), 'IntValue');
        Assert.AreEqual('', ReadCard(Pg, 71), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.', ReadCard(Pg, 72), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.', ReadCard(Pg, 73), 'DecBig');
        Assert.AreEqual('0001-01-02', ReadCard(Pg, 74), 'OptValue');
        Assert.AreEqual('0001-01-02', ReadCard(Pg, 75), 'KindValue');
        Assert.AreEqual('error DateInvalid: The date is not valid.', ReadCard(Pg, 76), 'WideIntValue');
        Pg.Close();
    end;

    // AsTime of a field of each type in a cuegroup, on a Card (97712).
    [Test]
    procedure Card_AsTime_EachType()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('', ReadCard(Pg, 77), 'TextWord');
        Assert.AreEqual('', ReadCard(Pg, 78), 'TextNumber');
        Assert.AreEqual('', ReadCard(Pg, 79), 'CodeWord');
        Assert.AreEqual('', ReadCard(Pg, 80), 'CodeNumber');
        Assert.AreEqual('00:00:00.004', ReadCard(Pg, 81), 'IntValue');
        Assert.AreEqual('', ReadCard(Pg, 82), 'IntZero');
        Assert.AreEqual('00:00:00.001', ReadCard(Pg, 83), 'DecValue');
        Assert.AreEqual('00:00:01.233', ReadCard(Pg, 84), 'DecBig');
        Assert.AreEqual('', ReadCard(Pg, 85), 'BoolValue');
        Assert.AreEqual('', ReadCard(Pg, 86), 'DayValue');
        Assert.AreEqual('', ReadCard(Pg, 87), 'BigValue');
        Assert.AreEqual('00:00:00', ReadCard(Pg, 88), 'OptValue');
        Assert.AreEqual('', ReadCard(Pg, 89), 'AtValue');
        Assert.AreEqual('', ReadCard(Pg, 90), 'StampValue');
        Assert.AreEqual('', ReadCard(Pg, 91), 'GuidValue');
        Assert.AreEqual('00:00:00', ReadCard(Pg, 92), 'KindValue');
        Assert.AreEqual('', ReadCard(Pg, 93), 'SpanValue');
        Assert.AreEqual('', ReadCard(Pg, 94), 'WideCodeWord');
        Assert.AreEqual('00:00:00.004', ReadCard(Pg, 95), 'WideIntValue');
        Pg.Close();
    end;

    // AssertEquals of 'Alpha', '0', '', 0: CueTextWord, on a Card (97712).
    [Test]
    procedure Card_AssertEquals_TextWord()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = ''Alpha'', Actual = ''0''', ReadCard(Pg, 96), 'stored');
        Assert.AreEqual('equal', ReadCard(Pg, 97), 'zero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadCard(Pg, 98), 'blank');
        Assert.AreEqual('equal', ReadCard(Pg, 99), 'int');
        Pg.Close();
    end;

    // AssertEquals of '42', '0', 42: CueTextNumber, on a Card (97712).
    [Test]
    procedure Card_AssertEquals_TextNumber()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = ''42'', Actual = ''0''', ReadCard(Pg, 100), 'stored');
        Assert.AreEqual('equal', ReadCard(Pg, 101), 'zero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = ''42'', Actual = ''0''', ReadCard(Pg, 102), 'int');
        Pg.Close();
    end;

    // AssertEquals of 'R1', '0', 0: CueCodeWord, on a Card (97712).
    [Test]
    procedure Card_AssertEquals_CodeWord()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = ''R1'', Actual = ''0''', ReadCard(Pg, 103), 'stored');
        Assert.AreEqual('equal', ReadCard(Pg, 104), 'zero');
        Assert.AreEqual('equal', ReadCard(Pg, 105), 'int');
        Pg.Close();
    end;

    // AssertEquals of '7', '0', 7: CueCodeNumber, on a Card (97712).
    [Test]
    procedure Card_AssertEquals_CodeNumber()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = ''7'', Actual = ''0''', ReadCard(Pg, 106), 'stored');
        Assert.AreEqual('equal', ReadCard(Pg, 107), 'zero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = ''7'', Actual = ''0''', ReadCard(Pg, 108), 'int');
        Pg.Close();
    end;

    // AssertEquals of 5, '5', 6, 5.0, '6': CueIntValue, on a Card (97712).
    [Test]
    procedure Card_AssertEquals_IntValue()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('equal', ReadCard(Pg, 109), 'stored');
        Assert.AreEqual('equal', ReadCard(Pg, 110), 'text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''6'', Actual = ''5''', ReadCard(Pg, 111), 'other');
        Assert.AreEqual('equal', ReadCard(Pg, 112), 'decimal');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''6'', Actual = ''5''', ReadCard(Pg, 113), 'textother');
        Pg.Close();
    end;

    // AssertEquals of 0, '0', '': CueIntZero, on a Card (97712).
    [Test]
    procedure Card_AssertEquals_IntZero()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('equal', ReadCard(Pg, 114), 'stored');
        Assert.AreEqual('equal', ReadCard(Pg, 115), 'text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadCard(Pg, 116), 'blank');
        Pg.Close();
    end;

    // AssertEquals of 1.5, '1.50', '1.5', 2, 1: CueDecValue, on a Card (97712).
    [Test]
    procedure Card_AssertEquals_DecValue()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('equal', ReadCard(Pg, 117), 'stored');
        Assert.AreEqual('equal', ReadCard(Pg, 118), 'text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''1.5'', Actual = ''1.50''', ReadCard(Pg, 119), 'short');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''2.00'', Actual = ''1.50''', ReadCard(Pg, 120), 'other');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''1.00'', Actual = ''1.50''', ReadCard(Pg, 121), 'int');
        Pg.Close();
    end;

    // AssertEquals of 1234.5, '1,234.50', '1234.5': CueDecBig, on a Card (97712).
    [Test]
    procedure Card_AssertEquals_DecBig()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('equal', ReadCard(Pg, 122), 'stored');
        Assert.AreEqual('equal', ReadCard(Pg, 123), 'text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''1234.5'', Actual = ''1,234.50''', ReadCard(Pg, 124), 'plain');
        Pg.Close();
    end;

    // AssertEquals of '0', 'Yes': CueBoolValue, on a Card (97712).
    [Test]
    procedure Card_AssertEquals_BoolValue()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('equal', ReadCard(Pg, 125), 'zero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = ''Yes'', Actual = ''0''', ReadCard(Pg, 126), 'text');
        Pg.Close();
    end;

    // AssertEquals of '0', '03/03/26': CueDayValue, on a Card (97712).
    [Test]
    procedure Card_AssertEquals_DayValue()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('equal', ReadCard(Pg, 127), 'zero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = ''03/03/26'', Actual = ''0''', ReadCard(Pg, 128), 'text');
        Pg.Close();
    end;

    // AssertEquals of '77', '0': CueBigValue, on a Card (97712).
    [Test]
    procedure Card_AssertEquals_BigValue()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = ''77'', Actual = ''0''', ReadCard(Pg, 129), 'text');
        Assert.AreEqual('equal', ReadCard(Pg, 130), 'zero');
        Pg.Close();
    end;

    // AssertEquals of 1, '1', 'Beta', 2: CueOptValue, on a Card (97712).
    [Test]
    procedure Card_AssertEquals_OptValue()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('equal', ReadCard(Pg, 131), 'stored');
        Assert.AreEqual('equal', ReadCard(Pg, 132), 'text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''Beta'', Actual = ''1''', ReadCard(Pg, 133), 'name');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''2'', Actual = ''1''', ReadCard(Pg, 134), 'other');
        Pg.Close();
    end;

    // AssertEquals of '0', '10:30:00 AM': CueAtValue, on a Card (97712).
    [Test]
    procedure Card_AssertEquals_AtValue()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('equal', ReadCard(Pg, 135), 'zero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = ''10:30:00 AM'', Actual = ''0''', ReadCard(Pg, 136), 'text');
        Pg.Close();
    end;

    // AssertEquals of '0', '03/03/26 10:30 AM': CueStampValue, on a Card (97712).
    [Test]
    procedure Card_AssertEquals_StampValue()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('equal', ReadCard(Pg, 137), 'zero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = ''03/03/26 10:30 AM'', Actual = ''0''', ReadCard(Pg, 138), 'text');
        Pg.Close();
    end;

    // AssertEquals of '{0F2E7C52-6E0B-4F51-9C3A-1B2C3D4E5F60}', '0': CueGuidValue, on a Card (97712).
    [Test]
    procedure Card_AssertEquals_GuidValue()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = ''{0F2E7C52-6E0B-4F51-9C3A-1B2C3D4E5F60}'', Actual = ''0''', ReadCard(Pg, 139), 'text');
        Assert.AreEqual('equal', ReadCard(Pg, 140), 'zero');
        Pg.Close();
    end;

    // AssertEquals of Enum::"LT GFI Cue Kind"::Beta, 1, '1', 'Beta', 2: CueKindValue, on a Card (97712).
    [Test]
    procedure Card_AssertEquals_KindValue()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('equal', ReadCard(Pg, 141), 'stored');
        Assert.AreEqual('equal', ReadCard(Pg, 142), 'ordinal');
        Assert.AreEqual('equal', ReadCard(Pg, 143), 'text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''Beta'', Actual = ''1''', ReadCard(Pg, 144), 'name');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''2'', Actual = ''1''', ReadCard(Pg, 145), 'other');
        Pg.Close();
    end;

    // AssertEquals of '0', '1 minute 30 seconds': CueSpanValue, on a Card (97712).
    [Test]
    procedure Card_AssertEquals_SpanValue()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('equal', ReadCard(Pg, 146), 'zero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = ''1 minute 30 seconds'', Actual = ''0''', ReadCard(Pg, 147), 'text');
        Pg.Close();
    end;

    // AssertEquals of 'R1', '0', 0: WideCodeWord, on a Card (97712).
    [Test]
    procedure Card_AssertEquals_WideCodeWord()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = ''R1'', Actual = ''0''', ReadCard(Pg, 148), 'stored');
        Assert.AreEqual('equal', ReadCard(Pg, 149), 'zero');
        Assert.AreEqual('equal', ReadCard(Pg, 150), 'int');
        Pg.Close();
    end;

    // AssertEquals of 5, '5', 6: WideIntValue, on a Card (97712).
    [Test]
    procedure Card_AssertEquals_WideIntValue()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('equal', ReadCard(Pg, 151), 'stored');
        Assert.AreEqual('equal', ReadCard(Pg, 152), 'text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''6'', Actual = ''5''', ReadCard(Pg, 153), 'other');
        Pg.Close();
    end;

    // AssertEquals of a value of another type than the control has.
    [Test]
    procedure Card_AssertEquals_ConvertedValue()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = ''Yes'', Actual = ''0''', ReadCard(Pg, 154), 'BooleanOnText');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = ''YES'', Actual = ''0''', ReadCard(Pg, 155), 'BooleanOnCode');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = ''03/03/26'', Actual = ''0''', ReadCard(Pg, 156), 'DateOnText');
        Assert.AreEqual('equal', ReadCard(Pg, 157), 'BigIntegerOnInteger');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = ''1.5'', Actual = ''0''', ReadCard(Pg, 158), 'DecimalOnText');
        Assert.AreEqual('equal', ReadCard(Pg, 159), 'ZeroDecimalOnCode');
        Assert.AreEqual('equal', ReadCard(Pg, 160), 'OptionOnOption');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''0'', Actual = ''1''', ReadCard(Pg, 161), 'OtherOptionOnOption');
        Pg.Close();
    end;

    // AssertEquals of an Enum on a Text control.
    [Test]
    procedure Card_AssertEquals_EnumOnText()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = ''Alpha'', Actual = ''0''', ReadCard(Pg, 162), 'EnumOnText');
        Pg.Close();
    end;

    // AssertEquals of a Boolean on an Integer, a Decimal and an Option, and of 5.5 on an Integer.
    [Test]
    procedure Card_AssertEquals_BooleanOrFractionOnNumber()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1'', Actual = ''5''', ReadCard(Pg, 163), 'BooleanOnInteger');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''1.00'', Actual = ''1.50''', ReadCard(Pg, 164), 'BooleanOnDecimal');
        Assert.AreEqual('equal', ReadCard(Pg, 165), 'BooleanOnOption');
        Assert.AreEqual('error ConversionCast: Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value 5.5 to System.Int32.', ReadCard(Pg, 166), 'DecimalOnInteger');
        Pg.Close();
    end;

    // AssertEquals of the Integer 0 on a Date, a Time, a DateTime and a Guid.
    [Test]
    procedure Card_AssertEquals_IntegerOnTemporalOrGuid()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error Evaluate:Conversion: The format of the Date ''0'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''.', ReadCard(Pg, 167), 'DayValue');
        Assert.AreEqual('error Evaluate:Conversion: The value "0" can''t be evaluated into type Time.', ReadCard(Pg, 168), 'AtValue');
        Assert.AreEqual('error Evaluate:Conversion: The value "0" can''t be evaluated into type DateTime.', ReadCard(Pg, 169), 'StampValue');
        Assert.AreEqual('error Evaluate:Argument: The value "0" can''t be evaluated into type GUID.', ReadCard(Pg, 170), 'GuidValue');
        Pg.Close();
    end;

    // 1000, -100 and a wide 1000, which Value shows as 999+, on a Card (97712).
    [Test]
    procedure Card_LongIntegers_TypedReads()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        StoreLongIntegers();
        Pg.OpenView();
        Assert.AreEqual('1000', ReadCard(Pg, 171), 'IntValueAsInteger');
        Assert.AreEqual('1000', ReadCard(Pg, 172), 'IntValueAsDecimal');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 173), 'IntValueAsBoolean');
        Assert.AreEqual('-100', ReadCard(Pg, 174), 'IntZeroAsInteger');
        Assert.AreEqual('-100', ReadCard(Pg, 175), 'IntZeroAsDecimal');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 176), 'IntZeroAsBoolean');
        Assert.AreEqual('1000', ReadCard(Pg, 177), 'WideIntValueAsInteger');
        Assert.AreEqual('1000', ReadCard(Pg, 178), 'WideIntValueAsDecimal');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 179), 'WideIntValueAsBoolean');
        Pg.Close();
    end;

    // AsDate of the same numbers, on a Card (97712).
    [Test]
    procedure Card_LongIntegers_AsDate()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        StoreLongIntegers();
        Pg.OpenView();
        Assert.AreEqual('0001-05-14', ReadCard(Pg, 180), 'IntValue');
        Assert.AreEqual('error DateInvalid: The date is not valid.', ReadCard(Pg, 181), 'IntZero');
        Assert.AreEqual('0001-05-14', ReadCard(Pg, 182), 'WideIntValue');
        Pg.Close();
    end;

    // AssertEquals of the stored number, its text and 999+ on the same controls, on a Card (97712).
    [Test]
    procedure Card_LongIntegers_AssertEquals()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        StoreLongIntegers();
        Pg.OpenView();
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1000'', Actual = ''999+''', ReadCard(Pg, 183), 'IntValueStored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1000'', Actual = ''999+''', ReadCard(Pg, 184), 'IntValueStoredText');
        Assert.AreEqual('equal', ReadCard(Pg, 185), 'IntValueShown');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''-100'', Actual = ''999+''', ReadCard(Pg, 186), 'IntZeroStored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''-100'', Actual = ''999+''', ReadCard(Pg, 187), 'IntZeroStoredText');
        Assert.AreEqual('equal', ReadCard(Pg, 188), 'IntZeroShown');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''1000'', Actual = ''999+''', ReadCard(Pg, 189), 'WideIntValueStored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''1000'', Actual = ''999+''', ReadCard(Pg, 190), 'WideIntValueStoredText');
        Assert.AreEqual('equal', ReadCard(Pg, 191), 'WideIntValueShown');
        Pg.Close();
    end;

    // Value of each type with a row of blank values, on a Card (97712).
    [Test]
    procedure Card_BlankRow_Value()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(false);
        Pg.OpenView();
        Assert.AreEqual('0', ReadCard(Pg, 192), 'TextWordValue');
        Assert.AreEqual('0', ReadCard(Pg, 193), 'TextNumberValue');
        Assert.AreEqual('0', ReadCard(Pg, 194), 'CodeWordValue');
        Assert.AreEqual('0', ReadCard(Pg, 195), 'CodeNumberValue');
        Assert.AreEqual('0', ReadCard(Pg, 196), 'IntValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 197), 'IntZeroValue');
        Assert.AreEqual('0.00', ReadCard(Pg, 198), 'DecValueValue');
        Assert.AreEqual('0.00', ReadCard(Pg, 199), 'DecBigValue');
        Assert.AreEqual('0', ReadCard(Pg, 200), 'BoolValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 201), 'DayValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 202), 'BigValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 203), 'OptValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 204), 'AtValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 205), 'StampValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 206), 'GuidValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 207), 'KindValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 208), 'SpanValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 209), 'WideCodeWordValue');
        Assert.AreEqual('0', ReadCard(Pg, 210), 'WideIntValueValue');
        Pg.Close();
    end;

    // AsInteger of each type with a row of blank values, on a Card (97712).
    [Test]
    procedure Card_BlankRow_AsInteger()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(false);
        Pg.OpenView();
        Assert.AreEqual('0', ReadCard(Pg, 211), 'TextWord');
        Assert.AreEqual('0', ReadCard(Pg, 212), 'TextNumber');
        Assert.AreEqual('0', ReadCard(Pg, 213), 'CodeWord');
        Assert.AreEqual('0', ReadCard(Pg, 214), 'CodeNumber');
        Assert.AreEqual('0', ReadCard(Pg, 215), 'IntValue');
        Assert.AreEqual('0', ReadCard(Pg, 216), 'IntZero');
        Assert.AreEqual('0', ReadCard(Pg, 217), 'DecValue');
        Assert.AreEqual('0', ReadCard(Pg, 218), 'DecBig');
        Assert.AreEqual('0', ReadCard(Pg, 219), 'BoolValue');
        Assert.AreEqual('0', ReadCard(Pg, 220), 'DayValue');
        Assert.AreEqual('0', ReadCard(Pg, 221), 'BigValue');
        Assert.AreEqual('0', ReadCard(Pg, 222), 'OptValue');
        Assert.AreEqual('0', ReadCard(Pg, 223), 'AtValue');
        Assert.AreEqual('0', ReadCard(Pg, 224), 'StampValue');
        Assert.AreEqual('0', ReadCard(Pg, 225), 'GuidValue');
        Assert.AreEqual('0', ReadCard(Pg, 226), 'KindValue');
        Assert.AreEqual('0', ReadCard(Pg, 227), 'SpanValue');
        Assert.AreEqual('0', ReadCard(Pg, 228), 'WideCodeWord');
        Assert.AreEqual('0', ReadCard(Pg, 229), 'WideIntValue');
        Pg.Close();
    end;

    // AssertEquals of '0' and of an empty text with a row of blank values, on a Card (97712).
    [Test]
    procedure Card_BlankRow_AssertEquals()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(false);
        Pg.OpenView();
        Assert.AreEqual('equal', ReadCard(Pg, 230), 'TextWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadCard(Pg, 231), 'TextWordBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 232), 'TextNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''', ReadCard(Pg, 233), 'TextNumberBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 234), 'CodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''', ReadCard(Pg, 235), 'CodeWordBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 236), 'CodeNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''', ReadCard(Pg, 237), 'CodeNumberBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 238), 'IntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''', ReadCard(Pg, 239), 'IntValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 240), 'IntZeroZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadCard(Pg, 241), 'IntZeroBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0'', Actual = ''0.00''', ReadCard(Pg, 242), 'DecValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0.00''', ReadCard(Pg, 243), 'DecValueBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''0'', Actual = ''0.00''', ReadCard(Pg, 244), 'DecBigZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0.00''', ReadCard(Pg, 245), 'DecBigBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 246), 'BoolValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''', ReadCard(Pg, 247), 'BoolValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 248), 'DayValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''', ReadCard(Pg, 249), 'DayValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 250), 'BigValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''', ReadCard(Pg, 251), 'BigValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 252), 'OptValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''', ReadCard(Pg, 253), 'OptValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 254), 'AtValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''', ReadCard(Pg, 255), 'AtValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 256), 'StampValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''', ReadCard(Pg, 257), 'StampValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 258), 'GuidValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''', ReadCard(Pg, 259), 'GuidValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 260), 'KindValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''', ReadCard(Pg, 261), 'KindValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 262), 'SpanValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''', ReadCard(Pg, 263), 'SpanValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 264), 'WideCodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''', ReadCard(Pg, 265), 'WideCodeWordBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 266), 'WideIntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''', ReadCard(Pg, 267), 'WideIntValueBlank');
        Pg.Close();
    end;

    // Value of each type with no row, on a Card (97712).
    [Test]
    procedure Card_NoRow_Value()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('0', ReadCard(Pg, 268), 'TextWordValue');
        Assert.AreEqual('0', ReadCard(Pg, 269), 'TextNumberValue');
        Assert.AreEqual('0', ReadCard(Pg, 270), 'CodeWordValue');
        Assert.AreEqual('0', ReadCard(Pg, 271), 'CodeNumberValue');
        Assert.AreEqual('0', ReadCard(Pg, 272), 'IntValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 273), 'IntZeroValue');
        Assert.AreEqual('0', ReadCard(Pg, 274), 'DecValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 275), 'DecBigValue');
        Assert.AreEqual('0', ReadCard(Pg, 276), 'BoolValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 277), 'DayValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 278), 'BigValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 279), 'OptValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 280), 'AtValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 281), 'StampValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 282), 'GuidValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 283), 'KindValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 284), 'SpanValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 285), 'WideCodeWordValue');
        Assert.AreEqual('0', ReadCard(Pg, 286), 'WideIntValueValue');
        Pg.Close();
    end;

    // AsInteger of each type with no row, on a Card (97712).
    [Test]
    procedure Card_NoRow_AsInteger()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('0', ReadCard(Pg, 287), 'TextWord');
        Assert.AreEqual('0', ReadCard(Pg, 288), 'TextNumber');
        Assert.AreEqual('0', ReadCard(Pg, 289), 'CodeWord');
        Assert.AreEqual('0', ReadCard(Pg, 290), 'CodeNumber');
        Assert.AreEqual('0', ReadCard(Pg, 291), 'IntValue');
        Assert.AreEqual('0', ReadCard(Pg, 292), 'IntZero');
        Assert.AreEqual('0', ReadCard(Pg, 293), 'DecValue');
        Assert.AreEqual('0', ReadCard(Pg, 294), 'DecBig');
        Assert.AreEqual('0', ReadCard(Pg, 295), 'BoolValue');
        Assert.AreEqual('0', ReadCard(Pg, 296), 'DayValue');
        Assert.AreEqual('0', ReadCard(Pg, 297), 'BigValue');
        Assert.AreEqual('0', ReadCard(Pg, 298), 'OptValue');
        Assert.AreEqual('0', ReadCard(Pg, 299), 'AtValue');
        Assert.AreEqual('0', ReadCard(Pg, 300), 'StampValue');
        Assert.AreEqual('0', ReadCard(Pg, 301), 'GuidValue');
        Assert.AreEqual('0', ReadCard(Pg, 302), 'KindValue');
        Assert.AreEqual('0', ReadCard(Pg, 303), 'SpanValue');
        Assert.AreEqual('0', ReadCard(Pg, 304), 'WideCodeWord');
        Assert.AreEqual('0', ReadCard(Pg, 305), 'WideIntValue');
        Pg.Close();
    end;

    // AssertEquals of '0' and of an empty text with no row, on a Card (97712).
    [Test]
    procedure Card_NoRow_AssertEquals()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('equal', ReadCard(Pg, 306), 'TextWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadCard(Pg, 307), 'TextWordBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 308), 'TextNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''', ReadCard(Pg, 309), 'TextNumberBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 310), 'CodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''', ReadCard(Pg, 311), 'CodeWordBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 312), 'CodeNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''', ReadCard(Pg, 313), 'CodeNumberBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 314), 'IntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''', ReadCard(Pg, 315), 'IntValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 316), 'IntZeroZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadCard(Pg, 317), 'IntZeroBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 318), 'DecValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0''', ReadCard(Pg, 319), 'DecValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 320), 'DecBigZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0''', ReadCard(Pg, 321), 'DecBigBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 322), 'BoolValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''', ReadCard(Pg, 323), 'BoolValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 324), 'DayValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''', ReadCard(Pg, 325), 'DayValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 326), 'BigValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''', ReadCard(Pg, 327), 'BigValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 328), 'OptValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''', ReadCard(Pg, 329), 'OptValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 330), 'AtValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''', ReadCard(Pg, 331), 'AtValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 332), 'StampValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''', ReadCard(Pg, 333), 'StampValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 334), 'GuidValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''', ReadCard(Pg, 335), 'GuidValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 336), 'KindValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''', ReadCard(Pg, 337), 'KindValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 338), 'SpanValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''', ReadCard(Pg, 339), 'SpanValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 340), 'WideCodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''', ReadCard(Pg, 341), 'WideCodeWordBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 342), 'WideIntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''', ReadCard(Pg, 343), 'WideIntValueBlank');
        Pg.Close();
    end;

    // AsInteger of a field of each type in a cuegroup, on a CardPart (97680).
    [Test]
    procedure CardPart_AsInteger_EachType()
    var
        Pg: TestPage "LT GFI Cue Part";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('0', ReadCardPart(Pg, 1), 'TextWord');
        Assert.AreEqual('0', ReadCardPart(Pg, 2), 'TextNumber');
        Assert.AreEqual('0', ReadCardPart(Pg, 3), 'CodeWord');
        Assert.AreEqual('0', ReadCardPart(Pg, 4), 'CodeNumber');
        Assert.AreEqual('5', ReadCardPart(Pg, 5), 'IntValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 6), 'IntZero');
        Assert.AreEqual('2', ReadCardPart(Pg, 7), 'DecValue');
        Assert.AreEqual('1234', ReadCardPart(Pg, 8), 'DecBig');
        Assert.AreEqual('0', ReadCardPart(Pg, 9), 'BoolValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 10), 'DayValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 11), 'BigValue');
        Assert.AreEqual('1', ReadCardPart(Pg, 12), 'OptValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 13), 'AtValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 14), 'StampValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 15), 'GuidValue');
        Assert.AreEqual('1', ReadCardPart(Pg, 16), 'KindValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 17), 'SpanValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 18), 'WideCodeWord');
        Assert.AreEqual('5', ReadCardPart(Pg, 19), 'WideIntValue');
        Pg.Close();
    end;

    // AsDecimal of a field of each type in a cuegroup, on a CardPart (97680).
    [Test]
    procedure CardPart_AsDecimal_EachType()
    var
        Pg: TestPage "LT GFI Cue Part";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('0', ReadCardPart(Pg, 20), 'TextWord');
        Assert.AreEqual('0', ReadCardPart(Pg, 21), 'TextNumber');
        Assert.AreEqual('0', ReadCardPart(Pg, 22), 'CodeWord');
        Assert.AreEqual('0', ReadCardPart(Pg, 23), 'CodeNumber');
        Assert.AreEqual('5', ReadCardPart(Pg, 24), 'IntValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 25), 'IntZero');
        Assert.AreEqual('1.5', ReadCardPart(Pg, 26), 'DecValue');
        Assert.AreEqual('1234.5', ReadCardPart(Pg, 27), 'DecBig');
        Assert.AreEqual('0', ReadCardPart(Pg, 28), 'BoolValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 29), 'DayValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 30), 'BigValue');
        Assert.AreEqual('1', ReadCardPart(Pg, 31), 'OptValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 32), 'AtValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 33), 'StampValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 34), 'GuidValue');
        Assert.AreEqual('1', ReadCardPart(Pg, 35), 'KindValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 36), 'SpanValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 37), 'WideCodeWord');
        Assert.AreEqual('5', ReadCardPart(Pg, 38), 'WideIntValue');
        Pg.Close();
    end;

    // AsBoolean of a field of each type in a cuegroup, on a CardPart (97680).
    [Test]
    procedure CardPart_AsBoolean_EachType()
    var
        Pg: TestPage "LT GFI Cue Part";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 39), 'TextWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 40), 'TextNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 41), 'CodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 42), 'CodeNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 43), 'IntValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 44), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.', ReadCardPart(Pg, 45), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.', ReadCardPart(Pg, 46), 'DecBig');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 47), 'BoolValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 48), 'DayValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 49), 'BigValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 50), 'OptValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 51), 'AtValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 52), 'StampValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 53), 'GuidValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 54), 'KindValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 55), 'SpanValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 56), 'WideCodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 57), 'WideIntValue');
        Pg.Close();
    end;

    // AsDate of a field of each type that Value shows as 0 in a cuegroup, on a CardPart (97680).
    [Test]
    procedure CardPart_AsDate_TypesShownAsZero()
    var
        Pg: TestPage "LT GFI Cue Part";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('', ReadCardPart(Pg, 58), 'TextWord');
        Assert.AreEqual('', ReadCardPart(Pg, 59), 'TextNumber');
        Assert.AreEqual('', ReadCardPart(Pg, 60), 'CodeWord');
        Assert.AreEqual('', ReadCardPart(Pg, 61), 'CodeNumber');
        Assert.AreEqual('', ReadCardPart(Pg, 62), 'BoolValue');
        Assert.AreEqual('', ReadCardPart(Pg, 63), 'DayValue');
        Assert.AreEqual('', ReadCardPart(Pg, 64), 'BigValue');
        Assert.AreEqual('', ReadCardPart(Pg, 65), 'AtValue');
        Assert.AreEqual('', ReadCardPart(Pg, 66), 'StampValue');
        Assert.AreEqual('', ReadCardPart(Pg, 67), 'GuidValue');
        Assert.AreEqual('', ReadCardPart(Pg, 68), 'SpanValue');
        Assert.AreEqual('', ReadCardPart(Pg, 69), 'WideCodeWord');
        Pg.Close();
    end;

    // AsDate of an Integer, a Decimal, an Option and an Enum field in a cuegroup, on a CardPart (97680).
    [Test]
    procedure CardPart_AsDate_Numbers()
    var
        Pg: TestPage "LT GFI Cue Part";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error DateInvalid: The date is not valid.', ReadCardPart(Pg, 70), 'IntValue');
        Assert.AreEqual('', ReadCardPart(Pg, 71), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.', ReadCardPart(Pg, 72), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.', ReadCardPart(Pg, 73), 'DecBig');
        Assert.AreEqual('0001-01-02', ReadCardPart(Pg, 74), 'OptValue');
        Assert.AreEqual('0001-01-02', ReadCardPart(Pg, 75), 'KindValue');
        Assert.AreEqual('error DateInvalid: The date is not valid.', ReadCardPart(Pg, 76), 'WideIntValue');
        Pg.Close();
    end;

    // AssertEquals of '0', which Value shows, on a CardPart (97680).
    [Test]
    procedure CardPart_AssertEquals_Zero()
    var
        Pg: TestPage "LT GFI Cue Part";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('equal', ReadCardPart(Pg, 77), 'TextWord_zero');
        Assert.AreEqual('equal', ReadCardPart(Pg, 78), 'TextNumber_zero');
        Assert.AreEqual('equal', ReadCardPart(Pg, 79), 'CodeWord_zero');
        Assert.AreEqual('equal', ReadCardPart(Pg, 80), 'CodeNumber_zero');
        Assert.AreEqual('equal', ReadCardPart(Pg, 81), 'BoolValue_zero');
        Assert.AreEqual('equal', ReadCardPart(Pg, 82), 'DayValue_zero');
        Assert.AreEqual('equal', ReadCardPart(Pg, 83), 'BigValue_zero');
        Assert.AreEqual('equal', ReadCardPart(Pg, 84), 'AtValue_zero');
        Assert.AreEqual('equal', ReadCardPart(Pg, 85), 'StampValue_zero');
        Assert.AreEqual('equal', ReadCardPart(Pg, 86), 'GuidValue_zero');
        Assert.AreEqual('equal', ReadCardPart(Pg, 87), 'SpanValue_zero');
        Assert.AreEqual('equal', ReadCardPart(Pg, 88), 'WideCodeWord_zero');
        Pg.Close();
    end;

    // AssertEquals of the stored value, on a CardPart (97680).
    [Test]
    procedure CardPart_AssertEquals_Stored()
    var
        Pg: TestPage "LT GFI Cue Part";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = ''Alpha'', Actual = ''0''', ReadCardPart(Pg, 89), 'TextWord_stored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = ''42'', Actual = ''0''', ReadCardPart(Pg, 90), 'TextNumber_stored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = ''R1'', Actual = ''0''', ReadCardPart(Pg, 91), 'CodeWord_stored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = ''7'', Actual = ''0''', ReadCardPart(Pg, 92), 'CodeNumber_stored');
        Assert.AreEqual('equal', ReadCardPart(Pg, 93), 'IntValue_stored');
        Assert.AreEqual('equal', ReadCardPart(Pg, 94), 'IntZero_stored');
        Assert.AreEqual('equal', ReadCardPart(Pg, 95), 'DecValue_stored');
        Assert.AreEqual('equal', ReadCardPart(Pg, 96), 'DecBig_stored');
        Assert.AreEqual('equal', ReadCardPart(Pg, 97), 'OptValue_stored');
        Assert.AreEqual('equal', ReadCardPart(Pg, 98), 'KindValue_stored');
        Assert.AreEqual('equal', ReadCardPart(Pg, 99), 'KindValue_ordinal');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = ''R1'', Actual = ''0''', ReadCardPart(Pg, 100), 'WideCodeWord_stored');
        Assert.AreEqual('equal', ReadCardPart(Pg, 101), 'WideIntValue_stored');
        Pg.Close();
    end;

    // AssertEquals of the text a control outside a cuegroup shows, or another value, on a CardPart (97680).
    [Test]
    procedure CardPart_AssertEquals_Other()
    var
        Pg: TestPage "LT GFI Cue Part";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadCardPart(Pg, 102), 'TextWord_blank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 103), 'TextWord_int');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = ''42'', Actual = ''0''', ReadCardPart(Pg, 104), 'TextNumber_int');
        Assert.AreEqual('equal', ReadCardPart(Pg, 105), 'CodeWord_int');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = ''7'', Actual = ''0''', ReadCardPart(Pg, 106), 'CodeNumber_int');
        Assert.AreEqual('equal', ReadCardPart(Pg, 107), 'IntValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''6'', Actual = ''5''', ReadCardPart(Pg, 108), 'IntValue_other');
        Assert.AreEqual('equal', ReadCardPart(Pg, 109), 'IntValue_decimal');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''6'', Actual = ''5''', ReadCardPart(Pg, 110), 'IntValue_textother');
        Assert.AreEqual('equal', ReadCardPart(Pg, 111), 'IntZero_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadCardPart(Pg, 112), 'IntZero_blank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 113), 'DecValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''1.5'', Actual = ''1.50''', ReadCardPart(Pg, 114), 'DecValue_short');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''2.00'', Actual = ''1.50''', ReadCardPart(Pg, 115), 'DecValue_other');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''1.00'', Actual = ''1.50''', ReadCardPart(Pg, 116), 'DecValue_int');
        Assert.AreEqual('equal', ReadCardPart(Pg, 117), 'DecBig_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''1234.5'', Actual = ''1,234.50''', ReadCardPart(Pg, 118), 'DecBig_plain');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = ''Yes'', Actual = ''0''', ReadCardPart(Pg, 119), 'BoolValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = ''03/03/26'', Actual = ''0''', ReadCardPart(Pg, 120), 'DayValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = ''77'', Actual = ''0''', ReadCardPart(Pg, 121), 'BigValue_text');
        Assert.AreEqual('equal', ReadCardPart(Pg, 122), 'OptValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''Beta'', Actual = ''1''', ReadCardPart(Pg, 123), 'OptValue_name');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''2'', Actual = ''1''', ReadCardPart(Pg, 124), 'OptValue_other');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = ''10:30:00 AM'', Actual = ''0''', ReadCardPart(Pg, 125), 'AtValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = ''03/03/26 10:30 AM'', Actual = ''0''', ReadCardPart(Pg, 126), 'StampValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = ''{0F2E7C52-6E0B-4F51-9C3A-1B2C3D4E5F60}'', Actual = ''0''', ReadCardPart(Pg, 127), 'GuidValue_text');
        Assert.AreEqual('equal', ReadCardPart(Pg, 128), 'KindValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''Beta'', Actual = ''1''', ReadCardPart(Pg, 129), 'KindValue_name');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''2'', Actual = ''1''', ReadCardPart(Pg, 130), 'KindValue_other');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = ''1 minute 30 seconds'', Actual = ''0''', ReadCardPart(Pg, 131), 'SpanValue_text');
        Assert.AreEqual('equal', ReadCardPart(Pg, 132), 'WideCodeWord_int');
        Assert.AreEqual('equal', ReadCardPart(Pg, 133), 'WideIntValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''6'', Actual = ''5''', ReadCardPart(Pg, 134), 'WideIntValue_other');
        Pg.Close();
    end;

    // 1000, -100 and a wide 1000, which Value shows as 999+, on a CardPart (97680).
    [Test]
    procedure CardPart_LongIntegers_TypedReads()
    var
        Pg: TestPage "LT GFI Cue Part";
    begin
        Initialize(true);
        StoreLongIntegers();
        Pg.OpenView();
        Assert.AreEqual('1000', ReadCardPart(Pg, 135), 'IntValueAsInteger');
        Assert.AreEqual('1000', ReadCardPart(Pg, 136), 'IntValueAsDecimal');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 137), 'IntValueAsBoolean');
        Assert.AreEqual('-100', ReadCardPart(Pg, 138), 'IntZeroAsInteger');
        Assert.AreEqual('-100', ReadCardPart(Pg, 139), 'IntZeroAsDecimal');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 140), 'IntZeroAsBoolean');
        Assert.AreEqual('1000', ReadCardPart(Pg, 141), 'WideIntValueAsInteger');
        Assert.AreEqual('1000', ReadCardPart(Pg, 142), 'WideIntValueAsDecimal');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 143), 'WideIntValueAsBoolean');
        Pg.Close();
    end;

    // AsDate of the same numbers, on a CardPart (97680).
    [Test]
    procedure CardPart_LongIntegers_AsDate()
    var
        Pg: TestPage "LT GFI Cue Part";
    begin
        Initialize(true);
        StoreLongIntegers();
        Pg.OpenView();
        Assert.AreEqual('0001-05-14', ReadCardPart(Pg, 144), 'IntValue');
        Assert.AreEqual('error DateInvalid: The date is not valid.', ReadCardPart(Pg, 145), 'IntZero');
        Assert.AreEqual('0001-05-14', ReadCardPart(Pg, 146), 'WideIntValue');
        Pg.Close();
    end;

    // AssertEquals of the stored number, its text and 999+ on the same controls, on a CardPart (97680).
    [Test]
    procedure CardPart_LongIntegers_AssertEquals()
    var
        Pg: TestPage "LT GFI Cue Part";
    begin
        Initialize(true);
        StoreLongIntegers();
        Pg.OpenView();
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1000'', Actual = ''999+''', ReadCardPart(Pg, 147), 'IntValueStored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1000'', Actual = ''999+''', ReadCardPart(Pg, 148), 'IntValueStoredText');
        Assert.AreEqual('equal', ReadCardPart(Pg, 149), 'IntValueShown');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''-100'', Actual = ''999+''', ReadCardPart(Pg, 150), 'IntZeroStored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''-100'', Actual = ''999+''', ReadCardPart(Pg, 151), 'IntZeroStoredText');
        Assert.AreEqual('equal', ReadCardPart(Pg, 152), 'IntZeroShown');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''1000'', Actual = ''999+''', ReadCardPart(Pg, 153), 'WideIntValueStored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''1000'', Actual = ''999+''', ReadCardPart(Pg, 154), 'WideIntValueStoredText');
        Assert.AreEqual('equal', ReadCardPart(Pg, 155), 'WideIntValueShown');
        Pg.Close();
    end;

    // Value of each type with a row of blank values, on a CardPart (97680).
    [Test]
    procedure CardPart_BlankRow_Value()
    var
        Pg: TestPage "LT GFI Cue Part";
    begin
        Initialize(false);
        Pg.OpenView();
        Assert.AreEqual('0', ReadCardPart(Pg, 156), 'TextWordValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 157), 'TextNumberValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 158), 'CodeWordValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 159), 'CodeNumberValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 160), 'IntValueValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 161), 'IntZeroValue');
        Assert.AreEqual('0.00', ReadCardPart(Pg, 162), 'DecValueValue');
        Assert.AreEqual('0.00', ReadCardPart(Pg, 163), 'DecBigValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 164), 'BoolValueValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 165), 'DayValueValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 166), 'BigValueValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 167), 'OptValueValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 168), 'AtValueValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 169), 'StampValueValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 170), 'GuidValueValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 171), 'KindValueValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 172), 'SpanValueValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 173), 'WideCodeWordValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 174), 'WideIntValueValue');
        Pg.Close();
    end;

    // AsInteger of each type with a row of blank values, on a CardPart (97680).
    [Test]
    procedure CardPart_BlankRow_AsInteger()
    var
        Pg: TestPage "LT GFI Cue Part";
    begin
        Initialize(false);
        Pg.OpenView();
        Assert.AreEqual('0', ReadCardPart(Pg, 175), 'TextWord');
        Assert.AreEqual('0', ReadCardPart(Pg, 176), 'TextNumber');
        Assert.AreEqual('0', ReadCardPart(Pg, 177), 'CodeWord');
        Assert.AreEqual('0', ReadCardPart(Pg, 178), 'CodeNumber');
        Assert.AreEqual('0', ReadCardPart(Pg, 179), 'IntValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 180), 'IntZero');
        Assert.AreEqual('0', ReadCardPart(Pg, 181), 'DecValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 182), 'DecBig');
        Assert.AreEqual('0', ReadCardPart(Pg, 183), 'BoolValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 184), 'DayValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 185), 'BigValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 186), 'OptValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 187), 'AtValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 188), 'StampValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 189), 'GuidValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 190), 'KindValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 191), 'SpanValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 192), 'WideCodeWord');
        Assert.AreEqual('0', ReadCardPart(Pg, 193), 'WideIntValue');
        Pg.Close();
    end;

    // AssertEquals of '0' and of an empty text with a row of blank values, on a CardPart (97680).
    [Test]
    procedure CardPart_BlankRow_AssertEquals()
    var
        Pg: TestPage "LT GFI Cue Part";
    begin
        Initialize(false);
        Pg.OpenView();
        Assert.AreEqual('equal', ReadCardPart(Pg, 194), 'TextWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadCardPart(Pg, 195), 'TextWordBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 196), 'TextNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''', ReadCardPart(Pg, 197), 'TextNumberBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 198), 'CodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''', ReadCardPart(Pg, 199), 'CodeWordBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 200), 'CodeNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''', ReadCardPart(Pg, 201), 'CodeNumberBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 202), 'IntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 203), 'IntValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 204), 'IntZeroZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadCardPart(Pg, 205), 'IntZeroBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0'', Actual = ''0.00''', ReadCardPart(Pg, 206), 'DecValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0.00''', ReadCardPart(Pg, 207), 'DecValueBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''0'', Actual = ''0.00''', ReadCardPart(Pg, 208), 'DecBigZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0.00''', ReadCardPart(Pg, 209), 'DecBigBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 210), 'BoolValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 211), 'BoolValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 212), 'DayValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 213), 'DayValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 214), 'BigValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 215), 'BigValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 216), 'OptValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 217), 'OptValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 218), 'AtValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 219), 'AtValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 220), 'StampValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 221), 'StampValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 222), 'GuidValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 223), 'GuidValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 224), 'KindValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 225), 'KindValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 226), 'SpanValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 227), 'SpanValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 228), 'WideCodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''', ReadCardPart(Pg, 229), 'WideCodeWordBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 230), 'WideIntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 231), 'WideIntValueBlank');
        Pg.Close();
    end;

    // Value of each type with no row, on a CardPart (97680).
    [Test]
    procedure CardPart_NoRow_Value()
    var
        Pg: TestPage "LT GFI Cue Part";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('0', ReadCardPart(Pg, 232), 'TextWordValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 233), 'TextNumberValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 234), 'CodeWordValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 235), 'CodeNumberValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 236), 'IntValueValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 237), 'IntZeroValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 238), 'DecValueValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 239), 'DecBigValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 240), 'BoolValueValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 241), 'DayValueValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 242), 'BigValueValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 243), 'OptValueValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 244), 'AtValueValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 245), 'StampValueValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 246), 'GuidValueValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 247), 'KindValueValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 248), 'SpanValueValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 249), 'WideCodeWordValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 250), 'WideIntValueValue');
        Pg.Close();
    end;

    // AsInteger of each type with no row, on a CardPart (97680).
    [Test]
    procedure CardPart_NoRow_AsInteger()
    var
        Pg: TestPage "LT GFI Cue Part";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('0', ReadCardPart(Pg, 251), 'TextWord');
        Assert.AreEqual('0', ReadCardPart(Pg, 252), 'TextNumber');
        Assert.AreEqual('0', ReadCardPart(Pg, 253), 'CodeWord');
        Assert.AreEqual('0', ReadCardPart(Pg, 254), 'CodeNumber');
        Assert.AreEqual('0', ReadCardPart(Pg, 255), 'IntValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 256), 'IntZero');
        Assert.AreEqual('0', ReadCardPart(Pg, 257), 'DecValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 258), 'DecBig');
        Assert.AreEqual('0', ReadCardPart(Pg, 259), 'BoolValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 260), 'DayValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 261), 'BigValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 262), 'OptValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 263), 'AtValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 264), 'StampValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 265), 'GuidValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 266), 'KindValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 267), 'SpanValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 268), 'WideCodeWord');
        Assert.AreEqual('0', ReadCardPart(Pg, 269), 'WideIntValue');
        Pg.Close();
    end;

    // AssertEquals of '0' and of an empty text with no row, on a CardPart (97680).
    [Test]
    procedure CardPart_NoRow_AssertEquals()
    var
        Pg: TestPage "LT GFI Cue Part";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('equal', ReadCardPart(Pg, 270), 'TextWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadCardPart(Pg, 271), 'TextWordBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 272), 'TextNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''', ReadCardPart(Pg, 273), 'TextNumberBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 274), 'CodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''', ReadCardPart(Pg, 275), 'CodeWordBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 276), 'CodeNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''', ReadCardPart(Pg, 277), 'CodeNumberBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 278), 'IntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 279), 'IntValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 280), 'IntZeroZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadCardPart(Pg, 281), 'IntZeroBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 282), 'DecValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 283), 'DecValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 284), 'DecBigZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0''', ReadCardPart(Pg, 285), 'DecBigBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 286), 'BoolValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 287), 'BoolValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 288), 'DayValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 289), 'DayValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 290), 'BigValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 291), 'BigValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 292), 'OptValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 293), 'OptValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 294), 'AtValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 295), 'AtValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 296), 'StampValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 297), 'StampValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 298), 'GuidValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 299), 'GuidValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 300), 'KindValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 301), 'KindValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 302), 'SpanValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 303), 'SpanValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 304), 'WideCodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''', ReadCardPart(Pg, 305), 'WideCodeWordBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 306), 'WideIntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 307), 'WideIntValueBlank');
        Pg.Close();
    end;

    // AsInteger of a field of each type in a cuegroup, on a ListPart (97681).
    [Test]
    procedure ListPart_AsInteger_EachType()
    var
        Pg: TestPage "LT GFI Cue List Part";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('0', ReadListPart(Pg, 1), 'TextWord');
        Assert.AreEqual('0', ReadListPart(Pg, 2), 'TextNumber');
        Assert.AreEqual('0', ReadListPart(Pg, 3), 'CodeWord');
        Assert.AreEqual('0', ReadListPart(Pg, 4), 'CodeNumber');
        Assert.AreEqual('5', ReadListPart(Pg, 5), 'IntValue');
        Assert.AreEqual('0', ReadListPart(Pg, 6), 'IntZero');
        Assert.AreEqual('2', ReadListPart(Pg, 7), 'DecValue');
        Assert.AreEqual('1234', ReadListPart(Pg, 8), 'DecBig');
        Assert.AreEqual('0', ReadListPart(Pg, 9), 'BoolValue');
        Assert.AreEqual('0', ReadListPart(Pg, 10), 'DayValue');
        Assert.AreEqual('0', ReadListPart(Pg, 11), 'BigValue');
        Assert.AreEqual('1', ReadListPart(Pg, 12), 'OptValue');
        Assert.AreEqual('0', ReadListPart(Pg, 13), 'AtValue');
        Assert.AreEqual('0', ReadListPart(Pg, 14), 'StampValue');
        Assert.AreEqual('0', ReadListPart(Pg, 15), 'GuidValue');
        Assert.AreEqual('1', ReadListPart(Pg, 16), 'KindValue');
        Assert.AreEqual('0', ReadListPart(Pg, 17), 'SpanValue');
        Assert.AreEqual('0', ReadListPart(Pg, 18), 'WideCodeWord');
        Assert.AreEqual('5', ReadListPart(Pg, 19), 'WideIntValue');
        Pg.Close();
    end;

    // AsDecimal of a field of each type in a cuegroup, on a ListPart (97681).
    [Test]
    procedure ListPart_AsDecimal_EachType()
    var
        Pg: TestPage "LT GFI Cue List Part";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('0', ReadListPart(Pg, 20), 'TextWord');
        Assert.AreEqual('0', ReadListPart(Pg, 21), 'TextNumber');
        Assert.AreEqual('0', ReadListPart(Pg, 22), 'CodeWord');
        Assert.AreEqual('0', ReadListPart(Pg, 23), 'CodeNumber');
        Assert.AreEqual('5', ReadListPart(Pg, 24), 'IntValue');
        Assert.AreEqual('0', ReadListPart(Pg, 25), 'IntZero');
        Assert.AreEqual('1.5', ReadListPart(Pg, 26), 'DecValue');
        Assert.AreEqual('1234.5', ReadListPart(Pg, 27), 'DecBig');
        Assert.AreEqual('0', ReadListPart(Pg, 28), 'BoolValue');
        Assert.AreEqual('0', ReadListPart(Pg, 29), 'DayValue');
        Assert.AreEqual('0', ReadListPart(Pg, 30), 'BigValue');
        Assert.AreEqual('1', ReadListPart(Pg, 31), 'OptValue');
        Assert.AreEqual('0', ReadListPart(Pg, 32), 'AtValue');
        Assert.AreEqual('0', ReadListPart(Pg, 33), 'StampValue');
        Assert.AreEqual('0', ReadListPart(Pg, 34), 'GuidValue');
        Assert.AreEqual('1', ReadListPart(Pg, 35), 'KindValue');
        Assert.AreEqual('0', ReadListPart(Pg, 36), 'SpanValue');
        Assert.AreEqual('0', ReadListPart(Pg, 37), 'WideCodeWord');
        Assert.AreEqual('5', ReadListPart(Pg, 38), 'WideIntValue');
        Pg.Close();
    end;

    // AsBoolean of a field of each type in a cuegroup, on a ListPart (97681).
    [Test]
    procedure ListPart_AsBoolean_EachType()
    var
        Pg: TestPage "LT GFI Cue List Part";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 39), 'TextWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 40), 'TextNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 41), 'CodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 42), 'CodeNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 43), 'IntValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 44), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.', ReadListPart(Pg, 45), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.', ReadListPart(Pg, 46), 'DecBig');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 47), 'BoolValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 48), 'DayValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 49), 'BigValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 50), 'OptValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 51), 'AtValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 52), 'StampValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 53), 'GuidValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 54), 'KindValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 55), 'SpanValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 56), 'WideCodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 57), 'WideIntValue');
        Pg.Close();
    end;

    // AsDate of a field of each type that Value shows as 0 in a cuegroup, on a ListPart (97681).
    [Test]
    procedure ListPart_AsDate_TypesShownAsZero()
    var
        Pg: TestPage "LT GFI Cue List Part";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('', ReadListPart(Pg, 58), 'TextWord');
        Assert.AreEqual('', ReadListPart(Pg, 59), 'TextNumber');
        Assert.AreEqual('', ReadListPart(Pg, 60), 'CodeWord');
        Assert.AreEqual('', ReadListPart(Pg, 61), 'CodeNumber');
        Assert.AreEqual('', ReadListPart(Pg, 62), 'BoolValue');
        Assert.AreEqual('', ReadListPart(Pg, 63), 'DayValue');
        Assert.AreEqual('', ReadListPart(Pg, 64), 'BigValue');
        Assert.AreEqual('', ReadListPart(Pg, 65), 'AtValue');
        Assert.AreEqual('', ReadListPart(Pg, 66), 'StampValue');
        Assert.AreEqual('', ReadListPart(Pg, 67), 'GuidValue');
        Assert.AreEqual('', ReadListPart(Pg, 68), 'SpanValue');
        Assert.AreEqual('', ReadListPart(Pg, 69), 'WideCodeWord');
        Pg.Close();
    end;

    // AsDate of an Integer, a Decimal, an Option and an Enum field in a cuegroup, on a ListPart (97681).
    [Test]
    procedure ListPart_AsDate_Numbers()
    var
        Pg: TestPage "LT GFI Cue List Part";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error DateInvalid: The date is not valid.', ReadListPart(Pg, 70), 'IntValue');
        Assert.AreEqual('', ReadListPart(Pg, 71), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.', ReadListPart(Pg, 72), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.', ReadListPart(Pg, 73), 'DecBig');
        Assert.AreEqual('0001-01-02', ReadListPart(Pg, 74), 'OptValue');
        Assert.AreEqual('0001-01-02', ReadListPart(Pg, 75), 'KindValue');
        Assert.AreEqual('error DateInvalid: The date is not valid.', ReadListPart(Pg, 76), 'WideIntValue');
        Pg.Close();
    end;

    // AssertEquals of '0', which Value shows, on a ListPart (97681).
    [Test]
    procedure ListPart_AssertEquals_Zero()
    var
        Pg: TestPage "LT GFI Cue List Part";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('equal', ReadListPart(Pg, 77), 'TextWord_zero');
        Assert.AreEqual('equal', ReadListPart(Pg, 78), 'TextNumber_zero');
        Assert.AreEqual('equal', ReadListPart(Pg, 79), 'CodeWord_zero');
        Assert.AreEqual('equal', ReadListPart(Pg, 80), 'CodeNumber_zero');
        Assert.AreEqual('equal', ReadListPart(Pg, 81), 'BoolValue_zero');
        Assert.AreEqual('equal', ReadListPart(Pg, 82), 'DayValue_zero');
        Assert.AreEqual('equal', ReadListPart(Pg, 83), 'BigValue_zero');
        Assert.AreEqual('equal', ReadListPart(Pg, 84), 'AtValue_zero');
        Assert.AreEqual('equal', ReadListPart(Pg, 85), 'StampValue_zero');
        Assert.AreEqual('equal', ReadListPart(Pg, 86), 'GuidValue_zero');
        Assert.AreEqual('equal', ReadListPart(Pg, 87), 'SpanValue_zero');
        Assert.AreEqual('equal', ReadListPart(Pg, 88), 'WideCodeWord_zero');
        Pg.Close();
    end;

    // AssertEquals of the stored value, on a ListPart (97681).
    [Test]
    procedure ListPart_AssertEquals_Stored()
    var
        Pg: TestPage "LT GFI Cue List Part";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = ''Alpha'', Actual = ''0''', ReadListPart(Pg, 89), 'TextWord_stored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = ''42'', Actual = ''0''', ReadListPart(Pg, 90), 'TextNumber_stored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = ''R1'', Actual = ''0''', ReadListPart(Pg, 91), 'CodeWord_stored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = ''7'', Actual = ''0''', ReadListPart(Pg, 92), 'CodeNumber_stored');
        Assert.AreEqual('equal', ReadListPart(Pg, 93), 'IntValue_stored');
        Assert.AreEqual('equal', ReadListPart(Pg, 94), 'IntZero_stored');
        Assert.AreEqual('equal', ReadListPart(Pg, 95), 'DecValue_stored');
        Assert.AreEqual('equal', ReadListPart(Pg, 96), 'DecBig_stored');
        Assert.AreEqual('equal', ReadListPart(Pg, 97), 'OptValue_stored');
        Assert.AreEqual('equal', ReadListPart(Pg, 98), 'KindValue_stored');
        Assert.AreEqual('equal', ReadListPart(Pg, 99), 'KindValue_ordinal');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = ''R1'', Actual = ''0''', ReadListPart(Pg, 100), 'WideCodeWord_stored');
        Assert.AreEqual('equal', ReadListPart(Pg, 101), 'WideIntValue_stored');
        Pg.Close();
    end;

    // AssertEquals of the text a control outside a cuegroup shows, or another value, on a ListPart (97681).
    [Test]
    procedure ListPart_AssertEquals_Other()
    var
        Pg: TestPage "LT GFI Cue List Part";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadListPart(Pg, 102), 'TextWord_blank');
        Assert.AreEqual('equal', ReadListPart(Pg, 103), 'TextWord_int');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = ''42'', Actual = ''0''', ReadListPart(Pg, 104), 'TextNumber_int');
        Assert.AreEqual('equal', ReadListPart(Pg, 105), 'CodeWord_int');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = ''7'', Actual = ''0''', ReadListPart(Pg, 106), 'CodeNumber_int');
        Assert.AreEqual('equal', ReadListPart(Pg, 107), 'IntValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''6'', Actual = ''5''', ReadListPart(Pg, 108), 'IntValue_other');
        Assert.AreEqual('equal', ReadListPart(Pg, 109), 'IntValue_decimal');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''6'', Actual = ''5''', ReadListPart(Pg, 110), 'IntValue_textother');
        Assert.AreEqual('equal', ReadListPart(Pg, 111), 'IntZero_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadListPart(Pg, 112), 'IntZero_blank');
        Assert.AreEqual('equal', ReadListPart(Pg, 113), 'DecValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''1.5'', Actual = ''1.50''', ReadListPart(Pg, 114), 'DecValue_short');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''2.00'', Actual = ''1.50''', ReadListPart(Pg, 115), 'DecValue_other');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''1.00'', Actual = ''1.50''', ReadListPart(Pg, 116), 'DecValue_int');
        Assert.AreEqual('equal', ReadListPart(Pg, 117), 'DecBig_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''1234.5'', Actual = ''1,234.50''', ReadListPart(Pg, 118), 'DecBig_plain');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = ''Yes'', Actual = ''0''', ReadListPart(Pg, 119), 'BoolValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = ''03/03/26'', Actual = ''0''', ReadListPart(Pg, 120), 'DayValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = ''77'', Actual = ''0''', ReadListPart(Pg, 121), 'BigValue_text');
        Assert.AreEqual('equal', ReadListPart(Pg, 122), 'OptValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''Beta'', Actual = ''1''', ReadListPart(Pg, 123), 'OptValue_name');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''2'', Actual = ''1''', ReadListPart(Pg, 124), 'OptValue_other');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = ''10:30:00 AM'', Actual = ''0''', ReadListPart(Pg, 125), 'AtValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = ''03/03/26 10:30 AM'', Actual = ''0''', ReadListPart(Pg, 126), 'StampValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = ''{0F2E7C52-6E0B-4F51-9C3A-1B2C3D4E5F60}'', Actual = ''0''', ReadListPart(Pg, 127), 'GuidValue_text');
        Assert.AreEqual('equal', ReadListPart(Pg, 128), 'KindValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''Beta'', Actual = ''1''', ReadListPart(Pg, 129), 'KindValue_name');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''2'', Actual = ''1''', ReadListPart(Pg, 130), 'KindValue_other');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = ''1 minute 30 seconds'', Actual = ''0''', ReadListPart(Pg, 131), 'SpanValue_text');
        Assert.AreEqual('equal', ReadListPart(Pg, 132), 'WideCodeWord_int');
        Assert.AreEqual('equal', ReadListPart(Pg, 133), 'WideIntValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''6'', Actual = ''5''', ReadListPart(Pg, 134), 'WideIntValue_other');
        Pg.Close();
    end;

    // 1000, -100 and a wide 1000, which Value shows as 999+, on a ListPart (97681).
    [Test]
    procedure ListPart_LongIntegers_TypedReads()
    var
        Pg: TestPage "LT GFI Cue List Part";
    begin
        Initialize(true);
        StoreLongIntegers();
        Pg.OpenView();
        Assert.AreEqual('1000', ReadListPart(Pg, 135), 'IntValueAsInteger');
        Assert.AreEqual('1000', ReadListPart(Pg, 136), 'IntValueAsDecimal');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 137), 'IntValueAsBoolean');
        Assert.AreEqual('-100', ReadListPart(Pg, 138), 'IntZeroAsInteger');
        Assert.AreEqual('-100', ReadListPart(Pg, 139), 'IntZeroAsDecimal');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 140), 'IntZeroAsBoolean');
        Assert.AreEqual('1000', ReadListPart(Pg, 141), 'WideIntValueAsInteger');
        Assert.AreEqual('1000', ReadListPart(Pg, 142), 'WideIntValueAsDecimal');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 143), 'WideIntValueAsBoolean');
        Pg.Close();
    end;

    // AsDate of the same numbers, on a ListPart (97681).
    [Test]
    procedure ListPart_LongIntegers_AsDate()
    var
        Pg: TestPage "LT GFI Cue List Part";
    begin
        Initialize(true);
        StoreLongIntegers();
        Pg.OpenView();
        Assert.AreEqual('0001-05-14', ReadListPart(Pg, 144), 'IntValue');
        Assert.AreEqual('error DateInvalid: The date is not valid.', ReadListPart(Pg, 145), 'IntZero');
        Assert.AreEqual('0001-05-14', ReadListPart(Pg, 146), 'WideIntValue');
        Pg.Close();
    end;

    // AssertEquals of the stored number, its text and 999+ on the same controls, on a ListPart (97681).
    [Test]
    procedure ListPart_LongIntegers_AssertEquals()
    var
        Pg: TestPage "LT GFI Cue List Part";
    begin
        Initialize(true);
        StoreLongIntegers();
        Pg.OpenView();
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1000'', Actual = ''999+''', ReadListPart(Pg, 147), 'IntValueStored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1000'', Actual = ''999+''', ReadListPart(Pg, 148), 'IntValueStoredText');
        Assert.AreEqual('equal', ReadListPart(Pg, 149), 'IntValueShown');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''-100'', Actual = ''999+''', ReadListPart(Pg, 150), 'IntZeroStored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''-100'', Actual = ''999+''', ReadListPart(Pg, 151), 'IntZeroStoredText');
        Assert.AreEqual('equal', ReadListPart(Pg, 152), 'IntZeroShown');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''1000'', Actual = ''999+''', ReadListPart(Pg, 153), 'WideIntValueStored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''1000'', Actual = ''999+''', ReadListPart(Pg, 154), 'WideIntValueStoredText');
        Assert.AreEqual('equal', ReadListPart(Pg, 155), 'WideIntValueShown');
        Pg.Close();
    end;

    // Value of each type with a row of blank values, on a ListPart (97681).
    [Test]
    procedure ListPart_BlankRow_Value()
    var
        Pg: TestPage "LT GFI Cue List Part";
    begin
        Initialize(false);
        Pg.OpenView();
        Assert.AreEqual('0', ReadListPart(Pg, 156), 'TextWordValue');
        Assert.AreEqual('0', ReadListPart(Pg, 157), 'TextNumberValue');
        Assert.AreEqual('0', ReadListPart(Pg, 158), 'CodeWordValue');
        Assert.AreEqual('0', ReadListPart(Pg, 159), 'CodeNumberValue');
        Assert.AreEqual('0', ReadListPart(Pg, 160), 'IntValueValue');
        Assert.AreEqual('0', ReadListPart(Pg, 161), 'IntZeroValue');
        Assert.AreEqual('0.00', ReadListPart(Pg, 162), 'DecValueValue');
        Assert.AreEqual('0.00', ReadListPart(Pg, 163), 'DecBigValue');
        Assert.AreEqual('0', ReadListPart(Pg, 164), 'BoolValueValue');
        Assert.AreEqual('0', ReadListPart(Pg, 165), 'DayValueValue');
        Assert.AreEqual('0', ReadListPart(Pg, 166), 'BigValueValue');
        Assert.AreEqual('0', ReadListPart(Pg, 167), 'OptValueValue');
        Assert.AreEqual('0', ReadListPart(Pg, 168), 'AtValueValue');
        Assert.AreEqual('0', ReadListPart(Pg, 169), 'StampValueValue');
        Assert.AreEqual('0', ReadListPart(Pg, 170), 'GuidValueValue');
        Assert.AreEqual('0', ReadListPart(Pg, 171), 'KindValueValue');
        Assert.AreEqual('0', ReadListPart(Pg, 172), 'SpanValueValue');
        Assert.AreEqual('0', ReadListPart(Pg, 173), 'WideCodeWordValue');
        Assert.AreEqual('0', ReadListPart(Pg, 174), 'WideIntValueValue');
        Pg.Close();
    end;

    // AsInteger of each type with a row of blank values, on a ListPart (97681).
    [Test]
    procedure ListPart_BlankRow_AsInteger()
    var
        Pg: TestPage "LT GFI Cue List Part";
    begin
        Initialize(false);
        Pg.OpenView();
        Assert.AreEqual('0', ReadListPart(Pg, 175), 'TextWord');
        Assert.AreEqual('0', ReadListPart(Pg, 176), 'TextNumber');
        Assert.AreEqual('0', ReadListPart(Pg, 177), 'CodeWord');
        Assert.AreEqual('0', ReadListPart(Pg, 178), 'CodeNumber');
        Assert.AreEqual('0', ReadListPart(Pg, 179), 'IntValue');
        Assert.AreEqual('0', ReadListPart(Pg, 180), 'IntZero');
        Assert.AreEqual('0', ReadListPart(Pg, 181), 'DecValue');
        Assert.AreEqual('0', ReadListPart(Pg, 182), 'DecBig');
        Assert.AreEqual('0', ReadListPart(Pg, 183), 'BoolValue');
        Assert.AreEqual('0', ReadListPart(Pg, 184), 'DayValue');
        Assert.AreEqual('0', ReadListPart(Pg, 185), 'BigValue');
        Assert.AreEqual('0', ReadListPart(Pg, 186), 'OptValue');
        Assert.AreEqual('0', ReadListPart(Pg, 187), 'AtValue');
        Assert.AreEqual('0', ReadListPart(Pg, 188), 'StampValue');
        Assert.AreEqual('0', ReadListPart(Pg, 189), 'GuidValue');
        Assert.AreEqual('0', ReadListPart(Pg, 190), 'KindValue');
        Assert.AreEqual('0', ReadListPart(Pg, 191), 'SpanValue');
        Assert.AreEqual('0', ReadListPart(Pg, 192), 'WideCodeWord');
        Assert.AreEqual('0', ReadListPart(Pg, 193), 'WideIntValue');
        Pg.Close();
    end;

    // AssertEquals of '0' and of an empty text with a row of blank values, on a ListPart (97681).
    [Test]
    procedure ListPart_BlankRow_AssertEquals()
    var
        Pg: TestPage "LT GFI Cue List Part";
    begin
        Initialize(false);
        Pg.OpenView();
        Assert.AreEqual('equal', ReadListPart(Pg, 194), 'TextWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadListPart(Pg, 195), 'TextWordBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 196), 'TextNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''', ReadListPart(Pg, 197), 'TextNumberBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 198), 'CodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''', ReadListPart(Pg, 199), 'CodeWordBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 200), 'CodeNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''', ReadListPart(Pg, 201), 'CodeNumberBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 202), 'IntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 203), 'IntValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 204), 'IntZeroZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadListPart(Pg, 205), 'IntZeroBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0'', Actual = ''0.00''', ReadListPart(Pg, 206), 'DecValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0.00''', ReadListPart(Pg, 207), 'DecValueBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''0'', Actual = ''0.00''', ReadListPart(Pg, 208), 'DecBigZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0.00''', ReadListPart(Pg, 209), 'DecBigBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 210), 'BoolValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 211), 'BoolValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 212), 'DayValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 213), 'DayValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 214), 'BigValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 215), 'BigValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 216), 'OptValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 217), 'OptValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 218), 'AtValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 219), 'AtValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 220), 'StampValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 221), 'StampValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 222), 'GuidValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 223), 'GuidValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 224), 'KindValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 225), 'KindValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 226), 'SpanValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 227), 'SpanValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 228), 'WideCodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''', ReadListPart(Pg, 229), 'WideCodeWordBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 230), 'WideIntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 231), 'WideIntValueBlank');
        Pg.Close();
    end;

    // Value of each type with no row, on a ListPart (97681).
    [Test]
    procedure ListPart_NoRow_Value()
    var
        Pg: TestPage "LT GFI Cue List Part";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('0', ReadListPart(Pg, 232), 'TextWordValue');
        Assert.AreEqual('0', ReadListPart(Pg, 233), 'TextNumberValue');
        Assert.AreEqual('0', ReadListPart(Pg, 234), 'CodeWordValue');
        Assert.AreEqual('0', ReadListPart(Pg, 235), 'CodeNumberValue');
        Assert.AreEqual('0', ReadListPart(Pg, 236), 'IntValueValue');
        Assert.AreEqual('0', ReadListPart(Pg, 237), 'IntZeroValue');
        Assert.AreEqual('0', ReadListPart(Pg, 238), 'DecValueValue');
        Assert.AreEqual('0', ReadListPart(Pg, 239), 'DecBigValue');
        Assert.AreEqual('0', ReadListPart(Pg, 240), 'BoolValueValue');
        Assert.AreEqual('0', ReadListPart(Pg, 241), 'DayValueValue');
        Assert.AreEqual('0', ReadListPart(Pg, 242), 'BigValueValue');
        Assert.AreEqual('0', ReadListPart(Pg, 243), 'OptValueValue');
        Assert.AreEqual('0', ReadListPart(Pg, 244), 'AtValueValue');
        Assert.AreEqual('0', ReadListPart(Pg, 245), 'StampValueValue');
        Assert.AreEqual('0', ReadListPart(Pg, 246), 'GuidValueValue');
        Assert.AreEqual('0', ReadListPart(Pg, 247), 'KindValueValue');
        Assert.AreEqual('0', ReadListPart(Pg, 248), 'SpanValueValue');
        Assert.AreEqual('0', ReadListPart(Pg, 249), 'WideCodeWordValue');
        Assert.AreEqual('0', ReadListPart(Pg, 250), 'WideIntValueValue');
        Pg.Close();
    end;

    // AsInteger of each type with no row, on a ListPart (97681).
    [Test]
    procedure ListPart_NoRow_AsInteger()
    var
        Pg: TestPage "LT GFI Cue List Part";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('0', ReadListPart(Pg, 251), 'TextWord');
        Assert.AreEqual('0', ReadListPart(Pg, 252), 'TextNumber');
        Assert.AreEqual('0', ReadListPart(Pg, 253), 'CodeWord');
        Assert.AreEqual('0', ReadListPart(Pg, 254), 'CodeNumber');
        Assert.AreEqual('0', ReadListPart(Pg, 255), 'IntValue');
        Assert.AreEqual('0', ReadListPart(Pg, 256), 'IntZero');
        Assert.AreEqual('0', ReadListPart(Pg, 257), 'DecValue');
        Assert.AreEqual('0', ReadListPart(Pg, 258), 'DecBig');
        Assert.AreEqual('0', ReadListPart(Pg, 259), 'BoolValue');
        Assert.AreEqual('0', ReadListPart(Pg, 260), 'DayValue');
        Assert.AreEqual('0', ReadListPart(Pg, 261), 'BigValue');
        Assert.AreEqual('0', ReadListPart(Pg, 262), 'OptValue');
        Assert.AreEqual('0', ReadListPart(Pg, 263), 'AtValue');
        Assert.AreEqual('0', ReadListPart(Pg, 264), 'StampValue');
        Assert.AreEqual('0', ReadListPart(Pg, 265), 'GuidValue');
        Assert.AreEqual('0', ReadListPart(Pg, 266), 'KindValue');
        Assert.AreEqual('0', ReadListPart(Pg, 267), 'SpanValue');
        Assert.AreEqual('0', ReadListPart(Pg, 268), 'WideCodeWord');
        Assert.AreEqual('0', ReadListPart(Pg, 269), 'WideIntValue');
        Pg.Close();
    end;

    // AssertEquals of '0' and of an empty text with no row, on a ListPart (97681).
    [Test]
    procedure ListPart_NoRow_AssertEquals()
    var
        Pg: TestPage "LT GFI Cue List Part";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('equal', ReadListPart(Pg, 270), 'TextWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadListPart(Pg, 271), 'TextWordBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 272), 'TextNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''', ReadListPart(Pg, 273), 'TextNumberBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 274), 'CodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''', ReadListPart(Pg, 275), 'CodeWordBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 276), 'CodeNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''', ReadListPart(Pg, 277), 'CodeNumberBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 278), 'IntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 279), 'IntValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 280), 'IntZeroZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadListPart(Pg, 281), 'IntZeroBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 282), 'DecValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 283), 'DecValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 284), 'DecBigZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0''', ReadListPart(Pg, 285), 'DecBigBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 286), 'BoolValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 287), 'BoolValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 288), 'DayValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 289), 'DayValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 290), 'BigValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 291), 'BigValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 292), 'OptValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 293), 'OptValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 294), 'AtValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 295), 'AtValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 296), 'StampValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 297), 'StampValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 298), 'GuidValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 299), 'GuidValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 300), 'KindValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 301), 'KindValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 302), 'SpanValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 303), 'SpanValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 304), 'WideCodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''', ReadListPart(Pg, 305), 'WideCodeWordBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 306), 'WideIntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 307), 'WideIntValueBlank');
        Pg.Close();
    end;

    // AsInteger of a field of each type in a cuegroup, on a List (97682).
    [Test]
    procedure List_AsInteger_EachType()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('0', ReadList(Pg, 1), 'TextWord');
        Assert.AreEqual('0', ReadList(Pg, 2), 'TextNumber');
        Assert.AreEqual('0', ReadList(Pg, 3), 'CodeWord');
        Assert.AreEqual('0', ReadList(Pg, 4), 'CodeNumber');
        Assert.AreEqual('5', ReadList(Pg, 5), 'IntValue');
        Assert.AreEqual('0', ReadList(Pg, 6), 'IntZero');
        Assert.AreEqual('2', ReadList(Pg, 7), 'DecValue');
        Assert.AreEqual('1234', ReadList(Pg, 8), 'DecBig');
        Assert.AreEqual('0', ReadList(Pg, 9), 'BoolValue');
        Assert.AreEqual('0', ReadList(Pg, 10), 'DayValue');
        Assert.AreEqual('0', ReadList(Pg, 11), 'BigValue');
        Assert.AreEqual('1', ReadList(Pg, 12), 'OptValue');
        Assert.AreEqual('0', ReadList(Pg, 13), 'AtValue');
        Assert.AreEqual('0', ReadList(Pg, 14), 'StampValue');
        Assert.AreEqual('0', ReadList(Pg, 15), 'GuidValue');
        Assert.AreEqual('1', ReadList(Pg, 16), 'KindValue');
        Assert.AreEqual('0', ReadList(Pg, 17), 'SpanValue');
        Assert.AreEqual('0', ReadList(Pg, 18), 'WideCodeWord');
        Assert.AreEqual('5', ReadList(Pg, 19), 'WideIntValue');
        Pg.Close();
    end;

    // AsDecimal of a field of each type in a cuegroup, on a List (97682).
    [Test]
    procedure List_AsDecimal_EachType()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('0', ReadList(Pg, 20), 'TextWord');
        Assert.AreEqual('0', ReadList(Pg, 21), 'TextNumber');
        Assert.AreEqual('0', ReadList(Pg, 22), 'CodeWord');
        Assert.AreEqual('0', ReadList(Pg, 23), 'CodeNumber');
        Assert.AreEqual('5', ReadList(Pg, 24), 'IntValue');
        Assert.AreEqual('0', ReadList(Pg, 25), 'IntZero');
        Assert.AreEqual('1.5', ReadList(Pg, 26), 'DecValue');
        Assert.AreEqual('1234.5', ReadList(Pg, 27), 'DecBig');
        Assert.AreEqual('0', ReadList(Pg, 28), 'BoolValue');
        Assert.AreEqual('0', ReadList(Pg, 29), 'DayValue');
        Assert.AreEqual('0', ReadList(Pg, 30), 'BigValue');
        Assert.AreEqual('1', ReadList(Pg, 31), 'OptValue');
        Assert.AreEqual('0', ReadList(Pg, 32), 'AtValue');
        Assert.AreEqual('0', ReadList(Pg, 33), 'StampValue');
        Assert.AreEqual('0', ReadList(Pg, 34), 'GuidValue');
        Assert.AreEqual('1', ReadList(Pg, 35), 'KindValue');
        Assert.AreEqual('0', ReadList(Pg, 36), 'SpanValue');
        Assert.AreEqual('0', ReadList(Pg, 37), 'WideCodeWord');
        Assert.AreEqual('5', ReadList(Pg, 38), 'WideIntValue');
        Pg.Close();
    end;

    // AsBoolean of a field of each type in a cuegroup, on a List (97682).
    [Test]
    procedure List_AsBoolean_EachType()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 39), 'TextWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 40), 'TextNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 41), 'CodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 42), 'CodeNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 43), 'IntValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 44), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.', ReadList(Pg, 45), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.', ReadList(Pg, 46), 'DecBig');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 47), 'BoolValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 48), 'DayValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 49), 'BigValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 50), 'OptValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 51), 'AtValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 52), 'StampValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 53), 'GuidValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 54), 'KindValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 55), 'SpanValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 56), 'WideCodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 57), 'WideIntValue');
        Pg.Close();
    end;

    // AsDate of a field of each type that Value shows as 0 in a cuegroup, on a List (97682).
    [Test]
    procedure List_AsDate_TypesShownAsZero()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('', ReadList(Pg, 58), 'TextWord');
        Assert.AreEqual('', ReadList(Pg, 59), 'TextNumber');
        Assert.AreEqual('', ReadList(Pg, 60), 'CodeWord');
        Assert.AreEqual('', ReadList(Pg, 61), 'CodeNumber');
        Assert.AreEqual('', ReadList(Pg, 62), 'BoolValue');
        Assert.AreEqual('', ReadList(Pg, 63), 'DayValue');
        Assert.AreEqual('', ReadList(Pg, 64), 'BigValue');
        Assert.AreEqual('', ReadList(Pg, 65), 'AtValue');
        Assert.AreEqual('', ReadList(Pg, 66), 'StampValue');
        Assert.AreEqual('', ReadList(Pg, 67), 'GuidValue');
        Assert.AreEqual('', ReadList(Pg, 68), 'SpanValue');
        Assert.AreEqual('', ReadList(Pg, 69), 'WideCodeWord');
        Pg.Close();
    end;

    // AsDate of an Integer, a Decimal, an Option and an Enum field in a cuegroup, on a List (97682).
    [Test]
    procedure List_AsDate_Numbers()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error DateInvalid: The date is not valid.', ReadList(Pg, 70), 'IntValue');
        Assert.AreEqual('', ReadList(Pg, 71), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.', ReadList(Pg, 72), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.', ReadList(Pg, 73), 'DecBig');
        Assert.AreEqual('0001-01-02', ReadList(Pg, 74), 'OptValue');
        Assert.AreEqual('0001-01-02', ReadList(Pg, 75), 'KindValue');
        Assert.AreEqual('error DateInvalid: The date is not valid.', ReadList(Pg, 76), 'WideIntValue');
        Pg.Close();
    end;

    // AssertEquals of '0', which Value shows, on a List (97682).
    [Test]
    procedure List_AssertEquals_Zero()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('equal', ReadList(Pg, 77), 'TextWord_zero');
        Assert.AreEqual('equal', ReadList(Pg, 78), 'TextNumber_zero');
        Assert.AreEqual('equal', ReadList(Pg, 79), 'CodeWord_zero');
        Assert.AreEqual('equal', ReadList(Pg, 80), 'CodeNumber_zero');
        Assert.AreEqual('equal', ReadList(Pg, 81), 'BoolValue_zero');
        Assert.AreEqual('equal', ReadList(Pg, 82), 'DayValue_zero');
        Assert.AreEqual('equal', ReadList(Pg, 83), 'BigValue_zero');
        Assert.AreEqual('equal', ReadList(Pg, 84), 'AtValue_zero');
        Assert.AreEqual('equal', ReadList(Pg, 85), 'StampValue_zero');
        Assert.AreEqual('equal', ReadList(Pg, 86), 'GuidValue_zero');
        Assert.AreEqual('equal', ReadList(Pg, 87), 'SpanValue_zero');
        Assert.AreEqual('equal', ReadList(Pg, 88), 'WideCodeWord_zero');
        Pg.Close();
    end;

    // AssertEquals of the stored value, on a List (97682).
    [Test]
    procedure List_AssertEquals_Stored()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = ''Alpha'', Actual = ''0''', ReadList(Pg, 89), 'TextWord_stored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = ''42'', Actual = ''0''', ReadList(Pg, 90), 'TextNumber_stored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = ''R1'', Actual = ''0''', ReadList(Pg, 91), 'CodeWord_stored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = ''7'', Actual = ''0''', ReadList(Pg, 92), 'CodeNumber_stored');
        Assert.AreEqual('equal', ReadList(Pg, 93), 'IntValue_stored');
        Assert.AreEqual('equal', ReadList(Pg, 94), 'IntZero_stored');
        Assert.AreEqual('equal', ReadList(Pg, 95), 'DecValue_stored');
        Assert.AreEqual('equal', ReadList(Pg, 96), 'DecBig_stored');
        Assert.AreEqual('equal', ReadList(Pg, 97), 'OptValue_stored');
        Assert.AreEqual('equal', ReadList(Pg, 98), 'KindValue_stored');
        Assert.AreEqual('equal', ReadList(Pg, 99), 'KindValue_ordinal');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = ''R1'', Actual = ''0''', ReadList(Pg, 100), 'WideCodeWord_stored');
        Assert.AreEqual('equal', ReadList(Pg, 101), 'WideIntValue_stored');
        Pg.Close();
    end;

    // AssertEquals of the text a control outside a cuegroup shows, or another value, on a List (97682).
    [Test]
    procedure List_AssertEquals_Other()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadList(Pg, 102), 'TextWord_blank');
        Assert.AreEqual('equal', ReadList(Pg, 103), 'TextWord_int');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = ''42'', Actual = ''0''', ReadList(Pg, 104), 'TextNumber_int');
        Assert.AreEqual('equal', ReadList(Pg, 105), 'CodeWord_int');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = ''7'', Actual = ''0''', ReadList(Pg, 106), 'CodeNumber_int');
        Assert.AreEqual('equal', ReadList(Pg, 107), 'IntValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''6'', Actual = ''5''', ReadList(Pg, 108), 'IntValue_other');
        Assert.AreEqual('equal', ReadList(Pg, 109), 'IntValue_decimal');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''6'', Actual = ''5''', ReadList(Pg, 110), 'IntValue_textother');
        Assert.AreEqual('equal', ReadList(Pg, 111), 'IntZero_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadList(Pg, 112), 'IntZero_blank');
        Assert.AreEqual('equal', ReadList(Pg, 113), 'DecValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''1.5'', Actual = ''1.50''', ReadList(Pg, 114), 'DecValue_short');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''2.00'', Actual = ''1.50''', ReadList(Pg, 115), 'DecValue_other');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''1.00'', Actual = ''1.50''', ReadList(Pg, 116), 'DecValue_int');
        Assert.AreEqual('equal', ReadList(Pg, 117), 'DecBig_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''1234.5'', Actual = ''1,234.50''', ReadList(Pg, 118), 'DecBig_plain');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = ''Yes'', Actual = ''0''', ReadList(Pg, 119), 'BoolValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = ''03/03/26'', Actual = ''0''', ReadList(Pg, 120), 'DayValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = ''77'', Actual = ''0''', ReadList(Pg, 121), 'BigValue_text');
        Assert.AreEqual('equal', ReadList(Pg, 122), 'OptValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''Beta'', Actual = ''1''', ReadList(Pg, 123), 'OptValue_name');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''2'', Actual = ''1''', ReadList(Pg, 124), 'OptValue_other');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = ''10:30:00 AM'', Actual = ''0''', ReadList(Pg, 125), 'AtValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = ''03/03/26 10:30 AM'', Actual = ''0''', ReadList(Pg, 126), 'StampValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = ''{0F2E7C52-6E0B-4F51-9C3A-1B2C3D4E5F60}'', Actual = ''0''', ReadList(Pg, 127), 'GuidValue_text');
        Assert.AreEqual('equal', ReadList(Pg, 128), 'KindValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''Beta'', Actual = ''1''', ReadList(Pg, 129), 'KindValue_name');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''2'', Actual = ''1''', ReadList(Pg, 130), 'KindValue_other');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = ''1 minute 30 seconds'', Actual = ''0''', ReadList(Pg, 131), 'SpanValue_text');
        Assert.AreEqual('equal', ReadList(Pg, 132), 'WideCodeWord_int');
        Assert.AreEqual('equal', ReadList(Pg, 133), 'WideIntValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''6'', Actual = ''5''', ReadList(Pg, 134), 'WideIntValue_other');
        Pg.Close();
    end;

    // 1000, -100 and a wide 1000, which Value shows as 999+, on a List (97682).
    [Test]
    procedure List_LongIntegers_TypedReads()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        StoreLongIntegers();
        Pg.OpenView();
        Assert.AreEqual('1000', ReadList(Pg, 135), 'IntValueAsInteger');
        Assert.AreEqual('1000', ReadList(Pg, 136), 'IntValueAsDecimal');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 137), 'IntValueAsBoolean');
        Assert.AreEqual('-100', ReadList(Pg, 138), 'IntZeroAsInteger');
        Assert.AreEqual('-100', ReadList(Pg, 139), 'IntZeroAsDecimal');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 140), 'IntZeroAsBoolean');
        Assert.AreEqual('1000', ReadList(Pg, 141), 'WideIntValueAsInteger');
        Assert.AreEqual('1000', ReadList(Pg, 142), 'WideIntValueAsDecimal');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 143), 'WideIntValueAsBoolean');
        Pg.Close();
    end;

    // AsDate of the same numbers, on a List (97682).
    [Test]
    procedure List_LongIntegers_AsDate()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        StoreLongIntegers();
        Pg.OpenView();
        Assert.AreEqual('0001-05-14', ReadList(Pg, 144), 'IntValue');
        Assert.AreEqual('error DateInvalid: The date is not valid.', ReadList(Pg, 145), 'IntZero');
        Assert.AreEqual('0001-05-14', ReadList(Pg, 146), 'WideIntValue');
        Pg.Close();
    end;

    // AssertEquals of the stored number, its text and 999+ on the same controls, on a List (97682).
    [Test]
    procedure List_LongIntegers_AssertEquals()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        StoreLongIntegers();
        Pg.OpenView();
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1000'', Actual = ''999+''', ReadList(Pg, 147), 'IntValueStored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1000'', Actual = ''999+''', ReadList(Pg, 148), 'IntValueStoredText');
        Assert.AreEqual('equal', ReadList(Pg, 149), 'IntValueShown');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''-100'', Actual = ''999+''', ReadList(Pg, 150), 'IntZeroStored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''-100'', Actual = ''999+''', ReadList(Pg, 151), 'IntZeroStoredText');
        Assert.AreEqual('equal', ReadList(Pg, 152), 'IntZeroShown');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''1000'', Actual = ''999+''', ReadList(Pg, 153), 'WideIntValueStored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''1000'', Actual = ''999+''', ReadList(Pg, 154), 'WideIntValueStoredText');
        Assert.AreEqual('equal', ReadList(Pg, 155), 'WideIntValueShown');
        Pg.Close();
    end;

    // Value of each type with a row of blank values, on a List (97682).
    [Test]
    procedure List_BlankRow_Value()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(false);
        Pg.OpenView();
        Assert.AreEqual('0', ReadList(Pg, 156), 'TextWordValue');
        Assert.AreEqual('0', ReadList(Pg, 157), 'TextNumberValue');
        Assert.AreEqual('0', ReadList(Pg, 158), 'CodeWordValue');
        Assert.AreEqual('0', ReadList(Pg, 159), 'CodeNumberValue');
        Assert.AreEqual('0', ReadList(Pg, 160), 'IntValueValue');
        Assert.AreEqual('0', ReadList(Pg, 161), 'IntZeroValue');
        Assert.AreEqual('0.00', ReadList(Pg, 162), 'DecValueValue');
        Assert.AreEqual('0.00', ReadList(Pg, 163), 'DecBigValue');
        Assert.AreEqual('0', ReadList(Pg, 164), 'BoolValueValue');
        Assert.AreEqual('0', ReadList(Pg, 165), 'DayValueValue');
        Assert.AreEqual('0', ReadList(Pg, 166), 'BigValueValue');
        Assert.AreEqual('0', ReadList(Pg, 167), 'OptValueValue');
        Assert.AreEqual('0', ReadList(Pg, 168), 'AtValueValue');
        Assert.AreEqual('0', ReadList(Pg, 169), 'StampValueValue');
        Assert.AreEqual('0', ReadList(Pg, 170), 'GuidValueValue');
        Assert.AreEqual('0', ReadList(Pg, 171), 'KindValueValue');
        Assert.AreEqual('0', ReadList(Pg, 172), 'SpanValueValue');
        Assert.AreEqual('0', ReadList(Pg, 173), 'WideCodeWordValue');
        Assert.AreEqual('0', ReadList(Pg, 174), 'WideIntValueValue');
        Pg.Close();
    end;

    // AsInteger of each type with a row of blank values, on a List (97682).
    [Test]
    procedure List_BlankRow_AsInteger()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(false);
        Pg.OpenView();
        Assert.AreEqual('0', ReadList(Pg, 175), 'TextWord');
        Assert.AreEqual('0', ReadList(Pg, 176), 'TextNumber');
        Assert.AreEqual('0', ReadList(Pg, 177), 'CodeWord');
        Assert.AreEqual('0', ReadList(Pg, 178), 'CodeNumber');
        Assert.AreEqual('0', ReadList(Pg, 179), 'IntValue');
        Assert.AreEqual('0', ReadList(Pg, 180), 'IntZero');
        Assert.AreEqual('0', ReadList(Pg, 181), 'DecValue');
        Assert.AreEqual('0', ReadList(Pg, 182), 'DecBig');
        Assert.AreEqual('0', ReadList(Pg, 183), 'BoolValue');
        Assert.AreEqual('0', ReadList(Pg, 184), 'DayValue');
        Assert.AreEqual('0', ReadList(Pg, 185), 'BigValue');
        Assert.AreEqual('0', ReadList(Pg, 186), 'OptValue');
        Assert.AreEqual('0', ReadList(Pg, 187), 'AtValue');
        Assert.AreEqual('0', ReadList(Pg, 188), 'StampValue');
        Assert.AreEqual('0', ReadList(Pg, 189), 'GuidValue');
        Assert.AreEqual('0', ReadList(Pg, 190), 'KindValue');
        Assert.AreEqual('0', ReadList(Pg, 191), 'SpanValue');
        Assert.AreEqual('0', ReadList(Pg, 192), 'WideCodeWord');
        Assert.AreEqual('0', ReadList(Pg, 193), 'WideIntValue');
        Pg.Close();
    end;

    // AssertEquals of '0' and of an empty text with a row of blank values, on a List (97682).
    [Test]
    procedure List_BlankRow_AssertEquals()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(false);
        Pg.OpenView();
        Assert.AreEqual('equal', ReadList(Pg, 194), 'TextWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadList(Pg, 195), 'TextWordBlank');
        Assert.AreEqual('equal', ReadList(Pg, 196), 'TextNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''', ReadList(Pg, 197), 'TextNumberBlank');
        Assert.AreEqual('equal', ReadList(Pg, 198), 'CodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''', ReadList(Pg, 199), 'CodeWordBlank');
        Assert.AreEqual('equal', ReadList(Pg, 200), 'CodeNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''', ReadList(Pg, 201), 'CodeNumberBlank');
        Assert.AreEqual('equal', ReadList(Pg, 202), 'IntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''', ReadList(Pg, 203), 'IntValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 204), 'IntZeroZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadList(Pg, 205), 'IntZeroBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0'', Actual = ''0.00''', ReadList(Pg, 206), 'DecValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0.00''', ReadList(Pg, 207), 'DecValueBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''0'', Actual = ''0.00''', ReadList(Pg, 208), 'DecBigZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0.00''', ReadList(Pg, 209), 'DecBigBlank');
        Assert.AreEqual('equal', ReadList(Pg, 210), 'BoolValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''', ReadList(Pg, 211), 'BoolValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 212), 'DayValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''', ReadList(Pg, 213), 'DayValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 214), 'BigValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''', ReadList(Pg, 215), 'BigValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 216), 'OptValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''', ReadList(Pg, 217), 'OptValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 218), 'AtValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''', ReadList(Pg, 219), 'AtValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 220), 'StampValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''', ReadList(Pg, 221), 'StampValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 222), 'GuidValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''', ReadList(Pg, 223), 'GuidValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 224), 'KindValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''', ReadList(Pg, 225), 'KindValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 226), 'SpanValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''', ReadList(Pg, 227), 'SpanValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 228), 'WideCodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''', ReadList(Pg, 229), 'WideCodeWordBlank');
        Assert.AreEqual('equal', ReadList(Pg, 230), 'WideIntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''', ReadList(Pg, 231), 'WideIntValueBlank');
        Pg.Close();
    end;

    // Value of each type with no row, on a List (97682).
    [Test]
    procedure List_NoRow_Value()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('0', ReadList(Pg, 232), 'TextWordValue');
        Assert.AreEqual('0', ReadList(Pg, 233), 'TextNumberValue');
        Assert.AreEqual('0', ReadList(Pg, 234), 'CodeWordValue');
        Assert.AreEqual('0', ReadList(Pg, 235), 'CodeNumberValue');
        Assert.AreEqual('0', ReadList(Pg, 236), 'IntValueValue');
        Assert.AreEqual('0', ReadList(Pg, 237), 'IntZeroValue');
        Assert.AreEqual('0', ReadList(Pg, 238), 'DecValueValue');
        Assert.AreEqual('0', ReadList(Pg, 239), 'DecBigValue');
        Assert.AreEqual('0', ReadList(Pg, 240), 'BoolValueValue');
        Assert.AreEqual('0', ReadList(Pg, 241), 'DayValueValue');
        Assert.AreEqual('0', ReadList(Pg, 242), 'BigValueValue');
        Assert.AreEqual('0', ReadList(Pg, 243), 'OptValueValue');
        Assert.AreEqual('0', ReadList(Pg, 244), 'AtValueValue');
        Assert.AreEqual('0', ReadList(Pg, 245), 'StampValueValue');
        Assert.AreEqual('0', ReadList(Pg, 246), 'GuidValueValue');
        Assert.AreEqual('0', ReadList(Pg, 247), 'KindValueValue');
        Assert.AreEqual('0', ReadList(Pg, 248), 'SpanValueValue');
        Assert.AreEqual('0', ReadList(Pg, 249), 'WideCodeWordValue');
        Assert.AreEqual('0', ReadList(Pg, 250), 'WideIntValueValue');
        Pg.Close();
    end;

    // AsInteger of each type with no row, on a List (97682).
    [Test]
    procedure List_NoRow_AsInteger()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('0', ReadList(Pg, 251), 'TextWord');
        Assert.AreEqual('0', ReadList(Pg, 252), 'TextNumber');
        Assert.AreEqual('0', ReadList(Pg, 253), 'CodeWord');
        Assert.AreEqual('0', ReadList(Pg, 254), 'CodeNumber');
        Assert.AreEqual('0', ReadList(Pg, 255), 'IntValue');
        Assert.AreEqual('0', ReadList(Pg, 256), 'IntZero');
        Assert.AreEqual('0', ReadList(Pg, 257), 'DecValue');
        Assert.AreEqual('0', ReadList(Pg, 258), 'DecBig');
        Assert.AreEqual('0', ReadList(Pg, 259), 'BoolValue');
        Assert.AreEqual('0', ReadList(Pg, 260), 'DayValue');
        Assert.AreEqual('0', ReadList(Pg, 261), 'BigValue');
        Assert.AreEqual('0', ReadList(Pg, 262), 'OptValue');
        Assert.AreEqual('0', ReadList(Pg, 263), 'AtValue');
        Assert.AreEqual('0', ReadList(Pg, 264), 'StampValue');
        Assert.AreEqual('0', ReadList(Pg, 265), 'GuidValue');
        Assert.AreEqual('0', ReadList(Pg, 266), 'KindValue');
        Assert.AreEqual('0', ReadList(Pg, 267), 'SpanValue');
        Assert.AreEqual('0', ReadList(Pg, 268), 'WideCodeWord');
        Assert.AreEqual('0', ReadList(Pg, 269), 'WideIntValue');
        Pg.Close();
    end;

    // AssertEquals of '0' and of an empty text with no row, on a List (97682).
    [Test]
    procedure List_NoRow_AssertEquals()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('equal', ReadList(Pg, 270), 'TextWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadList(Pg, 271), 'TextWordBlank');
        Assert.AreEqual('equal', ReadList(Pg, 272), 'TextNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''', ReadList(Pg, 273), 'TextNumberBlank');
        Assert.AreEqual('equal', ReadList(Pg, 274), 'CodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''', ReadList(Pg, 275), 'CodeWordBlank');
        Assert.AreEqual('equal', ReadList(Pg, 276), 'CodeNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''', ReadList(Pg, 277), 'CodeNumberBlank');
        Assert.AreEqual('equal', ReadList(Pg, 278), 'IntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''', ReadList(Pg, 279), 'IntValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 280), 'IntZeroZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadList(Pg, 281), 'IntZeroBlank');
        Assert.AreEqual('equal', ReadList(Pg, 282), 'DecValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0''', ReadList(Pg, 283), 'DecValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 284), 'DecBigZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0''', ReadList(Pg, 285), 'DecBigBlank');
        Assert.AreEqual('equal', ReadList(Pg, 286), 'BoolValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''', ReadList(Pg, 287), 'BoolValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 288), 'DayValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''', ReadList(Pg, 289), 'DayValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 290), 'BigValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''', ReadList(Pg, 291), 'BigValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 292), 'OptValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''', ReadList(Pg, 293), 'OptValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 294), 'AtValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''', ReadList(Pg, 295), 'AtValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 296), 'StampValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''', ReadList(Pg, 297), 'StampValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 298), 'GuidValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''', ReadList(Pg, 299), 'GuidValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 300), 'KindValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''', ReadList(Pg, 301), 'KindValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 302), 'SpanValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''', ReadList(Pg, 303), 'SpanValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 304), 'WideCodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''', ReadList(Pg, 305), 'WideCodeWordBlank');
        Assert.AreEqual('equal', ReadList(Pg, 306), 'WideIntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''', ReadList(Pg, 307), 'WideIntValueBlank');
        Pg.Close();
    end;

    // AsInteger of a field of each type in a cuegroup, on a Document (97734).
    [Test]
    procedure Document_AsInteger_EachType()
    var
        Pg: TestPage "LT GFI Cue Doc";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('0', ReadDocument(Pg, 1), 'TextWord');
        Assert.AreEqual('0', ReadDocument(Pg, 2), 'TextNumber');
        Assert.AreEqual('0', ReadDocument(Pg, 3), 'CodeWord');
        Assert.AreEqual('0', ReadDocument(Pg, 4), 'CodeNumber');
        Assert.AreEqual('5', ReadDocument(Pg, 5), 'IntValue');
        Assert.AreEqual('0', ReadDocument(Pg, 6), 'IntZero');
        Assert.AreEqual('2', ReadDocument(Pg, 7), 'DecValue');
        Assert.AreEqual('1234', ReadDocument(Pg, 8), 'DecBig');
        Assert.AreEqual('0', ReadDocument(Pg, 9), 'BoolValue');
        Assert.AreEqual('0', ReadDocument(Pg, 10), 'DayValue');
        Assert.AreEqual('0', ReadDocument(Pg, 11), 'BigValue');
        Assert.AreEqual('1', ReadDocument(Pg, 12), 'OptValue');
        Assert.AreEqual('0', ReadDocument(Pg, 13), 'AtValue');
        Assert.AreEqual('0', ReadDocument(Pg, 14), 'StampValue');
        Assert.AreEqual('0', ReadDocument(Pg, 15), 'GuidValue');
        Assert.AreEqual('1', ReadDocument(Pg, 16), 'KindValue');
        Assert.AreEqual('0', ReadDocument(Pg, 17), 'SpanValue');
        Assert.AreEqual('0', ReadDocument(Pg, 18), 'WideCodeWord');
        Assert.AreEqual('5', ReadDocument(Pg, 19), 'WideIntValue');
        Pg.Close();
    end;

    // AsDecimal of a field of each type in a cuegroup, on a Document (97734).
    [Test]
    procedure Document_AsDecimal_EachType()
    var
        Pg: TestPage "LT GFI Cue Doc";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('0', ReadDocument(Pg, 20), 'TextWord');
        Assert.AreEqual('0', ReadDocument(Pg, 21), 'TextNumber');
        Assert.AreEqual('0', ReadDocument(Pg, 22), 'CodeWord');
        Assert.AreEqual('0', ReadDocument(Pg, 23), 'CodeNumber');
        Assert.AreEqual('5', ReadDocument(Pg, 24), 'IntValue');
        Assert.AreEqual('0', ReadDocument(Pg, 25), 'IntZero');
        Assert.AreEqual('1.5', ReadDocument(Pg, 26), 'DecValue');
        Assert.AreEqual('1234.5', ReadDocument(Pg, 27), 'DecBig');
        Assert.AreEqual('0', ReadDocument(Pg, 28), 'BoolValue');
        Assert.AreEqual('0', ReadDocument(Pg, 29), 'DayValue');
        Assert.AreEqual('0', ReadDocument(Pg, 30), 'BigValue');
        Assert.AreEqual('1', ReadDocument(Pg, 31), 'OptValue');
        Assert.AreEqual('0', ReadDocument(Pg, 32), 'AtValue');
        Assert.AreEqual('0', ReadDocument(Pg, 33), 'StampValue');
        Assert.AreEqual('0', ReadDocument(Pg, 34), 'GuidValue');
        Assert.AreEqual('1', ReadDocument(Pg, 35), 'KindValue');
        Assert.AreEqual('0', ReadDocument(Pg, 36), 'SpanValue');
        Assert.AreEqual('0', ReadDocument(Pg, 37), 'WideCodeWord');
        Assert.AreEqual('5', ReadDocument(Pg, 38), 'WideIntValue');
        Pg.Close();
    end;

    // AsBoolean of a field of each type in a cuegroup, on a Document (97734).
    [Test]
    procedure Document_AsBoolean_EachType()
    var
        Pg: TestPage "LT GFI Cue Doc";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 39), 'TextWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 40), 'TextNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 41), 'CodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 42), 'CodeNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 43), 'IntValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 44), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.', ReadDocument(Pg, 45), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.', ReadDocument(Pg, 46), 'DecBig');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 47), 'BoolValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 48), 'DayValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 49), 'BigValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 50), 'OptValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 51), 'AtValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 52), 'StampValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 53), 'GuidValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 54), 'KindValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 55), 'SpanValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 56), 'WideCodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 57), 'WideIntValue');
        Pg.Close();
    end;

    // AsDate of a field of each type that Value shows as 0 in a cuegroup, on a Document (97734).
    [Test]
    procedure Document_AsDate_TypesShownAsZero()
    var
        Pg: TestPage "LT GFI Cue Doc";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('', ReadDocument(Pg, 58), 'TextWord');
        Assert.AreEqual('', ReadDocument(Pg, 59), 'TextNumber');
        Assert.AreEqual('', ReadDocument(Pg, 60), 'CodeWord');
        Assert.AreEqual('', ReadDocument(Pg, 61), 'CodeNumber');
        Assert.AreEqual('', ReadDocument(Pg, 62), 'BoolValue');
        Assert.AreEqual('', ReadDocument(Pg, 63), 'DayValue');
        Assert.AreEqual('', ReadDocument(Pg, 64), 'BigValue');
        Assert.AreEqual('', ReadDocument(Pg, 65), 'AtValue');
        Assert.AreEqual('', ReadDocument(Pg, 66), 'StampValue');
        Assert.AreEqual('', ReadDocument(Pg, 67), 'GuidValue');
        Assert.AreEqual('', ReadDocument(Pg, 68), 'SpanValue');
        Assert.AreEqual('', ReadDocument(Pg, 69), 'WideCodeWord');
        Pg.Close();
    end;

    // AsDate of an Integer, a Decimal, an Option and an Enum field in a cuegroup, on a Document (97734).
    [Test]
    procedure Document_AsDate_Numbers()
    var
        Pg: TestPage "LT GFI Cue Doc";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error DateInvalid: The date is not valid.', ReadDocument(Pg, 70), 'IntValue');
        Assert.AreEqual('', ReadDocument(Pg, 71), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.', ReadDocument(Pg, 72), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.', ReadDocument(Pg, 73), 'DecBig');
        Assert.AreEqual('0001-01-02', ReadDocument(Pg, 74), 'OptValue');
        Assert.AreEqual('0001-01-02', ReadDocument(Pg, 75), 'KindValue');
        Assert.AreEqual('error DateInvalid: The date is not valid.', ReadDocument(Pg, 76), 'WideIntValue');
        Pg.Close();
    end;

    // AssertEquals of '0', which Value shows, on a Document (97734).
    [Test]
    procedure Document_AssertEquals_Zero()
    var
        Pg: TestPage "LT GFI Cue Doc";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('equal', ReadDocument(Pg, 77), 'TextWord_zero');
        Assert.AreEqual('equal', ReadDocument(Pg, 78), 'TextNumber_zero');
        Assert.AreEqual('equal', ReadDocument(Pg, 79), 'CodeWord_zero');
        Assert.AreEqual('equal', ReadDocument(Pg, 80), 'CodeNumber_zero');
        Assert.AreEqual('equal', ReadDocument(Pg, 81), 'BoolValue_zero');
        Assert.AreEqual('equal', ReadDocument(Pg, 82), 'DayValue_zero');
        Assert.AreEqual('equal', ReadDocument(Pg, 83), 'BigValue_zero');
        Assert.AreEqual('equal', ReadDocument(Pg, 84), 'AtValue_zero');
        Assert.AreEqual('equal', ReadDocument(Pg, 85), 'StampValue_zero');
        Assert.AreEqual('equal', ReadDocument(Pg, 86), 'GuidValue_zero');
        Assert.AreEqual('equal', ReadDocument(Pg, 87), 'SpanValue_zero');
        Assert.AreEqual('equal', ReadDocument(Pg, 88), 'WideCodeWord_zero');
        Pg.Close();
    end;

    // AssertEquals of the stored value, on a Document (97734).
    [Test]
    procedure Document_AssertEquals_Stored()
    var
        Pg: TestPage "LT GFI Cue Doc";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = ''Alpha'', Actual = ''0''', ReadDocument(Pg, 89), 'TextWord_stored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = ''42'', Actual = ''0''', ReadDocument(Pg, 90), 'TextNumber_stored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = ''R1'', Actual = ''0''', ReadDocument(Pg, 91), 'CodeWord_stored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = ''7'', Actual = ''0''', ReadDocument(Pg, 92), 'CodeNumber_stored');
        Assert.AreEqual('equal', ReadDocument(Pg, 93), 'IntValue_stored');
        Assert.AreEqual('equal', ReadDocument(Pg, 94), 'IntZero_stored');
        Assert.AreEqual('equal', ReadDocument(Pg, 95), 'DecValue_stored');
        Assert.AreEqual('equal', ReadDocument(Pg, 96), 'DecBig_stored');
        Assert.AreEqual('equal', ReadDocument(Pg, 97), 'OptValue_stored');
        Assert.AreEqual('equal', ReadDocument(Pg, 98), 'KindValue_stored');
        Assert.AreEqual('equal', ReadDocument(Pg, 99), 'KindValue_ordinal');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = ''R1'', Actual = ''0''', ReadDocument(Pg, 100), 'WideCodeWord_stored');
        Assert.AreEqual('equal', ReadDocument(Pg, 101), 'WideIntValue_stored');
        Pg.Close();
    end;

    // AssertEquals of the text a control outside a cuegroup shows, or another value, on a Document (97734).
    [Test]
    procedure Document_AssertEquals_Other()
    var
        Pg: TestPage "LT GFI Cue Doc";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadDocument(Pg, 102), 'TextWord_blank');
        Assert.AreEqual('equal', ReadDocument(Pg, 103), 'TextWord_int');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = ''42'', Actual = ''0''', ReadDocument(Pg, 104), 'TextNumber_int');
        Assert.AreEqual('equal', ReadDocument(Pg, 105), 'CodeWord_int');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = ''7'', Actual = ''0''', ReadDocument(Pg, 106), 'CodeNumber_int');
        Assert.AreEqual('equal', ReadDocument(Pg, 107), 'IntValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''6'', Actual = ''5''', ReadDocument(Pg, 108), 'IntValue_other');
        Assert.AreEqual('equal', ReadDocument(Pg, 109), 'IntValue_decimal');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''6'', Actual = ''5''', ReadDocument(Pg, 110), 'IntValue_textother');
        Assert.AreEqual('equal', ReadDocument(Pg, 111), 'IntZero_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadDocument(Pg, 112), 'IntZero_blank');
        Assert.AreEqual('equal', ReadDocument(Pg, 113), 'DecValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''1.5'', Actual = ''1.50''', ReadDocument(Pg, 114), 'DecValue_short');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''2.00'', Actual = ''1.50''', ReadDocument(Pg, 115), 'DecValue_other');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''1.00'', Actual = ''1.50''', ReadDocument(Pg, 116), 'DecValue_int');
        Assert.AreEqual('equal', ReadDocument(Pg, 117), 'DecBig_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''1234.5'', Actual = ''1,234.50''', ReadDocument(Pg, 118), 'DecBig_plain');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = ''Yes'', Actual = ''0''', ReadDocument(Pg, 119), 'BoolValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = ''03/03/26'', Actual = ''0''', ReadDocument(Pg, 120), 'DayValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = ''77'', Actual = ''0''', ReadDocument(Pg, 121), 'BigValue_text');
        Assert.AreEqual('equal', ReadDocument(Pg, 122), 'OptValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''Beta'', Actual = ''1''', ReadDocument(Pg, 123), 'OptValue_name');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''2'', Actual = ''1''', ReadDocument(Pg, 124), 'OptValue_other');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = ''10:30:00 AM'', Actual = ''0''', ReadDocument(Pg, 125), 'AtValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = ''03/03/26 10:30 AM'', Actual = ''0''', ReadDocument(Pg, 126), 'StampValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = ''{0F2E7C52-6E0B-4F51-9C3A-1B2C3D4E5F60}'', Actual = ''0''', ReadDocument(Pg, 127), 'GuidValue_text');
        Assert.AreEqual('equal', ReadDocument(Pg, 128), 'KindValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''Beta'', Actual = ''1''', ReadDocument(Pg, 129), 'KindValue_name');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''2'', Actual = ''1''', ReadDocument(Pg, 130), 'KindValue_other');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = ''1 minute 30 seconds'', Actual = ''0''', ReadDocument(Pg, 131), 'SpanValue_text');
        Assert.AreEqual('equal', ReadDocument(Pg, 132), 'WideCodeWord_int');
        Assert.AreEqual('equal', ReadDocument(Pg, 133), 'WideIntValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''6'', Actual = ''5''', ReadDocument(Pg, 134), 'WideIntValue_other');
        Pg.Close();
    end;

    // 1000, -100 and a wide 1000, which Value shows as 999+, on a Document (97734).
    [Test]
    procedure Document_LongIntegers_TypedReads()
    var
        Pg: TestPage "LT GFI Cue Doc";
    begin
        Initialize(true);
        StoreLongIntegers();
        Pg.OpenView();
        Assert.AreEqual('1000', ReadDocument(Pg, 135), 'IntValueAsInteger');
        Assert.AreEqual('1000', ReadDocument(Pg, 136), 'IntValueAsDecimal');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 137), 'IntValueAsBoolean');
        Assert.AreEqual('-100', ReadDocument(Pg, 138), 'IntZeroAsInteger');
        Assert.AreEqual('-100', ReadDocument(Pg, 139), 'IntZeroAsDecimal');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 140), 'IntZeroAsBoolean');
        Assert.AreEqual('1000', ReadDocument(Pg, 141), 'WideIntValueAsInteger');
        Assert.AreEqual('1000', ReadDocument(Pg, 142), 'WideIntValueAsDecimal');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 143), 'WideIntValueAsBoolean');
        Pg.Close();
    end;

    // AsDate of the same numbers, on a Document (97734).
    [Test]
    procedure Document_LongIntegers_AsDate()
    var
        Pg: TestPage "LT GFI Cue Doc";
    begin
        Initialize(true);
        StoreLongIntegers();
        Pg.OpenView();
        Assert.AreEqual('0001-05-14', ReadDocument(Pg, 144), 'IntValue');
        Assert.AreEqual('error DateInvalid: The date is not valid.', ReadDocument(Pg, 145), 'IntZero');
        Assert.AreEqual('0001-05-14', ReadDocument(Pg, 146), 'WideIntValue');
        Pg.Close();
    end;

    // AssertEquals of the stored number, its text and 999+ on the same controls, on a Document (97734).
    [Test]
    procedure Document_LongIntegers_AssertEquals()
    var
        Pg: TestPage "LT GFI Cue Doc";
    begin
        Initialize(true);
        StoreLongIntegers();
        Pg.OpenView();
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1000'', Actual = ''999+''', ReadDocument(Pg, 147), 'IntValueStored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1000'', Actual = ''999+''', ReadDocument(Pg, 148), 'IntValueStoredText');
        Assert.AreEqual('equal', ReadDocument(Pg, 149), 'IntValueShown');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''-100'', Actual = ''999+''', ReadDocument(Pg, 150), 'IntZeroStored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''-100'', Actual = ''999+''', ReadDocument(Pg, 151), 'IntZeroStoredText');
        Assert.AreEqual('equal', ReadDocument(Pg, 152), 'IntZeroShown');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''1000'', Actual = ''999+''', ReadDocument(Pg, 153), 'WideIntValueStored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''1000'', Actual = ''999+''', ReadDocument(Pg, 154), 'WideIntValueStoredText');
        Assert.AreEqual('equal', ReadDocument(Pg, 155), 'WideIntValueShown');
        Pg.Close();
    end;

    // Value of each type with a row of blank values, on a Document (97734).
    [Test]
    procedure Document_BlankRow_Value()
    var
        Pg: TestPage "LT GFI Cue Doc";
    begin
        Initialize(false);
        Pg.OpenView();
        Assert.AreEqual('0', ReadDocument(Pg, 156), 'TextWordValue');
        Assert.AreEqual('0', ReadDocument(Pg, 157), 'TextNumberValue');
        Assert.AreEqual('0', ReadDocument(Pg, 158), 'CodeWordValue');
        Assert.AreEqual('0', ReadDocument(Pg, 159), 'CodeNumberValue');
        Assert.AreEqual('0', ReadDocument(Pg, 160), 'IntValueValue');
        Assert.AreEqual('0', ReadDocument(Pg, 161), 'IntZeroValue');
        Assert.AreEqual('0.00', ReadDocument(Pg, 162), 'DecValueValue');
        Assert.AreEqual('0.00', ReadDocument(Pg, 163), 'DecBigValue');
        Assert.AreEqual('0', ReadDocument(Pg, 164), 'BoolValueValue');
        Assert.AreEqual('0', ReadDocument(Pg, 165), 'DayValueValue');
        Assert.AreEqual('0', ReadDocument(Pg, 166), 'BigValueValue');
        Assert.AreEqual('0', ReadDocument(Pg, 167), 'OptValueValue');
        Assert.AreEqual('0', ReadDocument(Pg, 168), 'AtValueValue');
        Assert.AreEqual('0', ReadDocument(Pg, 169), 'StampValueValue');
        Assert.AreEqual('0', ReadDocument(Pg, 170), 'GuidValueValue');
        Assert.AreEqual('0', ReadDocument(Pg, 171), 'KindValueValue');
        Assert.AreEqual('0', ReadDocument(Pg, 172), 'SpanValueValue');
        Assert.AreEqual('0', ReadDocument(Pg, 173), 'WideCodeWordValue');
        Assert.AreEqual('0', ReadDocument(Pg, 174), 'WideIntValueValue');
        Pg.Close();
    end;

    // AsInteger of each type with a row of blank values, on a Document (97734).
    [Test]
    procedure Document_BlankRow_AsInteger()
    var
        Pg: TestPage "LT GFI Cue Doc";
    begin
        Initialize(false);
        Pg.OpenView();
        Assert.AreEqual('0', ReadDocument(Pg, 175), 'TextWord');
        Assert.AreEqual('0', ReadDocument(Pg, 176), 'TextNumber');
        Assert.AreEqual('0', ReadDocument(Pg, 177), 'CodeWord');
        Assert.AreEqual('0', ReadDocument(Pg, 178), 'CodeNumber');
        Assert.AreEqual('0', ReadDocument(Pg, 179), 'IntValue');
        Assert.AreEqual('0', ReadDocument(Pg, 180), 'IntZero');
        Assert.AreEqual('0', ReadDocument(Pg, 181), 'DecValue');
        Assert.AreEqual('0', ReadDocument(Pg, 182), 'DecBig');
        Assert.AreEqual('0', ReadDocument(Pg, 183), 'BoolValue');
        Assert.AreEqual('0', ReadDocument(Pg, 184), 'DayValue');
        Assert.AreEqual('0', ReadDocument(Pg, 185), 'BigValue');
        Assert.AreEqual('0', ReadDocument(Pg, 186), 'OptValue');
        Assert.AreEqual('0', ReadDocument(Pg, 187), 'AtValue');
        Assert.AreEqual('0', ReadDocument(Pg, 188), 'StampValue');
        Assert.AreEqual('0', ReadDocument(Pg, 189), 'GuidValue');
        Assert.AreEqual('0', ReadDocument(Pg, 190), 'KindValue');
        Assert.AreEqual('0', ReadDocument(Pg, 191), 'SpanValue');
        Assert.AreEqual('0', ReadDocument(Pg, 192), 'WideCodeWord');
        Assert.AreEqual('0', ReadDocument(Pg, 193), 'WideIntValue');
        Pg.Close();
    end;

    // AssertEquals of '0' and of an empty text with a row of blank values, on a Document (97734).
    [Test]
    procedure Document_BlankRow_AssertEquals()
    var
        Pg: TestPage "LT GFI Cue Doc";
    begin
        Initialize(false);
        Pg.OpenView();
        Assert.AreEqual('equal', ReadDocument(Pg, 194), 'TextWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadDocument(Pg, 195), 'TextWordBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 196), 'TextNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''', ReadDocument(Pg, 197), 'TextNumberBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 198), 'CodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''', ReadDocument(Pg, 199), 'CodeWordBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 200), 'CodeNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''', ReadDocument(Pg, 201), 'CodeNumberBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 202), 'IntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 203), 'IntValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 204), 'IntZeroZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadDocument(Pg, 205), 'IntZeroBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0'', Actual = ''0.00''', ReadDocument(Pg, 206), 'DecValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0.00''', ReadDocument(Pg, 207), 'DecValueBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''0'', Actual = ''0.00''', ReadDocument(Pg, 208), 'DecBigZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0.00''', ReadDocument(Pg, 209), 'DecBigBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 210), 'BoolValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 211), 'BoolValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 212), 'DayValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 213), 'DayValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 214), 'BigValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 215), 'BigValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 216), 'OptValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 217), 'OptValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 218), 'AtValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 219), 'AtValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 220), 'StampValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 221), 'StampValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 222), 'GuidValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 223), 'GuidValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 224), 'KindValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 225), 'KindValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 226), 'SpanValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 227), 'SpanValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 228), 'WideCodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''', ReadDocument(Pg, 229), 'WideCodeWordBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 230), 'WideIntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 231), 'WideIntValueBlank');
        Pg.Close();
    end;

    // Value of each type with no row, on a Document (97734).
    [Test]
    procedure Document_NoRow_Value()
    var
        Pg: TestPage "LT GFI Cue Doc";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('0', ReadDocument(Pg, 232), 'TextWordValue');
        Assert.AreEqual('0', ReadDocument(Pg, 233), 'TextNumberValue');
        Assert.AreEqual('0', ReadDocument(Pg, 234), 'CodeWordValue');
        Assert.AreEqual('0', ReadDocument(Pg, 235), 'CodeNumberValue');
        Assert.AreEqual('0', ReadDocument(Pg, 236), 'IntValueValue');
        Assert.AreEqual('0', ReadDocument(Pg, 237), 'IntZeroValue');
        Assert.AreEqual('0', ReadDocument(Pg, 238), 'DecValueValue');
        Assert.AreEqual('0', ReadDocument(Pg, 239), 'DecBigValue');
        Assert.AreEqual('0', ReadDocument(Pg, 240), 'BoolValueValue');
        Assert.AreEqual('0', ReadDocument(Pg, 241), 'DayValueValue');
        Assert.AreEqual('0', ReadDocument(Pg, 242), 'BigValueValue');
        Assert.AreEqual('0', ReadDocument(Pg, 243), 'OptValueValue');
        Assert.AreEqual('0', ReadDocument(Pg, 244), 'AtValueValue');
        Assert.AreEqual('0', ReadDocument(Pg, 245), 'StampValueValue');
        Assert.AreEqual('0', ReadDocument(Pg, 246), 'GuidValueValue');
        Assert.AreEqual('0', ReadDocument(Pg, 247), 'KindValueValue');
        Assert.AreEqual('0', ReadDocument(Pg, 248), 'SpanValueValue');
        Assert.AreEqual('0', ReadDocument(Pg, 249), 'WideCodeWordValue');
        Assert.AreEqual('0', ReadDocument(Pg, 250), 'WideIntValueValue');
        Pg.Close();
    end;

    // AsInteger of each type with no row, on a Document (97734).
    [Test]
    procedure Document_NoRow_AsInteger()
    var
        Pg: TestPage "LT GFI Cue Doc";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('0', ReadDocument(Pg, 251), 'TextWord');
        Assert.AreEqual('0', ReadDocument(Pg, 252), 'TextNumber');
        Assert.AreEqual('0', ReadDocument(Pg, 253), 'CodeWord');
        Assert.AreEqual('0', ReadDocument(Pg, 254), 'CodeNumber');
        Assert.AreEqual('0', ReadDocument(Pg, 255), 'IntValue');
        Assert.AreEqual('0', ReadDocument(Pg, 256), 'IntZero');
        Assert.AreEqual('0', ReadDocument(Pg, 257), 'DecValue');
        Assert.AreEqual('0', ReadDocument(Pg, 258), 'DecBig');
        Assert.AreEqual('0', ReadDocument(Pg, 259), 'BoolValue');
        Assert.AreEqual('0', ReadDocument(Pg, 260), 'DayValue');
        Assert.AreEqual('0', ReadDocument(Pg, 261), 'BigValue');
        Assert.AreEqual('0', ReadDocument(Pg, 262), 'OptValue');
        Assert.AreEqual('0', ReadDocument(Pg, 263), 'AtValue');
        Assert.AreEqual('0', ReadDocument(Pg, 264), 'StampValue');
        Assert.AreEqual('0', ReadDocument(Pg, 265), 'GuidValue');
        Assert.AreEqual('0', ReadDocument(Pg, 266), 'KindValue');
        Assert.AreEqual('0', ReadDocument(Pg, 267), 'SpanValue');
        Assert.AreEqual('0', ReadDocument(Pg, 268), 'WideCodeWord');
        Assert.AreEqual('0', ReadDocument(Pg, 269), 'WideIntValue');
        Pg.Close();
    end;

    // AssertEquals of '0' and of an empty text with no row, on a Document (97734).
    [Test]
    procedure Document_NoRow_AssertEquals()
    var
        Pg: TestPage "LT GFI Cue Doc";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('equal', ReadDocument(Pg, 270), 'TextWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadDocument(Pg, 271), 'TextWordBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 272), 'TextNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''', ReadDocument(Pg, 273), 'TextNumberBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 274), 'CodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''', ReadDocument(Pg, 275), 'CodeWordBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 276), 'CodeNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''', ReadDocument(Pg, 277), 'CodeNumberBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 278), 'IntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 279), 'IntValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 280), 'IntZeroZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadDocument(Pg, 281), 'IntZeroBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 282), 'DecValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 283), 'DecValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 284), 'DecBigZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0''', ReadDocument(Pg, 285), 'DecBigBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 286), 'BoolValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 287), 'BoolValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 288), 'DayValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 289), 'DayValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 290), 'BigValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 291), 'BigValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 292), 'OptValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 293), 'OptValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 294), 'AtValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 295), 'AtValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 296), 'StampValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 297), 'StampValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 298), 'GuidValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 299), 'GuidValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 300), 'KindValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 301), 'KindValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 302), 'SpanValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 303), 'SpanValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 304), 'WideCodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''', ReadDocument(Pg, 305), 'WideCodeWordBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 306), 'WideIntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 307), 'WideIntValueBlank');
        Pg.Close();
    end;

    // AsInteger of a field of each type in a cuegroup, on a CardPart shown by a Card (97735).
    [Test]
    procedure CardPartOfCard_AsInteger_EachType()
    var
        Pg: TestPage "LT GFI Cue Part Host";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 1), 'TextWord');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 2), 'TextNumber');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 3), 'CodeWord');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 4), 'CodeNumber');
        Assert.AreEqual('5', ReadCardPartOfCard(Pg, 5), 'IntValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 6), 'IntZero');
        Assert.AreEqual('2', ReadCardPartOfCard(Pg, 7), 'DecValue');
        Assert.AreEqual('1234', ReadCardPartOfCard(Pg, 8), 'DecBig');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 9), 'BoolValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 10), 'DayValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 11), 'BigValue');
        Assert.AreEqual('1', ReadCardPartOfCard(Pg, 12), 'OptValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 13), 'AtValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 14), 'StampValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 15), 'GuidValue');
        Assert.AreEqual('1', ReadCardPartOfCard(Pg, 16), 'KindValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 17), 'SpanValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 18), 'WideCodeWord');
        Assert.AreEqual('5', ReadCardPartOfCard(Pg, 19), 'WideIntValue');
        Pg.Close();
    end;

    // AsDecimal of a field of each type in a cuegroup, on a CardPart shown by a Card (97735).
    [Test]
    procedure CardPartOfCard_AsDecimal_EachType()
    var
        Pg: TestPage "LT GFI Cue Part Host";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 20), 'TextWord');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 21), 'TextNumber');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 22), 'CodeWord');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 23), 'CodeNumber');
        Assert.AreEqual('5', ReadCardPartOfCard(Pg, 24), 'IntValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 25), 'IntZero');
        Assert.AreEqual('1.5', ReadCardPartOfCard(Pg, 26), 'DecValue');
        Assert.AreEqual('1234.5', ReadCardPartOfCard(Pg, 27), 'DecBig');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 28), 'BoolValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 29), 'DayValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 30), 'BigValue');
        Assert.AreEqual('1', ReadCardPartOfCard(Pg, 31), 'OptValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 32), 'AtValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 33), 'StampValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 34), 'GuidValue');
        Assert.AreEqual('1', ReadCardPartOfCard(Pg, 35), 'KindValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 36), 'SpanValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 37), 'WideCodeWord');
        Assert.AreEqual('5', ReadCardPartOfCard(Pg, 38), 'WideIntValue');
        Pg.Close();
    end;

    // AsBoolean of a field of each type in a cuegroup, on a CardPart shown by a Card (97735).
    [Test]
    procedure CardPartOfCard_AsBoolean_EachType()
    var
        Pg: TestPage "LT GFI Cue Part Host";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 39), 'TextWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 40), 'TextNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 41), 'CodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 42), 'CodeNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 43), 'IntValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 44), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 45), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 46), 'DecBig');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 47), 'BoolValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 48), 'DayValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 49), 'BigValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 50), 'OptValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 51), 'AtValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 52), 'StampValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 53), 'GuidValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 54), 'KindValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 55), 'SpanValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 56), 'WideCodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 57), 'WideIntValue');
        Pg.Close();
    end;

    // AsDate of a field of each type that Value shows as 0 in a cuegroup, on a CardPart shown by a Card (97735).
    [Test]
    procedure CardPartOfCard_AsDate_TypesShownAsZero()
    var
        Pg: TestPage "LT GFI Cue Part Host";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 58), 'TextWord');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 59), 'TextNumber');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 60), 'CodeWord');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 61), 'CodeNumber');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 62), 'BoolValue');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 63), 'DayValue');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 64), 'BigValue');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 65), 'AtValue');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 66), 'StampValue');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 67), 'GuidValue');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 68), 'SpanValue');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 69), 'WideCodeWord');
        Pg.Close();
    end;

    // AsDate of an Integer, a Decimal, an Option and an Enum field in a cuegroup, on a CardPart shown by a Card (97735).
    [Test]
    procedure CardPartOfCard_AsDate_Numbers()
    var
        Pg: TestPage "LT GFI Cue Part Host";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error DateInvalid: The date is not valid.', ReadCardPartOfCard(Pg, 70), 'IntValue');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 71), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.', ReadCardPartOfCard(Pg, 72), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.', ReadCardPartOfCard(Pg, 73), 'DecBig');
        Assert.AreEqual('0001-01-02', ReadCardPartOfCard(Pg, 74), 'OptValue');
        Assert.AreEqual('0001-01-02', ReadCardPartOfCard(Pg, 75), 'KindValue');
        Assert.AreEqual('error DateInvalid: The date is not valid.', ReadCardPartOfCard(Pg, 76), 'WideIntValue');
        Pg.Close();
    end;

    // AssertEquals of '0', which Value shows, on a CardPart shown by a Card (97735).
    [Test]
    procedure CardPartOfCard_AssertEquals_Zero()
    var
        Pg: TestPage "LT GFI Cue Part Host";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 77), 'TextWord_zero');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 78), 'TextNumber_zero');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 79), 'CodeWord_zero');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 80), 'CodeNumber_zero');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 81), 'BoolValue_zero');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 82), 'DayValue_zero');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 83), 'BigValue_zero');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 84), 'AtValue_zero');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 85), 'StampValue_zero');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 86), 'GuidValue_zero');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 87), 'SpanValue_zero');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 88), 'WideCodeWord_zero');
        Pg.Close();
    end;

    // AssertEquals of the stored value, on a CardPart shown by a Card (97735).
    [Test]
    procedure CardPartOfCard_AssertEquals_Stored()
    var
        Pg: TestPage "LT GFI Cue Part Host";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = ''Alpha'', Actual = ''0''', ReadCardPartOfCard(Pg, 89), 'TextWord_stored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = ''42'', Actual = ''0''', ReadCardPartOfCard(Pg, 90), 'TextNumber_stored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = ''R1'', Actual = ''0''', ReadCardPartOfCard(Pg, 91), 'CodeWord_stored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = ''7'', Actual = ''0''', ReadCardPartOfCard(Pg, 92), 'CodeNumber_stored');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 93), 'IntValue_stored');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 94), 'IntZero_stored');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 95), 'DecValue_stored');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 96), 'DecBig_stored');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 97), 'OptValue_stored');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 98), 'KindValue_stored');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 99), 'KindValue_ordinal');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = ''R1'', Actual = ''0''', ReadCardPartOfCard(Pg, 100), 'WideCodeWord_stored');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 101), 'WideIntValue_stored');
        Pg.Close();
    end;

    // AssertEquals of the text a control outside a cuegroup shows, or another value, on a CardPart shown by a Card (97735).
    [Test]
    procedure CardPartOfCard_AssertEquals_Other()
    var
        Pg: TestPage "LT GFI Cue Part Host";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 102), 'TextWord_blank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 103), 'TextWord_int');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = ''42'', Actual = ''0''', ReadCardPartOfCard(Pg, 104), 'TextNumber_int');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 105), 'CodeWord_int');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = ''7'', Actual = ''0''', ReadCardPartOfCard(Pg, 106), 'CodeNumber_int');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 107), 'IntValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''6'', Actual = ''5''', ReadCardPartOfCard(Pg, 108), 'IntValue_other');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 109), 'IntValue_decimal');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''6'', Actual = ''5''', ReadCardPartOfCard(Pg, 110), 'IntValue_textother');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 111), 'IntZero_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 112), 'IntZero_blank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 113), 'DecValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''1.5'', Actual = ''1.50''', ReadCardPartOfCard(Pg, 114), 'DecValue_short');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''2.00'', Actual = ''1.50''', ReadCardPartOfCard(Pg, 115), 'DecValue_other');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''1.00'', Actual = ''1.50''', ReadCardPartOfCard(Pg, 116), 'DecValue_int');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 117), 'DecBig_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''1234.5'', Actual = ''1,234.50''', ReadCardPartOfCard(Pg, 118), 'DecBig_plain');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = ''Yes'', Actual = ''0''', ReadCardPartOfCard(Pg, 119), 'BoolValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = ''03/03/26'', Actual = ''0''', ReadCardPartOfCard(Pg, 120), 'DayValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = ''77'', Actual = ''0''', ReadCardPartOfCard(Pg, 121), 'BigValue_text');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 122), 'OptValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''Beta'', Actual = ''1''', ReadCardPartOfCard(Pg, 123), 'OptValue_name');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''2'', Actual = ''1''', ReadCardPartOfCard(Pg, 124), 'OptValue_other');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = ''10:30:00 AM'', Actual = ''0''', ReadCardPartOfCard(Pg, 125), 'AtValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = ''03/03/26 10:30 AM'', Actual = ''0''', ReadCardPartOfCard(Pg, 126), 'StampValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = ''{0F2E7C52-6E0B-4F51-9C3A-1B2C3D4E5F60}'', Actual = ''0''', ReadCardPartOfCard(Pg, 127), 'GuidValue_text');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 128), 'KindValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''Beta'', Actual = ''1''', ReadCardPartOfCard(Pg, 129), 'KindValue_name');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''2'', Actual = ''1''', ReadCardPartOfCard(Pg, 130), 'KindValue_other');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = ''1 minute 30 seconds'', Actual = ''0''', ReadCardPartOfCard(Pg, 131), 'SpanValue_text');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 132), 'WideCodeWord_int');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 133), 'WideIntValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''6'', Actual = ''5''', ReadCardPartOfCard(Pg, 134), 'WideIntValue_other');
        Pg.Close();
    end;

    // 1000, -100 and a wide 1000, which Value shows as 999+, on a CardPart shown by a Card (97735).
    [Test]
    procedure CardPartOfCard_LongIntegers_TypedReads()
    var
        Pg: TestPage "LT GFI Cue Part Host";
    begin
        Initialize(true);
        StoreLongIntegers();
        Pg.OpenView();
        Assert.AreEqual('1000', ReadCardPartOfCard(Pg, 135), 'IntValueAsInteger');
        Assert.AreEqual('1000', ReadCardPartOfCard(Pg, 136), 'IntValueAsDecimal');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 137), 'IntValueAsBoolean');
        Assert.AreEqual('-100', ReadCardPartOfCard(Pg, 138), 'IntZeroAsInteger');
        Assert.AreEqual('-100', ReadCardPartOfCard(Pg, 139), 'IntZeroAsDecimal');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 140), 'IntZeroAsBoolean');
        Assert.AreEqual('1000', ReadCardPartOfCard(Pg, 141), 'WideIntValueAsInteger');
        Assert.AreEqual('1000', ReadCardPartOfCard(Pg, 142), 'WideIntValueAsDecimal');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 143), 'WideIntValueAsBoolean');
        Pg.Close();
    end;

    // AsDate of the same numbers, on a CardPart shown by a Card (97735).
    [Test]
    procedure CardPartOfCard_LongIntegers_AsDate()
    var
        Pg: TestPage "LT GFI Cue Part Host";
    begin
        Initialize(true);
        StoreLongIntegers();
        Pg.OpenView();
        Assert.AreEqual('0001-05-14', ReadCardPartOfCard(Pg, 144), 'IntValue');
        Assert.AreEqual('error DateInvalid: The date is not valid.', ReadCardPartOfCard(Pg, 145), 'IntZero');
        Assert.AreEqual('0001-05-14', ReadCardPartOfCard(Pg, 146), 'WideIntValue');
        Pg.Close();
    end;

    // AssertEquals of the stored number, its text and 999+ on the same controls, on a CardPart shown by a Card (97735).
    [Test]
    procedure CardPartOfCard_LongIntegers_AssertEquals()
    var
        Pg: TestPage "LT GFI Cue Part Host";
    begin
        Initialize(true);
        StoreLongIntegers();
        Pg.OpenView();
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1000'', Actual = ''999+''', ReadCardPartOfCard(Pg, 147), 'IntValueStored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1000'', Actual = ''999+''', ReadCardPartOfCard(Pg, 148), 'IntValueStoredText');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 149), 'IntValueShown');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''-100'', Actual = ''999+''', ReadCardPartOfCard(Pg, 150), 'IntZeroStored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''-100'', Actual = ''999+''', ReadCardPartOfCard(Pg, 151), 'IntZeroStoredText');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 152), 'IntZeroShown');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''1000'', Actual = ''999+''', ReadCardPartOfCard(Pg, 153), 'WideIntValueStored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''1000'', Actual = ''999+''', ReadCardPartOfCard(Pg, 154), 'WideIntValueStoredText');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 155), 'WideIntValueShown');
        Pg.Close();
    end;

    // Value of each type with a row of blank values, on a CardPart shown by a Card (97735).
    [Test]
    procedure CardPartOfCard_BlankRow_Value()
    var
        Pg: TestPage "LT GFI Cue Part Host";
    begin
        Initialize(false);
        Pg.OpenView();
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 156), 'TextWordValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 157), 'TextNumberValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 158), 'CodeWordValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 159), 'CodeNumberValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 160), 'IntValueValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 161), 'IntZeroValue');
        Assert.AreEqual('0.00', ReadCardPartOfCard(Pg, 162), 'DecValueValue');
        Assert.AreEqual('0.00', ReadCardPartOfCard(Pg, 163), 'DecBigValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 164), 'BoolValueValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 165), 'DayValueValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 166), 'BigValueValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 167), 'OptValueValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 168), 'AtValueValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 169), 'StampValueValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 170), 'GuidValueValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 171), 'KindValueValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 172), 'SpanValueValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 173), 'WideCodeWordValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 174), 'WideIntValueValue');
        Pg.Close();
    end;

    // AsInteger of each type with a row of blank values, on a CardPart shown by a Card (97735).
    [Test]
    procedure CardPartOfCard_BlankRow_AsInteger()
    var
        Pg: TestPage "LT GFI Cue Part Host";
    begin
        Initialize(false);
        Pg.OpenView();
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 175), 'TextWord');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 176), 'TextNumber');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 177), 'CodeWord');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 178), 'CodeNumber');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 179), 'IntValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 180), 'IntZero');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 181), 'DecValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 182), 'DecBig');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 183), 'BoolValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 184), 'DayValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 185), 'BigValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 186), 'OptValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 187), 'AtValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 188), 'StampValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 189), 'GuidValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 190), 'KindValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 191), 'SpanValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 192), 'WideCodeWord');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 193), 'WideIntValue');
        Pg.Close();
    end;

    // AssertEquals of '0' and of an empty text with a row of blank values, on a CardPart shown by a Card (97735).
    [Test]
    procedure CardPartOfCard_BlankRow_AssertEquals()
    var
        Pg: TestPage "LT GFI Cue Part Host";
    begin
        Initialize(false);
        Pg.OpenView();
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 194), 'TextWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 195), 'TextWordBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 196), 'TextNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 197), 'TextNumberBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 198), 'CodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 199), 'CodeWordBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 200), 'CodeNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 201), 'CodeNumberBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 202), 'IntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 203), 'IntValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 204), 'IntZeroZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 205), 'IntZeroBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0'', Actual = ''0.00''', ReadCardPartOfCard(Pg, 206), 'DecValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0.00''', ReadCardPartOfCard(Pg, 207), 'DecValueBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''0'', Actual = ''0.00''', ReadCardPartOfCard(Pg, 208), 'DecBigZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0.00''', ReadCardPartOfCard(Pg, 209), 'DecBigBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 210), 'BoolValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 211), 'BoolValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 212), 'DayValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 213), 'DayValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 214), 'BigValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 215), 'BigValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 216), 'OptValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 217), 'OptValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 218), 'AtValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 219), 'AtValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 220), 'StampValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 221), 'StampValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 222), 'GuidValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 223), 'GuidValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 224), 'KindValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 225), 'KindValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 226), 'SpanValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 227), 'SpanValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 228), 'WideCodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 229), 'WideCodeWordBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 230), 'WideIntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 231), 'WideIntValueBlank');
        Pg.Close();
    end;

    // Value of each type with no row, on a CardPart shown by a Card (97735).
    [Test]
    procedure CardPartOfCard_NoRow_Value()
    var
        Pg: TestPage "LT GFI Cue Part Host";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 232), 'TextWordValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 233), 'TextNumberValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 234), 'CodeWordValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 235), 'CodeNumberValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 236), 'IntValueValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 237), 'IntZeroValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 238), 'DecValueValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 239), 'DecBigValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 240), 'BoolValueValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 241), 'DayValueValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 242), 'BigValueValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 243), 'OptValueValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 244), 'AtValueValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 245), 'StampValueValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 246), 'GuidValueValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 247), 'KindValueValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 248), 'SpanValueValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 249), 'WideCodeWordValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 250), 'WideIntValueValue');
        Pg.Close();
    end;

    // AsInteger of each type with no row, on a CardPart shown by a Card (97735).
    [Test]
    procedure CardPartOfCard_NoRow_AsInteger()
    var
        Pg: TestPage "LT GFI Cue Part Host";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 251), 'TextWord');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 252), 'TextNumber');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 253), 'CodeWord');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 254), 'CodeNumber');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 255), 'IntValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 256), 'IntZero');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 257), 'DecValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 258), 'DecBig');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 259), 'BoolValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 260), 'DayValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 261), 'BigValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 262), 'OptValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 263), 'AtValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 264), 'StampValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 265), 'GuidValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 266), 'KindValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 267), 'SpanValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 268), 'WideCodeWord');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 269), 'WideIntValue');
        Pg.Close();
    end;

    // AssertEquals of '0' and of an empty text with no row, on a CardPart shown by a Card (97735).
    [Test]
    procedure CardPartOfCard_NoRow_AssertEquals()
    var
        Pg: TestPage "LT GFI Cue Part Host";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 270), 'TextWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 271), 'TextWordBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 272), 'TextNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 273), 'TextNumberBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 274), 'CodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 275), 'CodeWordBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 276), 'CodeNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 277), 'CodeNumberBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 278), 'IntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 279), 'IntValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 280), 'IntZeroZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 281), 'IntZeroBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 282), 'DecValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 283), 'DecValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 284), 'DecBigZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 285), 'DecBigBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 286), 'BoolValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 287), 'BoolValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 288), 'DayValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 289), 'DayValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 290), 'BigValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 291), 'BigValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 292), 'OptValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 293), 'OptValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 294), 'AtValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 295), 'AtValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 296), 'StampValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 297), 'StampValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 298), 'GuidValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 299), 'GuidValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 300), 'KindValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 301), 'KindValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 302), 'SpanValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 303), 'SpanValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 304), 'WideCodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 305), 'WideCodeWordBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 306), 'WideIntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 307), 'WideIntValueBlank');
        Pg.Close();
    end;

    // AsInteger of a field of each type in a cuegroup, on a Card with every type in a wide cuegroup (97781).
    [Test]
    procedure WideCard_AsInteger_EachType()
    var
        Pg: TestPage "LT CTR Wide Cues";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('0', ReadWideCard(Pg, 1), 'TextWord');
        Assert.AreEqual('0', ReadWideCard(Pg, 2), 'TextNumber');
        Assert.AreEqual('0', ReadWideCard(Pg, 3), 'CodeWord');
        Assert.AreEqual('0', ReadWideCard(Pg, 4), 'CodeNumber');
        Assert.AreEqual('5', ReadWideCard(Pg, 5), 'IntValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 6), 'IntZero');
        Assert.AreEqual('2', ReadWideCard(Pg, 7), 'DecValue');
        Assert.AreEqual('1234', ReadWideCard(Pg, 8), 'DecBig');
        Assert.AreEqual('0', ReadWideCard(Pg, 9), 'BoolValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 10), 'DayValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 11), 'BigValue');
        Assert.AreEqual('1', ReadWideCard(Pg, 12), 'OptValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 13), 'AtValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 14), 'StampValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 15), 'GuidValue');
        Assert.AreEqual('1', ReadWideCard(Pg, 16), 'KindValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 17), 'SpanValue');
        Pg.Close();
    end;

    // AsDecimal of a field of each type in a cuegroup, on a Card with every type in a wide cuegroup (97781).
    [Test]
    procedure WideCard_AsDecimal_EachType()
    var
        Pg: TestPage "LT CTR Wide Cues";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('0', ReadWideCard(Pg, 18), 'TextWord');
        Assert.AreEqual('0', ReadWideCard(Pg, 19), 'TextNumber');
        Assert.AreEqual('0', ReadWideCard(Pg, 20), 'CodeWord');
        Assert.AreEqual('0', ReadWideCard(Pg, 21), 'CodeNumber');
        Assert.AreEqual('5', ReadWideCard(Pg, 22), 'IntValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 23), 'IntZero');
        Assert.AreEqual('1.5', ReadWideCard(Pg, 24), 'DecValue');
        Assert.AreEqual('1234.5', ReadWideCard(Pg, 25), 'DecBig');
        Assert.AreEqual('0', ReadWideCard(Pg, 26), 'BoolValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 27), 'DayValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 28), 'BigValue');
        Assert.AreEqual('1', ReadWideCard(Pg, 29), 'OptValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 30), 'AtValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 31), 'StampValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 32), 'GuidValue');
        Assert.AreEqual('1', ReadWideCard(Pg, 33), 'KindValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 34), 'SpanValue');
        Pg.Close();
    end;

    // AsBoolean of a field of each type in a cuegroup, on a Card with every type in a wide cuegroup (97781).
    [Test]
    procedure WideCard_AsBoolean_EachType()
    var
        Pg: TestPage "LT CTR Wide Cues";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 35), 'TextWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 36), 'TextNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 37), 'CodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 38), 'CodeNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 39), 'IntValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 40), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.', ReadWideCard(Pg, 41), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.', ReadWideCard(Pg, 42), 'DecBig');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 43), 'BoolValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 44), 'DayValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 45), 'BigValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 46), 'OptValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 47), 'AtValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 48), 'StampValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 49), 'GuidValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 50), 'KindValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 51), 'SpanValue');
        Pg.Close();
    end;

    // AsDate of a field of each type that Value shows as 0 in a cuegroup, on a Card with every type in a wide cuegroup (97781).
    [Test]
    procedure WideCard_AsDate_TypesShownAsZero()
    var
        Pg: TestPage "LT CTR Wide Cues";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('', ReadWideCard(Pg, 52), 'TextWord');
        Assert.AreEqual('', ReadWideCard(Pg, 53), 'TextNumber');
        Assert.AreEqual('', ReadWideCard(Pg, 54), 'CodeWord');
        Assert.AreEqual('', ReadWideCard(Pg, 55), 'CodeNumber');
        Assert.AreEqual('', ReadWideCard(Pg, 56), 'BoolValue');
        Assert.AreEqual('', ReadWideCard(Pg, 57), 'DayValue');
        Assert.AreEqual('', ReadWideCard(Pg, 58), 'BigValue');
        Assert.AreEqual('', ReadWideCard(Pg, 59), 'AtValue');
        Assert.AreEqual('', ReadWideCard(Pg, 60), 'StampValue');
        Assert.AreEqual('', ReadWideCard(Pg, 61), 'GuidValue');
        Assert.AreEqual('', ReadWideCard(Pg, 62), 'SpanValue');
        Pg.Close();
    end;

    // AsDate of an Integer, a Decimal, an Option and an Enum field in a cuegroup, on a Card with every type in a wide cuegroup (97781).
    [Test]
    procedure WideCard_AsDate_Numbers()
    var
        Pg: TestPage "LT CTR Wide Cues";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error DateInvalid: The date is not valid.', ReadWideCard(Pg, 63), 'IntValue');
        Assert.AreEqual('', ReadWideCard(Pg, 64), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.', ReadWideCard(Pg, 65), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.', ReadWideCard(Pg, 66), 'DecBig');
        Assert.AreEqual('0001-01-02', ReadWideCard(Pg, 67), 'OptValue');
        Assert.AreEqual('0001-01-02', ReadWideCard(Pg, 68), 'KindValue');
        Pg.Close();
    end;

    // Value of a field of each type, on a Card with every type in a wide cuegroup (97781).
    [Test]
    procedure WideCard_Value_EachType()
    var
        Pg: TestPage "LT CTR Wide Cues";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('0', ReadWideCard(Pg, 69), 'TextWord');
        Assert.AreEqual('0', ReadWideCard(Pg, 70), 'TextNumber');
        Assert.AreEqual('0', ReadWideCard(Pg, 71), 'CodeWord');
        Assert.AreEqual('0', ReadWideCard(Pg, 72), 'CodeNumber');
        Assert.AreEqual('5', ReadWideCard(Pg, 73), 'IntValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 74), 'IntZero');
        Assert.AreEqual('1.50', ReadWideCard(Pg, 75), 'DecValue');
        Assert.AreEqual('1,234.50', ReadWideCard(Pg, 76), 'DecBig');
        Assert.AreEqual('0', ReadWideCard(Pg, 77), 'BoolValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 78), 'DayValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 79), 'BigValue');
        Assert.AreEqual('1', ReadWideCard(Pg, 80), 'OptValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 81), 'AtValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 82), 'StampValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 83), 'GuidValue');
        Assert.AreEqual('1', ReadWideCard(Pg, 84), 'KindValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 85), 'SpanValue');
        Pg.Close();
    end;

    // AssertEquals of '0', which Value shows, on a Card with every type in a wide cuegroup (97781).
    [Test]
    procedure WideCard_AssertEquals_Zero()
    var
        Pg: TestPage "LT CTR Wide Cues";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('equal', ReadWideCard(Pg, 86), 'TextWord_zero');
        Assert.AreEqual('equal', ReadWideCard(Pg, 87), 'TextNumber_zero');
        Assert.AreEqual('equal', ReadWideCard(Pg, 88), 'CodeWord_zero');
        Assert.AreEqual('equal', ReadWideCard(Pg, 89), 'CodeNumber_zero');
        Assert.AreEqual('equal', ReadWideCard(Pg, 90), 'BoolValue_zero');
        Assert.AreEqual('equal', ReadWideCard(Pg, 91), 'DayValue_zero');
        Assert.AreEqual('equal', ReadWideCard(Pg, 92), 'BigValue_zero');
        Assert.AreEqual('equal', ReadWideCard(Pg, 93), 'AtValue_zero');
        Assert.AreEqual('equal', ReadWideCard(Pg, 94), 'StampValue_zero');
        Assert.AreEqual('equal', ReadWideCard(Pg, 95), 'GuidValue_zero');
        Assert.AreEqual('equal', ReadWideCard(Pg, 96), 'SpanValue_zero');
        Pg.Close();
    end;

    // AssertEquals of the stored value, on a Card with every type in a wide cuegroup (97781).
    [Test]
    procedure WideCard_AssertEquals_Stored()
    var
        Pg: TestPage "LT CTR Wide Cues";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = ''Alpha'', Actual = ''0''', ReadWideCard(Pg, 97), 'TextWord_stored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = ''42'', Actual = ''0''', ReadWideCard(Pg, 98), 'TextNumber_stored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = ''R1'', Actual = ''0''', ReadWideCard(Pg, 99), 'CodeWord_stored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = ''7'', Actual = ''0''', ReadWideCard(Pg, 100), 'CodeNumber_stored');
        Assert.AreEqual('equal', ReadWideCard(Pg, 101), 'IntValue_stored');
        Assert.AreEqual('equal', ReadWideCard(Pg, 102), 'IntZero_stored');
        Assert.AreEqual('equal', ReadWideCard(Pg, 103), 'DecValue_stored');
        Assert.AreEqual('equal', ReadWideCard(Pg, 104), 'DecBig_stored');
        Assert.AreEqual('equal', ReadWideCard(Pg, 105), 'OptValue_stored');
        Assert.AreEqual('equal', ReadWideCard(Pg, 106), 'KindValue_stored');
        Assert.AreEqual('equal', ReadWideCard(Pg, 107), 'KindValue_ordinal');
        Pg.Close();
    end;

    // AssertEquals of the text a control outside a cuegroup shows, or another value, on a Card with every type in a wide cuegroup (97781).
    [Test]
    procedure WideCard_AssertEquals_Other()
    var
        Pg: TestPage "LT CTR Wide Cues";
    begin
        Initialize(true);
        Pg.OpenView();
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadWideCard(Pg, 108), 'TextWord_blank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 109), 'TextWord_int');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = ''42'', Actual = ''0''', ReadWideCard(Pg, 110), 'TextNumber_int');
        Assert.AreEqual('equal', ReadWideCard(Pg, 111), 'CodeWord_int');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = ''7'', Actual = ''0''', ReadWideCard(Pg, 112), 'CodeNumber_int');
        Assert.AreEqual('equal', ReadWideCard(Pg, 113), 'IntValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''6'', Actual = ''5''', ReadWideCard(Pg, 114), 'IntValue_other');
        Assert.AreEqual('equal', ReadWideCard(Pg, 115), 'IntValue_decimal');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''6'', Actual = ''5''', ReadWideCard(Pg, 116), 'IntValue_textother');
        Assert.AreEqual('equal', ReadWideCard(Pg, 117), 'IntZero_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadWideCard(Pg, 118), 'IntZero_blank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 119), 'DecValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''1.5'', Actual = ''1.50''', ReadWideCard(Pg, 120), 'DecValue_short');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''2.00'', Actual = ''1.50''', ReadWideCard(Pg, 121), 'DecValue_other');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''1.00'', Actual = ''1.50''', ReadWideCard(Pg, 122), 'DecValue_int');
        Assert.AreEqual('equal', ReadWideCard(Pg, 123), 'DecBig_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''1234.5'', Actual = ''1,234.50''', ReadWideCard(Pg, 124), 'DecBig_plain');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = ''Yes'', Actual = ''0''', ReadWideCard(Pg, 125), 'BoolValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = ''03/03/26'', Actual = ''0''', ReadWideCard(Pg, 126), 'DayValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = ''77'', Actual = ''0''', ReadWideCard(Pg, 127), 'BigValue_text');
        Assert.AreEqual('equal', ReadWideCard(Pg, 128), 'OptValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''Beta'', Actual = ''1''', ReadWideCard(Pg, 129), 'OptValue_name');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''2'', Actual = ''1''', ReadWideCard(Pg, 130), 'OptValue_other');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = ''10:30:00 AM'', Actual = ''0''', ReadWideCard(Pg, 131), 'AtValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = ''03/03/26 10:30 AM'', Actual = ''0''', ReadWideCard(Pg, 132), 'StampValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = ''{0F2E7C52-6E0B-4F51-9C3A-1B2C3D4E5F60}'', Actual = ''0''', ReadWideCard(Pg, 133), 'GuidValue_text');
        Assert.AreEqual('equal', ReadWideCard(Pg, 134), 'KindValue_text');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''Beta'', Actual = ''1''', ReadWideCard(Pg, 135), 'KindValue_name');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''2'', Actual = ''1''', ReadWideCard(Pg, 136), 'KindValue_other');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = ''1 minute 30 seconds'', Actual = ''0''', ReadWideCard(Pg, 137), 'SpanValue_text');
        Pg.Close();
    end;

    // 1000, -100 and a wide 1000, which Value shows as 999+, on a Card with every type in a wide cuegroup (97781).
    [Test]
    procedure WideCard_LongIntegers_TypedReads()
    var
        Pg: TestPage "LT CTR Wide Cues";
    begin
        Initialize(true);
        StoreLongIntegers();
        Pg.OpenView();
        Assert.AreEqual('1000', ReadWideCard(Pg, 138), 'IntValueAsInteger');
        Assert.AreEqual('1000', ReadWideCard(Pg, 139), 'IntValueAsDecimal');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 140), 'IntValueAsBoolean');
        Assert.AreEqual('-100', ReadWideCard(Pg, 141), 'IntZeroAsInteger');
        Assert.AreEqual('-100', ReadWideCard(Pg, 142), 'IntZeroAsDecimal');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 143), 'IntZeroAsBoolean');
        Pg.Close();
    end;

    // AsDate of the same numbers, on a Card with every type in a wide cuegroup (97781).
    [Test]
    procedure WideCard_LongIntegers_AsDate()
    var
        Pg: TestPage "LT CTR Wide Cues";
    begin
        Initialize(true);
        StoreLongIntegers();
        Pg.OpenView();
        Assert.AreEqual('0001-05-14', ReadWideCard(Pg, 144), 'IntValue');
        Assert.AreEqual('error DateInvalid: The date is not valid.', ReadWideCard(Pg, 145), 'IntZero');
        Pg.Close();
    end;

    // AssertEquals of the stored number, its text and 999+ on the same controls, on a Card with every type in a wide cuegroup (97781).
    [Test]
    procedure WideCard_LongIntegers_AssertEquals()
    var
        Pg: TestPage "LT CTR Wide Cues";
    begin
        Initialize(true);
        StoreLongIntegers();
        Pg.OpenView();
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1000'', Actual = ''999+''', ReadWideCard(Pg, 146), 'IntValueStored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1000'', Actual = ''999+''', ReadWideCard(Pg, 147), 'IntValueStoredText');
        Assert.AreEqual('equal', ReadWideCard(Pg, 148), 'IntValueShown');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''-100'', Actual = ''999+''', ReadWideCard(Pg, 149), 'IntZeroStored');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''-100'', Actual = ''999+''', ReadWideCard(Pg, 150), 'IntZeroStoredText');
        Assert.AreEqual('equal', ReadWideCard(Pg, 151), 'IntZeroShown');
        Pg.Close();
    end;

    // Value of each type with a row of blank values, on a Card with every type in a wide cuegroup (97781).
    [Test]
    procedure WideCard_BlankRow_Value()
    var
        Pg: TestPage "LT CTR Wide Cues";
    begin
        Initialize(false);
        Pg.OpenView();
        Assert.AreEqual('0', ReadWideCard(Pg, 152), 'TextWordValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 153), 'TextNumberValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 154), 'CodeWordValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 155), 'CodeNumberValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 156), 'IntValueValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 157), 'IntZeroValue');
        Assert.AreEqual('0.00', ReadWideCard(Pg, 158), 'DecValueValue');
        Assert.AreEqual('0.00', ReadWideCard(Pg, 159), 'DecBigValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 160), 'BoolValueValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 161), 'DayValueValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 162), 'BigValueValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 163), 'OptValueValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 164), 'AtValueValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 165), 'StampValueValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 166), 'GuidValueValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 167), 'KindValueValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 168), 'SpanValueValue');
        Pg.Close();
    end;

    // AsInteger of each type with a row of blank values, on a Card with every type in a wide cuegroup (97781).
    [Test]
    procedure WideCard_BlankRow_AsInteger()
    var
        Pg: TestPage "LT CTR Wide Cues";
    begin
        Initialize(false);
        Pg.OpenView();
        Assert.AreEqual('0', ReadWideCard(Pg, 169), 'TextWord');
        Assert.AreEqual('0', ReadWideCard(Pg, 170), 'TextNumber');
        Assert.AreEqual('0', ReadWideCard(Pg, 171), 'CodeWord');
        Assert.AreEqual('0', ReadWideCard(Pg, 172), 'CodeNumber');
        Assert.AreEqual('0', ReadWideCard(Pg, 173), 'IntValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 174), 'IntZero');
        Assert.AreEqual('0', ReadWideCard(Pg, 175), 'DecValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 176), 'DecBig');
        Assert.AreEqual('0', ReadWideCard(Pg, 177), 'BoolValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 178), 'DayValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 179), 'BigValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 180), 'OptValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 181), 'AtValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 182), 'StampValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 183), 'GuidValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 184), 'KindValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 185), 'SpanValue');
        Pg.Close();
    end;

    // AssertEquals of '0' and of an empty text with a row of blank values, on a Card with every type in a wide cuegroup (97781).
    [Test]
    procedure WideCard_BlankRow_AssertEquals()
    var
        Pg: TestPage "LT CTR Wide Cues";
    begin
        Initialize(false);
        Pg.OpenView();
        Assert.AreEqual('equal', ReadWideCard(Pg, 186), 'TextWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadWideCard(Pg, 187), 'TextWordBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 188), 'TextNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''', ReadWideCard(Pg, 189), 'TextNumberBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 190), 'CodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''', ReadWideCard(Pg, 191), 'CodeWordBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 192), 'CodeNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''', ReadWideCard(Pg, 193), 'CodeNumberBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 194), 'IntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 195), 'IntValueBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 196), 'IntZeroZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadWideCard(Pg, 197), 'IntZeroBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0'', Actual = ''0.00''', ReadWideCard(Pg, 198), 'DecValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0.00''', ReadWideCard(Pg, 199), 'DecValueBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''0'', Actual = ''0.00''', ReadWideCard(Pg, 200), 'DecBigZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0.00''', ReadWideCard(Pg, 201), 'DecBigBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 202), 'BoolValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 203), 'BoolValueBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 204), 'DayValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 205), 'DayValueBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 206), 'BigValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 207), 'BigValueBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 208), 'OptValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 209), 'OptValueBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 210), 'AtValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 211), 'AtValueBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 212), 'StampValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 213), 'StampValueBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 214), 'GuidValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 215), 'GuidValueBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 216), 'KindValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 217), 'KindValueBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 218), 'SpanValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 219), 'SpanValueBlank');
        Pg.Close();
    end;

    // Value of each type with no row, on a Card with every type in a wide cuegroup (97781).
    [Test]
    procedure WideCard_NoRow_Value()
    var
        Pg: TestPage "LT CTR Wide Cues";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('0', ReadWideCard(Pg, 220), 'TextWordValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 221), 'TextNumberValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 222), 'CodeWordValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 223), 'CodeNumberValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 224), 'IntValueValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 225), 'IntZeroValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 226), 'DecValueValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 227), 'DecBigValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 228), 'BoolValueValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 229), 'DayValueValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 230), 'BigValueValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 231), 'OptValueValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 232), 'AtValueValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 233), 'StampValueValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 234), 'GuidValueValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 235), 'KindValueValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 236), 'SpanValueValue');
        Pg.Close();
    end;

    // AsInteger of each type with no row, on a Card with every type in a wide cuegroup (97781).
    [Test]
    procedure WideCard_NoRow_AsInteger()
    var
        Pg: TestPage "LT CTR Wide Cues";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('0', ReadWideCard(Pg, 237), 'TextWord');
        Assert.AreEqual('0', ReadWideCard(Pg, 238), 'TextNumber');
        Assert.AreEqual('0', ReadWideCard(Pg, 239), 'CodeWord');
        Assert.AreEqual('0', ReadWideCard(Pg, 240), 'CodeNumber');
        Assert.AreEqual('0', ReadWideCard(Pg, 241), 'IntValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 242), 'IntZero');
        Assert.AreEqual('0', ReadWideCard(Pg, 243), 'DecValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 244), 'DecBig');
        Assert.AreEqual('0', ReadWideCard(Pg, 245), 'BoolValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 246), 'DayValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 247), 'BigValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 248), 'OptValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 249), 'AtValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 250), 'StampValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 251), 'GuidValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 252), 'KindValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 253), 'SpanValue');
        Pg.Close();
    end;

    // AssertEquals of '0' and of an empty text with no row, on a Card with every type in a wide cuegroup (97781).
    [Test]
    procedure WideCard_NoRow_AssertEquals()
    var
        Pg: TestPage "LT CTR Wide Cues";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('equal', ReadWideCard(Pg, 254), 'TextWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadWideCard(Pg, 255), 'TextWordBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 256), 'TextNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''', ReadWideCard(Pg, 257), 'TextNumberBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 258), 'CodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''', ReadWideCard(Pg, 259), 'CodeWordBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 260), 'CodeNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''', ReadWideCard(Pg, 261), 'CodeNumberBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 262), 'IntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 263), 'IntValueBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 264), 'IntZeroZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadWideCard(Pg, 265), 'IntZeroBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 266), 'DecValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 267), 'DecValueBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 268), 'DecBigZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0''', ReadWideCard(Pg, 269), 'DecBigBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 270), 'BoolValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 271), 'BoolValueBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 272), 'DayValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 273), 'DayValueBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 274), 'BigValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 275), 'BigValueBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 276), 'OptValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 277), 'OptValueBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 278), 'AtValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 279), 'AtValueBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 280), 'StampValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 281), 'StampValueBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 282), 'GuidValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 283), 'GuidValueBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 284), 'KindValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 285), 'KindValueBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 286), 'SpanValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 287), 'SpanValueBlank');
        Pg.Close();
    end;

    [TryFunction]
    local procedure TryCard(var Pg: TestPage "LT GFI Cue Types"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            1: Shown := Format(Pg.CueTextWord.AsInteger(), 0, 9);
            2: Shown := Format(Pg.CueTextNumber.AsInteger(), 0, 9);
            3: Shown := Format(Pg.CueCodeWord.AsInteger(), 0, 9);
            4: Shown := Format(Pg.CueCodeNumber.AsInteger(), 0, 9);
            5: Shown := Format(Pg.CueIntValue.AsInteger(), 0, 9);
            6: Shown := Format(Pg.CueIntZero.AsInteger(), 0, 9);
            7: Shown := Format(Pg.CueDecValue.AsInteger(), 0, 9);
            8: Shown := Format(Pg.CueDecBig.AsInteger(), 0, 9);
            9: Shown := Format(Pg.CueBoolValue.AsInteger(), 0, 9);
            10: Shown := Format(Pg.CueDayValue.AsInteger(), 0, 9);
            11: Shown := Format(Pg.CueBigValue.AsInteger(), 0, 9);
            12: Shown := Format(Pg.CueOptValue.AsInteger(), 0, 9);
            13: Shown := Format(Pg.CueAtValue.AsInteger(), 0, 9);
            14: Shown := Format(Pg.CueStampValue.AsInteger(), 0, 9);
            15: Shown := Format(Pg.CueGuidValue.AsInteger(), 0, 9);
            16: Shown := Format(Pg.CueKindValue.AsInteger(), 0, 9);
            17: Shown := Format(Pg.CueSpanValue.AsInteger(), 0, 9);
            18: Shown := Format(Pg.WideCodeWord.AsInteger(), 0, 9);
            19: Shown := Format(Pg.WideIntValue.AsInteger(), 0, 9);
            20: Shown := Format(Pg.CueTextWord.AsDecimal(), 0, 9);
            21: Shown := Format(Pg.CueTextNumber.AsDecimal(), 0, 9);
            22: Shown := Format(Pg.CueCodeWord.AsDecimal(), 0, 9);
            23: Shown := Format(Pg.CueCodeNumber.AsDecimal(), 0, 9);
            24: Shown := Format(Pg.CueIntValue.AsDecimal(), 0, 9);
            25: Shown := Format(Pg.CueIntZero.AsDecimal(), 0, 9);
            26: Shown := Format(Pg.CueDecValue.AsDecimal(), 0, 9);
            27: Shown := Format(Pg.CueDecBig.AsDecimal(), 0, 9);
            28: Shown := Format(Pg.CueBoolValue.AsDecimal(), 0, 9);
            29: Shown := Format(Pg.CueDayValue.AsDecimal(), 0, 9);
            30: Shown := Format(Pg.CueBigValue.AsDecimal(), 0, 9);
            31: Shown := Format(Pg.CueOptValue.AsDecimal(), 0, 9);
            32: Shown := Format(Pg.CueAtValue.AsDecimal(), 0, 9);
            33: Shown := Format(Pg.CueStampValue.AsDecimal(), 0, 9);
            34: Shown := Format(Pg.CueGuidValue.AsDecimal(), 0, 9);
            35: Shown := Format(Pg.CueKindValue.AsDecimal(), 0, 9);
            36: Shown := Format(Pg.CueSpanValue.AsDecimal(), 0, 9);
            37: Shown := Format(Pg.WideCodeWord.AsDecimal(), 0, 9);
            38: Shown := Format(Pg.WideIntValue.AsDecimal(), 0, 9);
            39: Shown := Format(Pg.CueTextWord.AsBoolean(), 0, 9);
            40: Shown := Format(Pg.CueTextNumber.AsBoolean(), 0, 9);
            41: Shown := Format(Pg.CueCodeWord.AsBoolean(), 0, 9);
            42: Shown := Format(Pg.CueCodeNumber.AsBoolean(), 0, 9);
            43: Shown := Format(Pg.CueIntValue.AsBoolean(), 0, 9);
            44: Shown := Format(Pg.CueIntZero.AsBoolean(), 0, 9);
            45: Shown := Format(Pg.CueDecValue.AsBoolean(), 0, 9);
            46: Shown := Format(Pg.CueDecBig.AsBoolean(), 0, 9);
            47: Shown := Format(Pg.CueBoolValue.AsBoolean(), 0, 9);
            48: Shown := Format(Pg.CueDayValue.AsBoolean(), 0, 9);
            49: Shown := Format(Pg.CueBigValue.AsBoolean(), 0, 9);
            50: Shown := Format(Pg.CueOptValue.AsBoolean(), 0, 9);
            51: Shown := Format(Pg.CueAtValue.AsBoolean(), 0, 9);
            52: Shown := Format(Pg.CueStampValue.AsBoolean(), 0, 9);
            53: Shown := Format(Pg.CueGuidValue.AsBoolean(), 0, 9);
            54: Shown := Format(Pg.CueKindValue.AsBoolean(), 0, 9);
            55: Shown := Format(Pg.CueSpanValue.AsBoolean(), 0, 9);
            56: Shown := Format(Pg.WideCodeWord.AsBoolean(), 0, 9);
            57: Shown := Format(Pg.WideIntValue.AsBoolean(), 0, 9);
            58: Shown := Format(Pg.CueTextWord.AsDate(), 0, 9);
            59: Shown := Format(Pg.CueTextNumber.AsDate(), 0, 9);
            60: Shown := Format(Pg.CueCodeWord.AsDate(), 0, 9);
            61: Shown := Format(Pg.CueCodeNumber.AsDate(), 0, 9);
            62: Shown := Format(Pg.CueBoolValue.AsDate(), 0, 9);
            63: Shown := Format(Pg.CueDayValue.AsDate(), 0, 9);
            64: Shown := Format(Pg.CueBigValue.AsDate(), 0, 9);
            65: Shown := Format(Pg.CueAtValue.AsDate(), 0, 9);
            66: Shown := Format(Pg.CueStampValue.AsDate(), 0, 9);
            67: Shown := Format(Pg.CueGuidValue.AsDate(), 0, 9);
            68: Shown := Format(Pg.CueSpanValue.AsDate(), 0, 9);
            69: Shown := Format(Pg.WideCodeWord.AsDate(), 0, 9);
            70: Shown := Format(Pg.CueIntValue.AsDate(), 0, 9);
            71: Shown := Format(Pg.CueIntZero.AsDate(), 0, 9);
            72: Shown := Format(Pg.CueDecValue.AsDate(), 0, 9);
            73: Shown := Format(Pg.CueDecBig.AsDate(), 0, 9);
            74: Shown := Format(Pg.CueOptValue.AsDate(), 0, 9);
            75: Shown := Format(Pg.CueKindValue.AsDate(), 0, 9);
            76: Shown := Format(Pg.WideIntValue.AsDate(), 0, 9);
            77: Shown := Format(Pg.CueTextWord.AsTime(), 0, 9);
            78: Shown := Format(Pg.CueTextNumber.AsTime(), 0, 9);
            79: Shown := Format(Pg.CueCodeWord.AsTime(), 0, 9);
            80: Shown := Format(Pg.CueCodeNumber.AsTime(), 0, 9);
            81: Shown := Format(Pg.CueIntValue.AsTime(), 0, 9);
            82: Shown := Format(Pg.CueIntZero.AsTime(), 0, 9);
            83: Shown := Format(Pg.CueDecValue.AsTime(), 0, 9);
            84: Shown := Format(Pg.CueDecBig.AsTime(), 0, 9);
            85: Shown := Format(Pg.CueBoolValue.AsTime(), 0, 9);
            86: Shown := Format(Pg.CueDayValue.AsTime(), 0, 9);
            87: Shown := Format(Pg.CueBigValue.AsTime(), 0, 9);
            88: Shown := Format(Pg.CueOptValue.AsTime(), 0, 9);
            89: Shown := Format(Pg.CueAtValue.AsTime(), 0, 9);
            90: Shown := Format(Pg.CueStampValue.AsTime(), 0, 9);
            91: Shown := Format(Pg.CueGuidValue.AsTime(), 0, 9);
            92: Shown := Format(Pg.CueKindValue.AsTime(), 0, 9);
            93: Shown := Format(Pg.CueSpanValue.AsTime(), 0, 9);
            94: Shown := Format(Pg.WideCodeWord.AsTime(), 0, 9);
            95: Shown := Format(Pg.WideIntValue.AsTime(), 0, 9);
            96: Pg.CueTextWord.AssertEquals('Alpha');
            97: Pg.CueTextWord.AssertEquals('0');
            98: Pg.CueTextWord.AssertEquals('');
            99: Pg.CueTextWord.AssertEquals(0);
            100: Pg.CueTextNumber.AssertEquals('42');
            101: Pg.CueTextNumber.AssertEquals('0');
            102: Pg.CueTextNumber.AssertEquals(42);
            103: Pg.CueCodeWord.AssertEquals('R1');
            104: Pg.CueCodeWord.AssertEquals('0');
            105: Pg.CueCodeWord.AssertEquals(0);
            106: Pg.CueCodeNumber.AssertEquals('7');
            107: Pg.CueCodeNumber.AssertEquals('0');
            108: Pg.CueCodeNumber.AssertEquals(7);
            109: Pg.CueIntValue.AssertEquals(5);
            110: Pg.CueIntValue.AssertEquals('5');
            111: Pg.CueIntValue.AssertEquals(6);
            112: Pg.CueIntValue.AssertEquals(5.0);
            113: Pg.CueIntValue.AssertEquals('6');
            114: Pg.CueIntZero.AssertEquals(0);
            115: Pg.CueIntZero.AssertEquals('0');
            116: Pg.CueIntZero.AssertEquals('');
            117: Pg.CueDecValue.AssertEquals(1.5);
            118: Pg.CueDecValue.AssertEquals('1.50');
            119: Pg.CueDecValue.AssertEquals('1.5');
            120: Pg.CueDecValue.AssertEquals(2);
            121: Pg.CueDecValue.AssertEquals(1);
            122: Pg.CueDecBig.AssertEquals(1234.5);
            123: Pg.CueDecBig.AssertEquals('1,234.50');
            124: Pg.CueDecBig.AssertEquals('1234.5');
            125: Pg.CueBoolValue.AssertEquals('0');
            126: Pg.CueBoolValue.AssertEquals('Yes');
            127: Pg.CueDayValue.AssertEquals('0');
            128: Pg.CueDayValue.AssertEquals('03/03/26');
            129: Pg.CueBigValue.AssertEquals('77');
            130: Pg.CueBigValue.AssertEquals('0');
            131: Pg.CueOptValue.AssertEquals(1);
            132: Pg.CueOptValue.AssertEquals('1');
            133: Pg.CueOptValue.AssertEquals('Beta');
            134: Pg.CueOptValue.AssertEquals(2);
            135: Pg.CueAtValue.AssertEquals('0');
            136: Pg.CueAtValue.AssertEquals('10:30:00 AM');
            137: Pg.CueStampValue.AssertEquals('0');
            138: Pg.CueStampValue.AssertEquals('03/03/26 10:30 AM');
            139: Pg.CueGuidValue.AssertEquals('{0F2E7C52-6E0B-4F51-9C3A-1B2C3D4E5F60}');
            140: Pg.CueGuidValue.AssertEquals('0');
            141: Pg.CueKindValue.AssertEquals(Enum::"LT GFI Cue Kind"::Beta);
            142: Pg.CueKindValue.AssertEquals(1);
            143: Pg.CueKindValue.AssertEquals('1');
            144: Pg.CueKindValue.AssertEquals('Beta');
            145: Pg.CueKindValue.AssertEquals(2);
            146: Pg.CueSpanValue.AssertEquals('0');
            147: Pg.CueSpanValue.AssertEquals('1 minute 30 seconds');
            148: Pg.WideCodeWord.AssertEquals('R1');
            149: Pg.WideCodeWord.AssertEquals('0');
            150: Pg.WideCodeWord.AssertEquals(0);
            151: Pg.WideIntValue.AssertEquals(5);
            152: Pg.WideIntValue.AssertEquals('5');
            153: Pg.WideIntValue.AssertEquals(6);
            154: Pg.CueTextWord.AssertEquals(true);
            155: Pg.CueCodeWord.AssertEquals(true);
            156: Pg.CueTextWord.AssertEquals(DMY2Date(3, 3, 2026));
            157: Pg.CueIntValue.AssertEquals(5L);
            158: Pg.CueTextWord.AssertEquals(1.5);
            159: Pg.CueCodeWord.AssertEquals(0.0);
            160: Pg.CueOptValue.AssertEquals(OptRow.OptValue::Beta);
            161: Pg.CueOptValue.AssertEquals(OptRow.OptValue::Alpha);
            162: Pg.CueTextWord.AssertEquals(Enum::"LT GFI Cue Kind"::Alpha);
            163: Pg.CueIntValue.AssertEquals(true);
            164: Pg.CueDecValue.AssertEquals(true);
            165: Pg.CueOptValue.AssertEquals(true);
            166: Pg.CueIntValue.AssertEquals(5.5);
            167: Pg.CueDayValue.AssertEquals(0);
            168: Pg.CueAtValue.AssertEquals(0);
            169: Pg.CueStampValue.AssertEquals(0);
            170: Pg.CueGuidValue.AssertEquals(0);
            171: Shown := Format(Pg.CueIntValue.AsInteger(), 0, 9);
            172: Shown := Format(Pg.CueIntValue.AsDecimal(), 0, 9);
            173: Shown := Format(Pg.CueIntValue.AsBoolean(), 0, 9);
            174: Shown := Format(Pg.CueIntZero.AsInteger(), 0, 9);
            175: Shown := Format(Pg.CueIntZero.AsDecimal(), 0, 9);
            176: Shown := Format(Pg.CueIntZero.AsBoolean(), 0, 9);
            177: Shown := Format(Pg.WideIntValue.AsInteger(), 0, 9);
            178: Shown := Format(Pg.WideIntValue.AsDecimal(), 0, 9);
            179: Shown := Format(Pg.WideIntValue.AsBoolean(), 0, 9);
            180: Shown := Format(Pg.CueIntValue.AsDate(), 0, 9);
            181: Shown := Format(Pg.CueIntZero.AsDate(), 0, 9);
            182: Shown := Format(Pg.WideIntValue.AsDate(), 0, 9);
            183: Pg.CueIntValue.AssertEquals(1000);
            184: Pg.CueIntValue.AssertEquals('1000');
            185: Pg.CueIntValue.AssertEquals('999+');
            186: Pg.CueIntZero.AssertEquals(-100);
            187: Pg.CueIntZero.AssertEquals('-100');
            188: Pg.CueIntZero.AssertEquals('999+');
            189: Pg.WideIntValue.AssertEquals(1000);
            190: Pg.WideIntValue.AssertEquals('1000');
            191: Pg.WideIntValue.AssertEquals('999+');
            192: Shown := Pg.CueTextWord.Value();
            193: Shown := Pg.CueTextNumber.Value();
            194: Shown := Pg.CueCodeWord.Value();
            195: Shown := Pg.CueCodeNumber.Value();
            196: Shown := Pg.CueIntValue.Value();
            197: Shown := Pg.CueIntZero.Value();
            198: Shown := Pg.CueDecValue.Value();
            199: Shown := Pg.CueDecBig.Value();
            200: Shown := Pg.CueBoolValue.Value();
            201: Shown := Pg.CueDayValue.Value();
            202: Shown := Pg.CueBigValue.Value();
            203: Shown := Pg.CueOptValue.Value();
            204: Shown := Pg.CueAtValue.Value();
            205: Shown := Pg.CueStampValue.Value();
            206: Shown := Pg.CueGuidValue.Value();
            207: Shown := Pg.CueKindValue.Value();
            208: Shown := Pg.CueSpanValue.Value();
            209: Shown := Pg.WideCodeWord.Value();
            210: Shown := Pg.WideIntValue.Value();
            211: Shown := Format(Pg.CueTextWord.AsInteger(), 0, 9);
            212: Shown := Format(Pg.CueTextNumber.AsInteger(), 0, 9);
            213: Shown := Format(Pg.CueCodeWord.AsInteger(), 0, 9);
            214: Shown := Format(Pg.CueCodeNumber.AsInteger(), 0, 9);
            215: Shown := Format(Pg.CueIntValue.AsInteger(), 0, 9);
            216: Shown := Format(Pg.CueIntZero.AsInteger(), 0, 9);
            217: Shown := Format(Pg.CueDecValue.AsInteger(), 0, 9);
            218: Shown := Format(Pg.CueDecBig.AsInteger(), 0, 9);
            219: Shown := Format(Pg.CueBoolValue.AsInteger(), 0, 9);
            220: Shown := Format(Pg.CueDayValue.AsInteger(), 0, 9);
            221: Shown := Format(Pg.CueBigValue.AsInteger(), 0, 9);
            222: Shown := Format(Pg.CueOptValue.AsInteger(), 0, 9);
            223: Shown := Format(Pg.CueAtValue.AsInteger(), 0, 9);
            224: Shown := Format(Pg.CueStampValue.AsInteger(), 0, 9);
            225: Shown := Format(Pg.CueGuidValue.AsInteger(), 0, 9);
            226: Shown := Format(Pg.CueKindValue.AsInteger(), 0, 9);
            227: Shown := Format(Pg.CueSpanValue.AsInteger(), 0, 9);
            228: Shown := Format(Pg.WideCodeWord.AsInteger(), 0, 9);
            229: Shown := Format(Pg.WideIntValue.AsInteger(), 0, 9);
            230: Pg.CueTextWord.AssertEquals('0');
            231: Pg.CueTextWord.AssertEquals('');
            232: Pg.CueTextNumber.AssertEquals('0');
            233: Pg.CueTextNumber.AssertEquals('');
            234: Pg.CueCodeWord.AssertEquals('0');
            235: Pg.CueCodeWord.AssertEquals('');
            236: Pg.CueCodeNumber.AssertEquals('0');
            237: Pg.CueCodeNumber.AssertEquals('');
            238: Pg.CueIntValue.AssertEquals('0');
            239: Pg.CueIntValue.AssertEquals('');
            240: Pg.CueIntZero.AssertEquals('0');
            241: Pg.CueIntZero.AssertEquals('');
            242: Pg.CueDecValue.AssertEquals('0');
            243: Pg.CueDecValue.AssertEquals('');
            244: Pg.CueDecBig.AssertEquals('0');
            245: Pg.CueDecBig.AssertEquals('');
            246: Pg.CueBoolValue.AssertEquals('0');
            247: Pg.CueBoolValue.AssertEquals('');
            248: Pg.CueDayValue.AssertEquals('0');
            249: Pg.CueDayValue.AssertEquals('');
            250: Pg.CueBigValue.AssertEquals('0');
            251: Pg.CueBigValue.AssertEquals('');
            252: Pg.CueOptValue.AssertEquals('0');
            253: Pg.CueOptValue.AssertEquals('');
            254: Pg.CueAtValue.AssertEquals('0');
            255: Pg.CueAtValue.AssertEquals('');
            256: Pg.CueStampValue.AssertEquals('0');
            257: Pg.CueStampValue.AssertEquals('');
            258: Pg.CueGuidValue.AssertEquals('0');
            259: Pg.CueGuidValue.AssertEquals('');
            260: Pg.CueKindValue.AssertEquals('0');
            261: Pg.CueKindValue.AssertEquals('');
            262: Pg.CueSpanValue.AssertEquals('0');
            263: Pg.CueSpanValue.AssertEquals('');
            264: Pg.WideCodeWord.AssertEquals('0');
            265: Pg.WideCodeWord.AssertEquals('');
            266: Pg.WideIntValue.AssertEquals('0');
            267: Pg.WideIntValue.AssertEquals('');
            268: Shown := Pg.CueTextWord.Value();
            269: Shown := Pg.CueTextNumber.Value();
            270: Shown := Pg.CueCodeWord.Value();
            271: Shown := Pg.CueCodeNumber.Value();
            272: Shown := Pg.CueIntValue.Value();
            273: Shown := Pg.CueIntZero.Value();
            274: Shown := Pg.CueDecValue.Value();
            275: Shown := Pg.CueDecBig.Value();
            276: Shown := Pg.CueBoolValue.Value();
            277: Shown := Pg.CueDayValue.Value();
            278: Shown := Pg.CueBigValue.Value();
            279: Shown := Pg.CueOptValue.Value();
            280: Shown := Pg.CueAtValue.Value();
            281: Shown := Pg.CueStampValue.Value();
            282: Shown := Pg.CueGuidValue.Value();
            283: Shown := Pg.CueKindValue.Value();
            284: Shown := Pg.CueSpanValue.Value();
            285: Shown := Pg.WideCodeWord.Value();
            286: Shown := Pg.WideIntValue.Value();
            287: Shown := Format(Pg.CueTextWord.AsInteger(), 0, 9);
            288: Shown := Format(Pg.CueTextNumber.AsInteger(), 0, 9);
            289: Shown := Format(Pg.CueCodeWord.AsInteger(), 0, 9);
            290: Shown := Format(Pg.CueCodeNumber.AsInteger(), 0, 9);
            291: Shown := Format(Pg.CueIntValue.AsInteger(), 0, 9);
            292: Shown := Format(Pg.CueIntZero.AsInteger(), 0, 9);
            293: Shown := Format(Pg.CueDecValue.AsInteger(), 0, 9);
            294: Shown := Format(Pg.CueDecBig.AsInteger(), 0, 9);
            295: Shown := Format(Pg.CueBoolValue.AsInteger(), 0, 9);
            296: Shown := Format(Pg.CueDayValue.AsInteger(), 0, 9);
            297: Shown := Format(Pg.CueBigValue.AsInteger(), 0, 9);
            298: Shown := Format(Pg.CueOptValue.AsInteger(), 0, 9);
            299: Shown := Format(Pg.CueAtValue.AsInteger(), 0, 9);
            300: Shown := Format(Pg.CueStampValue.AsInteger(), 0, 9);
            301: Shown := Format(Pg.CueGuidValue.AsInteger(), 0, 9);
            302: Shown := Format(Pg.CueKindValue.AsInteger(), 0, 9);
            303: Shown := Format(Pg.CueSpanValue.AsInteger(), 0, 9);
            304: Shown := Format(Pg.WideCodeWord.AsInteger(), 0, 9);
            305: Shown := Format(Pg.WideIntValue.AsInteger(), 0, 9);
            306: Pg.CueTextWord.AssertEquals('0');
            307: Pg.CueTextWord.AssertEquals('');
            308: Pg.CueTextNumber.AssertEquals('0');
            309: Pg.CueTextNumber.AssertEquals('');
            310: Pg.CueCodeWord.AssertEquals('0');
            311: Pg.CueCodeWord.AssertEquals('');
            312: Pg.CueCodeNumber.AssertEquals('0');
            313: Pg.CueCodeNumber.AssertEquals('');
            314: Pg.CueIntValue.AssertEquals('0');
            315: Pg.CueIntValue.AssertEquals('');
            316: Pg.CueIntZero.AssertEquals('0');
            317: Pg.CueIntZero.AssertEquals('');
            318: Pg.CueDecValue.AssertEquals('0');
            319: Pg.CueDecValue.AssertEquals('');
            320: Pg.CueDecBig.AssertEquals('0');
            321: Pg.CueDecBig.AssertEquals('');
            322: Pg.CueBoolValue.AssertEquals('0');
            323: Pg.CueBoolValue.AssertEquals('');
            324: Pg.CueDayValue.AssertEquals('0');
            325: Pg.CueDayValue.AssertEquals('');
            326: Pg.CueBigValue.AssertEquals('0');
            327: Pg.CueBigValue.AssertEquals('');
            328: Pg.CueOptValue.AssertEquals('0');
            329: Pg.CueOptValue.AssertEquals('');
            330: Pg.CueAtValue.AssertEquals('0');
            331: Pg.CueAtValue.AssertEquals('');
            332: Pg.CueStampValue.AssertEquals('0');
            333: Pg.CueStampValue.AssertEquals('');
            334: Pg.CueGuidValue.AssertEquals('0');
            335: Pg.CueGuidValue.AssertEquals('');
            336: Pg.CueKindValue.AssertEquals('0');
            337: Pg.CueKindValue.AssertEquals('');
            338: Pg.CueSpanValue.AssertEquals('0');
            339: Pg.CueSpanValue.AssertEquals('');
            340: Pg.WideCodeWord.AssertEquals('0');
            341: Pg.WideCodeWord.AssertEquals('');
            342: Pg.WideIntValue.AssertEquals('0');
            343: Pg.WideIntValue.AssertEquals('');
        end;
    end;

    local procedure ReadCard(var Pg: TestPage "LT GFI Cue Types"; Cell: Integer): Text
    var
        Shown: Text;
    begin
        ClearLastError();
        if TryCard(Pg, Cell, Shown) then
            exit(Shown);
        exit(Failure());
    end;

    [TryFunction]
    local procedure TryCardPart(var Pg: TestPage "LT GFI Cue Part"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            1: Shown := Format(Pg.CueTextWord.AsInteger(), 0, 9);
            2: Shown := Format(Pg.CueTextNumber.AsInteger(), 0, 9);
            3: Shown := Format(Pg.CueCodeWord.AsInteger(), 0, 9);
            4: Shown := Format(Pg.CueCodeNumber.AsInteger(), 0, 9);
            5: Shown := Format(Pg.CueIntValue.AsInteger(), 0, 9);
            6: Shown := Format(Pg.CueIntZero.AsInteger(), 0, 9);
            7: Shown := Format(Pg.CueDecValue.AsInteger(), 0, 9);
            8: Shown := Format(Pg.CueDecBig.AsInteger(), 0, 9);
            9: Shown := Format(Pg.CueBoolValue.AsInteger(), 0, 9);
            10: Shown := Format(Pg.CueDayValue.AsInteger(), 0, 9);
            11: Shown := Format(Pg.CueBigValue.AsInteger(), 0, 9);
            12: Shown := Format(Pg.CueOptValue.AsInteger(), 0, 9);
            13: Shown := Format(Pg.CueAtValue.AsInteger(), 0, 9);
            14: Shown := Format(Pg.CueStampValue.AsInteger(), 0, 9);
            15: Shown := Format(Pg.CueGuidValue.AsInteger(), 0, 9);
            16: Shown := Format(Pg.CueKindValue.AsInteger(), 0, 9);
            17: Shown := Format(Pg.CueSpanValue.AsInteger(), 0, 9);
            18: Shown := Format(Pg.WideCodeWord.AsInteger(), 0, 9);
            19: Shown := Format(Pg.WideIntValue.AsInteger(), 0, 9);
            20: Shown := Format(Pg.CueTextWord.AsDecimal(), 0, 9);
            21: Shown := Format(Pg.CueTextNumber.AsDecimal(), 0, 9);
            22: Shown := Format(Pg.CueCodeWord.AsDecimal(), 0, 9);
            23: Shown := Format(Pg.CueCodeNumber.AsDecimal(), 0, 9);
            24: Shown := Format(Pg.CueIntValue.AsDecimal(), 0, 9);
            25: Shown := Format(Pg.CueIntZero.AsDecimal(), 0, 9);
            26: Shown := Format(Pg.CueDecValue.AsDecimal(), 0, 9);
            27: Shown := Format(Pg.CueDecBig.AsDecimal(), 0, 9);
            28: Shown := Format(Pg.CueBoolValue.AsDecimal(), 0, 9);
            29: Shown := Format(Pg.CueDayValue.AsDecimal(), 0, 9);
            30: Shown := Format(Pg.CueBigValue.AsDecimal(), 0, 9);
            31: Shown := Format(Pg.CueOptValue.AsDecimal(), 0, 9);
            32: Shown := Format(Pg.CueAtValue.AsDecimal(), 0, 9);
            33: Shown := Format(Pg.CueStampValue.AsDecimal(), 0, 9);
            34: Shown := Format(Pg.CueGuidValue.AsDecimal(), 0, 9);
            35: Shown := Format(Pg.CueKindValue.AsDecimal(), 0, 9);
            36: Shown := Format(Pg.CueSpanValue.AsDecimal(), 0, 9);
            37: Shown := Format(Pg.WideCodeWord.AsDecimal(), 0, 9);
            38: Shown := Format(Pg.WideIntValue.AsDecimal(), 0, 9);
            39: Shown := Format(Pg.CueTextWord.AsBoolean(), 0, 9);
            40: Shown := Format(Pg.CueTextNumber.AsBoolean(), 0, 9);
            41: Shown := Format(Pg.CueCodeWord.AsBoolean(), 0, 9);
            42: Shown := Format(Pg.CueCodeNumber.AsBoolean(), 0, 9);
            43: Shown := Format(Pg.CueIntValue.AsBoolean(), 0, 9);
            44: Shown := Format(Pg.CueIntZero.AsBoolean(), 0, 9);
            45: Shown := Format(Pg.CueDecValue.AsBoolean(), 0, 9);
            46: Shown := Format(Pg.CueDecBig.AsBoolean(), 0, 9);
            47: Shown := Format(Pg.CueBoolValue.AsBoolean(), 0, 9);
            48: Shown := Format(Pg.CueDayValue.AsBoolean(), 0, 9);
            49: Shown := Format(Pg.CueBigValue.AsBoolean(), 0, 9);
            50: Shown := Format(Pg.CueOptValue.AsBoolean(), 0, 9);
            51: Shown := Format(Pg.CueAtValue.AsBoolean(), 0, 9);
            52: Shown := Format(Pg.CueStampValue.AsBoolean(), 0, 9);
            53: Shown := Format(Pg.CueGuidValue.AsBoolean(), 0, 9);
            54: Shown := Format(Pg.CueKindValue.AsBoolean(), 0, 9);
            55: Shown := Format(Pg.CueSpanValue.AsBoolean(), 0, 9);
            56: Shown := Format(Pg.WideCodeWord.AsBoolean(), 0, 9);
            57: Shown := Format(Pg.WideIntValue.AsBoolean(), 0, 9);
            58: Shown := Format(Pg.CueTextWord.AsDate(), 0, 9);
            59: Shown := Format(Pg.CueTextNumber.AsDate(), 0, 9);
            60: Shown := Format(Pg.CueCodeWord.AsDate(), 0, 9);
            61: Shown := Format(Pg.CueCodeNumber.AsDate(), 0, 9);
            62: Shown := Format(Pg.CueBoolValue.AsDate(), 0, 9);
            63: Shown := Format(Pg.CueDayValue.AsDate(), 0, 9);
            64: Shown := Format(Pg.CueBigValue.AsDate(), 0, 9);
            65: Shown := Format(Pg.CueAtValue.AsDate(), 0, 9);
            66: Shown := Format(Pg.CueStampValue.AsDate(), 0, 9);
            67: Shown := Format(Pg.CueGuidValue.AsDate(), 0, 9);
            68: Shown := Format(Pg.CueSpanValue.AsDate(), 0, 9);
            69: Shown := Format(Pg.WideCodeWord.AsDate(), 0, 9);
            70: Shown := Format(Pg.CueIntValue.AsDate(), 0, 9);
            71: Shown := Format(Pg.CueIntZero.AsDate(), 0, 9);
            72: Shown := Format(Pg.CueDecValue.AsDate(), 0, 9);
            73: Shown := Format(Pg.CueDecBig.AsDate(), 0, 9);
            74: Shown := Format(Pg.CueOptValue.AsDate(), 0, 9);
            75: Shown := Format(Pg.CueKindValue.AsDate(), 0, 9);
            76: Shown := Format(Pg.WideIntValue.AsDate(), 0, 9);
            77: Pg.CueTextWord.AssertEquals('0');
            78: Pg.CueTextNumber.AssertEquals('0');
            79: Pg.CueCodeWord.AssertEquals('0');
            80: Pg.CueCodeNumber.AssertEquals('0');
            81: Pg.CueBoolValue.AssertEquals('0');
            82: Pg.CueDayValue.AssertEquals('0');
            83: Pg.CueBigValue.AssertEquals('0');
            84: Pg.CueAtValue.AssertEquals('0');
            85: Pg.CueStampValue.AssertEquals('0');
            86: Pg.CueGuidValue.AssertEquals('0');
            87: Pg.CueSpanValue.AssertEquals('0');
            88: Pg.WideCodeWord.AssertEquals('0');
            89: Pg.CueTextWord.AssertEquals('Alpha');
            90: Pg.CueTextNumber.AssertEquals('42');
            91: Pg.CueCodeWord.AssertEquals('R1');
            92: Pg.CueCodeNumber.AssertEquals('7');
            93: Pg.CueIntValue.AssertEquals(5);
            94: Pg.CueIntZero.AssertEquals(0);
            95: Pg.CueDecValue.AssertEquals(1.5);
            96: Pg.CueDecBig.AssertEquals(1234.5);
            97: Pg.CueOptValue.AssertEquals(1);
            98: Pg.CueKindValue.AssertEquals(Enum::"LT GFI Cue Kind"::Beta);
            99: Pg.CueKindValue.AssertEquals(1);
            100: Pg.WideCodeWord.AssertEquals('R1');
            101: Pg.WideIntValue.AssertEquals(5);
            102: Pg.CueTextWord.AssertEquals('');
            103: Pg.CueTextWord.AssertEquals(0);
            104: Pg.CueTextNumber.AssertEquals(42);
            105: Pg.CueCodeWord.AssertEquals(0);
            106: Pg.CueCodeNumber.AssertEquals(7);
            107: Pg.CueIntValue.AssertEquals('5');
            108: Pg.CueIntValue.AssertEquals(6);
            109: Pg.CueIntValue.AssertEquals(5.0);
            110: Pg.CueIntValue.AssertEquals('6');
            111: Pg.CueIntZero.AssertEquals('0');
            112: Pg.CueIntZero.AssertEquals('');
            113: Pg.CueDecValue.AssertEquals('1.50');
            114: Pg.CueDecValue.AssertEquals('1.5');
            115: Pg.CueDecValue.AssertEquals(2);
            116: Pg.CueDecValue.AssertEquals(1);
            117: Pg.CueDecBig.AssertEquals('1,234.50');
            118: Pg.CueDecBig.AssertEquals('1234.5');
            119: Pg.CueBoolValue.AssertEquals('Yes');
            120: Pg.CueDayValue.AssertEquals('03/03/26');
            121: Pg.CueBigValue.AssertEquals('77');
            122: Pg.CueOptValue.AssertEquals('1');
            123: Pg.CueOptValue.AssertEquals('Beta');
            124: Pg.CueOptValue.AssertEquals(2);
            125: Pg.CueAtValue.AssertEquals('10:30:00 AM');
            126: Pg.CueStampValue.AssertEquals('03/03/26 10:30 AM');
            127: Pg.CueGuidValue.AssertEquals('{0F2E7C52-6E0B-4F51-9C3A-1B2C3D4E5F60}');
            128: Pg.CueKindValue.AssertEquals('1');
            129: Pg.CueKindValue.AssertEquals('Beta');
            130: Pg.CueKindValue.AssertEquals(2);
            131: Pg.CueSpanValue.AssertEquals('1 minute 30 seconds');
            132: Pg.WideCodeWord.AssertEquals(0);
            133: Pg.WideIntValue.AssertEquals('5');
            134: Pg.WideIntValue.AssertEquals(6);
            135: Shown := Format(Pg.CueIntValue.AsInteger(), 0, 9);
            136: Shown := Format(Pg.CueIntValue.AsDecimal(), 0, 9);
            137: Shown := Format(Pg.CueIntValue.AsBoolean(), 0, 9);
            138: Shown := Format(Pg.CueIntZero.AsInteger(), 0, 9);
            139: Shown := Format(Pg.CueIntZero.AsDecimal(), 0, 9);
            140: Shown := Format(Pg.CueIntZero.AsBoolean(), 0, 9);
            141: Shown := Format(Pg.WideIntValue.AsInteger(), 0, 9);
            142: Shown := Format(Pg.WideIntValue.AsDecimal(), 0, 9);
            143: Shown := Format(Pg.WideIntValue.AsBoolean(), 0, 9);
            144: Shown := Format(Pg.CueIntValue.AsDate(), 0, 9);
            145: Shown := Format(Pg.CueIntZero.AsDate(), 0, 9);
            146: Shown := Format(Pg.WideIntValue.AsDate(), 0, 9);
            147: Pg.CueIntValue.AssertEquals(1000);
            148: Pg.CueIntValue.AssertEquals('1000');
            149: Pg.CueIntValue.AssertEquals('999+');
            150: Pg.CueIntZero.AssertEquals(-100);
            151: Pg.CueIntZero.AssertEquals('-100');
            152: Pg.CueIntZero.AssertEquals('999+');
            153: Pg.WideIntValue.AssertEquals(1000);
            154: Pg.WideIntValue.AssertEquals('1000');
            155: Pg.WideIntValue.AssertEquals('999+');
            156: Shown := Pg.CueTextWord.Value();
            157: Shown := Pg.CueTextNumber.Value();
            158: Shown := Pg.CueCodeWord.Value();
            159: Shown := Pg.CueCodeNumber.Value();
            160: Shown := Pg.CueIntValue.Value();
            161: Shown := Pg.CueIntZero.Value();
            162: Shown := Pg.CueDecValue.Value();
            163: Shown := Pg.CueDecBig.Value();
            164: Shown := Pg.CueBoolValue.Value();
            165: Shown := Pg.CueDayValue.Value();
            166: Shown := Pg.CueBigValue.Value();
            167: Shown := Pg.CueOptValue.Value();
            168: Shown := Pg.CueAtValue.Value();
            169: Shown := Pg.CueStampValue.Value();
            170: Shown := Pg.CueGuidValue.Value();
            171: Shown := Pg.CueKindValue.Value();
            172: Shown := Pg.CueSpanValue.Value();
            173: Shown := Pg.WideCodeWord.Value();
            174: Shown := Pg.WideIntValue.Value();
            175: Shown := Format(Pg.CueTextWord.AsInteger(), 0, 9);
            176: Shown := Format(Pg.CueTextNumber.AsInteger(), 0, 9);
            177: Shown := Format(Pg.CueCodeWord.AsInteger(), 0, 9);
            178: Shown := Format(Pg.CueCodeNumber.AsInteger(), 0, 9);
            179: Shown := Format(Pg.CueIntValue.AsInteger(), 0, 9);
            180: Shown := Format(Pg.CueIntZero.AsInteger(), 0, 9);
            181: Shown := Format(Pg.CueDecValue.AsInteger(), 0, 9);
            182: Shown := Format(Pg.CueDecBig.AsInteger(), 0, 9);
            183: Shown := Format(Pg.CueBoolValue.AsInteger(), 0, 9);
            184: Shown := Format(Pg.CueDayValue.AsInteger(), 0, 9);
            185: Shown := Format(Pg.CueBigValue.AsInteger(), 0, 9);
            186: Shown := Format(Pg.CueOptValue.AsInteger(), 0, 9);
            187: Shown := Format(Pg.CueAtValue.AsInteger(), 0, 9);
            188: Shown := Format(Pg.CueStampValue.AsInteger(), 0, 9);
            189: Shown := Format(Pg.CueGuidValue.AsInteger(), 0, 9);
            190: Shown := Format(Pg.CueKindValue.AsInteger(), 0, 9);
            191: Shown := Format(Pg.CueSpanValue.AsInteger(), 0, 9);
            192: Shown := Format(Pg.WideCodeWord.AsInteger(), 0, 9);
            193: Shown := Format(Pg.WideIntValue.AsInteger(), 0, 9);
            194: Pg.CueTextWord.AssertEquals('0');
            195: Pg.CueTextWord.AssertEquals('');
            196: Pg.CueTextNumber.AssertEquals('0');
            197: Pg.CueTextNumber.AssertEquals('');
            198: Pg.CueCodeWord.AssertEquals('0');
            199: Pg.CueCodeWord.AssertEquals('');
            200: Pg.CueCodeNumber.AssertEquals('0');
            201: Pg.CueCodeNumber.AssertEquals('');
            202: Pg.CueIntValue.AssertEquals('0');
            203: Pg.CueIntValue.AssertEquals('');
            204: Pg.CueIntZero.AssertEquals('0');
            205: Pg.CueIntZero.AssertEquals('');
            206: Pg.CueDecValue.AssertEquals('0');
            207: Pg.CueDecValue.AssertEquals('');
            208: Pg.CueDecBig.AssertEquals('0');
            209: Pg.CueDecBig.AssertEquals('');
            210: Pg.CueBoolValue.AssertEquals('0');
            211: Pg.CueBoolValue.AssertEquals('');
            212: Pg.CueDayValue.AssertEquals('0');
            213: Pg.CueDayValue.AssertEquals('');
            214: Pg.CueBigValue.AssertEquals('0');
            215: Pg.CueBigValue.AssertEquals('');
            216: Pg.CueOptValue.AssertEquals('0');
            217: Pg.CueOptValue.AssertEquals('');
            218: Pg.CueAtValue.AssertEquals('0');
            219: Pg.CueAtValue.AssertEquals('');
            220: Pg.CueStampValue.AssertEquals('0');
            221: Pg.CueStampValue.AssertEquals('');
            222: Pg.CueGuidValue.AssertEquals('0');
            223: Pg.CueGuidValue.AssertEquals('');
            224: Pg.CueKindValue.AssertEquals('0');
            225: Pg.CueKindValue.AssertEquals('');
            226: Pg.CueSpanValue.AssertEquals('0');
            227: Pg.CueSpanValue.AssertEquals('');
            228: Pg.WideCodeWord.AssertEquals('0');
            229: Pg.WideCodeWord.AssertEquals('');
            230: Pg.WideIntValue.AssertEquals('0');
            231: Pg.WideIntValue.AssertEquals('');
            232: Shown := Pg.CueTextWord.Value();
            233: Shown := Pg.CueTextNumber.Value();
            234: Shown := Pg.CueCodeWord.Value();
            235: Shown := Pg.CueCodeNumber.Value();
            236: Shown := Pg.CueIntValue.Value();
            237: Shown := Pg.CueIntZero.Value();
            238: Shown := Pg.CueDecValue.Value();
            239: Shown := Pg.CueDecBig.Value();
            240: Shown := Pg.CueBoolValue.Value();
            241: Shown := Pg.CueDayValue.Value();
            242: Shown := Pg.CueBigValue.Value();
            243: Shown := Pg.CueOptValue.Value();
            244: Shown := Pg.CueAtValue.Value();
            245: Shown := Pg.CueStampValue.Value();
            246: Shown := Pg.CueGuidValue.Value();
            247: Shown := Pg.CueKindValue.Value();
            248: Shown := Pg.CueSpanValue.Value();
            249: Shown := Pg.WideCodeWord.Value();
            250: Shown := Pg.WideIntValue.Value();
            251: Shown := Format(Pg.CueTextWord.AsInteger(), 0, 9);
            252: Shown := Format(Pg.CueTextNumber.AsInteger(), 0, 9);
            253: Shown := Format(Pg.CueCodeWord.AsInteger(), 0, 9);
            254: Shown := Format(Pg.CueCodeNumber.AsInteger(), 0, 9);
            255: Shown := Format(Pg.CueIntValue.AsInteger(), 0, 9);
            256: Shown := Format(Pg.CueIntZero.AsInteger(), 0, 9);
            257: Shown := Format(Pg.CueDecValue.AsInteger(), 0, 9);
            258: Shown := Format(Pg.CueDecBig.AsInteger(), 0, 9);
            259: Shown := Format(Pg.CueBoolValue.AsInteger(), 0, 9);
            260: Shown := Format(Pg.CueDayValue.AsInteger(), 0, 9);
            261: Shown := Format(Pg.CueBigValue.AsInteger(), 0, 9);
            262: Shown := Format(Pg.CueOptValue.AsInteger(), 0, 9);
            263: Shown := Format(Pg.CueAtValue.AsInteger(), 0, 9);
            264: Shown := Format(Pg.CueStampValue.AsInteger(), 0, 9);
            265: Shown := Format(Pg.CueGuidValue.AsInteger(), 0, 9);
            266: Shown := Format(Pg.CueKindValue.AsInteger(), 0, 9);
            267: Shown := Format(Pg.CueSpanValue.AsInteger(), 0, 9);
            268: Shown := Format(Pg.WideCodeWord.AsInteger(), 0, 9);
            269: Shown := Format(Pg.WideIntValue.AsInteger(), 0, 9);
            270: Pg.CueTextWord.AssertEquals('0');
            271: Pg.CueTextWord.AssertEquals('');
            272: Pg.CueTextNumber.AssertEquals('0');
            273: Pg.CueTextNumber.AssertEquals('');
            274: Pg.CueCodeWord.AssertEquals('0');
            275: Pg.CueCodeWord.AssertEquals('');
            276: Pg.CueCodeNumber.AssertEquals('0');
            277: Pg.CueCodeNumber.AssertEquals('');
            278: Pg.CueIntValue.AssertEquals('0');
            279: Pg.CueIntValue.AssertEquals('');
            280: Pg.CueIntZero.AssertEquals('0');
            281: Pg.CueIntZero.AssertEquals('');
            282: Pg.CueDecValue.AssertEquals('0');
            283: Pg.CueDecValue.AssertEquals('');
            284: Pg.CueDecBig.AssertEquals('0');
            285: Pg.CueDecBig.AssertEquals('');
            286: Pg.CueBoolValue.AssertEquals('0');
            287: Pg.CueBoolValue.AssertEquals('');
            288: Pg.CueDayValue.AssertEquals('0');
            289: Pg.CueDayValue.AssertEquals('');
            290: Pg.CueBigValue.AssertEquals('0');
            291: Pg.CueBigValue.AssertEquals('');
            292: Pg.CueOptValue.AssertEquals('0');
            293: Pg.CueOptValue.AssertEquals('');
            294: Pg.CueAtValue.AssertEquals('0');
            295: Pg.CueAtValue.AssertEquals('');
            296: Pg.CueStampValue.AssertEquals('0');
            297: Pg.CueStampValue.AssertEquals('');
            298: Pg.CueGuidValue.AssertEquals('0');
            299: Pg.CueGuidValue.AssertEquals('');
            300: Pg.CueKindValue.AssertEquals('0');
            301: Pg.CueKindValue.AssertEquals('');
            302: Pg.CueSpanValue.AssertEquals('0');
            303: Pg.CueSpanValue.AssertEquals('');
            304: Pg.WideCodeWord.AssertEquals('0');
            305: Pg.WideCodeWord.AssertEquals('');
            306: Pg.WideIntValue.AssertEquals('0');
            307: Pg.WideIntValue.AssertEquals('');
        end;
    end;

    local procedure ReadCardPart(var Pg: TestPage "LT GFI Cue Part"; Cell: Integer): Text
    var
        Shown: Text;
    begin
        ClearLastError();
        if TryCardPart(Pg, Cell, Shown) then
            exit(Shown);
        exit(Failure());
    end;

    [TryFunction]
    local procedure TryListPart(var Pg: TestPage "LT GFI Cue List Part"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            1: Shown := Format(Pg.CueTextWord.AsInteger(), 0, 9);
            2: Shown := Format(Pg.CueTextNumber.AsInteger(), 0, 9);
            3: Shown := Format(Pg.CueCodeWord.AsInteger(), 0, 9);
            4: Shown := Format(Pg.CueCodeNumber.AsInteger(), 0, 9);
            5: Shown := Format(Pg.CueIntValue.AsInteger(), 0, 9);
            6: Shown := Format(Pg.CueIntZero.AsInteger(), 0, 9);
            7: Shown := Format(Pg.CueDecValue.AsInteger(), 0, 9);
            8: Shown := Format(Pg.CueDecBig.AsInteger(), 0, 9);
            9: Shown := Format(Pg.CueBoolValue.AsInteger(), 0, 9);
            10: Shown := Format(Pg.CueDayValue.AsInteger(), 0, 9);
            11: Shown := Format(Pg.CueBigValue.AsInteger(), 0, 9);
            12: Shown := Format(Pg.CueOptValue.AsInteger(), 0, 9);
            13: Shown := Format(Pg.CueAtValue.AsInteger(), 0, 9);
            14: Shown := Format(Pg.CueStampValue.AsInteger(), 0, 9);
            15: Shown := Format(Pg.CueGuidValue.AsInteger(), 0, 9);
            16: Shown := Format(Pg.CueKindValue.AsInteger(), 0, 9);
            17: Shown := Format(Pg.CueSpanValue.AsInteger(), 0, 9);
            18: Shown := Format(Pg.WideCodeWord.AsInteger(), 0, 9);
            19: Shown := Format(Pg.WideIntValue.AsInteger(), 0, 9);
            20: Shown := Format(Pg.CueTextWord.AsDecimal(), 0, 9);
            21: Shown := Format(Pg.CueTextNumber.AsDecimal(), 0, 9);
            22: Shown := Format(Pg.CueCodeWord.AsDecimal(), 0, 9);
            23: Shown := Format(Pg.CueCodeNumber.AsDecimal(), 0, 9);
            24: Shown := Format(Pg.CueIntValue.AsDecimal(), 0, 9);
            25: Shown := Format(Pg.CueIntZero.AsDecimal(), 0, 9);
            26: Shown := Format(Pg.CueDecValue.AsDecimal(), 0, 9);
            27: Shown := Format(Pg.CueDecBig.AsDecimal(), 0, 9);
            28: Shown := Format(Pg.CueBoolValue.AsDecimal(), 0, 9);
            29: Shown := Format(Pg.CueDayValue.AsDecimal(), 0, 9);
            30: Shown := Format(Pg.CueBigValue.AsDecimal(), 0, 9);
            31: Shown := Format(Pg.CueOptValue.AsDecimal(), 0, 9);
            32: Shown := Format(Pg.CueAtValue.AsDecimal(), 0, 9);
            33: Shown := Format(Pg.CueStampValue.AsDecimal(), 0, 9);
            34: Shown := Format(Pg.CueGuidValue.AsDecimal(), 0, 9);
            35: Shown := Format(Pg.CueKindValue.AsDecimal(), 0, 9);
            36: Shown := Format(Pg.CueSpanValue.AsDecimal(), 0, 9);
            37: Shown := Format(Pg.WideCodeWord.AsDecimal(), 0, 9);
            38: Shown := Format(Pg.WideIntValue.AsDecimal(), 0, 9);
            39: Shown := Format(Pg.CueTextWord.AsBoolean(), 0, 9);
            40: Shown := Format(Pg.CueTextNumber.AsBoolean(), 0, 9);
            41: Shown := Format(Pg.CueCodeWord.AsBoolean(), 0, 9);
            42: Shown := Format(Pg.CueCodeNumber.AsBoolean(), 0, 9);
            43: Shown := Format(Pg.CueIntValue.AsBoolean(), 0, 9);
            44: Shown := Format(Pg.CueIntZero.AsBoolean(), 0, 9);
            45: Shown := Format(Pg.CueDecValue.AsBoolean(), 0, 9);
            46: Shown := Format(Pg.CueDecBig.AsBoolean(), 0, 9);
            47: Shown := Format(Pg.CueBoolValue.AsBoolean(), 0, 9);
            48: Shown := Format(Pg.CueDayValue.AsBoolean(), 0, 9);
            49: Shown := Format(Pg.CueBigValue.AsBoolean(), 0, 9);
            50: Shown := Format(Pg.CueOptValue.AsBoolean(), 0, 9);
            51: Shown := Format(Pg.CueAtValue.AsBoolean(), 0, 9);
            52: Shown := Format(Pg.CueStampValue.AsBoolean(), 0, 9);
            53: Shown := Format(Pg.CueGuidValue.AsBoolean(), 0, 9);
            54: Shown := Format(Pg.CueKindValue.AsBoolean(), 0, 9);
            55: Shown := Format(Pg.CueSpanValue.AsBoolean(), 0, 9);
            56: Shown := Format(Pg.WideCodeWord.AsBoolean(), 0, 9);
            57: Shown := Format(Pg.WideIntValue.AsBoolean(), 0, 9);
            58: Shown := Format(Pg.CueTextWord.AsDate(), 0, 9);
            59: Shown := Format(Pg.CueTextNumber.AsDate(), 0, 9);
            60: Shown := Format(Pg.CueCodeWord.AsDate(), 0, 9);
            61: Shown := Format(Pg.CueCodeNumber.AsDate(), 0, 9);
            62: Shown := Format(Pg.CueBoolValue.AsDate(), 0, 9);
            63: Shown := Format(Pg.CueDayValue.AsDate(), 0, 9);
            64: Shown := Format(Pg.CueBigValue.AsDate(), 0, 9);
            65: Shown := Format(Pg.CueAtValue.AsDate(), 0, 9);
            66: Shown := Format(Pg.CueStampValue.AsDate(), 0, 9);
            67: Shown := Format(Pg.CueGuidValue.AsDate(), 0, 9);
            68: Shown := Format(Pg.CueSpanValue.AsDate(), 0, 9);
            69: Shown := Format(Pg.WideCodeWord.AsDate(), 0, 9);
            70: Shown := Format(Pg.CueIntValue.AsDate(), 0, 9);
            71: Shown := Format(Pg.CueIntZero.AsDate(), 0, 9);
            72: Shown := Format(Pg.CueDecValue.AsDate(), 0, 9);
            73: Shown := Format(Pg.CueDecBig.AsDate(), 0, 9);
            74: Shown := Format(Pg.CueOptValue.AsDate(), 0, 9);
            75: Shown := Format(Pg.CueKindValue.AsDate(), 0, 9);
            76: Shown := Format(Pg.WideIntValue.AsDate(), 0, 9);
            77: Pg.CueTextWord.AssertEquals('0');
            78: Pg.CueTextNumber.AssertEquals('0');
            79: Pg.CueCodeWord.AssertEquals('0');
            80: Pg.CueCodeNumber.AssertEquals('0');
            81: Pg.CueBoolValue.AssertEquals('0');
            82: Pg.CueDayValue.AssertEquals('0');
            83: Pg.CueBigValue.AssertEquals('0');
            84: Pg.CueAtValue.AssertEquals('0');
            85: Pg.CueStampValue.AssertEquals('0');
            86: Pg.CueGuidValue.AssertEquals('0');
            87: Pg.CueSpanValue.AssertEquals('0');
            88: Pg.WideCodeWord.AssertEquals('0');
            89: Pg.CueTextWord.AssertEquals('Alpha');
            90: Pg.CueTextNumber.AssertEquals('42');
            91: Pg.CueCodeWord.AssertEquals('R1');
            92: Pg.CueCodeNumber.AssertEquals('7');
            93: Pg.CueIntValue.AssertEquals(5);
            94: Pg.CueIntZero.AssertEquals(0);
            95: Pg.CueDecValue.AssertEquals(1.5);
            96: Pg.CueDecBig.AssertEquals(1234.5);
            97: Pg.CueOptValue.AssertEquals(1);
            98: Pg.CueKindValue.AssertEquals(Enum::"LT GFI Cue Kind"::Beta);
            99: Pg.CueKindValue.AssertEquals(1);
            100: Pg.WideCodeWord.AssertEquals('R1');
            101: Pg.WideIntValue.AssertEquals(5);
            102: Pg.CueTextWord.AssertEquals('');
            103: Pg.CueTextWord.AssertEquals(0);
            104: Pg.CueTextNumber.AssertEquals(42);
            105: Pg.CueCodeWord.AssertEquals(0);
            106: Pg.CueCodeNumber.AssertEquals(7);
            107: Pg.CueIntValue.AssertEquals('5');
            108: Pg.CueIntValue.AssertEquals(6);
            109: Pg.CueIntValue.AssertEquals(5.0);
            110: Pg.CueIntValue.AssertEquals('6');
            111: Pg.CueIntZero.AssertEquals('0');
            112: Pg.CueIntZero.AssertEquals('');
            113: Pg.CueDecValue.AssertEquals('1.50');
            114: Pg.CueDecValue.AssertEquals('1.5');
            115: Pg.CueDecValue.AssertEquals(2);
            116: Pg.CueDecValue.AssertEquals(1);
            117: Pg.CueDecBig.AssertEquals('1,234.50');
            118: Pg.CueDecBig.AssertEquals('1234.5');
            119: Pg.CueBoolValue.AssertEquals('Yes');
            120: Pg.CueDayValue.AssertEquals('03/03/26');
            121: Pg.CueBigValue.AssertEquals('77');
            122: Pg.CueOptValue.AssertEquals('1');
            123: Pg.CueOptValue.AssertEquals('Beta');
            124: Pg.CueOptValue.AssertEquals(2);
            125: Pg.CueAtValue.AssertEquals('10:30:00 AM');
            126: Pg.CueStampValue.AssertEquals('03/03/26 10:30 AM');
            127: Pg.CueGuidValue.AssertEquals('{0F2E7C52-6E0B-4F51-9C3A-1B2C3D4E5F60}');
            128: Pg.CueKindValue.AssertEquals('1');
            129: Pg.CueKindValue.AssertEquals('Beta');
            130: Pg.CueKindValue.AssertEquals(2);
            131: Pg.CueSpanValue.AssertEquals('1 minute 30 seconds');
            132: Pg.WideCodeWord.AssertEquals(0);
            133: Pg.WideIntValue.AssertEquals('5');
            134: Pg.WideIntValue.AssertEquals(6);
            135: Shown := Format(Pg.CueIntValue.AsInteger(), 0, 9);
            136: Shown := Format(Pg.CueIntValue.AsDecimal(), 0, 9);
            137: Shown := Format(Pg.CueIntValue.AsBoolean(), 0, 9);
            138: Shown := Format(Pg.CueIntZero.AsInteger(), 0, 9);
            139: Shown := Format(Pg.CueIntZero.AsDecimal(), 0, 9);
            140: Shown := Format(Pg.CueIntZero.AsBoolean(), 0, 9);
            141: Shown := Format(Pg.WideIntValue.AsInteger(), 0, 9);
            142: Shown := Format(Pg.WideIntValue.AsDecimal(), 0, 9);
            143: Shown := Format(Pg.WideIntValue.AsBoolean(), 0, 9);
            144: Shown := Format(Pg.CueIntValue.AsDate(), 0, 9);
            145: Shown := Format(Pg.CueIntZero.AsDate(), 0, 9);
            146: Shown := Format(Pg.WideIntValue.AsDate(), 0, 9);
            147: Pg.CueIntValue.AssertEquals(1000);
            148: Pg.CueIntValue.AssertEquals('1000');
            149: Pg.CueIntValue.AssertEquals('999+');
            150: Pg.CueIntZero.AssertEquals(-100);
            151: Pg.CueIntZero.AssertEquals('-100');
            152: Pg.CueIntZero.AssertEquals('999+');
            153: Pg.WideIntValue.AssertEquals(1000);
            154: Pg.WideIntValue.AssertEquals('1000');
            155: Pg.WideIntValue.AssertEquals('999+');
            156: Shown := Pg.CueTextWord.Value();
            157: Shown := Pg.CueTextNumber.Value();
            158: Shown := Pg.CueCodeWord.Value();
            159: Shown := Pg.CueCodeNumber.Value();
            160: Shown := Pg.CueIntValue.Value();
            161: Shown := Pg.CueIntZero.Value();
            162: Shown := Pg.CueDecValue.Value();
            163: Shown := Pg.CueDecBig.Value();
            164: Shown := Pg.CueBoolValue.Value();
            165: Shown := Pg.CueDayValue.Value();
            166: Shown := Pg.CueBigValue.Value();
            167: Shown := Pg.CueOptValue.Value();
            168: Shown := Pg.CueAtValue.Value();
            169: Shown := Pg.CueStampValue.Value();
            170: Shown := Pg.CueGuidValue.Value();
            171: Shown := Pg.CueKindValue.Value();
            172: Shown := Pg.CueSpanValue.Value();
            173: Shown := Pg.WideCodeWord.Value();
            174: Shown := Pg.WideIntValue.Value();
            175: Shown := Format(Pg.CueTextWord.AsInteger(), 0, 9);
            176: Shown := Format(Pg.CueTextNumber.AsInteger(), 0, 9);
            177: Shown := Format(Pg.CueCodeWord.AsInteger(), 0, 9);
            178: Shown := Format(Pg.CueCodeNumber.AsInteger(), 0, 9);
            179: Shown := Format(Pg.CueIntValue.AsInteger(), 0, 9);
            180: Shown := Format(Pg.CueIntZero.AsInteger(), 0, 9);
            181: Shown := Format(Pg.CueDecValue.AsInteger(), 0, 9);
            182: Shown := Format(Pg.CueDecBig.AsInteger(), 0, 9);
            183: Shown := Format(Pg.CueBoolValue.AsInteger(), 0, 9);
            184: Shown := Format(Pg.CueDayValue.AsInteger(), 0, 9);
            185: Shown := Format(Pg.CueBigValue.AsInteger(), 0, 9);
            186: Shown := Format(Pg.CueOptValue.AsInteger(), 0, 9);
            187: Shown := Format(Pg.CueAtValue.AsInteger(), 0, 9);
            188: Shown := Format(Pg.CueStampValue.AsInteger(), 0, 9);
            189: Shown := Format(Pg.CueGuidValue.AsInteger(), 0, 9);
            190: Shown := Format(Pg.CueKindValue.AsInteger(), 0, 9);
            191: Shown := Format(Pg.CueSpanValue.AsInteger(), 0, 9);
            192: Shown := Format(Pg.WideCodeWord.AsInteger(), 0, 9);
            193: Shown := Format(Pg.WideIntValue.AsInteger(), 0, 9);
            194: Pg.CueTextWord.AssertEquals('0');
            195: Pg.CueTextWord.AssertEquals('');
            196: Pg.CueTextNumber.AssertEquals('0');
            197: Pg.CueTextNumber.AssertEquals('');
            198: Pg.CueCodeWord.AssertEquals('0');
            199: Pg.CueCodeWord.AssertEquals('');
            200: Pg.CueCodeNumber.AssertEquals('0');
            201: Pg.CueCodeNumber.AssertEquals('');
            202: Pg.CueIntValue.AssertEquals('0');
            203: Pg.CueIntValue.AssertEquals('');
            204: Pg.CueIntZero.AssertEquals('0');
            205: Pg.CueIntZero.AssertEquals('');
            206: Pg.CueDecValue.AssertEquals('0');
            207: Pg.CueDecValue.AssertEquals('');
            208: Pg.CueDecBig.AssertEquals('0');
            209: Pg.CueDecBig.AssertEquals('');
            210: Pg.CueBoolValue.AssertEquals('0');
            211: Pg.CueBoolValue.AssertEquals('');
            212: Pg.CueDayValue.AssertEquals('0');
            213: Pg.CueDayValue.AssertEquals('');
            214: Pg.CueBigValue.AssertEquals('0');
            215: Pg.CueBigValue.AssertEquals('');
            216: Pg.CueOptValue.AssertEquals('0');
            217: Pg.CueOptValue.AssertEquals('');
            218: Pg.CueAtValue.AssertEquals('0');
            219: Pg.CueAtValue.AssertEquals('');
            220: Pg.CueStampValue.AssertEquals('0');
            221: Pg.CueStampValue.AssertEquals('');
            222: Pg.CueGuidValue.AssertEquals('0');
            223: Pg.CueGuidValue.AssertEquals('');
            224: Pg.CueKindValue.AssertEquals('0');
            225: Pg.CueKindValue.AssertEquals('');
            226: Pg.CueSpanValue.AssertEquals('0');
            227: Pg.CueSpanValue.AssertEquals('');
            228: Pg.WideCodeWord.AssertEquals('0');
            229: Pg.WideCodeWord.AssertEquals('');
            230: Pg.WideIntValue.AssertEquals('0');
            231: Pg.WideIntValue.AssertEquals('');
            232: Shown := Pg.CueTextWord.Value();
            233: Shown := Pg.CueTextNumber.Value();
            234: Shown := Pg.CueCodeWord.Value();
            235: Shown := Pg.CueCodeNumber.Value();
            236: Shown := Pg.CueIntValue.Value();
            237: Shown := Pg.CueIntZero.Value();
            238: Shown := Pg.CueDecValue.Value();
            239: Shown := Pg.CueDecBig.Value();
            240: Shown := Pg.CueBoolValue.Value();
            241: Shown := Pg.CueDayValue.Value();
            242: Shown := Pg.CueBigValue.Value();
            243: Shown := Pg.CueOptValue.Value();
            244: Shown := Pg.CueAtValue.Value();
            245: Shown := Pg.CueStampValue.Value();
            246: Shown := Pg.CueGuidValue.Value();
            247: Shown := Pg.CueKindValue.Value();
            248: Shown := Pg.CueSpanValue.Value();
            249: Shown := Pg.WideCodeWord.Value();
            250: Shown := Pg.WideIntValue.Value();
            251: Shown := Format(Pg.CueTextWord.AsInteger(), 0, 9);
            252: Shown := Format(Pg.CueTextNumber.AsInteger(), 0, 9);
            253: Shown := Format(Pg.CueCodeWord.AsInteger(), 0, 9);
            254: Shown := Format(Pg.CueCodeNumber.AsInteger(), 0, 9);
            255: Shown := Format(Pg.CueIntValue.AsInteger(), 0, 9);
            256: Shown := Format(Pg.CueIntZero.AsInteger(), 0, 9);
            257: Shown := Format(Pg.CueDecValue.AsInteger(), 0, 9);
            258: Shown := Format(Pg.CueDecBig.AsInteger(), 0, 9);
            259: Shown := Format(Pg.CueBoolValue.AsInteger(), 0, 9);
            260: Shown := Format(Pg.CueDayValue.AsInteger(), 0, 9);
            261: Shown := Format(Pg.CueBigValue.AsInteger(), 0, 9);
            262: Shown := Format(Pg.CueOptValue.AsInteger(), 0, 9);
            263: Shown := Format(Pg.CueAtValue.AsInteger(), 0, 9);
            264: Shown := Format(Pg.CueStampValue.AsInteger(), 0, 9);
            265: Shown := Format(Pg.CueGuidValue.AsInteger(), 0, 9);
            266: Shown := Format(Pg.CueKindValue.AsInteger(), 0, 9);
            267: Shown := Format(Pg.CueSpanValue.AsInteger(), 0, 9);
            268: Shown := Format(Pg.WideCodeWord.AsInteger(), 0, 9);
            269: Shown := Format(Pg.WideIntValue.AsInteger(), 0, 9);
            270: Pg.CueTextWord.AssertEquals('0');
            271: Pg.CueTextWord.AssertEquals('');
            272: Pg.CueTextNumber.AssertEquals('0');
            273: Pg.CueTextNumber.AssertEquals('');
            274: Pg.CueCodeWord.AssertEquals('0');
            275: Pg.CueCodeWord.AssertEquals('');
            276: Pg.CueCodeNumber.AssertEquals('0');
            277: Pg.CueCodeNumber.AssertEquals('');
            278: Pg.CueIntValue.AssertEquals('0');
            279: Pg.CueIntValue.AssertEquals('');
            280: Pg.CueIntZero.AssertEquals('0');
            281: Pg.CueIntZero.AssertEquals('');
            282: Pg.CueDecValue.AssertEquals('0');
            283: Pg.CueDecValue.AssertEquals('');
            284: Pg.CueDecBig.AssertEquals('0');
            285: Pg.CueDecBig.AssertEquals('');
            286: Pg.CueBoolValue.AssertEquals('0');
            287: Pg.CueBoolValue.AssertEquals('');
            288: Pg.CueDayValue.AssertEquals('0');
            289: Pg.CueDayValue.AssertEquals('');
            290: Pg.CueBigValue.AssertEquals('0');
            291: Pg.CueBigValue.AssertEquals('');
            292: Pg.CueOptValue.AssertEquals('0');
            293: Pg.CueOptValue.AssertEquals('');
            294: Pg.CueAtValue.AssertEquals('0');
            295: Pg.CueAtValue.AssertEquals('');
            296: Pg.CueStampValue.AssertEquals('0');
            297: Pg.CueStampValue.AssertEquals('');
            298: Pg.CueGuidValue.AssertEquals('0');
            299: Pg.CueGuidValue.AssertEquals('');
            300: Pg.CueKindValue.AssertEquals('0');
            301: Pg.CueKindValue.AssertEquals('');
            302: Pg.CueSpanValue.AssertEquals('0');
            303: Pg.CueSpanValue.AssertEquals('');
            304: Pg.WideCodeWord.AssertEquals('0');
            305: Pg.WideCodeWord.AssertEquals('');
            306: Pg.WideIntValue.AssertEquals('0');
            307: Pg.WideIntValue.AssertEquals('');
        end;
    end;

    local procedure ReadListPart(var Pg: TestPage "LT GFI Cue List Part"; Cell: Integer): Text
    var
        Shown: Text;
    begin
        ClearLastError();
        if TryListPart(Pg, Cell, Shown) then
            exit(Shown);
        exit(Failure());
    end;

    [TryFunction]
    local procedure TryList(var Pg: TestPage "LT GFI Cue List"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            1: Shown := Format(Pg.CueTextWord.AsInteger(), 0, 9);
            2: Shown := Format(Pg.CueTextNumber.AsInteger(), 0, 9);
            3: Shown := Format(Pg.CueCodeWord.AsInteger(), 0, 9);
            4: Shown := Format(Pg.CueCodeNumber.AsInteger(), 0, 9);
            5: Shown := Format(Pg.CueIntValue.AsInteger(), 0, 9);
            6: Shown := Format(Pg.CueIntZero.AsInteger(), 0, 9);
            7: Shown := Format(Pg.CueDecValue.AsInteger(), 0, 9);
            8: Shown := Format(Pg.CueDecBig.AsInteger(), 0, 9);
            9: Shown := Format(Pg.CueBoolValue.AsInteger(), 0, 9);
            10: Shown := Format(Pg.CueDayValue.AsInteger(), 0, 9);
            11: Shown := Format(Pg.CueBigValue.AsInteger(), 0, 9);
            12: Shown := Format(Pg.CueOptValue.AsInteger(), 0, 9);
            13: Shown := Format(Pg.CueAtValue.AsInteger(), 0, 9);
            14: Shown := Format(Pg.CueStampValue.AsInteger(), 0, 9);
            15: Shown := Format(Pg.CueGuidValue.AsInteger(), 0, 9);
            16: Shown := Format(Pg.CueKindValue.AsInteger(), 0, 9);
            17: Shown := Format(Pg.CueSpanValue.AsInteger(), 0, 9);
            18: Shown := Format(Pg.WideCodeWord.AsInteger(), 0, 9);
            19: Shown := Format(Pg.WideIntValue.AsInteger(), 0, 9);
            20: Shown := Format(Pg.CueTextWord.AsDecimal(), 0, 9);
            21: Shown := Format(Pg.CueTextNumber.AsDecimal(), 0, 9);
            22: Shown := Format(Pg.CueCodeWord.AsDecimal(), 0, 9);
            23: Shown := Format(Pg.CueCodeNumber.AsDecimal(), 0, 9);
            24: Shown := Format(Pg.CueIntValue.AsDecimal(), 0, 9);
            25: Shown := Format(Pg.CueIntZero.AsDecimal(), 0, 9);
            26: Shown := Format(Pg.CueDecValue.AsDecimal(), 0, 9);
            27: Shown := Format(Pg.CueDecBig.AsDecimal(), 0, 9);
            28: Shown := Format(Pg.CueBoolValue.AsDecimal(), 0, 9);
            29: Shown := Format(Pg.CueDayValue.AsDecimal(), 0, 9);
            30: Shown := Format(Pg.CueBigValue.AsDecimal(), 0, 9);
            31: Shown := Format(Pg.CueOptValue.AsDecimal(), 0, 9);
            32: Shown := Format(Pg.CueAtValue.AsDecimal(), 0, 9);
            33: Shown := Format(Pg.CueStampValue.AsDecimal(), 0, 9);
            34: Shown := Format(Pg.CueGuidValue.AsDecimal(), 0, 9);
            35: Shown := Format(Pg.CueKindValue.AsDecimal(), 0, 9);
            36: Shown := Format(Pg.CueSpanValue.AsDecimal(), 0, 9);
            37: Shown := Format(Pg.WideCodeWord.AsDecimal(), 0, 9);
            38: Shown := Format(Pg.WideIntValue.AsDecimal(), 0, 9);
            39: Shown := Format(Pg.CueTextWord.AsBoolean(), 0, 9);
            40: Shown := Format(Pg.CueTextNumber.AsBoolean(), 0, 9);
            41: Shown := Format(Pg.CueCodeWord.AsBoolean(), 0, 9);
            42: Shown := Format(Pg.CueCodeNumber.AsBoolean(), 0, 9);
            43: Shown := Format(Pg.CueIntValue.AsBoolean(), 0, 9);
            44: Shown := Format(Pg.CueIntZero.AsBoolean(), 0, 9);
            45: Shown := Format(Pg.CueDecValue.AsBoolean(), 0, 9);
            46: Shown := Format(Pg.CueDecBig.AsBoolean(), 0, 9);
            47: Shown := Format(Pg.CueBoolValue.AsBoolean(), 0, 9);
            48: Shown := Format(Pg.CueDayValue.AsBoolean(), 0, 9);
            49: Shown := Format(Pg.CueBigValue.AsBoolean(), 0, 9);
            50: Shown := Format(Pg.CueOptValue.AsBoolean(), 0, 9);
            51: Shown := Format(Pg.CueAtValue.AsBoolean(), 0, 9);
            52: Shown := Format(Pg.CueStampValue.AsBoolean(), 0, 9);
            53: Shown := Format(Pg.CueGuidValue.AsBoolean(), 0, 9);
            54: Shown := Format(Pg.CueKindValue.AsBoolean(), 0, 9);
            55: Shown := Format(Pg.CueSpanValue.AsBoolean(), 0, 9);
            56: Shown := Format(Pg.WideCodeWord.AsBoolean(), 0, 9);
            57: Shown := Format(Pg.WideIntValue.AsBoolean(), 0, 9);
            58: Shown := Format(Pg.CueTextWord.AsDate(), 0, 9);
            59: Shown := Format(Pg.CueTextNumber.AsDate(), 0, 9);
            60: Shown := Format(Pg.CueCodeWord.AsDate(), 0, 9);
            61: Shown := Format(Pg.CueCodeNumber.AsDate(), 0, 9);
            62: Shown := Format(Pg.CueBoolValue.AsDate(), 0, 9);
            63: Shown := Format(Pg.CueDayValue.AsDate(), 0, 9);
            64: Shown := Format(Pg.CueBigValue.AsDate(), 0, 9);
            65: Shown := Format(Pg.CueAtValue.AsDate(), 0, 9);
            66: Shown := Format(Pg.CueStampValue.AsDate(), 0, 9);
            67: Shown := Format(Pg.CueGuidValue.AsDate(), 0, 9);
            68: Shown := Format(Pg.CueSpanValue.AsDate(), 0, 9);
            69: Shown := Format(Pg.WideCodeWord.AsDate(), 0, 9);
            70: Shown := Format(Pg.CueIntValue.AsDate(), 0, 9);
            71: Shown := Format(Pg.CueIntZero.AsDate(), 0, 9);
            72: Shown := Format(Pg.CueDecValue.AsDate(), 0, 9);
            73: Shown := Format(Pg.CueDecBig.AsDate(), 0, 9);
            74: Shown := Format(Pg.CueOptValue.AsDate(), 0, 9);
            75: Shown := Format(Pg.CueKindValue.AsDate(), 0, 9);
            76: Shown := Format(Pg.WideIntValue.AsDate(), 0, 9);
            77: Pg.CueTextWord.AssertEquals('0');
            78: Pg.CueTextNumber.AssertEquals('0');
            79: Pg.CueCodeWord.AssertEquals('0');
            80: Pg.CueCodeNumber.AssertEquals('0');
            81: Pg.CueBoolValue.AssertEquals('0');
            82: Pg.CueDayValue.AssertEquals('0');
            83: Pg.CueBigValue.AssertEquals('0');
            84: Pg.CueAtValue.AssertEquals('0');
            85: Pg.CueStampValue.AssertEquals('0');
            86: Pg.CueGuidValue.AssertEquals('0');
            87: Pg.CueSpanValue.AssertEquals('0');
            88: Pg.WideCodeWord.AssertEquals('0');
            89: Pg.CueTextWord.AssertEquals('Alpha');
            90: Pg.CueTextNumber.AssertEquals('42');
            91: Pg.CueCodeWord.AssertEquals('R1');
            92: Pg.CueCodeNumber.AssertEquals('7');
            93: Pg.CueIntValue.AssertEquals(5);
            94: Pg.CueIntZero.AssertEquals(0);
            95: Pg.CueDecValue.AssertEquals(1.5);
            96: Pg.CueDecBig.AssertEquals(1234.5);
            97: Pg.CueOptValue.AssertEquals(1);
            98: Pg.CueKindValue.AssertEquals(Enum::"LT GFI Cue Kind"::Beta);
            99: Pg.CueKindValue.AssertEquals(1);
            100: Pg.WideCodeWord.AssertEquals('R1');
            101: Pg.WideIntValue.AssertEquals(5);
            102: Pg.CueTextWord.AssertEquals('');
            103: Pg.CueTextWord.AssertEquals(0);
            104: Pg.CueTextNumber.AssertEquals(42);
            105: Pg.CueCodeWord.AssertEquals(0);
            106: Pg.CueCodeNumber.AssertEquals(7);
            107: Pg.CueIntValue.AssertEquals('5');
            108: Pg.CueIntValue.AssertEquals(6);
            109: Pg.CueIntValue.AssertEquals(5.0);
            110: Pg.CueIntValue.AssertEquals('6');
            111: Pg.CueIntZero.AssertEquals('0');
            112: Pg.CueIntZero.AssertEquals('');
            113: Pg.CueDecValue.AssertEquals('1.50');
            114: Pg.CueDecValue.AssertEquals('1.5');
            115: Pg.CueDecValue.AssertEquals(2);
            116: Pg.CueDecValue.AssertEquals(1);
            117: Pg.CueDecBig.AssertEquals('1,234.50');
            118: Pg.CueDecBig.AssertEquals('1234.5');
            119: Pg.CueBoolValue.AssertEquals('Yes');
            120: Pg.CueDayValue.AssertEquals('03/03/26');
            121: Pg.CueBigValue.AssertEquals('77');
            122: Pg.CueOptValue.AssertEquals('1');
            123: Pg.CueOptValue.AssertEquals('Beta');
            124: Pg.CueOptValue.AssertEquals(2);
            125: Pg.CueAtValue.AssertEquals('10:30:00 AM');
            126: Pg.CueStampValue.AssertEquals('03/03/26 10:30 AM');
            127: Pg.CueGuidValue.AssertEquals('{0F2E7C52-6E0B-4F51-9C3A-1B2C3D4E5F60}');
            128: Pg.CueKindValue.AssertEquals('1');
            129: Pg.CueKindValue.AssertEquals('Beta');
            130: Pg.CueKindValue.AssertEquals(2);
            131: Pg.CueSpanValue.AssertEquals('1 minute 30 seconds');
            132: Pg.WideCodeWord.AssertEquals(0);
            133: Pg.WideIntValue.AssertEquals('5');
            134: Pg.WideIntValue.AssertEquals(6);
            135: Shown := Format(Pg.CueIntValue.AsInteger(), 0, 9);
            136: Shown := Format(Pg.CueIntValue.AsDecimal(), 0, 9);
            137: Shown := Format(Pg.CueIntValue.AsBoolean(), 0, 9);
            138: Shown := Format(Pg.CueIntZero.AsInteger(), 0, 9);
            139: Shown := Format(Pg.CueIntZero.AsDecimal(), 0, 9);
            140: Shown := Format(Pg.CueIntZero.AsBoolean(), 0, 9);
            141: Shown := Format(Pg.WideIntValue.AsInteger(), 0, 9);
            142: Shown := Format(Pg.WideIntValue.AsDecimal(), 0, 9);
            143: Shown := Format(Pg.WideIntValue.AsBoolean(), 0, 9);
            144: Shown := Format(Pg.CueIntValue.AsDate(), 0, 9);
            145: Shown := Format(Pg.CueIntZero.AsDate(), 0, 9);
            146: Shown := Format(Pg.WideIntValue.AsDate(), 0, 9);
            147: Pg.CueIntValue.AssertEquals(1000);
            148: Pg.CueIntValue.AssertEquals('1000');
            149: Pg.CueIntValue.AssertEquals('999+');
            150: Pg.CueIntZero.AssertEquals(-100);
            151: Pg.CueIntZero.AssertEquals('-100');
            152: Pg.CueIntZero.AssertEquals('999+');
            153: Pg.WideIntValue.AssertEquals(1000);
            154: Pg.WideIntValue.AssertEquals('1000');
            155: Pg.WideIntValue.AssertEquals('999+');
            156: Shown := Pg.CueTextWord.Value();
            157: Shown := Pg.CueTextNumber.Value();
            158: Shown := Pg.CueCodeWord.Value();
            159: Shown := Pg.CueCodeNumber.Value();
            160: Shown := Pg.CueIntValue.Value();
            161: Shown := Pg.CueIntZero.Value();
            162: Shown := Pg.CueDecValue.Value();
            163: Shown := Pg.CueDecBig.Value();
            164: Shown := Pg.CueBoolValue.Value();
            165: Shown := Pg.CueDayValue.Value();
            166: Shown := Pg.CueBigValue.Value();
            167: Shown := Pg.CueOptValue.Value();
            168: Shown := Pg.CueAtValue.Value();
            169: Shown := Pg.CueStampValue.Value();
            170: Shown := Pg.CueGuidValue.Value();
            171: Shown := Pg.CueKindValue.Value();
            172: Shown := Pg.CueSpanValue.Value();
            173: Shown := Pg.WideCodeWord.Value();
            174: Shown := Pg.WideIntValue.Value();
            175: Shown := Format(Pg.CueTextWord.AsInteger(), 0, 9);
            176: Shown := Format(Pg.CueTextNumber.AsInteger(), 0, 9);
            177: Shown := Format(Pg.CueCodeWord.AsInteger(), 0, 9);
            178: Shown := Format(Pg.CueCodeNumber.AsInteger(), 0, 9);
            179: Shown := Format(Pg.CueIntValue.AsInteger(), 0, 9);
            180: Shown := Format(Pg.CueIntZero.AsInteger(), 0, 9);
            181: Shown := Format(Pg.CueDecValue.AsInteger(), 0, 9);
            182: Shown := Format(Pg.CueDecBig.AsInteger(), 0, 9);
            183: Shown := Format(Pg.CueBoolValue.AsInteger(), 0, 9);
            184: Shown := Format(Pg.CueDayValue.AsInteger(), 0, 9);
            185: Shown := Format(Pg.CueBigValue.AsInteger(), 0, 9);
            186: Shown := Format(Pg.CueOptValue.AsInteger(), 0, 9);
            187: Shown := Format(Pg.CueAtValue.AsInteger(), 0, 9);
            188: Shown := Format(Pg.CueStampValue.AsInteger(), 0, 9);
            189: Shown := Format(Pg.CueGuidValue.AsInteger(), 0, 9);
            190: Shown := Format(Pg.CueKindValue.AsInteger(), 0, 9);
            191: Shown := Format(Pg.CueSpanValue.AsInteger(), 0, 9);
            192: Shown := Format(Pg.WideCodeWord.AsInteger(), 0, 9);
            193: Shown := Format(Pg.WideIntValue.AsInteger(), 0, 9);
            194: Pg.CueTextWord.AssertEquals('0');
            195: Pg.CueTextWord.AssertEquals('');
            196: Pg.CueTextNumber.AssertEquals('0');
            197: Pg.CueTextNumber.AssertEquals('');
            198: Pg.CueCodeWord.AssertEquals('0');
            199: Pg.CueCodeWord.AssertEquals('');
            200: Pg.CueCodeNumber.AssertEquals('0');
            201: Pg.CueCodeNumber.AssertEquals('');
            202: Pg.CueIntValue.AssertEquals('0');
            203: Pg.CueIntValue.AssertEquals('');
            204: Pg.CueIntZero.AssertEquals('0');
            205: Pg.CueIntZero.AssertEquals('');
            206: Pg.CueDecValue.AssertEquals('0');
            207: Pg.CueDecValue.AssertEquals('');
            208: Pg.CueDecBig.AssertEquals('0');
            209: Pg.CueDecBig.AssertEquals('');
            210: Pg.CueBoolValue.AssertEquals('0');
            211: Pg.CueBoolValue.AssertEquals('');
            212: Pg.CueDayValue.AssertEquals('0');
            213: Pg.CueDayValue.AssertEquals('');
            214: Pg.CueBigValue.AssertEquals('0');
            215: Pg.CueBigValue.AssertEquals('');
            216: Pg.CueOptValue.AssertEquals('0');
            217: Pg.CueOptValue.AssertEquals('');
            218: Pg.CueAtValue.AssertEquals('0');
            219: Pg.CueAtValue.AssertEquals('');
            220: Pg.CueStampValue.AssertEquals('0');
            221: Pg.CueStampValue.AssertEquals('');
            222: Pg.CueGuidValue.AssertEquals('0');
            223: Pg.CueGuidValue.AssertEquals('');
            224: Pg.CueKindValue.AssertEquals('0');
            225: Pg.CueKindValue.AssertEquals('');
            226: Pg.CueSpanValue.AssertEquals('0');
            227: Pg.CueSpanValue.AssertEquals('');
            228: Pg.WideCodeWord.AssertEquals('0');
            229: Pg.WideCodeWord.AssertEquals('');
            230: Pg.WideIntValue.AssertEquals('0');
            231: Pg.WideIntValue.AssertEquals('');
            232: Shown := Pg.CueTextWord.Value();
            233: Shown := Pg.CueTextNumber.Value();
            234: Shown := Pg.CueCodeWord.Value();
            235: Shown := Pg.CueCodeNumber.Value();
            236: Shown := Pg.CueIntValue.Value();
            237: Shown := Pg.CueIntZero.Value();
            238: Shown := Pg.CueDecValue.Value();
            239: Shown := Pg.CueDecBig.Value();
            240: Shown := Pg.CueBoolValue.Value();
            241: Shown := Pg.CueDayValue.Value();
            242: Shown := Pg.CueBigValue.Value();
            243: Shown := Pg.CueOptValue.Value();
            244: Shown := Pg.CueAtValue.Value();
            245: Shown := Pg.CueStampValue.Value();
            246: Shown := Pg.CueGuidValue.Value();
            247: Shown := Pg.CueKindValue.Value();
            248: Shown := Pg.CueSpanValue.Value();
            249: Shown := Pg.WideCodeWord.Value();
            250: Shown := Pg.WideIntValue.Value();
            251: Shown := Format(Pg.CueTextWord.AsInteger(), 0, 9);
            252: Shown := Format(Pg.CueTextNumber.AsInteger(), 0, 9);
            253: Shown := Format(Pg.CueCodeWord.AsInteger(), 0, 9);
            254: Shown := Format(Pg.CueCodeNumber.AsInteger(), 0, 9);
            255: Shown := Format(Pg.CueIntValue.AsInteger(), 0, 9);
            256: Shown := Format(Pg.CueIntZero.AsInteger(), 0, 9);
            257: Shown := Format(Pg.CueDecValue.AsInteger(), 0, 9);
            258: Shown := Format(Pg.CueDecBig.AsInteger(), 0, 9);
            259: Shown := Format(Pg.CueBoolValue.AsInteger(), 0, 9);
            260: Shown := Format(Pg.CueDayValue.AsInteger(), 0, 9);
            261: Shown := Format(Pg.CueBigValue.AsInteger(), 0, 9);
            262: Shown := Format(Pg.CueOptValue.AsInteger(), 0, 9);
            263: Shown := Format(Pg.CueAtValue.AsInteger(), 0, 9);
            264: Shown := Format(Pg.CueStampValue.AsInteger(), 0, 9);
            265: Shown := Format(Pg.CueGuidValue.AsInteger(), 0, 9);
            266: Shown := Format(Pg.CueKindValue.AsInteger(), 0, 9);
            267: Shown := Format(Pg.CueSpanValue.AsInteger(), 0, 9);
            268: Shown := Format(Pg.WideCodeWord.AsInteger(), 0, 9);
            269: Shown := Format(Pg.WideIntValue.AsInteger(), 0, 9);
            270: Pg.CueTextWord.AssertEquals('0');
            271: Pg.CueTextWord.AssertEquals('');
            272: Pg.CueTextNumber.AssertEquals('0');
            273: Pg.CueTextNumber.AssertEquals('');
            274: Pg.CueCodeWord.AssertEquals('0');
            275: Pg.CueCodeWord.AssertEquals('');
            276: Pg.CueCodeNumber.AssertEquals('0');
            277: Pg.CueCodeNumber.AssertEquals('');
            278: Pg.CueIntValue.AssertEquals('0');
            279: Pg.CueIntValue.AssertEquals('');
            280: Pg.CueIntZero.AssertEquals('0');
            281: Pg.CueIntZero.AssertEquals('');
            282: Pg.CueDecValue.AssertEquals('0');
            283: Pg.CueDecValue.AssertEquals('');
            284: Pg.CueDecBig.AssertEquals('0');
            285: Pg.CueDecBig.AssertEquals('');
            286: Pg.CueBoolValue.AssertEquals('0');
            287: Pg.CueBoolValue.AssertEquals('');
            288: Pg.CueDayValue.AssertEquals('0');
            289: Pg.CueDayValue.AssertEquals('');
            290: Pg.CueBigValue.AssertEquals('0');
            291: Pg.CueBigValue.AssertEquals('');
            292: Pg.CueOptValue.AssertEquals('0');
            293: Pg.CueOptValue.AssertEquals('');
            294: Pg.CueAtValue.AssertEquals('0');
            295: Pg.CueAtValue.AssertEquals('');
            296: Pg.CueStampValue.AssertEquals('0');
            297: Pg.CueStampValue.AssertEquals('');
            298: Pg.CueGuidValue.AssertEquals('0');
            299: Pg.CueGuidValue.AssertEquals('');
            300: Pg.CueKindValue.AssertEquals('0');
            301: Pg.CueKindValue.AssertEquals('');
            302: Pg.CueSpanValue.AssertEquals('0');
            303: Pg.CueSpanValue.AssertEquals('');
            304: Pg.WideCodeWord.AssertEquals('0');
            305: Pg.WideCodeWord.AssertEquals('');
            306: Pg.WideIntValue.AssertEquals('0');
            307: Pg.WideIntValue.AssertEquals('');
        end;
    end;

    local procedure ReadList(var Pg: TestPage "LT GFI Cue List"; Cell: Integer): Text
    var
        Shown: Text;
    begin
        ClearLastError();
        if TryList(Pg, Cell, Shown) then
            exit(Shown);
        exit(Failure());
    end;

    [TryFunction]
    local procedure TryDocument(var Pg: TestPage "LT GFI Cue Doc"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            1: Shown := Format(Pg.CueTextWord.AsInteger(), 0, 9);
            2: Shown := Format(Pg.CueTextNumber.AsInteger(), 0, 9);
            3: Shown := Format(Pg.CueCodeWord.AsInteger(), 0, 9);
            4: Shown := Format(Pg.CueCodeNumber.AsInteger(), 0, 9);
            5: Shown := Format(Pg.CueIntValue.AsInteger(), 0, 9);
            6: Shown := Format(Pg.CueIntZero.AsInteger(), 0, 9);
            7: Shown := Format(Pg.CueDecValue.AsInteger(), 0, 9);
            8: Shown := Format(Pg.CueDecBig.AsInteger(), 0, 9);
            9: Shown := Format(Pg.CueBoolValue.AsInteger(), 0, 9);
            10: Shown := Format(Pg.CueDayValue.AsInteger(), 0, 9);
            11: Shown := Format(Pg.CueBigValue.AsInteger(), 0, 9);
            12: Shown := Format(Pg.CueOptValue.AsInteger(), 0, 9);
            13: Shown := Format(Pg.CueAtValue.AsInteger(), 0, 9);
            14: Shown := Format(Pg.CueStampValue.AsInteger(), 0, 9);
            15: Shown := Format(Pg.CueGuidValue.AsInteger(), 0, 9);
            16: Shown := Format(Pg.CueKindValue.AsInteger(), 0, 9);
            17: Shown := Format(Pg.CueSpanValue.AsInteger(), 0, 9);
            18: Shown := Format(Pg.WideCodeWord.AsInteger(), 0, 9);
            19: Shown := Format(Pg.WideIntValue.AsInteger(), 0, 9);
            20: Shown := Format(Pg.CueTextWord.AsDecimal(), 0, 9);
            21: Shown := Format(Pg.CueTextNumber.AsDecimal(), 0, 9);
            22: Shown := Format(Pg.CueCodeWord.AsDecimal(), 0, 9);
            23: Shown := Format(Pg.CueCodeNumber.AsDecimal(), 0, 9);
            24: Shown := Format(Pg.CueIntValue.AsDecimal(), 0, 9);
            25: Shown := Format(Pg.CueIntZero.AsDecimal(), 0, 9);
            26: Shown := Format(Pg.CueDecValue.AsDecimal(), 0, 9);
            27: Shown := Format(Pg.CueDecBig.AsDecimal(), 0, 9);
            28: Shown := Format(Pg.CueBoolValue.AsDecimal(), 0, 9);
            29: Shown := Format(Pg.CueDayValue.AsDecimal(), 0, 9);
            30: Shown := Format(Pg.CueBigValue.AsDecimal(), 0, 9);
            31: Shown := Format(Pg.CueOptValue.AsDecimal(), 0, 9);
            32: Shown := Format(Pg.CueAtValue.AsDecimal(), 0, 9);
            33: Shown := Format(Pg.CueStampValue.AsDecimal(), 0, 9);
            34: Shown := Format(Pg.CueGuidValue.AsDecimal(), 0, 9);
            35: Shown := Format(Pg.CueKindValue.AsDecimal(), 0, 9);
            36: Shown := Format(Pg.CueSpanValue.AsDecimal(), 0, 9);
            37: Shown := Format(Pg.WideCodeWord.AsDecimal(), 0, 9);
            38: Shown := Format(Pg.WideIntValue.AsDecimal(), 0, 9);
            39: Shown := Format(Pg.CueTextWord.AsBoolean(), 0, 9);
            40: Shown := Format(Pg.CueTextNumber.AsBoolean(), 0, 9);
            41: Shown := Format(Pg.CueCodeWord.AsBoolean(), 0, 9);
            42: Shown := Format(Pg.CueCodeNumber.AsBoolean(), 0, 9);
            43: Shown := Format(Pg.CueIntValue.AsBoolean(), 0, 9);
            44: Shown := Format(Pg.CueIntZero.AsBoolean(), 0, 9);
            45: Shown := Format(Pg.CueDecValue.AsBoolean(), 0, 9);
            46: Shown := Format(Pg.CueDecBig.AsBoolean(), 0, 9);
            47: Shown := Format(Pg.CueBoolValue.AsBoolean(), 0, 9);
            48: Shown := Format(Pg.CueDayValue.AsBoolean(), 0, 9);
            49: Shown := Format(Pg.CueBigValue.AsBoolean(), 0, 9);
            50: Shown := Format(Pg.CueOptValue.AsBoolean(), 0, 9);
            51: Shown := Format(Pg.CueAtValue.AsBoolean(), 0, 9);
            52: Shown := Format(Pg.CueStampValue.AsBoolean(), 0, 9);
            53: Shown := Format(Pg.CueGuidValue.AsBoolean(), 0, 9);
            54: Shown := Format(Pg.CueKindValue.AsBoolean(), 0, 9);
            55: Shown := Format(Pg.CueSpanValue.AsBoolean(), 0, 9);
            56: Shown := Format(Pg.WideCodeWord.AsBoolean(), 0, 9);
            57: Shown := Format(Pg.WideIntValue.AsBoolean(), 0, 9);
            58: Shown := Format(Pg.CueTextWord.AsDate(), 0, 9);
            59: Shown := Format(Pg.CueTextNumber.AsDate(), 0, 9);
            60: Shown := Format(Pg.CueCodeWord.AsDate(), 0, 9);
            61: Shown := Format(Pg.CueCodeNumber.AsDate(), 0, 9);
            62: Shown := Format(Pg.CueBoolValue.AsDate(), 0, 9);
            63: Shown := Format(Pg.CueDayValue.AsDate(), 0, 9);
            64: Shown := Format(Pg.CueBigValue.AsDate(), 0, 9);
            65: Shown := Format(Pg.CueAtValue.AsDate(), 0, 9);
            66: Shown := Format(Pg.CueStampValue.AsDate(), 0, 9);
            67: Shown := Format(Pg.CueGuidValue.AsDate(), 0, 9);
            68: Shown := Format(Pg.CueSpanValue.AsDate(), 0, 9);
            69: Shown := Format(Pg.WideCodeWord.AsDate(), 0, 9);
            70: Shown := Format(Pg.CueIntValue.AsDate(), 0, 9);
            71: Shown := Format(Pg.CueIntZero.AsDate(), 0, 9);
            72: Shown := Format(Pg.CueDecValue.AsDate(), 0, 9);
            73: Shown := Format(Pg.CueDecBig.AsDate(), 0, 9);
            74: Shown := Format(Pg.CueOptValue.AsDate(), 0, 9);
            75: Shown := Format(Pg.CueKindValue.AsDate(), 0, 9);
            76: Shown := Format(Pg.WideIntValue.AsDate(), 0, 9);
            77: Pg.CueTextWord.AssertEquals('0');
            78: Pg.CueTextNumber.AssertEquals('0');
            79: Pg.CueCodeWord.AssertEquals('0');
            80: Pg.CueCodeNumber.AssertEquals('0');
            81: Pg.CueBoolValue.AssertEquals('0');
            82: Pg.CueDayValue.AssertEquals('0');
            83: Pg.CueBigValue.AssertEquals('0');
            84: Pg.CueAtValue.AssertEquals('0');
            85: Pg.CueStampValue.AssertEquals('0');
            86: Pg.CueGuidValue.AssertEquals('0');
            87: Pg.CueSpanValue.AssertEquals('0');
            88: Pg.WideCodeWord.AssertEquals('0');
            89: Pg.CueTextWord.AssertEquals('Alpha');
            90: Pg.CueTextNumber.AssertEquals('42');
            91: Pg.CueCodeWord.AssertEquals('R1');
            92: Pg.CueCodeNumber.AssertEquals('7');
            93: Pg.CueIntValue.AssertEquals(5);
            94: Pg.CueIntZero.AssertEquals(0);
            95: Pg.CueDecValue.AssertEquals(1.5);
            96: Pg.CueDecBig.AssertEquals(1234.5);
            97: Pg.CueOptValue.AssertEquals(1);
            98: Pg.CueKindValue.AssertEquals(Enum::"LT GFI Cue Kind"::Beta);
            99: Pg.CueKindValue.AssertEquals(1);
            100: Pg.WideCodeWord.AssertEquals('R1');
            101: Pg.WideIntValue.AssertEquals(5);
            102: Pg.CueTextWord.AssertEquals('');
            103: Pg.CueTextWord.AssertEquals(0);
            104: Pg.CueTextNumber.AssertEquals(42);
            105: Pg.CueCodeWord.AssertEquals(0);
            106: Pg.CueCodeNumber.AssertEquals(7);
            107: Pg.CueIntValue.AssertEquals('5');
            108: Pg.CueIntValue.AssertEquals(6);
            109: Pg.CueIntValue.AssertEquals(5.0);
            110: Pg.CueIntValue.AssertEquals('6');
            111: Pg.CueIntZero.AssertEquals('0');
            112: Pg.CueIntZero.AssertEquals('');
            113: Pg.CueDecValue.AssertEquals('1.50');
            114: Pg.CueDecValue.AssertEquals('1.5');
            115: Pg.CueDecValue.AssertEquals(2);
            116: Pg.CueDecValue.AssertEquals(1);
            117: Pg.CueDecBig.AssertEquals('1,234.50');
            118: Pg.CueDecBig.AssertEquals('1234.5');
            119: Pg.CueBoolValue.AssertEquals('Yes');
            120: Pg.CueDayValue.AssertEquals('03/03/26');
            121: Pg.CueBigValue.AssertEquals('77');
            122: Pg.CueOptValue.AssertEquals('1');
            123: Pg.CueOptValue.AssertEquals('Beta');
            124: Pg.CueOptValue.AssertEquals(2);
            125: Pg.CueAtValue.AssertEquals('10:30:00 AM');
            126: Pg.CueStampValue.AssertEquals('03/03/26 10:30 AM');
            127: Pg.CueGuidValue.AssertEquals('{0F2E7C52-6E0B-4F51-9C3A-1B2C3D4E5F60}');
            128: Pg.CueKindValue.AssertEquals('1');
            129: Pg.CueKindValue.AssertEquals('Beta');
            130: Pg.CueKindValue.AssertEquals(2);
            131: Pg.CueSpanValue.AssertEquals('1 minute 30 seconds');
            132: Pg.WideCodeWord.AssertEquals(0);
            133: Pg.WideIntValue.AssertEquals('5');
            134: Pg.WideIntValue.AssertEquals(6);
            135: Shown := Format(Pg.CueIntValue.AsInteger(), 0, 9);
            136: Shown := Format(Pg.CueIntValue.AsDecimal(), 0, 9);
            137: Shown := Format(Pg.CueIntValue.AsBoolean(), 0, 9);
            138: Shown := Format(Pg.CueIntZero.AsInteger(), 0, 9);
            139: Shown := Format(Pg.CueIntZero.AsDecimal(), 0, 9);
            140: Shown := Format(Pg.CueIntZero.AsBoolean(), 0, 9);
            141: Shown := Format(Pg.WideIntValue.AsInteger(), 0, 9);
            142: Shown := Format(Pg.WideIntValue.AsDecimal(), 0, 9);
            143: Shown := Format(Pg.WideIntValue.AsBoolean(), 0, 9);
            144: Shown := Format(Pg.CueIntValue.AsDate(), 0, 9);
            145: Shown := Format(Pg.CueIntZero.AsDate(), 0, 9);
            146: Shown := Format(Pg.WideIntValue.AsDate(), 0, 9);
            147: Pg.CueIntValue.AssertEquals(1000);
            148: Pg.CueIntValue.AssertEquals('1000');
            149: Pg.CueIntValue.AssertEquals('999+');
            150: Pg.CueIntZero.AssertEquals(-100);
            151: Pg.CueIntZero.AssertEquals('-100');
            152: Pg.CueIntZero.AssertEquals('999+');
            153: Pg.WideIntValue.AssertEquals(1000);
            154: Pg.WideIntValue.AssertEquals('1000');
            155: Pg.WideIntValue.AssertEquals('999+');
            156: Shown := Pg.CueTextWord.Value();
            157: Shown := Pg.CueTextNumber.Value();
            158: Shown := Pg.CueCodeWord.Value();
            159: Shown := Pg.CueCodeNumber.Value();
            160: Shown := Pg.CueIntValue.Value();
            161: Shown := Pg.CueIntZero.Value();
            162: Shown := Pg.CueDecValue.Value();
            163: Shown := Pg.CueDecBig.Value();
            164: Shown := Pg.CueBoolValue.Value();
            165: Shown := Pg.CueDayValue.Value();
            166: Shown := Pg.CueBigValue.Value();
            167: Shown := Pg.CueOptValue.Value();
            168: Shown := Pg.CueAtValue.Value();
            169: Shown := Pg.CueStampValue.Value();
            170: Shown := Pg.CueGuidValue.Value();
            171: Shown := Pg.CueKindValue.Value();
            172: Shown := Pg.CueSpanValue.Value();
            173: Shown := Pg.WideCodeWord.Value();
            174: Shown := Pg.WideIntValue.Value();
            175: Shown := Format(Pg.CueTextWord.AsInteger(), 0, 9);
            176: Shown := Format(Pg.CueTextNumber.AsInteger(), 0, 9);
            177: Shown := Format(Pg.CueCodeWord.AsInteger(), 0, 9);
            178: Shown := Format(Pg.CueCodeNumber.AsInteger(), 0, 9);
            179: Shown := Format(Pg.CueIntValue.AsInteger(), 0, 9);
            180: Shown := Format(Pg.CueIntZero.AsInteger(), 0, 9);
            181: Shown := Format(Pg.CueDecValue.AsInteger(), 0, 9);
            182: Shown := Format(Pg.CueDecBig.AsInteger(), 0, 9);
            183: Shown := Format(Pg.CueBoolValue.AsInteger(), 0, 9);
            184: Shown := Format(Pg.CueDayValue.AsInteger(), 0, 9);
            185: Shown := Format(Pg.CueBigValue.AsInteger(), 0, 9);
            186: Shown := Format(Pg.CueOptValue.AsInteger(), 0, 9);
            187: Shown := Format(Pg.CueAtValue.AsInteger(), 0, 9);
            188: Shown := Format(Pg.CueStampValue.AsInteger(), 0, 9);
            189: Shown := Format(Pg.CueGuidValue.AsInteger(), 0, 9);
            190: Shown := Format(Pg.CueKindValue.AsInteger(), 0, 9);
            191: Shown := Format(Pg.CueSpanValue.AsInteger(), 0, 9);
            192: Shown := Format(Pg.WideCodeWord.AsInteger(), 0, 9);
            193: Shown := Format(Pg.WideIntValue.AsInteger(), 0, 9);
            194: Pg.CueTextWord.AssertEquals('0');
            195: Pg.CueTextWord.AssertEquals('');
            196: Pg.CueTextNumber.AssertEquals('0');
            197: Pg.CueTextNumber.AssertEquals('');
            198: Pg.CueCodeWord.AssertEquals('0');
            199: Pg.CueCodeWord.AssertEquals('');
            200: Pg.CueCodeNumber.AssertEquals('0');
            201: Pg.CueCodeNumber.AssertEquals('');
            202: Pg.CueIntValue.AssertEquals('0');
            203: Pg.CueIntValue.AssertEquals('');
            204: Pg.CueIntZero.AssertEquals('0');
            205: Pg.CueIntZero.AssertEquals('');
            206: Pg.CueDecValue.AssertEquals('0');
            207: Pg.CueDecValue.AssertEquals('');
            208: Pg.CueDecBig.AssertEquals('0');
            209: Pg.CueDecBig.AssertEquals('');
            210: Pg.CueBoolValue.AssertEquals('0');
            211: Pg.CueBoolValue.AssertEquals('');
            212: Pg.CueDayValue.AssertEquals('0');
            213: Pg.CueDayValue.AssertEquals('');
            214: Pg.CueBigValue.AssertEquals('0');
            215: Pg.CueBigValue.AssertEquals('');
            216: Pg.CueOptValue.AssertEquals('0');
            217: Pg.CueOptValue.AssertEquals('');
            218: Pg.CueAtValue.AssertEquals('0');
            219: Pg.CueAtValue.AssertEquals('');
            220: Pg.CueStampValue.AssertEquals('0');
            221: Pg.CueStampValue.AssertEquals('');
            222: Pg.CueGuidValue.AssertEquals('0');
            223: Pg.CueGuidValue.AssertEquals('');
            224: Pg.CueKindValue.AssertEquals('0');
            225: Pg.CueKindValue.AssertEquals('');
            226: Pg.CueSpanValue.AssertEquals('0');
            227: Pg.CueSpanValue.AssertEquals('');
            228: Pg.WideCodeWord.AssertEquals('0');
            229: Pg.WideCodeWord.AssertEquals('');
            230: Pg.WideIntValue.AssertEquals('0');
            231: Pg.WideIntValue.AssertEquals('');
            232: Shown := Pg.CueTextWord.Value();
            233: Shown := Pg.CueTextNumber.Value();
            234: Shown := Pg.CueCodeWord.Value();
            235: Shown := Pg.CueCodeNumber.Value();
            236: Shown := Pg.CueIntValue.Value();
            237: Shown := Pg.CueIntZero.Value();
            238: Shown := Pg.CueDecValue.Value();
            239: Shown := Pg.CueDecBig.Value();
            240: Shown := Pg.CueBoolValue.Value();
            241: Shown := Pg.CueDayValue.Value();
            242: Shown := Pg.CueBigValue.Value();
            243: Shown := Pg.CueOptValue.Value();
            244: Shown := Pg.CueAtValue.Value();
            245: Shown := Pg.CueStampValue.Value();
            246: Shown := Pg.CueGuidValue.Value();
            247: Shown := Pg.CueKindValue.Value();
            248: Shown := Pg.CueSpanValue.Value();
            249: Shown := Pg.WideCodeWord.Value();
            250: Shown := Pg.WideIntValue.Value();
            251: Shown := Format(Pg.CueTextWord.AsInteger(), 0, 9);
            252: Shown := Format(Pg.CueTextNumber.AsInteger(), 0, 9);
            253: Shown := Format(Pg.CueCodeWord.AsInteger(), 0, 9);
            254: Shown := Format(Pg.CueCodeNumber.AsInteger(), 0, 9);
            255: Shown := Format(Pg.CueIntValue.AsInteger(), 0, 9);
            256: Shown := Format(Pg.CueIntZero.AsInteger(), 0, 9);
            257: Shown := Format(Pg.CueDecValue.AsInteger(), 0, 9);
            258: Shown := Format(Pg.CueDecBig.AsInteger(), 0, 9);
            259: Shown := Format(Pg.CueBoolValue.AsInteger(), 0, 9);
            260: Shown := Format(Pg.CueDayValue.AsInteger(), 0, 9);
            261: Shown := Format(Pg.CueBigValue.AsInteger(), 0, 9);
            262: Shown := Format(Pg.CueOptValue.AsInteger(), 0, 9);
            263: Shown := Format(Pg.CueAtValue.AsInteger(), 0, 9);
            264: Shown := Format(Pg.CueStampValue.AsInteger(), 0, 9);
            265: Shown := Format(Pg.CueGuidValue.AsInteger(), 0, 9);
            266: Shown := Format(Pg.CueKindValue.AsInteger(), 0, 9);
            267: Shown := Format(Pg.CueSpanValue.AsInteger(), 0, 9);
            268: Shown := Format(Pg.WideCodeWord.AsInteger(), 0, 9);
            269: Shown := Format(Pg.WideIntValue.AsInteger(), 0, 9);
            270: Pg.CueTextWord.AssertEquals('0');
            271: Pg.CueTextWord.AssertEquals('');
            272: Pg.CueTextNumber.AssertEquals('0');
            273: Pg.CueTextNumber.AssertEquals('');
            274: Pg.CueCodeWord.AssertEquals('0');
            275: Pg.CueCodeWord.AssertEquals('');
            276: Pg.CueCodeNumber.AssertEquals('0');
            277: Pg.CueCodeNumber.AssertEquals('');
            278: Pg.CueIntValue.AssertEquals('0');
            279: Pg.CueIntValue.AssertEquals('');
            280: Pg.CueIntZero.AssertEquals('0');
            281: Pg.CueIntZero.AssertEquals('');
            282: Pg.CueDecValue.AssertEquals('0');
            283: Pg.CueDecValue.AssertEquals('');
            284: Pg.CueDecBig.AssertEquals('0');
            285: Pg.CueDecBig.AssertEquals('');
            286: Pg.CueBoolValue.AssertEquals('0');
            287: Pg.CueBoolValue.AssertEquals('');
            288: Pg.CueDayValue.AssertEquals('0');
            289: Pg.CueDayValue.AssertEquals('');
            290: Pg.CueBigValue.AssertEquals('0');
            291: Pg.CueBigValue.AssertEquals('');
            292: Pg.CueOptValue.AssertEquals('0');
            293: Pg.CueOptValue.AssertEquals('');
            294: Pg.CueAtValue.AssertEquals('0');
            295: Pg.CueAtValue.AssertEquals('');
            296: Pg.CueStampValue.AssertEquals('0');
            297: Pg.CueStampValue.AssertEquals('');
            298: Pg.CueGuidValue.AssertEquals('0');
            299: Pg.CueGuidValue.AssertEquals('');
            300: Pg.CueKindValue.AssertEquals('0');
            301: Pg.CueKindValue.AssertEquals('');
            302: Pg.CueSpanValue.AssertEquals('0');
            303: Pg.CueSpanValue.AssertEquals('');
            304: Pg.WideCodeWord.AssertEquals('0');
            305: Pg.WideCodeWord.AssertEquals('');
            306: Pg.WideIntValue.AssertEquals('0');
            307: Pg.WideIntValue.AssertEquals('');
        end;
    end;

    local procedure ReadDocument(var Pg: TestPage "LT GFI Cue Doc"; Cell: Integer): Text
    var
        Shown: Text;
    begin
        ClearLastError();
        if TryDocument(Pg, Cell, Shown) then
            exit(Shown);
        exit(Failure());
    end;

    [TryFunction]
    local procedure TryCardPartOfCard(var Pg: TestPage "LT GFI Cue Part Host"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            1: Shown := Format(Pg.CuePart.CueTextWord.AsInteger(), 0, 9);
            2: Shown := Format(Pg.CuePart.CueTextNumber.AsInteger(), 0, 9);
            3: Shown := Format(Pg.CuePart.CueCodeWord.AsInteger(), 0, 9);
            4: Shown := Format(Pg.CuePart.CueCodeNumber.AsInteger(), 0, 9);
            5: Shown := Format(Pg.CuePart.CueIntValue.AsInteger(), 0, 9);
            6: Shown := Format(Pg.CuePart.CueIntZero.AsInteger(), 0, 9);
            7: Shown := Format(Pg.CuePart.CueDecValue.AsInteger(), 0, 9);
            8: Shown := Format(Pg.CuePart.CueDecBig.AsInteger(), 0, 9);
            9: Shown := Format(Pg.CuePart.CueBoolValue.AsInteger(), 0, 9);
            10: Shown := Format(Pg.CuePart.CueDayValue.AsInteger(), 0, 9);
            11: Shown := Format(Pg.CuePart.CueBigValue.AsInteger(), 0, 9);
            12: Shown := Format(Pg.CuePart.CueOptValue.AsInteger(), 0, 9);
            13: Shown := Format(Pg.CuePart.CueAtValue.AsInteger(), 0, 9);
            14: Shown := Format(Pg.CuePart.CueStampValue.AsInteger(), 0, 9);
            15: Shown := Format(Pg.CuePart.CueGuidValue.AsInteger(), 0, 9);
            16: Shown := Format(Pg.CuePart.CueKindValue.AsInteger(), 0, 9);
            17: Shown := Format(Pg.CuePart.CueSpanValue.AsInteger(), 0, 9);
            18: Shown := Format(Pg.CuePart.WideCodeWord.AsInteger(), 0, 9);
            19: Shown := Format(Pg.CuePart.WideIntValue.AsInteger(), 0, 9);
            20: Shown := Format(Pg.CuePart.CueTextWord.AsDecimal(), 0, 9);
            21: Shown := Format(Pg.CuePart.CueTextNumber.AsDecimal(), 0, 9);
            22: Shown := Format(Pg.CuePart.CueCodeWord.AsDecimal(), 0, 9);
            23: Shown := Format(Pg.CuePart.CueCodeNumber.AsDecimal(), 0, 9);
            24: Shown := Format(Pg.CuePart.CueIntValue.AsDecimal(), 0, 9);
            25: Shown := Format(Pg.CuePart.CueIntZero.AsDecimal(), 0, 9);
            26: Shown := Format(Pg.CuePart.CueDecValue.AsDecimal(), 0, 9);
            27: Shown := Format(Pg.CuePart.CueDecBig.AsDecimal(), 0, 9);
            28: Shown := Format(Pg.CuePart.CueBoolValue.AsDecimal(), 0, 9);
            29: Shown := Format(Pg.CuePart.CueDayValue.AsDecimal(), 0, 9);
            30: Shown := Format(Pg.CuePart.CueBigValue.AsDecimal(), 0, 9);
            31: Shown := Format(Pg.CuePart.CueOptValue.AsDecimal(), 0, 9);
            32: Shown := Format(Pg.CuePart.CueAtValue.AsDecimal(), 0, 9);
            33: Shown := Format(Pg.CuePart.CueStampValue.AsDecimal(), 0, 9);
            34: Shown := Format(Pg.CuePart.CueGuidValue.AsDecimal(), 0, 9);
            35: Shown := Format(Pg.CuePart.CueKindValue.AsDecimal(), 0, 9);
            36: Shown := Format(Pg.CuePart.CueSpanValue.AsDecimal(), 0, 9);
            37: Shown := Format(Pg.CuePart.WideCodeWord.AsDecimal(), 0, 9);
            38: Shown := Format(Pg.CuePart.WideIntValue.AsDecimal(), 0, 9);
            39: Shown := Format(Pg.CuePart.CueTextWord.AsBoolean(), 0, 9);
            40: Shown := Format(Pg.CuePart.CueTextNumber.AsBoolean(), 0, 9);
            41: Shown := Format(Pg.CuePart.CueCodeWord.AsBoolean(), 0, 9);
            42: Shown := Format(Pg.CuePart.CueCodeNumber.AsBoolean(), 0, 9);
            43: Shown := Format(Pg.CuePart.CueIntValue.AsBoolean(), 0, 9);
            44: Shown := Format(Pg.CuePart.CueIntZero.AsBoolean(), 0, 9);
            45: Shown := Format(Pg.CuePart.CueDecValue.AsBoolean(), 0, 9);
            46: Shown := Format(Pg.CuePart.CueDecBig.AsBoolean(), 0, 9);
            47: Shown := Format(Pg.CuePart.CueBoolValue.AsBoolean(), 0, 9);
            48: Shown := Format(Pg.CuePart.CueDayValue.AsBoolean(), 0, 9);
            49: Shown := Format(Pg.CuePart.CueBigValue.AsBoolean(), 0, 9);
            50: Shown := Format(Pg.CuePart.CueOptValue.AsBoolean(), 0, 9);
            51: Shown := Format(Pg.CuePart.CueAtValue.AsBoolean(), 0, 9);
            52: Shown := Format(Pg.CuePart.CueStampValue.AsBoolean(), 0, 9);
            53: Shown := Format(Pg.CuePart.CueGuidValue.AsBoolean(), 0, 9);
            54: Shown := Format(Pg.CuePart.CueKindValue.AsBoolean(), 0, 9);
            55: Shown := Format(Pg.CuePart.CueSpanValue.AsBoolean(), 0, 9);
            56: Shown := Format(Pg.CuePart.WideCodeWord.AsBoolean(), 0, 9);
            57: Shown := Format(Pg.CuePart.WideIntValue.AsBoolean(), 0, 9);
            58: Shown := Format(Pg.CuePart.CueTextWord.AsDate(), 0, 9);
            59: Shown := Format(Pg.CuePart.CueTextNumber.AsDate(), 0, 9);
            60: Shown := Format(Pg.CuePart.CueCodeWord.AsDate(), 0, 9);
            61: Shown := Format(Pg.CuePart.CueCodeNumber.AsDate(), 0, 9);
            62: Shown := Format(Pg.CuePart.CueBoolValue.AsDate(), 0, 9);
            63: Shown := Format(Pg.CuePart.CueDayValue.AsDate(), 0, 9);
            64: Shown := Format(Pg.CuePart.CueBigValue.AsDate(), 0, 9);
            65: Shown := Format(Pg.CuePart.CueAtValue.AsDate(), 0, 9);
            66: Shown := Format(Pg.CuePart.CueStampValue.AsDate(), 0, 9);
            67: Shown := Format(Pg.CuePart.CueGuidValue.AsDate(), 0, 9);
            68: Shown := Format(Pg.CuePart.CueSpanValue.AsDate(), 0, 9);
            69: Shown := Format(Pg.CuePart.WideCodeWord.AsDate(), 0, 9);
            70: Shown := Format(Pg.CuePart.CueIntValue.AsDate(), 0, 9);
            71: Shown := Format(Pg.CuePart.CueIntZero.AsDate(), 0, 9);
            72: Shown := Format(Pg.CuePart.CueDecValue.AsDate(), 0, 9);
            73: Shown := Format(Pg.CuePart.CueDecBig.AsDate(), 0, 9);
            74: Shown := Format(Pg.CuePart.CueOptValue.AsDate(), 0, 9);
            75: Shown := Format(Pg.CuePart.CueKindValue.AsDate(), 0, 9);
            76: Shown := Format(Pg.CuePart.WideIntValue.AsDate(), 0, 9);
            77: Pg.CuePart.CueTextWord.AssertEquals('0');
            78: Pg.CuePart.CueTextNumber.AssertEquals('0');
            79: Pg.CuePart.CueCodeWord.AssertEquals('0');
            80: Pg.CuePart.CueCodeNumber.AssertEquals('0');
            81: Pg.CuePart.CueBoolValue.AssertEquals('0');
            82: Pg.CuePart.CueDayValue.AssertEquals('0');
            83: Pg.CuePart.CueBigValue.AssertEquals('0');
            84: Pg.CuePart.CueAtValue.AssertEquals('0');
            85: Pg.CuePart.CueStampValue.AssertEquals('0');
            86: Pg.CuePart.CueGuidValue.AssertEquals('0');
            87: Pg.CuePart.CueSpanValue.AssertEquals('0');
            88: Pg.CuePart.WideCodeWord.AssertEquals('0');
            89: Pg.CuePart.CueTextWord.AssertEquals('Alpha');
            90: Pg.CuePart.CueTextNumber.AssertEquals('42');
            91: Pg.CuePart.CueCodeWord.AssertEquals('R1');
            92: Pg.CuePart.CueCodeNumber.AssertEquals('7');
            93: Pg.CuePart.CueIntValue.AssertEquals(5);
            94: Pg.CuePart.CueIntZero.AssertEquals(0);
            95: Pg.CuePart.CueDecValue.AssertEquals(1.5);
            96: Pg.CuePart.CueDecBig.AssertEquals(1234.5);
            97: Pg.CuePart.CueOptValue.AssertEquals(1);
            98: Pg.CuePart.CueKindValue.AssertEquals(Enum::"LT GFI Cue Kind"::Beta);
            99: Pg.CuePart.CueKindValue.AssertEquals(1);
            100: Pg.CuePart.WideCodeWord.AssertEquals('R1');
            101: Pg.CuePart.WideIntValue.AssertEquals(5);
            102: Pg.CuePart.CueTextWord.AssertEquals('');
            103: Pg.CuePart.CueTextWord.AssertEquals(0);
            104: Pg.CuePart.CueTextNumber.AssertEquals(42);
            105: Pg.CuePart.CueCodeWord.AssertEquals(0);
            106: Pg.CuePart.CueCodeNumber.AssertEquals(7);
            107: Pg.CuePart.CueIntValue.AssertEquals('5');
            108: Pg.CuePart.CueIntValue.AssertEquals(6);
            109: Pg.CuePart.CueIntValue.AssertEquals(5.0);
            110: Pg.CuePart.CueIntValue.AssertEquals('6');
            111: Pg.CuePart.CueIntZero.AssertEquals('0');
            112: Pg.CuePart.CueIntZero.AssertEquals('');
            113: Pg.CuePart.CueDecValue.AssertEquals('1.50');
            114: Pg.CuePart.CueDecValue.AssertEquals('1.5');
            115: Pg.CuePart.CueDecValue.AssertEquals(2);
            116: Pg.CuePart.CueDecValue.AssertEquals(1);
            117: Pg.CuePart.CueDecBig.AssertEquals('1,234.50');
            118: Pg.CuePart.CueDecBig.AssertEquals('1234.5');
            119: Pg.CuePart.CueBoolValue.AssertEquals('Yes');
            120: Pg.CuePart.CueDayValue.AssertEquals('03/03/26');
            121: Pg.CuePart.CueBigValue.AssertEquals('77');
            122: Pg.CuePart.CueOptValue.AssertEquals('1');
            123: Pg.CuePart.CueOptValue.AssertEquals('Beta');
            124: Pg.CuePart.CueOptValue.AssertEquals(2);
            125: Pg.CuePart.CueAtValue.AssertEquals('10:30:00 AM');
            126: Pg.CuePart.CueStampValue.AssertEquals('03/03/26 10:30 AM');
            127: Pg.CuePart.CueGuidValue.AssertEquals('{0F2E7C52-6E0B-4F51-9C3A-1B2C3D4E5F60}');
            128: Pg.CuePart.CueKindValue.AssertEquals('1');
            129: Pg.CuePart.CueKindValue.AssertEquals('Beta');
            130: Pg.CuePart.CueKindValue.AssertEquals(2);
            131: Pg.CuePart.CueSpanValue.AssertEquals('1 minute 30 seconds');
            132: Pg.CuePart.WideCodeWord.AssertEquals(0);
            133: Pg.CuePart.WideIntValue.AssertEquals('5');
            134: Pg.CuePart.WideIntValue.AssertEquals(6);
            135: Shown := Format(Pg.CuePart.CueIntValue.AsInteger(), 0, 9);
            136: Shown := Format(Pg.CuePart.CueIntValue.AsDecimal(), 0, 9);
            137: Shown := Format(Pg.CuePart.CueIntValue.AsBoolean(), 0, 9);
            138: Shown := Format(Pg.CuePart.CueIntZero.AsInteger(), 0, 9);
            139: Shown := Format(Pg.CuePart.CueIntZero.AsDecimal(), 0, 9);
            140: Shown := Format(Pg.CuePart.CueIntZero.AsBoolean(), 0, 9);
            141: Shown := Format(Pg.CuePart.WideIntValue.AsInteger(), 0, 9);
            142: Shown := Format(Pg.CuePart.WideIntValue.AsDecimal(), 0, 9);
            143: Shown := Format(Pg.CuePart.WideIntValue.AsBoolean(), 0, 9);
            144: Shown := Format(Pg.CuePart.CueIntValue.AsDate(), 0, 9);
            145: Shown := Format(Pg.CuePart.CueIntZero.AsDate(), 0, 9);
            146: Shown := Format(Pg.CuePart.WideIntValue.AsDate(), 0, 9);
            147: Pg.CuePart.CueIntValue.AssertEquals(1000);
            148: Pg.CuePart.CueIntValue.AssertEquals('1000');
            149: Pg.CuePart.CueIntValue.AssertEquals('999+');
            150: Pg.CuePart.CueIntZero.AssertEquals(-100);
            151: Pg.CuePart.CueIntZero.AssertEquals('-100');
            152: Pg.CuePart.CueIntZero.AssertEquals('999+');
            153: Pg.CuePart.WideIntValue.AssertEquals(1000);
            154: Pg.CuePart.WideIntValue.AssertEquals('1000');
            155: Pg.CuePart.WideIntValue.AssertEquals('999+');
            156: Shown := Pg.CuePart.CueTextWord.Value();
            157: Shown := Pg.CuePart.CueTextNumber.Value();
            158: Shown := Pg.CuePart.CueCodeWord.Value();
            159: Shown := Pg.CuePart.CueCodeNumber.Value();
            160: Shown := Pg.CuePart.CueIntValue.Value();
            161: Shown := Pg.CuePart.CueIntZero.Value();
            162: Shown := Pg.CuePart.CueDecValue.Value();
            163: Shown := Pg.CuePart.CueDecBig.Value();
            164: Shown := Pg.CuePart.CueBoolValue.Value();
            165: Shown := Pg.CuePart.CueDayValue.Value();
            166: Shown := Pg.CuePart.CueBigValue.Value();
            167: Shown := Pg.CuePart.CueOptValue.Value();
            168: Shown := Pg.CuePart.CueAtValue.Value();
            169: Shown := Pg.CuePart.CueStampValue.Value();
            170: Shown := Pg.CuePart.CueGuidValue.Value();
            171: Shown := Pg.CuePart.CueKindValue.Value();
            172: Shown := Pg.CuePart.CueSpanValue.Value();
            173: Shown := Pg.CuePart.WideCodeWord.Value();
            174: Shown := Pg.CuePart.WideIntValue.Value();
            175: Shown := Format(Pg.CuePart.CueTextWord.AsInteger(), 0, 9);
            176: Shown := Format(Pg.CuePart.CueTextNumber.AsInteger(), 0, 9);
            177: Shown := Format(Pg.CuePart.CueCodeWord.AsInteger(), 0, 9);
            178: Shown := Format(Pg.CuePart.CueCodeNumber.AsInteger(), 0, 9);
            179: Shown := Format(Pg.CuePart.CueIntValue.AsInteger(), 0, 9);
            180: Shown := Format(Pg.CuePart.CueIntZero.AsInteger(), 0, 9);
            181: Shown := Format(Pg.CuePart.CueDecValue.AsInteger(), 0, 9);
            182: Shown := Format(Pg.CuePart.CueDecBig.AsInteger(), 0, 9);
            183: Shown := Format(Pg.CuePart.CueBoolValue.AsInteger(), 0, 9);
            184: Shown := Format(Pg.CuePart.CueDayValue.AsInteger(), 0, 9);
            185: Shown := Format(Pg.CuePart.CueBigValue.AsInteger(), 0, 9);
            186: Shown := Format(Pg.CuePart.CueOptValue.AsInteger(), 0, 9);
            187: Shown := Format(Pg.CuePart.CueAtValue.AsInteger(), 0, 9);
            188: Shown := Format(Pg.CuePart.CueStampValue.AsInteger(), 0, 9);
            189: Shown := Format(Pg.CuePart.CueGuidValue.AsInteger(), 0, 9);
            190: Shown := Format(Pg.CuePart.CueKindValue.AsInteger(), 0, 9);
            191: Shown := Format(Pg.CuePart.CueSpanValue.AsInteger(), 0, 9);
            192: Shown := Format(Pg.CuePart.WideCodeWord.AsInteger(), 0, 9);
            193: Shown := Format(Pg.CuePart.WideIntValue.AsInteger(), 0, 9);
            194: Pg.CuePart.CueTextWord.AssertEquals('0');
            195: Pg.CuePart.CueTextWord.AssertEquals('');
            196: Pg.CuePart.CueTextNumber.AssertEquals('0');
            197: Pg.CuePart.CueTextNumber.AssertEquals('');
            198: Pg.CuePart.CueCodeWord.AssertEquals('0');
            199: Pg.CuePart.CueCodeWord.AssertEquals('');
            200: Pg.CuePart.CueCodeNumber.AssertEquals('0');
            201: Pg.CuePart.CueCodeNumber.AssertEquals('');
            202: Pg.CuePart.CueIntValue.AssertEquals('0');
            203: Pg.CuePart.CueIntValue.AssertEquals('');
            204: Pg.CuePart.CueIntZero.AssertEquals('0');
            205: Pg.CuePart.CueIntZero.AssertEquals('');
            206: Pg.CuePart.CueDecValue.AssertEquals('0');
            207: Pg.CuePart.CueDecValue.AssertEquals('');
            208: Pg.CuePart.CueDecBig.AssertEquals('0');
            209: Pg.CuePart.CueDecBig.AssertEquals('');
            210: Pg.CuePart.CueBoolValue.AssertEquals('0');
            211: Pg.CuePart.CueBoolValue.AssertEquals('');
            212: Pg.CuePart.CueDayValue.AssertEquals('0');
            213: Pg.CuePart.CueDayValue.AssertEquals('');
            214: Pg.CuePart.CueBigValue.AssertEquals('0');
            215: Pg.CuePart.CueBigValue.AssertEquals('');
            216: Pg.CuePart.CueOptValue.AssertEquals('0');
            217: Pg.CuePart.CueOptValue.AssertEquals('');
            218: Pg.CuePart.CueAtValue.AssertEquals('0');
            219: Pg.CuePart.CueAtValue.AssertEquals('');
            220: Pg.CuePart.CueStampValue.AssertEquals('0');
            221: Pg.CuePart.CueStampValue.AssertEquals('');
            222: Pg.CuePart.CueGuidValue.AssertEquals('0');
            223: Pg.CuePart.CueGuidValue.AssertEquals('');
            224: Pg.CuePart.CueKindValue.AssertEquals('0');
            225: Pg.CuePart.CueKindValue.AssertEquals('');
            226: Pg.CuePart.CueSpanValue.AssertEquals('0');
            227: Pg.CuePart.CueSpanValue.AssertEquals('');
            228: Pg.CuePart.WideCodeWord.AssertEquals('0');
            229: Pg.CuePart.WideCodeWord.AssertEquals('');
            230: Pg.CuePart.WideIntValue.AssertEquals('0');
            231: Pg.CuePart.WideIntValue.AssertEquals('');
            232: Shown := Pg.CuePart.CueTextWord.Value();
            233: Shown := Pg.CuePart.CueTextNumber.Value();
            234: Shown := Pg.CuePart.CueCodeWord.Value();
            235: Shown := Pg.CuePart.CueCodeNumber.Value();
            236: Shown := Pg.CuePart.CueIntValue.Value();
            237: Shown := Pg.CuePart.CueIntZero.Value();
            238: Shown := Pg.CuePart.CueDecValue.Value();
            239: Shown := Pg.CuePart.CueDecBig.Value();
            240: Shown := Pg.CuePart.CueBoolValue.Value();
            241: Shown := Pg.CuePart.CueDayValue.Value();
            242: Shown := Pg.CuePart.CueBigValue.Value();
            243: Shown := Pg.CuePart.CueOptValue.Value();
            244: Shown := Pg.CuePart.CueAtValue.Value();
            245: Shown := Pg.CuePart.CueStampValue.Value();
            246: Shown := Pg.CuePart.CueGuidValue.Value();
            247: Shown := Pg.CuePart.CueKindValue.Value();
            248: Shown := Pg.CuePart.CueSpanValue.Value();
            249: Shown := Pg.CuePart.WideCodeWord.Value();
            250: Shown := Pg.CuePart.WideIntValue.Value();
            251: Shown := Format(Pg.CuePart.CueTextWord.AsInteger(), 0, 9);
            252: Shown := Format(Pg.CuePart.CueTextNumber.AsInteger(), 0, 9);
            253: Shown := Format(Pg.CuePart.CueCodeWord.AsInteger(), 0, 9);
            254: Shown := Format(Pg.CuePart.CueCodeNumber.AsInteger(), 0, 9);
            255: Shown := Format(Pg.CuePart.CueIntValue.AsInteger(), 0, 9);
            256: Shown := Format(Pg.CuePart.CueIntZero.AsInteger(), 0, 9);
            257: Shown := Format(Pg.CuePart.CueDecValue.AsInteger(), 0, 9);
            258: Shown := Format(Pg.CuePart.CueDecBig.AsInteger(), 0, 9);
            259: Shown := Format(Pg.CuePart.CueBoolValue.AsInteger(), 0, 9);
            260: Shown := Format(Pg.CuePart.CueDayValue.AsInteger(), 0, 9);
            261: Shown := Format(Pg.CuePart.CueBigValue.AsInteger(), 0, 9);
            262: Shown := Format(Pg.CuePart.CueOptValue.AsInteger(), 0, 9);
            263: Shown := Format(Pg.CuePart.CueAtValue.AsInteger(), 0, 9);
            264: Shown := Format(Pg.CuePart.CueStampValue.AsInteger(), 0, 9);
            265: Shown := Format(Pg.CuePart.CueGuidValue.AsInteger(), 0, 9);
            266: Shown := Format(Pg.CuePart.CueKindValue.AsInteger(), 0, 9);
            267: Shown := Format(Pg.CuePart.CueSpanValue.AsInteger(), 0, 9);
            268: Shown := Format(Pg.CuePart.WideCodeWord.AsInteger(), 0, 9);
            269: Shown := Format(Pg.CuePart.WideIntValue.AsInteger(), 0, 9);
            270: Pg.CuePart.CueTextWord.AssertEquals('0');
            271: Pg.CuePart.CueTextWord.AssertEquals('');
            272: Pg.CuePart.CueTextNumber.AssertEquals('0');
            273: Pg.CuePart.CueTextNumber.AssertEquals('');
            274: Pg.CuePart.CueCodeWord.AssertEquals('0');
            275: Pg.CuePart.CueCodeWord.AssertEquals('');
            276: Pg.CuePart.CueCodeNumber.AssertEquals('0');
            277: Pg.CuePart.CueCodeNumber.AssertEquals('');
            278: Pg.CuePart.CueIntValue.AssertEquals('0');
            279: Pg.CuePart.CueIntValue.AssertEquals('');
            280: Pg.CuePart.CueIntZero.AssertEquals('0');
            281: Pg.CuePart.CueIntZero.AssertEquals('');
            282: Pg.CuePart.CueDecValue.AssertEquals('0');
            283: Pg.CuePart.CueDecValue.AssertEquals('');
            284: Pg.CuePart.CueDecBig.AssertEquals('0');
            285: Pg.CuePart.CueDecBig.AssertEquals('');
            286: Pg.CuePart.CueBoolValue.AssertEquals('0');
            287: Pg.CuePart.CueBoolValue.AssertEquals('');
            288: Pg.CuePart.CueDayValue.AssertEquals('0');
            289: Pg.CuePart.CueDayValue.AssertEquals('');
            290: Pg.CuePart.CueBigValue.AssertEquals('0');
            291: Pg.CuePart.CueBigValue.AssertEquals('');
            292: Pg.CuePart.CueOptValue.AssertEquals('0');
            293: Pg.CuePart.CueOptValue.AssertEquals('');
            294: Pg.CuePart.CueAtValue.AssertEquals('0');
            295: Pg.CuePart.CueAtValue.AssertEquals('');
            296: Pg.CuePart.CueStampValue.AssertEquals('0');
            297: Pg.CuePart.CueStampValue.AssertEquals('');
            298: Pg.CuePart.CueGuidValue.AssertEquals('0');
            299: Pg.CuePart.CueGuidValue.AssertEquals('');
            300: Pg.CuePart.CueKindValue.AssertEquals('0');
            301: Pg.CuePart.CueKindValue.AssertEquals('');
            302: Pg.CuePart.CueSpanValue.AssertEquals('0');
            303: Pg.CuePart.CueSpanValue.AssertEquals('');
            304: Pg.CuePart.WideCodeWord.AssertEquals('0');
            305: Pg.CuePart.WideCodeWord.AssertEquals('');
            306: Pg.CuePart.WideIntValue.AssertEquals('0');
            307: Pg.CuePart.WideIntValue.AssertEquals('');
        end;
    end;

    local procedure ReadCardPartOfCard(var Pg: TestPage "LT GFI Cue Part Host"; Cell: Integer): Text
    var
        Shown: Text;
    begin
        ClearLastError();
        if TryCardPartOfCard(Pg, Cell, Shown) then
            exit(Shown);
        exit(Failure());
    end;

    [TryFunction]
    local procedure TryWideCard(var Pg: TestPage "LT CTR Wide Cues"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            1: Shown := Format(Pg.CueTextWord.AsInteger(), 0, 9);
            2: Shown := Format(Pg.CueTextNumber.AsInteger(), 0, 9);
            3: Shown := Format(Pg.CueCodeWord.AsInteger(), 0, 9);
            4: Shown := Format(Pg.CueCodeNumber.AsInteger(), 0, 9);
            5: Shown := Format(Pg.CueIntValue.AsInteger(), 0, 9);
            6: Shown := Format(Pg.CueIntZero.AsInteger(), 0, 9);
            7: Shown := Format(Pg.CueDecValue.AsInteger(), 0, 9);
            8: Shown := Format(Pg.CueDecBig.AsInteger(), 0, 9);
            9: Shown := Format(Pg.CueBoolValue.AsInteger(), 0, 9);
            10: Shown := Format(Pg.CueDayValue.AsInteger(), 0, 9);
            11: Shown := Format(Pg.CueBigValue.AsInteger(), 0, 9);
            12: Shown := Format(Pg.CueOptValue.AsInteger(), 0, 9);
            13: Shown := Format(Pg.CueAtValue.AsInteger(), 0, 9);
            14: Shown := Format(Pg.CueStampValue.AsInteger(), 0, 9);
            15: Shown := Format(Pg.CueGuidValue.AsInteger(), 0, 9);
            16: Shown := Format(Pg.CueKindValue.AsInteger(), 0, 9);
            17: Shown := Format(Pg.CueSpanValue.AsInteger(), 0, 9);
            18: Shown := Format(Pg.CueTextWord.AsDecimal(), 0, 9);
            19: Shown := Format(Pg.CueTextNumber.AsDecimal(), 0, 9);
            20: Shown := Format(Pg.CueCodeWord.AsDecimal(), 0, 9);
            21: Shown := Format(Pg.CueCodeNumber.AsDecimal(), 0, 9);
            22: Shown := Format(Pg.CueIntValue.AsDecimal(), 0, 9);
            23: Shown := Format(Pg.CueIntZero.AsDecimal(), 0, 9);
            24: Shown := Format(Pg.CueDecValue.AsDecimal(), 0, 9);
            25: Shown := Format(Pg.CueDecBig.AsDecimal(), 0, 9);
            26: Shown := Format(Pg.CueBoolValue.AsDecimal(), 0, 9);
            27: Shown := Format(Pg.CueDayValue.AsDecimal(), 0, 9);
            28: Shown := Format(Pg.CueBigValue.AsDecimal(), 0, 9);
            29: Shown := Format(Pg.CueOptValue.AsDecimal(), 0, 9);
            30: Shown := Format(Pg.CueAtValue.AsDecimal(), 0, 9);
            31: Shown := Format(Pg.CueStampValue.AsDecimal(), 0, 9);
            32: Shown := Format(Pg.CueGuidValue.AsDecimal(), 0, 9);
            33: Shown := Format(Pg.CueKindValue.AsDecimal(), 0, 9);
            34: Shown := Format(Pg.CueSpanValue.AsDecimal(), 0, 9);
            35: Shown := Format(Pg.CueTextWord.AsBoolean(), 0, 9);
            36: Shown := Format(Pg.CueTextNumber.AsBoolean(), 0, 9);
            37: Shown := Format(Pg.CueCodeWord.AsBoolean(), 0, 9);
            38: Shown := Format(Pg.CueCodeNumber.AsBoolean(), 0, 9);
            39: Shown := Format(Pg.CueIntValue.AsBoolean(), 0, 9);
            40: Shown := Format(Pg.CueIntZero.AsBoolean(), 0, 9);
            41: Shown := Format(Pg.CueDecValue.AsBoolean(), 0, 9);
            42: Shown := Format(Pg.CueDecBig.AsBoolean(), 0, 9);
            43: Shown := Format(Pg.CueBoolValue.AsBoolean(), 0, 9);
            44: Shown := Format(Pg.CueDayValue.AsBoolean(), 0, 9);
            45: Shown := Format(Pg.CueBigValue.AsBoolean(), 0, 9);
            46: Shown := Format(Pg.CueOptValue.AsBoolean(), 0, 9);
            47: Shown := Format(Pg.CueAtValue.AsBoolean(), 0, 9);
            48: Shown := Format(Pg.CueStampValue.AsBoolean(), 0, 9);
            49: Shown := Format(Pg.CueGuidValue.AsBoolean(), 0, 9);
            50: Shown := Format(Pg.CueKindValue.AsBoolean(), 0, 9);
            51: Shown := Format(Pg.CueSpanValue.AsBoolean(), 0, 9);
            52: Shown := Format(Pg.CueTextWord.AsDate(), 0, 9);
            53: Shown := Format(Pg.CueTextNumber.AsDate(), 0, 9);
            54: Shown := Format(Pg.CueCodeWord.AsDate(), 0, 9);
            55: Shown := Format(Pg.CueCodeNumber.AsDate(), 0, 9);
            56: Shown := Format(Pg.CueBoolValue.AsDate(), 0, 9);
            57: Shown := Format(Pg.CueDayValue.AsDate(), 0, 9);
            58: Shown := Format(Pg.CueBigValue.AsDate(), 0, 9);
            59: Shown := Format(Pg.CueAtValue.AsDate(), 0, 9);
            60: Shown := Format(Pg.CueStampValue.AsDate(), 0, 9);
            61: Shown := Format(Pg.CueGuidValue.AsDate(), 0, 9);
            62: Shown := Format(Pg.CueSpanValue.AsDate(), 0, 9);
            63: Shown := Format(Pg.CueIntValue.AsDate(), 0, 9);
            64: Shown := Format(Pg.CueIntZero.AsDate(), 0, 9);
            65: Shown := Format(Pg.CueDecValue.AsDate(), 0, 9);
            66: Shown := Format(Pg.CueDecBig.AsDate(), 0, 9);
            67: Shown := Format(Pg.CueOptValue.AsDate(), 0, 9);
            68: Shown := Format(Pg.CueKindValue.AsDate(), 0, 9);
            69: Shown := Pg.CueTextWord.Value();
            70: Shown := Pg.CueTextNumber.Value();
            71: Shown := Pg.CueCodeWord.Value();
            72: Shown := Pg.CueCodeNumber.Value();
            73: Shown := Pg.CueIntValue.Value();
            74: Shown := Pg.CueIntZero.Value();
            75: Shown := Pg.CueDecValue.Value();
            76: Shown := Pg.CueDecBig.Value();
            77: Shown := Pg.CueBoolValue.Value();
            78: Shown := Pg.CueDayValue.Value();
            79: Shown := Pg.CueBigValue.Value();
            80: Shown := Pg.CueOptValue.Value();
            81: Shown := Pg.CueAtValue.Value();
            82: Shown := Pg.CueStampValue.Value();
            83: Shown := Pg.CueGuidValue.Value();
            84: Shown := Pg.CueKindValue.Value();
            85: Shown := Pg.CueSpanValue.Value();
            86: Pg.CueTextWord.AssertEquals('0');
            87: Pg.CueTextNumber.AssertEquals('0');
            88: Pg.CueCodeWord.AssertEquals('0');
            89: Pg.CueCodeNumber.AssertEquals('0');
            90: Pg.CueBoolValue.AssertEquals('0');
            91: Pg.CueDayValue.AssertEquals('0');
            92: Pg.CueBigValue.AssertEquals('0');
            93: Pg.CueAtValue.AssertEquals('0');
            94: Pg.CueStampValue.AssertEquals('0');
            95: Pg.CueGuidValue.AssertEquals('0');
            96: Pg.CueSpanValue.AssertEquals('0');
            97: Pg.CueTextWord.AssertEquals('Alpha');
            98: Pg.CueTextNumber.AssertEquals('42');
            99: Pg.CueCodeWord.AssertEquals('R1');
            100: Pg.CueCodeNumber.AssertEquals('7');
            101: Pg.CueIntValue.AssertEquals(5);
            102: Pg.CueIntZero.AssertEquals(0);
            103: Pg.CueDecValue.AssertEquals(1.5);
            104: Pg.CueDecBig.AssertEquals(1234.5);
            105: Pg.CueOptValue.AssertEquals(1);
            106: Pg.CueKindValue.AssertEquals(Enum::"LT GFI Cue Kind"::Beta);
            107: Pg.CueKindValue.AssertEquals(1);
            108: Pg.CueTextWord.AssertEquals('');
            109: Pg.CueTextWord.AssertEquals(0);
            110: Pg.CueTextNumber.AssertEquals(42);
            111: Pg.CueCodeWord.AssertEquals(0);
            112: Pg.CueCodeNumber.AssertEquals(7);
            113: Pg.CueIntValue.AssertEquals('5');
            114: Pg.CueIntValue.AssertEquals(6);
            115: Pg.CueIntValue.AssertEquals(5.0);
            116: Pg.CueIntValue.AssertEquals('6');
            117: Pg.CueIntZero.AssertEquals('0');
            118: Pg.CueIntZero.AssertEquals('');
            119: Pg.CueDecValue.AssertEquals('1.50');
            120: Pg.CueDecValue.AssertEquals('1.5');
            121: Pg.CueDecValue.AssertEquals(2);
            122: Pg.CueDecValue.AssertEquals(1);
            123: Pg.CueDecBig.AssertEquals('1,234.50');
            124: Pg.CueDecBig.AssertEquals('1234.5');
            125: Pg.CueBoolValue.AssertEquals('Yes');
            126: Pg.CueDayValue.AssertEquals('03/03/26');
            127: Pg.CueBigValue.AssertEquals('77');
            128: Pg.CueOptValue.AssertEquals('1');
            129: Pg.CueOptValue.AssertEquals('Beta');
            130: Pg.CueOptValue.AssertEquals(2);
            131: Pg.CueAtValue.AssertEquals('10:30:00 AM');
            132: Pg.CueStampValue.AssertEquals('03/03/26 10:30 AM');
            133: Pg.CueGuidValue.AssertEquals('{0F2E7C52-6E0B-4F51-9C3A-1B2C3D4E5F60}');
            134: Pg.CueKindValue.AssertEquals('1');
            135: Pg.CueKindValue.AssertEquals('Beta');
            136: Pg.CueKindValue.AssertEquals(2);
            137: Pg.CueSpanValue.AssertEquals('1 minute 30 seconds');
            138: Shown := Format(Pg.CueIntValue.AsInteger(), 0, 9);
            139: Shown := Format(Pg.CueIntValue.AsDecimal(), 0, 9);
            140: Shown := Format(Pg.CueIntValue.AsBoolean(), 0, 9);
            141: Shown := Format(Pg.CueIntZero.AsInteger(), 0, 9);
            142: Shown := Format(Pg.CueIntZero.AsDecimal(), 0, 9);
            143: Shown := Format(Pg.CueIntZero.AsBoolean(), 0, 9);
            144: Shown := Format(Pg.CueIntValue.AsDate(), 0, 9);
            145: Shown := Format(Pg.CueIntZero.AsDate(), 0, 9);
            146: Pg.CueIntValue.AssertEquals(1000);
            147: Pg.CueIntValue.AssertEquals('1000');
            148: Pg.CueIntValue.AssertEquals('999+');
            149: Pg.CueIntZero.AssertEquals(-100);
            150: Pg.CueIntZero.AssertEquals('-100');
            151: Pg.CueIntZero.AssertEquals('999+');
            152: Shown := Pg.CueTextWord.Value();
            153: Shown := Pg.CueTextNumber.Value();
            154: Shown := Pg.CueCodeWord.Value();
            155: Shown := Pg.CueCodeNumber.Value();
            156: Shown := Pg.CueIntValue.Value();
            157: Shown := Pg.CueIntZero.Value();
            158: Shown := Pg.CueDecValue.Value();
            159: Shown := Pg.CueDecBig.Value();
            160: Shown := Pg.CueBoolValue.Value();
            161: Shown := Pg.CueDayValue.Value();
            162: Shown := Pg.CueBigValue.Value();
            163: Shown := Pg.CueOptValue.Value();
            164: Shown := Pg.CueAtValue.Value();
            165: Shown := Pg.CueStampValue.Value();
            166: Shown := Pg.CueGuidValue.Value();
            167: Shown := Pg.CueKindValue.Value();
            168: Shown := Pg.CueSpanValue.Value();
            169: Shown := Format(Pg.CueTextWord.AsInteger(), 0, 9);
            170: Shown := Format(Pg.CueTextNumber.AsInteger(), 0, 9);
            171: Shown := Format(Pg.CueCodeWord.AsInteger(), 0, 9);
            172: Shown := Format(Pg.CueCodeNumber.AsInteger(), 0, 9);
            173: Shown := Format(Pg.CueIntValue.AsInteger(), 0, 9);
            174: Shown := Format(Pg.CueIntZero.AsInteger(), 0, 9);
            175: Shown := Format(Pg.CueDecValue.AsInteger(), 0, 9);
            176: Shown := Format(Pg.CueDecBig.AsInteger(), 0, 9);
            177: Shown := Format(Pg.CueBoolValue.AsInteger(), 0, 9);
            178: Shown := Format(Pg.CueDayValue.AsInteger(), 0, 9);
            179: Shown := Format(Pg.CueBigValue.AsInteger(), 0, 9);
            180: Shown := Format(Pg.CueOptValue.AsInteger(), 0, 9);
            181: Shown := Format(Pg.CueAtValue.AsInteger(), 0, 9);
            182: Shown := Format(Pg.CueStampValue.AsInteger(), 0, 9);
            183: Shown := Format(Pg.CueGuidValue.AsInteger(), 0, 9);
            184: Shown := Format(Pg.CueKindValue.AsInteger(), 0, 9);
            185: Shown := Format(Pg.CueSpanValue.AsInteger(), 0, 9);
            186: Pg.CueTextWord.AssertEquals('0');
            187: Pg.CueTextWord.AssertEquals('');
            188: Pg.CueTextNumber.AssertEquals('0');
            189: Pg.CueTextNumber.AssertEquals('');
            190: Pg.CueCodeWord.AssertEquals('0');
            191: Pg.CueCodeWord.AssertEquals('');
            192: Pg.CueCodeNumber.AssertEquals('0');
            193: Pg.CueCodeNumber.AssertEquals('');
            194: Pg.CueIntValue.AssertEquals('0');
            195: Pg.CueIntValue.AssertEquals('');
            196: Pg.CueIntZero.AssertEquals('0');
            197: Pg.CueIntZero.AssertEquals('');
            198: Pg.CueDecValue.AssertEquals('0');
            199: Pg.CueDecValue.AssertEquals('');
            200: Pg.CueDecBig.AssertEquals('0');
            201: Pg.CueDecBig.AssertEquals('');
            202: Pg.CueBoolValue.AssertEquals('0');
            203: Pg.CueBoolValue.AssertEquals('');
            204: Pg.CueDayValue.AssertEquals('0');
            205: Pg.CueDayValue.AssertEquals('');
            206: Pg.CueBigValue.AssertEquals('0');
            207: Pg.CueBigValue.AssertEquals('');
            208: Pg.CueOptValue.AssertEquals('0');
            209: Pg.CueOptValue.AssertEquals('');
            210: Pg.CueAtValue.AssertEquals('0');
            211: Pg.CueAtValue.AssertEquals('');
            212: Pg.CueStampValue.AssertEquals('0');
            213: Pg.CueStampValue.AssertEquals('');
            214: Pg.CueGuidValue.AssertEquals('0');
            215: Pg.CueGuidValue.AssertEquals('');
            216: Pg.CueKindValue.AssertEquals('0');
            217: Pg.CueKindValue.AssertEquals('');
            218: Pg.CueSpanValue.AssertEquals('0');
            219: Pg.CueSpanValue.AssertEquals('');
            220: Shown := Pg.CueTextWord.Value();
            221: Shown := Pg.CueTextNumber.Value();
            222: Shown := Pg.CueCodeWord.Value();
            223: Shown := Pg.CueCodeNumber.Value();
            224: Shown := Pg.CueIntValue.Value();
            225: Shown := Pg.CueIntZero.Value();
            226: Shown := Pg.CueDecValue.Value();
            227: Shown := Pg.CueDecBig.Value();
            228: Shown := Pg.CueBoolValue.Value();
            229: Shown := Pg.CueDayValue.Value();
            230: Shown := Pg.CueBigValue.Value();
            231: Shown := Pg.CueOptValue.Value();
            232: Shown := Pg.CueAtValue.Value();
            233: Shown := Pg.CueStampValue.Value();
            234: Shown := Pg.CueGuidValue.Value();
            235: Shown := Pg.CueKindValue.Value();
            236: Shown := Pg.CueSpanValue.Value();
            237: Shown := Format(Pg.CueTextWord.AsInteger(), 0, 9);
            238: Shown := Format(Pg.CueTextNumber.AsInteger(), 0, 9);
            239: Shown := Format(Pg.CueCodeWord.AsInteger(), 0, 9);
            240: Shown := Format(Pg.CueCodeNumber.AsInteger(), 0, 9);
            241: Shown := Format(Pg.CueIntValue.AsInteger(), 0, 9);
            242: Shown := Format(Pg.CueIntZero.AsInteger(), 0, 9);
            243: Shown := Format(Pg.CueDecValue.AsInteger(), 0, 9);
            244: Shown := Format(Pg.CueDecBig.AsInteger(), 0, 9);
            245: Shown := Format(Pg.CueBoolValue.AsInteger(), 0, 9);
            246: Shown := Format(Pg.CueDayValue.AsInteger(), 0, 9);
            247: Shown := Format(Pg.CueBigValue.AsInteger(), 0, 9);
            248: Shown := Format(Pg.CueOptValue.AsInteger(), 0, 9);
            249: Shown := Format(Pg.CueAtValue.AsInteger(), 0, 9);
            250: Shown := Format(Pg.CueStampValue.AsInteger(), 0, 9);
            251: Shown := Format(Pg.CueGuidValue.AsInteger(), 0, 9);
            252: Shown := Format(Pg.CueKindValue.AsInteger(), 0, 9);
            253: Shown := Format(Pg.CueSpanValue.AsInteger(), 0, 9);
            254: Pg.CueTextWord.AssertEquals('0');
            255: Pg.CueTextWord.AssertEquals('');
            256: Pg.CueTextNumber.AssertEquals('0');
            257: Pg.CueTextNumber.AssertEquals('');
            258: Pg.CueCodeWord.AssertEquals('0');
            259: Pg.CueCodeWord.AssertEquals('');
            260: Pg.CueCodeNumber.AssertEquals('0');
            261: Pg.CueCodeNumber.AssertEquals('');
            262: Pg.CueIntValue.AssertEquals('0');
            263: Pg.CueIntValue.AssertEquals('');
            264: Pg.CueIntZero.AssertEquals('0');
            265: Pg.CueIntZero.AssertEquals('');
            266: Pg.CueDecValue.AssertEquals('0');
            267: Pg.CueDecValue.AssertEquals('');
            268: Pg.CueDecBig.AssertEquals('0');
            269: Pg.CueDecBig.AssertEquals('');
            270: Pg.CueBoolValue.AssertEquals('0');
            271: Pg.CueBoolValue.AssertEquals('');
            272: Pg.CueDayValue.AssertEquals('0');
            273: Pg.CueDayValue.AssertEquals('');
            274: Pg.CueBigValue.AssertEquals('0');
            275: Pg.CueBigValue.AssertEquals('');
            276: Pg.CueOptValue.AssertEquals('0');
            277: Pg.CueOptValue.AssertEquals('');
            278: Pg.CueAtValue.AssertEquals('0');
            279: Pg.CueAtValue.AssertEquals('');
            280: Pg.CueStampValue.AssertEquals('0');
            281: Pg.CueStampValue.AssertEquals('');
            282: Pg.CueGuidValue.AssertEquals('0');
            283: Pg.CueGuidValue.AssertEquals('');
            284: Pg.CueKindValue.AssertEquals('0');
            285: Pg.CueKindValue.AssertEquals('');
            286: Pg.CueSpanValue.AssertEquals('0');
            287: Pg.CueSpanValue.AssertEquals('');
        end;
    end;

    local procedure ReadWideCard(var Pg: TestPage "LT CTR Wide Cues"; Cell: Integer): Text
    var
        Shown: Text;
    begin
        ClearLastError();
        if TryWideCard(Pg, Cell, Shown) then
            exit(Shown);
        exit(Failure());
    end;
}
