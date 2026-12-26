// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/
//   dev-itpro/developer/methods-auto/testfield/testfield-asinteger-method (and AsDecimal, AsBoolean, AsDate, AsTime, AssertEquals)
// Scope: in-scope (Cloud-compatible)
// Fixtures used: the table 97711 and the cue pages of GetFieldByControlId.al
// BC versions: 27.5+
//
// Area: what TestField.AsInteger, AsDecimal, AsBoolean, AsDate, AsTime and AssertEquals answer for a field control in a cuegroup, where
// Value shows `0` for most types and `999+` for a long Integer (GetFieldByControlId.al, CueTypes_ValueByNameAndById): a field of each type
// in a plain cuegroup, a Code and an Integer in a wide one, on a Card, a CardPart, a ListPart, a List, a Document and a CardPart shown by
// a Card, and each type in a wide cuegroup on a Card; a stored row, a row of blank values and no row; on the Card and
// the List also a filter without a match, a filter over no row and a new row.
//
// Left out, because BC then ends the test with an exception no AL code catches (measured on 28.5): AsDateTime of every control, and
// AssertEquals of a value that is no Text on a Boolean, Date, BigInteger, Time, DateTime, Guid or Duration control, or without a row on an
// Integer, Decimal, Option or Enum control (with a row an Integer on a Date,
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

    // AsDecimal of each type with no row, on a Card (97712).
    [Test]
    procedure Card_NoRow_AsDecimal()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('0', ReadCard(Pg, 306), 'TextWord');
        Assert.AreEqual('0', ReadCard(Pg, 307), 'TextNumber');
        Assert.AreEqual('0', ReadCard(Pg, 308), 'CodeWord');
        Assert.AreEqual('0', ReadCard(Pg, 309), 'CodeNumber');
        Assert.AreEqual('0', ReadCard(Pg, 310), 'IntValue');
        Assert.AreEqual('0', ReadCard(Pg, 311), 'IntZero');
        Assert.AreEqual('0', ReadCard(Pg, 312), 'DecValue');
        Assert.AreEqual('0', ReadCard(Pg, 313), 'DecBig');
        Assert.AreEqual('0', ReadCard(Pg, 314), 'BoolValue');
        Assert.AreEqual('0', ReadCard(Pg, 315), 'DayValue');
        Assert.AreEqual('0', ReadCard(Pg, 316), 'BigValue');
        Assert.AreEqual('0', ReadCard(Pg, 317), 'OptValue');
        Assert.AreEqual('0', ReadCard(Pg, 318), 'AtValue');
        Assert.AreEqual('0', ReadCard(Pg, 319), 'StampValue');
        Assert.AreEqual('0', ReadCard(Pg, 320), 'GuidValue');
        Assert.AreEqual('0', ReadCard(Pg, 321), 'KindValue');
        Assert.AreEqual('0', ReadCard(Pg, 322), 'SpanValue');
        Assert.AreEqual('0', ReadCard(Pg, 323), 'WideCodeWord');
        Assert.AreEqual('0', ReadCard(Pg, 324), 'WideIntValue');
        Pg.Close();
    end;

    // AsBoolean of each type with no row, on a Card (97712).
    [Test]
    procedure Card_NoRow_AsBoolean()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 325), 'TextWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 326), 'TextNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 327), 'CodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 328), 'CodeNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 329), 'IntValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 330), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 331), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 332), 'DecBig');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 333), 'BoolValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 334), 'DayValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 335), 'BigValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 336), 'OptValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 337), 'AtValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 338), 'StampValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 339), 'GuidValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 340), 'KindValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 341), 'SpanValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 342), 'WideCodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 343), 'WideIntValue');
        Pg.Close();
    end;

    // AsDate of each type with no row, on a Card (97712).
    [Test]
    procedure Card_NoRow_AsDate()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('', ReadCard(Pg, 344), 'TextWord');
        Assert.AreEqual('', ReadCard(Pg, 345), 'TextNumber');
        Assert.AreEqual('', ReadCard(Pg, 346), 'CodeWord');
        Assert.AreEqual('', ReadCard(Pg, 347), 'CodeNumber');
        Assert.AreEqual('', ReadCard(Pg, 348), 'IntValue');
        Assert.AreEqual('', ReadCard(Pg, 349), 'IntZero');
        Assert.AreEqual('', ReadCard(Pg, 350), 'DecValue');
        Assert.AreEqual('', ReadCard(Pg, 351), 'DecBig');
        Assert.AreEqual('', ReadCard(Pg, 352), 'BoolValue');
        Assert.AreEqual('', ReadCard(Pg, 353), 'DayValue');
        Assert.AreEqual('', ReadCard(Pg, 354), 'BigValue');
        Assert.AreEqual('', ReadCard(Pg, 355), 'OptValue');
        Assert.AreEqual('', ReadCard(Pg, 356), 'AtValue');
        Assert.AreEqual('', ReadCard(Pg, 357), 'StampValue');
        Assert.AreEqual('', ReadCard(Pg, 358), 'GuidValue');
        Assert.AreEqual('', ReadCard(Pg, 359), 'KindValue');
        Assert.AreEqual('', ReadCard(Pg, 360), 'SpanValue');
        Assert.AreEqual('', ReadCard(Pg, 361), 'WideCodeWord');
        Assert.AreEqual('', ReadCard(Pg, 362), 'WideIntValue');
        Pg.Close();
    end;

    // AsTime of each type with no row, on a Card (97712).
    [Test]
    procedure Card_NoRow_AsTime()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('', ReadCard(Pg, 363), 'TextWord');
        Assert.AreEqual('', ReadCard(Pg, 364), 'TextNumber');
        Assert.AreEqual('', ReadCard(Pg, 365), 'CodeWord');
        Assert.AreEqual('', ReadCard(Pg, 366), 'CodeNumber');
        Assert.AreEqual('', ReadCard(Pg, 367), 'IntValue');
        Assert.AreEqual('', ReadCard(Pg, 368), 'IntZero');
        Assert.AreEqual('', ReadCard(Pg, 369), 'DecValue');
        Assert.AreEqual('', ReadCard(Pg, 370), 'DecBig');
        Assert.AreEqual('', ReadCard(Pg, 371), 'BoolValue');
        Assert.AreEqual('', ReadCard(Pg, 372), 'DayValue');
        Assert.AreEqual('', ReadCard(Pg, 373), 'BigValue');
        Assert.AreEqual('', ReadCard(Pg, 374), 'OptValue');
        Assert.AreEqual('', ReadCard(Pg, 375), 'AtValue');
        Assert.AreEqual('', ReadCard(Pg, 376), 'StampValue');
        Assert.AreEqual('', ReadCard(Pg, 377), 'GuidValue');
        Assert.AreEqual('', ReadCard(Pg, 378), 'KindValue');
        Assert.AreEqual('', ReadCard(Pg, 379), 'SpanValue');
        Assert.AreEqual('', ReadCard(Pg, 380), 'WideCodeWord');
        Assert.AreEqual('', ReadCard(Pg, 381), 'WideIntValue');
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
        Assert.AreEqual('equal', ReadCard(Pg, 382), 'TextWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadCard(Pg, 383), 'TextWordBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 384), 'TextNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''', ReadCard(Pg, 385), 'TextNumberBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 386), 'CodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''', ReadCard(Pg, 387), 'CodeWordBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 388), 'CodeNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''', ReadCard(Pg, 389), 'CodeNumberBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 390), 'IntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''', ReadCard(Pg, 391), 'IntValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 392), 'IntZeroZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadCard(Pg, 393), 'IntZeroBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 394), 'DecValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0''', ReadCard(Pg, 395), 'DecValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 396), 'DecBigZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0''', ReadCard(Pg, 397), 'DecBigBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 398), 'BoolValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''', ReadCard(Pg, 399), 'BoolValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 400), 'DayValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''', ReadCard(Pg, 401), 'DayValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 402), 'BigValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''', ReadCard(Pg, 403), 'BigValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 404), 'OptValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''', ReadCard(Pg, 405), 'OptValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 406), 'AtValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''', ReadCard(Pg, 407), 'AtValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 408), 'StampValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''', ReadCard(Pg, 409), 'StampValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 410), 'GuidValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''', ReadCard(Pg, 411), 'GuidValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 412), 'KindValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''', ReadCard(Pg, 413), 'KindValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 414), 'SpanValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''', ReadCard(Pg, 415), 'SpanValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 416), 'WideCodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''', ReadCard(Pg, 417), 'WideCodeWordBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 418), 'WideIntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''', ReadCard(Pg, 419), 'WideIntValueBlank');
        Pg.Close();
    end;

    // AssertEquals of the number 0 on a Text and a Code and of '0.00' on a Decimal with no row, on a Card (97712).
    [Test]
    procedure Card_NoRow_AssertEquals_Number()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('equal', ReadCard(Pg, 420), 'TextWord');
        Assert.AreEqual('equal', ReadCard(Pg, 421), 'CodeWord');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0.00'', Actual = ''0''', ReadCard(Pg, 422), 'DecValueText');
        Pg.Close();
    end;

    // Value of each type with a stored row that a filter of the TestPage excludes, on a Card (97712).
    [Test]
    procedure Card_FilterWithoutMatch_Value()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('0', ReadCard(Pg, 423), 'TextWordValue');
        Assert.AreEqual('0', ReadCard(Pg, 424), 'TextNumberValue');
        Assert.AreEqual('0', ReadCard(Pg, 425), 'CodeWordValue');
        Assert.AreEqual('0', ReadCard(Pg, 426), 'CodeNumberValue');
        Assert.AreEqual('', ReadCard(Pg, 427), 'IntValueValue');
        Assert.AreEqual('', ReadCard(Pg, 428), 'IntZeroValue');
        Assert.AreEqual('', ReadCard(Pg, 429), 'DecValueValue');
        Assert.AreEqual('', ReadCard(Pg, 430), 'DecBigValue');
        Assert.AreEqual('0', ReadCard(Pg, 431), 'BoolValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 432), 'DayValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 433), 'BigValueValue');
        Assert.AreEqual('', ReadCard(Pg, 434), 'OptValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 435), 'AtValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 436), 'StampValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 437), 'GuidValueValue');
        Assert.AreEqual('', ReadCard(Pg, 438), 'KindValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 439), 'SpanValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 440), 'WideCodeWordValue');
        Assert.AreEqual('', ReadCard(Pg, 441), 'WideIntValueValue');
        Pg.Close();
    end;

    // AsInteger of each type with a stored row that a filter of the TestPage excludes, on a Card (97712).
    [Test]
    procedure Card_FilterWithoutMatch_AsInteger()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('0', ReadCard(Pg, 442), 'TextWord');
        Assert.AreEqual('0', ReadCard(Pg, 443), 'TextNumber');
        Assert.AreEqual('0', ReadCard(Pg, 444), 'CodeWord');
        Assert.AreEqual('0', ReadCard(Pg, 445), 'CodeNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavInteger.', ReadCard(Pg, 446), 'IntValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavInteger.', ReadCard(Pg, 447), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavInteger.', ReadCard(Pg, 448), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavInteger.', ReadCard(Pg, 449), 'DecBig');
        Assert.AreEqual('0', ReadCard(Pg, 450), 'BoolValue');
        Assert.AreEqual('0', ReadCard(Pg, 451), 'DayValue');
        Assert.AreEqual('0', ReadCard(Pg, 452), 'BigValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavInteger.', ReadCard(Pg, 453), 'OptValue');
        Assert.AreEqual('0', ReadCard(Pg, 454), 'AtValue');
        Assert.AreEqual('0', ReadCard(Pg, 455), 'StampValue');
        Assert.AreEqual('0', ReadCard(Pg, 456), 'GuidValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavInteger.', ReadCard(Pg, 457), 'KindValue');
        Assert.AreEqual('0', ReadCard(Pg, 458), 'SpanValue');
        Assert.AreEqual('0', ReadCard(Pg, 459), 'WideCodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavInteger.', ReadCard(Pg, 460), 'WideIntValue');
        Pg.Close();
    end;

    // AsDecimal of each type with a stored row that a filter of the TestPage excludes, on a Card (97712).
    [Test]
    procedure Card_FilterWithoutMatch_AsDecimal()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('0', ReadCard(Pg, 461), 'TextWord');
        Assert.AreEqual('0', ReadCard(Pg, 462), 'TextNumber');
        Assert.AreEqual('0', ReadCard(Pg, 463), 'CodeWord');
        Assert.AreEqual('0', ReadCard(Pg, 464), 'CodeNumber');
        Assert.AreEqual('error AL:Format: The input string '''' was not in a correct format.', ReadCard(Pg, 465), 'IntValue');
        Assert.AreEqual('error AL:Format: The input string '''' was not in a correct format.', ReadCard(Pg, 466), 'IntZero');
        Assert.AreEqual('error AL:Format: The input string '''' was not in a correct format.', ReadCard(Pg, 467), 'DecValue');
        Assert.AreEqual('error AL:Format: The input string '''' was not in a correct format.', ReadCard(Pg, 468), 'DecBig');
        Assert.AreEqual('0', ReadCard(Pg, 469), 'BoolValue');
        Assert.AreEqual('0', ReadCard(Pg, 470), 'DayValue');
        Assert.AreEqual('0', ReadCard(Pg, 471), 'BigValue');
        Assert.AreEqual('error AL:Format: The input string '''' was not in a correct format.', ReadCard(Pg, 472), 'OptValue');
        Assert.AreEqual('0', ReadCard(Pg, 473), 'AtValue');
        Assert.AreEqual('0', ReadCard(Pg, 474), 'StampValue');
        Assert.AreEqual('0', ReadCard(Pg, 475), 'GuidValue');
        Assert.AreEqual('error AL:Format: The input string '''' was not in a correct format.', ReadCard(Pg, 476), 'KindValue');
        Assert.AreEqual('0', ReadCard(Pg, 477), 'SpanValue');
        Assert.AreEqual('0', ReadCard(Pg, 478), 'WideCodeWord');
        Assert.AreEqual('error AL:Format: The input string '''' was not in a correct format.', ReadCard(Pg, 479), 'WideIntValue');
        Pg.Close();
    end;

    // AsBoolean of each type with a stored row that a filter of the TestPage excludes, on a Card (97712).
    [Test]
    procedure Card_FilterWithoutMatch_AsBoolean()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 480), 'TextWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 481), 'TextNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 482), 'CodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 483), 'CodeNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.', ReadCard(Pg, 484), 'IntValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.', ReadCard(Pg, 485), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.', ReadCard(Pg, 486), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.', ReadCard(Pg, 487), 'DecBig');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 488), 'BoolValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 489), 'DayValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 490), 'BigValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.', ReadCard(Pg, 491), 'OptValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 492), 'AtValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 493), 'StampValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 494), 'GuidValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.', ReadCard(Pg, 495), 'KindValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 496), 'SpanValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 497), 'WideCodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.', ReadCard(Pg, 498), 'WideIntValue');
        Pg.Close();
    end;

    // AsDate of each type with a stored row that a filter of the TestPage excludes, on a Card (97712).
    [Test]
    procedure Card_FilterWithoutMatch_AsDate()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('', ReadCard(Pg, 499), 'TextWord');
        Assert.AreEqual('', ReadCard(Pg, 500), 'TextNumber');
        Assert.AreEqual('', ReadCard(Pg, 501), 'CodeWord');
        Assert.AreEqual('', ReadCard(Pg, 502), 'CodeNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavDate.', ReadCard(Pg, 503), 'IntValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavDate.', ReadCard(Pg, 504), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavDate.', ReadCard(Pg, 505), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavDate.', ReadCard(Pg, 506), 'DecBig');
        Assert.AreEqual('', ReadCard(Pg, 507), 'BoolValue');
        Assert.AreEqual('', ReadCard(Pg, 508), 'DayValue');
        Assert.AreEqual('', ReadCard(Pg, 509), 'BigValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavDate.', ReadCard(Pg, 510), 'OptValue');
        Assert.AreEqual('', ReadCard(Pg, 511), 'AtValue');
        Assert.AreEqual('', ReadCard(Pg, 512), 'StampValue');
        Assert.AreEqual('', ReadCard(Pg, 513), 'GuidValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavDate.', ReadCard(Pg, 514), 'KindValue');
        Assert.AreEqual('', ReadCard(Pg, 515), 'SpanValue');
        Assert.AreEqual('', ReadCard(Pg, 516), 'WideCodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavDate.', ReadCard(Pg, 517), 'WideIntValue');
        Pg.Close();
    end;

    // AsTime of each type with a stored row that a filter of the TestPage excludes, on a Card (97712).
    [Test]
    procedure Card_FilterWithoutMatch_AsTime()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('', ReadCard(Pg, 518), 'TextWord');
        Assert.AreEqual('', ReadCard(Pg, 519), 'TextNumber');
        Assert.AreEqual('', ReadCard(Pg, 520), 'CodeWord');
        Assert.AreEqual('', ReadCard(Pg, 521), 'CodeNumber');
        Assert.AreEqual('error AL:Format: The input string '''' was not in a correct format.', ReadCard(Pg, 522), 'IntValue');
        Assert.AreEqual('error AL:Format: The input string '''' was not in a correct format.', ReadCard(Pg, 523), 'IntZero');
        Assert.AreEqual('error AL:Format: The input string '''' was not in a correct format.', ReadCard(Pg, 524), 'DecValue');
        Assert.AreEqual('error AL:Format: The input string '''' was not in a correct format.', ReadCard(Pg, 525), 'DecBig');
        Assert.AreEqual('', ReadCard(Pg, 526), 'BoolValue');
        Assert.AreEqual('', ReadCard(Pg, 527), 'DayValue');
        Assert.AreEqual('', ReadCard(Pg, 528), 'BigValue');
        Assert.AreEqual('error AL:Format: The input string '''' was not in a correct format.', ReadCard(Pg, 529), 'OptValue');
        Assert.AreEqual('', ReadCard(Pg, 530), 'AtValue');
        Assert.AreEqual('', ReadCard(Pg, 531), 'StampValue');
        Assert.AreEqual('', ReadCard(Pg, 532), 'GuidValue');
        Assert.AreEqual('error AL:Format: The input string '''' was not in a correct format.', ReadCard(Pg, 533), 'KindValue');
        Assert.AreEqual('', ReadCard(Pg, 534), 'SpanValue');
        Assert.AreEqual('', ReadCard(Pg, 535), 'WideCodeWord');
        Assert.AreEqual('error AL:Format: The input string '''' was not in a correct format.', ReadCard(Pg, 536), 'WideIntValue');
        Pg.Close();
    end;

    // AssertEquals of '0' and of an empty text with a stored row that a filter of the TestPage excludes, on a Card (97712).
    [Test]
    procedure Card_FilterWithoutMatch_AssertEquals()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('equal', ReadCard(Pg, 537), 'TextWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadCard(Pg, 538), 'TextWordBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 539), 'TextNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''', ReadCard(Pg, 540), 'TextNumberBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 541), 'CodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''', ReadCard(Pg, 542), 'CodeWordBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 543), 'CodeNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''', ReadCard(Pg, 544), 'CodeNumberBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''0'', Actual = ''''', ReadCard(Pg, 545), 'IntValueZero');
        Assert.AreEqual('equal', ReadCard(Pg, 546), 'IntValueBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''0'', Actual = ''''', ReadCard(Pg, 547), 'IntZeroZero');
        Assert.AreEqual('equal', ReadCard(Pg, 548), 'IntZeroBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0'', Actual = ''''', ReadCard(Pg, 549), 'DecValueZero');
        Assert.AreEqual('equal', ReadCard(Pg, 550), 'DecValueBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''0'', Actual = ''''', ReadCard(Pg, 551), 'DecBigZero');
        Assert.AreEqual('equal', ReadCard(Pg, 552), 'DecBigBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 553), 'BoolValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''', ReadCard(Pg, 554), 'BoolValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 555), 'DayValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''', ReadCard(Pg, 556), 'DayValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 557), 'BigValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''', ReadCard(Pg, 558), 'BigValueBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''0'', Actual = ''''', ReadCard(Pg, 559), 'OptValueZero');
        Assert.AreEqual('equal', ReadCard(Pg, 560), 'OptValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 561), 'AtValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''', ReadCard(Pg, 562), 'AtValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 563), 'StampValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''', ReadCard(Pg, 564), 'StampValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 565), 'GuidValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''', ReadCard(Pg, 566), 'GuidValueBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''0'', Actual = ''''', ReadCard(Pg, 567), 'KindValueZero');
        Assert.AreEqual('equal', ReadCard(Pg, 568), 'KindValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 569), 'SpanValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''', ReadCard(Pg, 570), 'SpanValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 571), 'WideCodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''', ReadCard(Pg, 572), 'WideCodeWordBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''0'', Actual = ''''', ReadCard(Pg, 573), 'WideIntValueZero');
        Assert.AreEqual('equal', ReadCard(Pg, 574), 'WideIntValueBlank');
        Pg.Close();
    end;

    // AssertEquals of the number 0 on a Text and a Code and of '0.00' on a Decimal with a stored row that a filter of the TestPage excludes, on a Card (97712).
    [Test]
    procedure Card_FilterWithoutMatch_AssertEquals_Number()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('equal', ReadCard(Pg, 575), 'TextWord');
        Assert.AreEqual('equal', ReadCard(Pg, 576), 'CodeWord');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0.00'', Actual = ''''', ReadCard(Pg, 577), 'DecValueText');
        Pg.Close();
    end;

    // Value of each type with no row and then a filter of the TestPage, on a Card (97712).
    [Test]
    procedure Card_FilterOnNoRow_Value()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('0', ReadCard(Pg, 578), 'TextWordValue');
        Assert.AreEqual('0', ReadCard(Pg, 579), 'TextNumberValue');
        Assert.AreEqual('0', ReadCard(Pg, 580), 'CodeWordValue');
        Assert.AreEqual('0', ReadCard(Pg, 581), 'CodeNumberValue');
        Assert.AreEqual('0', ReadCard(Pg, 582), 'IntValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 583), 'IntZeroValue');
        Assert.AreEqual('0', ReadCard(Pg, 584), 'DecValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 585), 'DecBigValue');
        Assert.AreEqual('0', ReadCard(Pg, 586), 'BoolValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 587), 'DayValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 588), 'BigValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 589), 'OptValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 590), 'AtValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 591), 'StampValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 592), 'GuidValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 593), 'KindValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 594), 'SpanValueValue');
        Assert.AreEqual('0', ReadCard(Pg, 595), 'WideCodeWordValue');
        Assert.AreEqual('0', ReadCard(Pg, 596), 'WideIntValueValue');
        Pg.Close();
    end;

    // AsInteger of each type with no row and then a filter of the TestPage, on a Card (97712).
    [Test]
    procedure Card_FilterOnNoRow_AsInteger()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('0', ReadCard(Pg, 597), 'TextWord');
        Assert.AreEqual('0', ReadCard(Pg, 598), 'TextNumber');
        Assert.AreEqual('0', ReadCard(Pg, 599), 'CodeWord');
        Assert.AreEqual('0', ReadCard(Pg, 600), 'CodeNumber');
        Assert.AreEqual('0', ReadCard(Pg, 601), 'IntValue');
        Assert.AreEqual('0', ReadCard(Pg, 602), 'IntZero');
        Assert.AreEqual('0', ReadCard(Pg, 603), 'DecValue');
        Assert.AreEqual('0', ReadCard(Pg, 604), 'DecBig');
        Assert.AreEqual('0', ReadCard(Pg, 605), 'BoolValue');
        Assert.AreEqual('0', ReadCard(Pg, 606), 'DayValue');
        Assert.AreEqual('0', ReadCard(Pg, 607), 'BigValue');
        Assert.AreEqual('0', ReadCard(Pg, 608), 'OptValue');
        Assert.AreEqual('0', ReadCard(Pg, 609), 'AtValue');
        Assert.AreEqual('0', ReadCard(Pg, 610), 'StampValue');
        Assert.AreEqual('0', ReadCard(Pg, 611), 'GuidValue');
        Assert.AreEqual('0', ReadCard(Pg, 612), 'KindValue');
        Assert.AreEqual('0', ReadCard(Pg, 613), 'SpanValue');
        Assert.AreEqual('0', ReadCard(Pg, 614), 'WideCodeWord');
        Assert.AreEqual('0', ReadCard(Pg, 615), 'WideIntValue');
        Pg.Close();
    end;

    // AsDecimal of each type with no row and then a filter of the TestPage, on a Card (97712).
    [Test]
    procedure Card_FilterOnNoRow_AsDecimal()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('0', ReadCard(Pg, 616), 'TextWord');
        Assert.AreEqual('0', ReadCard(Pg, 617), 'TextNumber');
        Assert.AreEqual('0', ReadCard(Pg, 618), 'CodeWord');
        Assert.AreEqual('0', ReadCard(Pg, 619), 'CodeNumber');
        Assert.AreEqual('0', ReadCard(Pg, 620), 'IntValue');
        Assert.AreEqual('0', ReadCard(Pg, 621), 'IntZero');
        Assert.AreEqual('0', ReadCard(Pg, 622), 'DecValue');
        Assert.AreEqual('0', ReadCard(Pg, 623), 'DecBig');
        Assert.AreEqual('0', ReadCard(Pg, 624), 'BoolValue');
        Assert.AreEqual('0', ReadCard(Pg, 625), 'DayValue');
        Assert.AreEqual('0', ReadCard(Pg, 626), 'BigValue');
        Assert.AreEqual('0', ReadCard(Pg, 627), 'OptValue');
        Assert.AreEqual('0', ReadCard(Pg, 628), 'AtValue');
        Assert.AreEqual('0', ReadCard(Pg, 629), 'StampValue');
        Assert.AreEqual('0', ReadCard(Pg, 630), 'GuidValue');
        Assert.AreEqual('0', ReadCard(Pg, 631), 'KindValue');
        Assert.AreEqual('0', ReadCard(Pg, 632), 'SpanValue');
        Assert.AreEqual('0', ReadCard(Pg, 633), 'WideCodeWord');
        Assert.AreEqual('0', ReadCard(Pg, 634), 'WideIntValue');
        Pg.Close();
    end;

    // AsBoolean of each type with no row and then a filter of the TestPage, on a Card (97712).
    [Test]
    procedure Card_FilterOnNoRow_AsBoolean()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 635), 'TextWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 636), 'TextNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 637), 'CodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 638), 'CodeNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 639), 'IntValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 640), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 641), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 642), 'DecBig');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 643), 'BoolValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 644), 'DayValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 645), 'BigValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 646), 'OptValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 647), 'AtValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 648), 'StampValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 649), 'GuidValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 650), 'KindValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 651), 'SpanValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 652), 'WideCodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 653), 'WideIntValue');
        Pg.Close();
    end;

    // AsDate of each type with no row and then a filter of the TestPage, on a Card (97712).
    [Test]
    procedure Card_FilterOnNoRow_AsDate()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('', ReadCard(Pg, 654), 'TextWord');
        Assert.AreEqual('', ReadCard(Pg, 655), 'TextNumber');
        Assert.AreEqual('', ReadCard(Pg, 656), 'CodeWord');
        Assert.AreEqual('', ReadCard(Pg, 657), 'CodeNumber');
        Assert.AreEqual('', ReadCard(Pg, 658), 'IntValue');
        Assert.AreEqual('', ReadCard(Pg, 659), 'IntZero');
        Assert.AreEqual('', ReadCard(Pg, 660), 'DecValue');
        Assert.AreEqual('', ReadCard(Pg, 661), 'DecBig');
        Assert.AreEqual('', ReadCard(Pg, 662), 'BoolValue');
        Assert.AreEqual('', ReadCard(Pg, 663), 'DayValue');
        Assert.AreEqual('', ReadCard(Pg, 664), 'BigValue');
        Assert.AreEqual('', ReadCard(Pg, 665), 'OptValue');
        Assert.AreEqual('', ReadCard(Pg, 666), 'AtValue');
        Assert.AreEqual('', ReadCard(Pg, 667), 'StampValue');
        Assert.AreEqual('', ReadCard(Pg, 668), 'GuidValue');
        Assert.AreEqual('', ReadCard(Pg, 669), 'KindValue');
        Assert.AreEqual('', ReadCard(Pg, 670), 'SpanValue');
        Assert.AreEqual('', ReadCard(Pg, 671), 'WideCodeWord');
        Assert.AreEqual('', ReadCard(Pg, 672), 'WideIntValue');
        Pg.Close();
    end;

    // AsTime of each type with no row and then a filter of the TestPage, on a Card (97712).
    [Test]
    procedure Card_FilterOnNoRow_AsTime()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('', ReadCard(Pg, 673), 'TextWord');
        Assert.AreEqual('', ReadCard(Pg, 674), 'TextNumber');
        Assert.AreEqual('', ReadCard(Pg, 675), 'CodeWord');
        Assert.AreEqual('', ReadCard(Pg, 676), 'CodeNumber');
        Assert.AreEqual('', ReadCard(Pg, 677), 'IntValue');
        Assert.AreEqual('', ReadCard(Pg, 678), 'IntZero');
        Assert.AreEqual('', ReadCard(Pg, 679), 'DecValue');
        Assert.AreEqual('', ReadCard(Pg, 680), 'DecBig');
        Assert.AreEqual('', ReadCard(Pg, 681), 'BoolValue');
        Assert.AreEqual('', ReadCard(Pg, 682), 'DayValue');
        Assert.AreEqual('', ReadCard(Pg, 683), 'BigValue');
        Assert.AreEqual('', ReadCard(Pg, 684), 'OptValue');
        Assert.AreEqual('', ReadCard(Pg, 685), 'AtValue');
        Assert.AreEqual('', ReadCard(Pg, 686), 'StampValue');
        Assert.AreEqual('', ReadCard(Pg, 687), 'GuidValue');
        Assert.AreEqual('', ReadCard(Pg, 688), 'KindValue');
        Assert.AreEqual('', ReadCard(Pg, 689), 'SpanValue');
        Assert.AreEqual('', ReadCard(Pg, 690), 'WideCodeWord');
        Assert.AreEqual('', ReadCard(Pg, 691), 'WideIntValue');
        Pg.Close();
    end;

    // AssertEquals of '0' and of an empty text with no row and then a filter of the TestPage, on a Card (97712).
    [Test]
    procedure Card_FilterOnNoRow_AssertEquals()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('equal', ReadCard(Pg, 692), 'TextWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadCard(Pg, 693), 'TextWordBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 694), 'TextNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''', ReadCard(Pg, 695), 'TextNumberBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 696), 'CodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''', ReadCard(Pg, 697), 'CodeWordBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 698), 'CodeNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''', ReadCard(Pg, 699), 'CodeNumberBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 700), 'IntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''', ReadCard(Pg, 701), 'IntValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 702), 'IntZeroZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadCard(Pg, 703), 'IntZeroBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 704), 'DecValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0''', ReadCard(Pg, 705), 'DecValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 706), 'DecBigZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0''', ReadCard(Pg, 707), 'DecBigBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 708), 'BoolValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''', ReadCard(Pg, 709), 'BoolValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 710), 'DayValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''', ReadCard(Pg, 711), 'DayValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 712), 'BigValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''', ReadCard(Pg, 713), 'BigValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 714), 'OptValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''', ReadCard(Pg, 715), 'OptValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 716), 'AtValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''', ReadCard(Pg, 717), 'AtValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 718), 'StampValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''', ReadCard(Pg, 719), 'StampValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 720), 'GuidValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''', ReadCard(Pg, 721), 'GuidValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 722), 'KindValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''', ReadCard(Pg, 723), 'KindValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 724), 'SpanValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''', ReadCard(Pg, 725), 'SpanValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 726), 'WideCodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''', ReadCard(Pg, 727), 'WideCodeWordBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 728), 'WideIntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''', ReadCard(Pg, 729), 'WideIntValueBlank');
        Pg.Close();
    end;

    // AssertEquals of the number 0 on a Text and a Code and of '0.00' on a Decimal with no row and then a filter of the TestPage, on a Card (97712).
    [Test]
    procedure Card_FilterOnNoRow_AssertEquals_Number()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('equal', ReadCard(Pg, 730), 'TextWord');
        Assert.AreEqual('equal', ReadCard(Pg, 731), 'CodeWord');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0.00'', Actual = ''0''', ReadCard(Pg, 732), 'DecValueText');
        Pg.Close();
    end;

    // AsInteger of each type with a new row that OpenNew starts, on a Card (97712).
    [Test]
    procedure Card_OpenNew_AsInteger()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenNew();
        Assert.AreEqual('0', ReadCard(Pg, 752), 'TextWord');
        Assert.AreEqual('0', ReadCard(Pg, 753), 'TextNumber');
        Assert.AreEqual('0', ReadCard(Pg, 754), 'CodeWord');
        Assert.AreEqual('0', ReadCard(Pg, 755), 'CodeNumber');
        Assert.AreEqual('0', ReadCard(Pg, 756), 'IntValue');
        Assert.AreEqual('0', ReadCard(Pg, 757), 'IntZero');
        Assert.AreEqual('0', ReadCard(Pg, 758), 'DecValue');
        Assert.AreEqual('0', ReadCard(Pg, 759), 'DecBig');
        Assert.AreEqual('0', ReadCard(Pg, 760), 'BoolValue');
        Assert.AreEqual('0', ReadCard(Pg, 761), 'DayValue');
        Assert.AreEqual('0', ReadCard(Pg, 762), 'BigValue');
        Assert.AreEqual('0', ReadCard(Pg, 763), 'OptValue');
        Assert.AreEqual('0', ReadCard(Pg, 764), 'AtValue');
        Assert.AreEqual('0', ReadCard(Pg, 765), 'StampValue');
        Assert.AreEqual('0', ReadCard(Pg, 766), 'GuidValue');
        Assert.AreEqual('0', ReadCard(Pg, 767), 'KindValue');
        Assert.AreEqual('0', ReadCard(Pg, 768), 'SpanValue');
        Assert.AreEqual('0', ReadCard(Pg, 769), 'WideCodeWord');
        Assert.AreEqual('0', ReadCard(Pg, 770), 'WideIntValue');
        Pg.Close();
    end;

    // AsDecimal of each type with a new row that OpenNew starts, on a Card (97712).
    [Test]
    procedure Card_OpenNew_AsDecimal()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenNew();
        Assert.AreEqual('0', ReadCard(Pg, 771), 'TextWord');
        Assert.AreEqual('0', ReadCard(Pg, 772), 'TextNumber');
        Assert.AreEqual('0', ReadCard(Pg, 773), 'CodeWord');
        Assert.AreEqual('0', ReadCard(Pg, 774), 'CodeNumber');
        Assert.AreEqual('0', ReadCard(Pg, 775), 'IntValue');
        Assert.AreEqual('0', ReadCard(Pg, 776), 'IntZero');
        Assert.AreEqual('0', ReadCard(Pg, 777), 'DecValue');
        Assert.AreEqual('0', ReadCard(Pg, 778), 'DecBig');
        Assert.AreEqual('0', ReadCard(Pg, 779), 'BoolValue');
        Assert.AreEqual('0', ReadCard(Pg, 780), 'DayValue');
        Assert.AreEqual('0', ReadCard(Pg, 781), 'BigValue');
        Assert.AreEqual('0', ReadCard(Pg, 782), 'OptValue');
        Assert.AreEqual('0', ReadCard(Pg, 783), 'AtValue');
        Assert.AreEqual('0', ReadCard(Pg, 784), 'StampValue');
        Assert.AreEqual('0', ReadCard(Pg, 785), 'GuidValue');
        Assert.AreEqual('0', ReadCard(Pg, 786), 'KindValue');
        Assert.AreEqual('0', ReadCard(Pg, 787), 'SpanValue');
        Assert.AreEqual('0', ReadCard(Pg, 788), 'WideCodeWord');
        Assert.AreEqual('0', ReadCard(Pg, 789), 'WideIntValue');
        Pg.Close();
    end;

    // AsBoolean of each type with a new row that OpenNew starts, on a Card (97712).
    [Test]
    procedure Card_OpenNew_AsBoolean()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenNew();
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 790), 'TextWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 791), 'TextNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 792), 'CodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 793), 'CodeNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 794), 'IntValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 795), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.', ReadCard(Pg, 796), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.', ReadCard(Pg, 797), 'DecBig');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 798), 'BoolValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 799), 'DayValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 800), 'BigValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 801), 'OptValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 802), 'AtValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 803), 'StampValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 804), 'GuidValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 805), 'KindValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 806), 'SpanValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 807), 'WideCodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCard(Pg, 808), 'WideIntValue');
        Pg.Close();
    end;

    // AsDate of each type with a new row that OpenNew starts, on a Card (97712).
    [Test]
    procedure Card_OpenNew_AsDate()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenNew();
        Assert.AreEqual('', ReadCard(Pg, 809), 'TextWord');
        Assert.AreEqual('', ReadCard(Pg, 810), 'TextNumber');
        Assert.AreEqual('', ReadCard(Pg, 811), 'CodeWord');
        Assert.AreEqual('', ReadCard(Pg, 812), 'CodeNumber');
        Assert.AreEqual('', ReadCard(Pg, 813), 'IntValue');
        Assert.AreEqual('', ReadCard(Pg, 814), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.', ReadCard(Pg, 815), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.', ReadCard(Pg, 816), 'DecBig');
        Assert.AreEqual('', ReadCard(Pg, 817), 'BoolValue');
        Assert.AreEqual('', ReadCard(Pg, 818), 'DayValue');
        Assert.AreEqual('', ReadCard(Pg, 819), 'BigValue');
        Assert.AreEqual('', ReadCard(Pg, 820), 'OptValue');
        Assert.AreEqual('', ReadCard(Pg, 821), 'AtValue');
        Assert.AreEqual('', ReadCard(Pg, 822), 'StampValue');
        Assert.AreEqual('', ReadCard(Pg, 823), 'GuidValue');
        Assert.AreEqual('', ReadCard(Pg, 824), 'KindValue');
        Assert.AreEqual('', ReadCard(Pg, 825), 'SpanValue');
        Assert.AreEqual('', ReadCard(Pg, 826), 'WideCodeWord');
        Assert.AreEqual('', ReadCard(Pg, 827), 'WideIntValue');
        Pg.Close();
    end;

    // AsTime of each type with a new row that OpenNew starts, on a Card (97712).
    [Test]
    procedure Card_OpenNew_AsTime()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenNew();
        Assert.AreEqual('', ReadCard(Pg, 828), 'TextWord');
        Assert.AreEqual('', ReadCard(Pg, 829), 'TextNumber');
        Assert.AreEqual('', ReadCard(Pg, 830), 'CodeWord');
        Assert.AreEqual('', ReadCard(Pg, 831), 'CodeNumber');
        Assert.AreEqual('', ReadCard(Pg, 832), 'IntValue');
        Assert.AreEqual('', ReadCard(Pg, 833), 'IntZero');
        Assert.AreEqual('', ReadCard(Pg, 834), 'DecValue');
        Assert.AreEqual('', ReadCard(Pg, 835), 'DecBig');
        Assert.AreEqual('', ReadCard(Pg, 836), 'BoolValue');
        Assert.AreEqual('', ReadCard(Pg, 837), 'DayValue');
        Assert.AreEqual('', ReadCard(Pg, 838), 'BigValue');
        Assert.AreEqual('', ReadCard(Pg, 839), 'OptValue');
        Assert.AreEqual('', ReadCard(Pg, 840), 'AtValue');
        Assert.AreEqual('', ReadCard(Pg, 841), 'StampValue');
        Assert.AreEqual('', ReadCard(Pg, 842), 'GuidValue');
        Assert.AreEqual('', ReadCard(Pg, 843), 'KindValue');
        Assert.AreEqual('', ReadCard(Pg, 844), 'SpanValue');
        Assert.AreEqual('', ReadCard(Pg, 845), 'WideCodeWord');
        Assert.AreEqual('', ReadCard(Pg, 846), 'WideIntValue');
        Pg.Close();
    end;

    // AssertEquals of '0' and of an empty text with a new row that OpenNew starts, on a Card (97712).
    [Test]
    procedure Card_OpenNew_AssertEquals()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenNew();
        Assert.AreEqual('equal', ReadCard(Pg, 847), 'TextWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadCard(Pg, 848), 'TextWordBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 849), 'TextNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''', ReadCard(Pg, 850), 'TextNumberBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 851), 'CodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''', ReadCard(Pg, 852), 'CodeWordBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 853), 'CodeNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''', ReadCard(Pg, 854), 'CodeNumberBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 855), 'IntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''', ReadCard(Pg, 856), 'IntValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 857), 'IntZeroZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadCard(Pg, 858), 'IntZeroBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0'', Actual = ''0.00''', ReadCard(Pg, 859), 'DecValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0.00''', ReadCard(Pg, 860), 'DecValueBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''0'', Actual = ''0.00''', ReadCard(Pg, 861), 'DecBigZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0.00''', ReadCard(Pg, 862), 'DecBigBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 863), 'BoolValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''', ReadCard(Pg, 864), 'BoolValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 865), 'DayValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''', ReadCard(Pg, 866), 'DayValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 867), 'BigValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''', ReadCard(Pg, 868), 'BigValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 869), 'OptValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''', ReadCard(Pg, 870), 'OptValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 871), 'AtValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''', ReadCard(Pg, 872), 'AtValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 873), 'StampValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''', ReadCard(Pg, 874), 'StampValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 875), 'GuidValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''', ReadCard(Pg, 876), 'GuidValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 877), 'KindValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''', ReadCard(Pg, 878), 'KindValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 879), 'SpanValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''', ReadCard(Pg, 880), 'SpanValueBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 881), 'WideCodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''', ReadCard(Pg, 882), 'WideCodeWordBlank');
        Assert.AreEqual('equal', ReadCard(Pg, 883), 'WideIntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''', ReadCard(Pg, 884), 'WideIntValueBlank');
        Pg.Close();
    end;

    // AssertEquals of the number 0 or 1 with a new row that OpenNew starts, on a Card (97712).
    [Test]
    procedure Card_OpenNew_AssertEquals_Number()
    var
        Pg: TestPage "LT GFI Cue Types";
    begin
        Initialize(true);
        Pg.OpenNew();
        Assert.AreEqual('equal', ReadCard(Pg, 885), 'TextWord');
        Assert.AreEqual('equal', ReadCard(Pg, 886), 'CodeWord');
        Assert.AreEqual('equal', ReadCard(Pg, 887), 'IntValue');
        Assert.AreEqual('equal', ReadCard(Pg, 888), 'DecValue');
        Assert.AreEqual('equal', ReadCard(Pg, 889), 'OptValue');
        Assert.AreEqual('equal', ReadCard(Pg, 890), 'KindValue');
        Assert.AreEqual('equal', ReadCard(Pg, 891), 'DecValueText');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1'', Actual = ''0''', ReadCard(Pg, 892), 'IntValueOne');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''1'', Actual = ''0''', ReadCard(Pg, 893), 'OptValueOne');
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

    // AsDecimal of each type with no row, on a CardPart (97680).
    [Test]
    procedure CardPart_NoRow_AsDecimal()
    var
        Pg: TestPage "LT GFI Cue Part";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('0', ReadCardPart(Pg, 270), 'TextWord');
        Assert.AreEqual('0', ReadCardPart(Pg, 271), 'TextNumber');
        Assert.AreEqual('0', ReadCardPart(Pg, 272), 'CodeWord');
        Assert.AreEqual('0', ReadCardPart(Pg, 273), 'CodeNumber');
        Assert.AreEqual('0', ReadCardPart(Pg, 274), 'IntValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 275), 'IntZero');
        Assert.AreEqual('0', ReadCardPart(Pg, 276), 'DecValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 277), 'DecBig');
        Assert.AreEqual('0', ReadCardPart(Pg, 278), 'BoolValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 279), 'DayValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 280), 'BigValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 281), 'OptValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 282), 'AtValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 283), 'StampValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 284), 'GuidValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 285), 'KindValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 286), 'SpanValue');
        Assert.AreEqual('0', ReadCardPart(Pg, 287), 'WideCodeWord');
        Assert.AreEqual('0', ReadCardPart(Pg, 288), 'WideIntValue');
        Pg.Close();
    end;

    // AsBoolean of each type with no row, on a CardPart (97680).
    [Test]
    procedure CardPart_NoRow_AsBoolean()
    var
        Pg: TestPage "LT GFI Cue Part";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 289), 'TextWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 290), 'TextNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 291), 'CodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 292), 'CodeNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 293), 'IntValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 294), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 295), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 296), 'DecBig');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 297), 'BoolValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 298), 'DayValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 299), 'BigValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 300), 'OptValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 301), 'AtValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 302), 'StampValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 303), 'GuidValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 304), 'KindValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 305), 'SpanValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 306), 'WideCodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPart(Pg, 307), 'WideIntValue');
        Pg.Close();
    end;

    // AsDate of each type with no row, on a CardPart (97680).
    [Test]
    procedure CardPart_NoRow_AsDate()
    var
        Pg: TestPage "LT GFI Cue Part";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('', ReadCardPart(Pg, 308), 'TextWord');
        Assert.AreEqual('', ReadCardPart(Pg, 309), 'TextNumber');
        Assert.AreEqual('', ReadCardPart(Pg, 310), 'CodeWord');
        Assert.AreEqual('', ReadCardPart(Pg, 311), 'CodeNumber');
        Assert.AreEqual('', ReadCardPart(Pg, 312), 'IntValue');
        Assert.AreEqual('', ReadCardPart(Pg, 313), 'IntZero');
        Assert.AreEqual('', ReadCardPart(Pg, 314), 'DecValue');
        Assert.AreEqual('', ReadCardPart(Pg, 315), 'DecBig');
        Assert.AreEqual('', ReadCardPart(Pg, 316), 'BoolValue');
        Assert.AreEqual('', ReadCardPart(Pg, 317), 'DayValue');
        Assert.AreEqual('', ReadCardPart(Pg, 318), 'BigValue');
        Assert.AreEqual('', ReadCardPart(Pg, 319), 'OptValue');
        Assert.AreEqual('', ReadCardPart(Pg, 320), 'AtValue');
        Assert.AreEqual('', ReadCardPart(Pg, 321), 'StampValue');
        Assert.AreEqual('', ReadCardPart(Pg, 322), 'GuidValue');
        Assert.AreEqual('', ReadCardPart(Pg, 323), 'KindValue');
        Assert.AreEqual('', ReadCardPart(Pg, 324), 'SpanValue');
        Assert.AreEqual('', ReadCardPart(Pg, 325), 'WideCodeWord');
        Assert.AreEqual('', ReadCardPart(Pg, 326), 'WideIntValue');
        Pg.Close();
    end;

    // AsTime of each type with no row, on a CardPart (97680).
    [Test]
    procedure CardPart_NoRow_AsTime()
    var
        Pg: TestPage "LT GFI Cue Part";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('', ReadCardPart(Pg, 327), 'TextWord');
        Assert.AreEqual('', ReadCardPart(Pg, 328), 'TextNumber');
        Assert.AreEqual('', ReadCardPart(Pg, 329), 'CodeWord');
        Assert.AreEqual('', ReadCardPart(Pg, 330), 'CodeNumber');
        Assert.AreEqual('', ReadCardPart(Pg, 331), 'IntValue');
        Assert.AreEqual('', ReadCardPart(Pg, 332), 'IntZero');
        Assert.AreEqual('', ReadCardPart(Pg, 333), 'DecValue');
        Assert.AreEqual('', ReadCardPart(Pg, 334), 'DecBig');
        Assert.AreEqual('', ReadCardPart(Pg, 335), 'BoolValue');
        Assert.AreEqual('', ReadCardPart(Pg, 336), 'DayValue');
        Assert.AreEqual('', ReadCardPart(Pg, 337), 'BigValue');
        Assert.AreEqual('', ReadCardPart(Pg, 338), 'OptValue');
        Assert.AreEqual('', ReadCardPart(Pg, 339), 'AtValue');
        Assert.AreEqual('', ReadCardPart(Pg, 340), 'StampValue');
        Assert.AreEqual('', ReadCardPart(Pg, 341), 'GuidValue');
        Assert.AreEqual('', ReadCardPart(Pg, 342), 'KindValue');
        Assert.AreEqual('', ReadCardPart(Pg, 343), 'SpanValue');
        Assert.AreEqual('', ReadCardPart(Pg, 344), 'WideCodeWord');
        Assert.AreEqual('', ReadCardPart(Pg, 345), 'WideIntValue');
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
        Assert.AreEqual('equal', ReadCardPart(Pg, 346), 'TextWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadCardPart(Pg, 347), 'TextWordBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 348), 'TextNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''', ReadCardPart(Pg, 349), 'TextNumberBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 350), 'CodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''', ReadCardPart(Pg, 351), 'CodeWordBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 352), 'CodeNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''', ReadCardPart(Pg, 353), 'CodeNumberBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 354), 'IntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 355), 'IntValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 356), 'IntZeroZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadCardPart(Pg, 357), 'IntZeroBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 358), 'DecValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 359), 'DecValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 360), 'DecBigZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0''', ReadCardPart(Pg, 361), 'DecBigBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 362), 'BoolValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 363), 'BoolValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 364), 'DayValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 365), 'DayValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 366), 'BigValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 367), 'BigValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 368), 'OptValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 369), 'OptValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 370), 'AtValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 371), 'AtValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 372), 'StampValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 373), 'StampValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 374), 'GuidValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 375), 'GuidValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 376), 'KindValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 377), 'KindValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 378), 'SpanValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 379), 'SpanValueBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 380), 'WideCodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''', ReadCardPart(Pg, 381), 'WideCodeWordBlank');
        Assert.AreEqual('equal', ReadCardPart(Pg, 382), 'WideIntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''', ReadCardPart(Pg, 383), 'WideIntValueBlank');
        Pg.Close();
    end;

    // AssertEquals of the number 0 on a Text and a Code and of '0.00' on a Decimal with no row, on a CardPart (97680).
    [Test]
    procedure CardPart_NoRow_AssertEquals_Number()
    var
        Pg: TestPage "LT GFI Cue Part";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('equal', ReadCardPart(Pg, 384), 'TextWord');
        Assert.AreEqual('equal', ReadCardPart(Pg, 385), 'CodeWord');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0.00'', Actual = ''0''', ReadCardPart(Pg, 386), 'DecValueText');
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

    // AsDecimal of each type with no row, on a ListPart (97681).
    [Test]
    procedure ListPart_NoRow_AsDecimal()
    var
        Pg: TestPage "LT GFI Cue List Part";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('0', ReadListPart(Pg, 270), 'TextWord');
        Assert.AreEqual('0', ReadListPart(Pg, 271), 'TextNumber');
        Assert.AreEqual('0', ReadListPart(Pg, 272), 'CodeWord');
        Assert.AreEqual('0', ReadListPart(Pg, 273), 'CodeNumber');
        Assert.AreEqual('0', ReadListPart(Pg, 274), 'IntValue');
        Assert.AreEqual('0', ReadListPart(Pg, 275), 'IntZero');
        Assert.AreEqual('0', ReadListPart(Pg, 276), 'DecValue');
        Assert.AreEqual('0', ReadListPart(Pg, 277), 'DecBig');
        Assert.AreEqual('0', ReadListPart(Pg, 278), 'BoolValue');
        Assert.AreEqual('0', ReadListPart(Pg, 279), 'DayValue');
        Assert.AreEqual('0', ReadListPart(Pg, 280), 'BigValue');
        Assert.AreEqual('0', ReadListPart(Pg, 281), 'OptValue');
        Assert.AreEqual('0', ReadListPart(Pg, 282), 'AtValue');
        Assert.AreEqual('0', ReadListPart(Pg, 283), 'StampValue');
        Assert.AreEqual('0', ReadListPart(Pg, 284), 'GuidValue');
        Assert.AreEqual('0', ReadListPart(Pg, 285), 'KindValue');
        Assert.AreEqual('0', ReadListPart(Pg, 286), 'SpanValue');
        Assert.AreEqual('0', ReadListPart(Pg, 287), 'WideCodeWord');
        Assert.AreEqual('0', ReadListPart(Pg, 288), 'WideIntValue');
        Pg.Close();
    end;

    // AsBoolean of each type with no row, on a ListPart (97681).
    [Test]
    procedure ListPart_NoRow_AsBoolean()
    var
        Pg: TestPage "LT GFI Cue List Part";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 289), 'TextWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 290), 'TextNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 291), 'CodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 292), 'CodeNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 293), 'IntValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 294), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 295), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 296), 'DecBig');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 297), 'BoolValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 298), 'DayValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 299), 'BigValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 300), 'OptValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 301), 'AtValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 302), 'StampValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 303), 'GuidValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 304), 'KindValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 305), 'SpanValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 306), 'WideCodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadListPart(Pg, 307), 'WideIntValue');
        Pg.Close();
    end;

    // AsDate of each type with no row, on a ListPart (97681).
    [Test]
    procedure ListPart_NoRow_AsDate()
    var
        Pg: TestPage "LT GFI Cue List Part";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('', ReadListPart(Pg, 308), 'TextWord');
        Assert.AreEqual('', ReadListPart(Pg, 309), 'TextNumber');
        Assert.AreEqual('', ReadListPart(Pg, 310), 'CodeWord');
        Assert.AreEqual('', ReadListPart(Pg, 311), 'CodeNumber');
        Assert.AreEqual('', ReadListPart(Pg, 312), 'IntValue');
        Assert.AreEqual('', ReadListPart(Pg, 313), 'IntZero');
        Assert.AreEqual('', ReadListPart(Pg, 314), 'DecValue');
        Assert.AreEqual('', ReadListPart(Pg, 315), 'DecBig');
        Assert.AreEqual('', ReadListPart(Pg, 316), 'BoolValue');
        Assert.AreEqual('', ReadListPart(Pg, 317), 'DayValue');
        Assert.AreEqual('', ReadListPart(Pg, 318), 'BigValue');
        Assert.AreEqual('', ReadListPart(Pg, 319), 'OptValue');
        Assert.AreEqual('', ReadListPart(Pg, 320), 'AtValue');
        Assert.AreEqual('', ReadListPart(Pg, 321), 'StampValue');
        Assert.AreEqual('', ReadListPart(Pg, 322), 'GuidValue');
        Assert.AreEqual('', ReadListPart(Pg, 323), 'KindValue');
        Assert.AreEqual('', ReadListPart(Pg, 324), 'SpanValue');
        Assert.AreEqual('', ReadListPart(Pg, 325), 'WideCodeWord');
        Assert.AreEqual('', ReadListPart(Pg, 326), 'WideIntValue');
        Pg.Close();
    end;

    // AsTime of each type with no row, on a ListPart (97681).
    [Test]
    procedure ListPart_NoRow_AsTime()
    var
        Pg: TestPage "LT GFI Cue List Part";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('', ReadListPart(Pg, 327), 'TextWord');
        Assert.AreEqual('', ReadListPart(Pg, 328), 'TextNumber');
        Assert.AreEqual('', ReadListPart(Pg, 329), 'CodeWord');
        Assert.AreEqual('', ReadListPart(Pg, 330), 'CodeNumber');
        Assert.AreEqual('', ReadListPart(Pg, 331), 'IntValue');
        Assert.AreEqual('', ReadListPart(Pg, 332), 'IntZero');
        Assert.AreEqual('', ReadListPart(Pg, 333), 'DecValue');
        Assert.AreEqual('', ReadListPart(Pg, 334), 'DecBig');
        Assert.AreEqual('', ReadListPart(Pg, 335), 'BoolValue');
        Assert.AreEqual('', ReadListPart(Pg, 336), 'DayValue');
        Assert.AreEqual('', ReadListPart(Pg, 337), 'BigValue');
        Assert.AreEqual('', ReadListPart(Pg, 338), 'OptValue');
        Assert.AreEqual('', ReadListPart(Pg, 339), 'AtValue');
        Assert.AreEqual('', ReadListPart(Pg, 340), 'StampValue');
        Assert.AreEqual('', ReadListPart(Pg, 341), 'GuidValue');
        Assert.AreEqual('', ReadListPart(Pg, 342), 'KindValue');
        Assert.AreEqual('', ReadListPart(Pg, 343), 'SpanValue');
        Assert.AreEqual('', ReadListPart(Pg, 344), 'WideCodeWord');
        Assert.AreEqual('', ReadListPart(Pg, 345), 'WideIntValue');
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
        Assert.AreEqual('equal', ReadListPart(Pg, 346), 'TextWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadListPart(Pg, 347), 'TextWordBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 348), 'TextNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''', ReadListPart(Pg, 349), 'TextNumberBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 350), 'CodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''', ReadListPart(Pg, 351), 'CodeWordBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 352), 'CodeNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''', ReadListPart(Pg, 353), 'CodeNumberBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 354), 'IntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 355), 'IntValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 356), 'IntZeroZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadListPart(Pg, 357), 'IntZeroBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 358), 'DecValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 359), 'DecValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 360), 'DecBigZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0''', ReadListPart(Pg, 361), 'DecBigBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 362), 'BoolValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 363), 'BoolValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 364), 'DayValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 365), 'DayValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 366), 'BigValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 367), 'BigValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 368), 'OptValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 369), 'OptValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 370), 'AtValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 371), 'AtValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 372), 'StampValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 373), 'StampValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 374), 'GuidValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 375), 'GuidValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 376), 'KindValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 377), 'KindValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 378), 'SpanValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 379), 'SpanValueBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 380), 'WideCodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''', ReadListPart(Pg, 381), 'WideCodeWordBlank');
        Assert.AreEqual('equal', ReadListPart(Pg, 382), 'WideIntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''', ReadListPart(Pg, 383), 'WideIntValueBlank');
        Pg.Close();
    end;

    // AssertEquals of the number 0 on a Text and a Code and of '0.00' on a Decimal with no row, on a ListPart (97681).
    [Test]
    procedure ListPart_NoRow_AssertEquals_Number()
    var
        Pg: TestPage "LT GFI Cue List Part";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('equal', ReadListPart(Pg, 384), 'TextWord');
        Assert.AreEqual('equal', ReadListPart(Pg, 385), 'CodeWord');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0.00'', Actual = ''0''', ReadListPart(Pg, 386), 'DecValueText');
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

    // AsDecimal of each type with no row, on a List (97682).
    [Test]
    procedure List_NoRow_AsDecimal()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('0', ReadList(Pg, 270), 'TextWord');
        Assert.AreEqual('0', ReadList(Pg, 271), 'TextNumber');
        Assert.AreEqual('0', ReadList(Pg, 272), 'CodeWord');
        Assert.AreEqual('0', ReadList(Pg, 273), 'CodeNumber');
        Assert.AreEqual('0', ReadList(Pg, 274), 'IntValue');
        Assert.AreEqual('0', ReadList(Pg, 275), 'IntZero');
        Assert.AreEqual('0', ReadList(Pg, 276), 'DecValue');
        Assert.AreEqual('0', ReadList(Pg, 277), 'DecBig');
        Assert.AreEqual('0', ReadList(Pg, 278), 'BoolValue');
        Assert.AreEqual('0', ReadList(Pg, 279), 'DayValue');
        Assert.AreEqual('0', ReadList(Pg, 280), 'BigValue');
        Assert.AreEqual('0', ReadList(Pg, 281), 'OptValue');
        Assert.AreEqual('0', ReadList(Pg, 282), 'AtValue');
        Assert.AreEqual('0', ReadList(Pg, 283), 'StampValue');
        Assert.AreEqual('0', ReadList(Pg, 284), 'GuidValue');
        Assert.AreEqual('0', ReadList(Pg, 285), 'KindValue');
        Assert.AreEqual('0', ReadList(Pg, 286), 'SpanValue');
        Assert.AreEqual('0', ReadList(Pg, 287), 'WideCodeWord');
        Assert.AreEqual('0', ReadList(Pg, 288), 'WideIntValue');
        Pg.Close();
    end;

    // AsBoolean of each type with no row, on a List (97682).
    [Test]
    procedure List_NoRow_AsBoolean()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 289), 'TextWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 290), 'TextNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 291), 'CodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 292), 'CodeNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 293), 'IntValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 294), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 295), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 296), 'DecBig');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 297), 'BoolValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 298), 'DayValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 299), 'BigValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 300), 'OptValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 301), 'AtValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 302), 'StampValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 303), 'GuidValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 304), 'KindValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 305), 'SpanValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 306), 'WideCodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 307), 'WideIntValue');
        Pg.Close();
    end;

    // AsDate of each type with no row, on a List (97682).
    [Test]
    procedure List_NoRow_AsDate()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('', ReadList(Pg, 308), 'TextWord');
        Assert.AreEqual('', ReadList(Pg, 309), 'TextNumber');
        Assert.AreEqual('', ReadList(Pg, 310), 'CodeWord');
        Assert.AreEqual('', ReadList(Pg, 311), 'CodeNumber');
        Assert.AreEqual('', ReadList(Pg, 312), 'IntValue');
        Assert.AreEqual('', ReadList(Pg, 313), 'IntZero');
        Assert.AreEqual('', ReadList(Pg, 314), 'DecValue');
        Assert.AreEqual('', ReadList(Pg, 315), 'DecBig');
        Assert.AreEqual('', ReadList(Pg, 316), 'BoolValue');
        Assert.AreEqual('', ReadList(Pg, 317), 'DayValue');
        Assert.AreEqual('', ReadList(Pg, 318), 'BigValue');
        Assert.AreEqual('', ReadList(Pg, 319), 'OptValue');
        Assert.AreEqual('', ReadList(Pg, 320), 'AtValue');
        Assert.AreEqual('', ReadList(Pg, 321), 'StampValue');
        Assert.AreEqual('', ReadList(Pg, 322), 'GuidValue');
        Assert.AreEqual('', ReadList(Pg, 323), 'KindValue');
        Assert.AreEqual('', ReadList(Pg, 324), 'SpanValue');
        Assert.AreEqual('', ReadList(Pg, 325), 'WideCodeWord');
        Assert.AreEqual('', ReadList(Pg, 326), 'WideIntValue');
        Pg.Close();
    end;

    // AsTime of each type with no row, on a List (97682).
    [Test]
    procedure List_NoRow_AsTime()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('', ReadList(Pg, 327), 'TextWord');
        Assert.AreEqual('', ReadList(Pg, 328), 'TextNumber');
        Assert.AreEqual('', ReadList(Pg, 329), 'CodeWord');
        Assert.AreEqual('', ReadList(Pg, 330), 'CodeNumber');
        Assert.AreEqual('', ReadList(Pg, 331), 'IntValue');
        Assert.AreEqual('', ReadList(Pg, 332), 'IntZero');
        Assert.AreEqual('', ReadList(Pg, 333), 'DecValue');
        Assert.AreEqual('', ReadList(Pg, 334), 'DecBig');
        Assert.AreEqual('', ReadList(Pg, 335), 'BoolValue');
        Assert.AreEqual('', ReadList(Pg, 336), 'DayValue');
        Assert.AreEqual('', ReadList(Pg, 337), 'BigValue');
        Assert.AreEqual('', ReadList(Pg, 338), 'OptValue');
        Assert.AreEqual('', ReadList(Pg, 339), 'AtValue');
        Assert.AreEqual('', ReadList(Pg, 340), 'StampValue');
        Assert.AreEqual('', ReadList(Pg, 341), 'GuidValue');
        Assert.AreEqual('', ReadList(Pg, 342), 'KindValue');
        Assert.AreEqual('', ReadList(Pg, 343), 'SpanValue');
        Assert.AreEqual('', ReadList(Pg, 344), 'WideCodeWord');
        Assert.AreEqual('', ReadList(Pg, 345), 'WideIntValue');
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
        Assert.AreEqual('equal', ReadList(Pg, 346), 'TextWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadList(Pg, 347), 'TextWordBlank');
        Assert.AreEqual('equal', ReadList(Pg, 348), 'TextNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''', ReadList(Pg, 349), 'TextNumberBlank');
        Assert.AreEqual('equal', ReadList(Pg, 350), 'CodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''', ReadList(Pg, 351), 'CodeWordBlank');
        Assert.AreEqual('equal', ReadList(Pg, 352), 'CodeNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''', ReadList(Pg, 353), 'CodeNumberBlank');
        Assert.AreEqual('equal', ReadList(Pg, 354), 'IntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''', ReadList(Pg, 355), 'IntValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 356), 'IntZeroZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadList(Pg, 357), 'IntZeroBlank');
        Assert.AreEqual('equal', ReadList(Pg, 358), 'DecValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0''', ReadList(Pg, 359), 'DecValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 360), 'DecBigZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0''', ReadList(Pg, 361), 'DecBigBlank');
        Assert.AreEqual('equal', ReadList(Pg, 362), 'BoolValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''', ReadList(Pg, 363), 'BoolValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 364), 'DayValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''', ReadList(Pg, 365), 'DayValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 366), 'BigValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''', ReadList(Pg, 367), 'BigValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 368), 'OptValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''', ReadList(Pg, 369), 'OptValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 370), 'AtValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''', ReadList(Pg, 371), 'AtValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 372), 'StampValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''', ReadList(Pg, 373), 'StampValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 374), 'GuidValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''', ReadList(Pg, 375), 'GuidValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 376), 'KindValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''', ReadList(Pg, 377), 'KindValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 378), 'SpanValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''', ReadList(Pg, 379), 'SpanValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 380), 'WideCodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''', ReadList(Pg, 381), 'WideCodeWordBlank');
        Assert.AreEqual('equal', ReadList(Pg, 382), 'WideIntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''', ReadList(Pg, 383), 'WideIntValueBlank');
        Pg.Close();
    end;

    // AssertEquals of the number 0 on a Text and a Code and of '0.00' on a Decimal with no row, on a List (97682).
    [Test]
    procedure List_NoRow_AssertEquals_Number()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('equal', ReadList(Pg, 384), 'TextWord');
        Assert.AreEqual('equal', ReadList(Pg, 385), 'CodeWord');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0.00'', Actual = ''0''', ReadList(Pg, 386), 'DecValueText');
        Pg.Close();
    end;

    // Value of each type with a stored row that a filter of the TestPage excludes, on a List (97682).
    [Test]
    procedure List_FilterWithoutMatch_Value()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('0', ReadList(Pg, 387), 'TextWordValue');
        Assert.AreEqual('0', ReadList(Pg, 388), 'TextNumberValue');
        Assert.AreEqual('0', ReadList(Pg, 389), 'CodeWordValue');
        Assert.AreEqual('0', ReadList(Pg, 390), 'CodeNumberValue');
        Assert.AreEqual('', ReadList(Pg, 391), 'IntValueValue');
        Assert.AreEqual('', ReadList(Pg, 392), 'IntZeroValue');
        Assert.AreEqual('', ReadList(Pg, 393), 'DecValueValue');
        Assert.AreEqual('', ReadList(Pg, 394), 'DecBigValue');
        Assert.AreEqual('0', ReadList(Pg, 395), 'BoolValueValue');
        Assert.AreEqual('0', ReadList(Pg, 396), 'DayValueValue');
        Assert.AreEqual('0', ReadList(Pg, 397), 'BigValueValue');
        Assert.AreEqual('', ReadList(Pg, 398), 'OptValueValue');
        Assert.AreEqual('0', ReadList(Pg, 399), 'AtValueValue');
        Assert.AreEqual('0', ReadList(Pg, 400), 'StampValueValue');
        Assert.AreEqual('0', ReadList(Pg, 401), 'GuidValueValue');
        Assert.AreEqual('', ReadList(Pg, 402), 'KindValueValue');
        Assert.AreEqual('0', ReadList(Pg, 403), 'SpanValueValue');
        Assert.AreEqual('0', ReadList(Pg, 404), 'WideCodeWordValue');
        Assert.AreEqual('', ReadList(Pg, 405), 'WideIntValueValue');
        Pg.Close();
    end;

    // AsInteger of each type with a stored row that a filter of the TestPage excludes, on a List (97682).
    [Test]
    procedure List_FilterWithoutMatch_AsInteger()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('0', ReadList(Pg, 406), 'TextWord');
        Assert.AreEqual('0', ReadList(Pg, 407), 'TextNumber');
        Assert.AreEqual('0', ReadList(Pg, 408), 'CodeWord');
        Assert.AreEqual('0', ReadList(Pg, 409), 'CodeNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavInteger.', ReadList(Pg, 410), 'IntValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavInteger.', ReadList(Pg, 411), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavInteger.', ReadList(Pg, 412), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavInteger.', ReadList(Pg, 413), 'DecBig');
        Assert.AreEqual('0', ReadList(Pg, 414), 'BoolValue');
        Assert.AreEqual('0', ReadList(Pg, 415), 'DayValue');
        Assert.AreEqual('0', ReadList(Pg, 416), 'BigValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavInteger.', ReadList(Pg, 417), 'OptValue');
        Assert.AreEqual('0', ReadList(Pg, 418), 'AtValue');
        Assert.AreEqual('0', ReadList(Pg, 419), 'StampValue');
        Assert.AreEqual('0', ReadList(Pg, 420), 'GuidValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavInteger.', ReadList(Pg, 421), 'KindValue');
        Assert.AreEqual('0', ReadList(Pg, 422), 'SpanValue');
        Assert.AreEqual('0', ReadList(Pg, 423), 'WideCodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavInteger.', ReadList(Pg, 424), 'WideIntValue');
        Pg.Close();
    end;

    // AsDecimal of each type with a stored row that a filter of the TestPage excludes, on a List (97682).
    [Test]
    procedure List_FilterWithoutMatch_AsDecimal()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('0', ReadList(Pg, 425), 'TextWord');
        Assert.AreEqual('0', ReadList(Pg, 426), 'TextNumber');
        Assert.AreEqual('0', ReadList(Pg, 427), 'CodeWord');
        Assert.AreEqual('0', ReadList(Pg, 428), 'CodeNumber');
        Assert.AreEqual('error AL:Format: The input string '''' was not in a correct format.', ReadList(Pg, 429), 'IntValue');
        Assert.AreEqual('error AL:Format: The input string '''' was not in a correct format.', ReadList(Pg, 430), 'IntZero');
        Assert.AreEqual('error AL:Format: The input string '''' was not in a correct format.', ReadList(Pg, 431), 'DecValue');
        Assert.AreEqual('error AL:Format: The input string '''' was not in a correct format.', ReadList(Pg, 432), 'DecBig');
        Assert.AreEqual('0', ReadList(Pg, 433), 'BoolValue');
        Assert.AreEqual('0', ReadList(Pg, 434), 'DayValue');
        Assert.AreEqual('0', ReadList(Pg, 435), 'BigValue');
        Assert.AreEqual('error AL:Format: The input string '''' was not in a correct format.', ReadList(Pg, 436), 'OptValue');
        Assert.AreEqual('0', ReadList(Pg, 437), 'AtValue');
        Assert.AreEqual('0', ReadList(Pg, 438), 'StampValue');
        Assert.AreEqual('0', ReadList(Pg, 439), 'GuidValue');
        Assert.AreEqual('error AL:Format: The input string '''' was not in a correct format.', ReadList(Pg, 440), 'KindValue');
        Assert.AreEqual('0', ReadList(Pg, 441), 'SpanValue');
        Assert.AreEqual('0', ReadList(Pg, 442), 'WideCodeWord');
        Assert.AreEqual('error AL:Format: The input string '''' was not in a correct format.', ReadList(Pg, 443), 'WideIntValue');
        Pg.Close();
    end;

    // AsBoolean of each type with a stored row that a filter of the TestPage excludes, on a List (97682).
    [Test]
    procedure List_FilterWithoutMatch_AsBoolean()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 444), 'TextWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 445), 'TextNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 446), 'CodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 447), 'CodeNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.', ReadList(Pg, 448), 'IntValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.', ReadList(Pg, 449), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.', ReadList(Pg, 450), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.', ReadList(Pg, 451), 'DecBig');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 452), 'BoolValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 453), 'DayValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 454), 'BigValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.', ReadList(Pg, 455), 'OptValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 456), 'AtValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 457), 'StampValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 458), 'GuidValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.', ReadList(Pg, 459), 'KindValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 460), 'SpanValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 461), 'WideCodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.', ReadList(Pg, 462), 'WideIntValue');
        Pg.Close();
    end;

    // AsDate of each type with a stored row that a filter of the TestPage excludes, on a List (97682).
    [Test]
    procedure List_FilterWithoutMatch_AsDate()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('', ReadList(Pg, 463), 'TextWord');
        Assert.AreEqual('', ReadList(Pg, 464), 'TextNumber');
        Assert.AreEqual('', ReadList(Pg, 465), 'CodeWord');
        Assert.AreEqual('', ReadList(Pg, 466), 'CodeNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavDate.', ReadList(Pg, 467), 'IntValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavDate.', ReadList(Pg, 468), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavDate.', ReadList(Pg, 469), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavDate.', ReadList(Pg, 470), 'DecBig');
        Assert.AreEqual('', ReadList(Pg, 471), 'BoolValue');
        Assert.AreEqual('', ReadList(Pg, 472), 'DayValue');
        Assert.AreEqual('', ReadList(Pg, 473), 'BigValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavDate.', ReadList(Pg, 474), 'OptValue');
        Assert.AreEqual('', ReadList(Pg, 475), 'AtValue');
        Assert.AreEqual('', ReadList(Pg, 476), 'StampValue');
        Assert.AreEqual('', ReadList(Pg, 477), 'GuidValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavDate.', ReadList(Pg, 478), 'KindValue');
        Assert.AreEqual('', ReadList(Pg, 479), 'SpanValue');
        Assert.AreEqual('', ReadList(Pg, 480), 'WideCodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: String, Destination: NavDate.', ReadList(Pg, 481), 'WideIntValue');
        Pg.Close();
    end;

    // AsTime of each type with a stored row that a filter of the TestPage excludes, on a List (97682).
    [Test]
    procedure List_FilterWithoutMatch_AsTime()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('', ReadList(Pg, 482), 'TextWord');
        Assert.AreEqual('', ReadList(Pg, 483), 'TextNumber');
        Assert.AreEqual('', ReadList(Pg, 484), 'CodeWord');
        Assert.AreEqual('', ReadList(Pg, 485), 'CodeNumber');
        Assert.AreEqual('error AL:Format: The input string '''' was not in a correct format.', ReadList(Pg, 486), 'IntValue');
        Assert.AreEqual('error AL:Format: The input string '''' was not in a correct format.', ReadList(Pg, 487), 'IntZero');
        Assert.AreEqual('error AL:Format: The input string '''' was not in a correct format.', ReadList(Pg, 488), 'DecValue');
        Assert.AreEqual('error AL:Format: The input string '''' was not in a correct format.', ReadList(Pg, 489), 'DecBig');
        Assert.AreEqual('', ReadList(Pg, 490), 'BoolValue');
        Assert.AreEqual('', ReadList(Pg, 491), 'DayValue');
        Assert.AreEqual('', ReadList(Pg, 492), 'BigValue');
        Assert.AreEqual('error AL:Format: The input string '''' was not in a correct format.', ReadList(Pg, 493), 'OptValue');
        Assert.AreEqual('', ReadList(Pg, 494), 'AtValue');
        Assert.AreEqual('', ReadList(Pg, 495), 'StampValue');
        Assert.AreEqual('', ReadList(Pg, 496), 'GuidValue');
        Assert.AreEqual('error AL:Format: The input string '''' was not in a correct format.', ReadList(Pg, 497), 'KindValue');
        Assert.AreEqual('', ReadList(Pg, 498), 'SpanValue');
        Assert.AreEqual('', ReadList(Pg, 499), 'WideCodeWord');
        Assert.AreEqual('error AL:Format: The input string '''' was not in a correct format.', ReadList(Pg, 500), 'WideIntValue');
        Pg.Close();
    end;

    // AssertEquals of '0' and of an empty text with a stored row that a filter of the TestPage excludes, on a List (97682).
    [Test]
    procedure List_FilterWithoutMatch_AssertEquals()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('equal', ReadList(Pg, 501), 'TextWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadList(Pg, 502), 'TextWordBlank');
        Assert.AreEqual('equal', ReadList(Pg, 503), 'TextNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''', ReadList(Pg, 504), 'TextNumberBlank');
        Assert.AreEqual('equal', ReadList(Pg, 505), 'CodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''', ReadList(Pg, 506), 'CodeWordBlank');
        Assert.AreEqual('equal', ReadList(Pg, 507), 'CodeNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''', ReadList(Pg, 508), 'CodeNumberBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''0'', Actual = ''''', ReadList(Pg, 509), 'IntValueZero');
        Assert.AreEqual('equal', ReadList(Pg, 510), 'IntValueBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''0'', Actual = ''''', ReadList(Pg, 511), 'IntZeroZero');
        Assert.AreEqual('equal', ReadList(Pg, 512), 'IntZeroBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0'', Actual = ''''', ReadList(Pg, 513), 'DecValueZero');
        Assert.AreEqual('equal', ReadList(Pg, 514), 'DecValueBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''0'', Actual = ''''', ReadList(Pg, 515), 'DecBigZero');
        Assert.AreEqual('equal', ReadList(Pg, 516), 'DecBigBlank');
        Assert.AreEqual('equal', ReadList(Pg, 517), 'BoolValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''', ReadList(Pg, 518), 'BoolValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 519), 'DayValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''', ReadList(Pg, 520), 'DayValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 521), 'BigValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''', ReadList(Pg, 522), 'BigValueBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''0'', Actual = ''''', ReadList(Pg, 523), 'OptValueZero');
        Assert.AreEqual('equal', ReadList(Pg, 524), 'OptValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 525), 'AtValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''', ReadList(Pg, 526), 'AtValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 527), 'StampValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''', ReadList(Pg, 528), 'StampValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 529), 'GuidValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''', ReadList(Pg, 530), 'GuidValueBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''0'', Actual = ''''', ReadList(Pg, 531), 'KindValueZero');
        Assert.AreEqual('equal', ReadList(Pg, 532), 'KindValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 533), 'SpanValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''', ReadList(Pg, 534), 'SpanValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 535), 'WideCodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''', ReadList(Pg, 536), 'WideCodeWordBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''0'', Actual = ''''', ReadList(Pg, 537), 'WideIntValueZero');
        Assert.AreEqual('equal', ReadList(Pg, 538), 'WideIntValueBlank');
        Pg.Close();
    end;

    // AssertEquals of the number 0 on a Text and a Code and of '0.00' on a Decimal with a stored row that a filter of the TestPage excludes, on a List (97682).
    [Test]
    procedure List_FilterWithoutMatch_AssertEquals_Number()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('equal', ReadList(Pg, 539), 'TextWord');
        Assert.AreEqual('equal', ReadList(Pg, 540), 'CodeWord');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0.00'', Actual = ''''', ReadList(Pg, 541), 'DecValueText');
        Pg.Close();
    end;

    // Value of each type with no row and then a filter of the TestPage, on a List (97682).
    [Test]
    procedure List_FilterOnNoRow_Value()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('0', ReadList(Pg, 542), 'TextWordValue');
        Assert.AreEqual('0', ReadList(Pg, 543), 'TextNumberValue');
        Assert.AreEqual('0', ReadList(Pg, 544), 'CodeWordValue');
        Assert.AreEqual('0', ReadList(Pg, 545), 'CodeNumberValue');
        Assert.AreEqual('0', ReadList(Pg, 546), 'IntValueValue');
        Assert.AreEqual('0', ReadList(Pg, 547), 'IntZeroValue');
        Assert.AreEqual('0', ReadList(Pg, 548), 'DecValueValue');
        Assert.AreEqual('0', ReadList(Pg, 549), 'DecBigValue');
        Assert.AreEqual('0', ReadList(Pg, 550), 'BoolValueValue');
        Assert.AreEqual('0', ReadList(Pg, 551), 'DayValueValue');
        Assert.AreEqual('0', ReadList(Pg, 552), 'BigValueValue');
        Assert.AreEqual('0', ReadList(Pg, 553), 'OptValueValue');
        Assert.AreEqual('0', ReadList(Pg, 554), 'AtValueValue');
        Assert.AreEqual('0', ReadList(Pg, 555), 'StampValueValue');
        Assert.AreEqual('0', ReadList(Pg, 556), 'GuidValueValue');
        Assert.AreEqual('0', ReadList(Pg, 557), 'KindValueValue');
        Assert.AreEqual('0', ReadList(Pg, 558), 'SpanValueValue');
        Assert.AreEqual('0', ReadList(Pg, 559), 'WideCodeWordValue');
        Assert.AreEqual('0', ReadList(Pg, 560), 'WideIntValueValue');
        Pg.Close();
    end;

    // AsInteger of each type with no row and then a filter of the TestPage, on a List (97682).
    [Test]
    procedure List_FilterOnNoRow_AsInteger()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('0', ReadList(Pg, 561), 'TextWord');
        Assert.AreEqual('0', ReadList(Pg, 562), 'TextNumber');
        Assert.AreEqual('0', ReadList(Pg, 563), 'CodeWord');
        Assert.AreEqual('0', ReadList(Pg, 564), 'CodeNumber');
        Assert.AreEqual('0', ReadList(Pg, 565), 'IntValue');
        Assert.AreEqual('0', ReadList(Pg, 566), 'IntZero');
        Assert.AreEqual('0', ReadList(Pg, 567), 'DecValue');
        Assert.AreEqual('0', ReadList(Pg, 568), 'DecBig');
        Assert.AreEqual('0', ReadList(Pg, 569), 'BoolValue');
        Assert.AreEqual('0', ReadList(Pg, 570), 'DayValue');
        Assert.AreEqual('0', ReadList(Pg, 571), 'BigValue');
        Assert.AreEqual('0', ReadList(Pg, 572), 'OptValue');
        Assert.AreEqual('0', ReadList(Pg, 573), 'AtValue');
        Assert.AreEqual('0', ReadList(Pg, 574), 'StampValue');
        Assert.AreEqual('0', ReadList(Pg, 575), 'GuidValue');
        Assert.AreEqual('0', ReadList(Pg, 576), 'KindValue');
        Assert.AreEqual('0', ReadList(Pg, 577), 'SpanValue');
        Assert.AreEqual('0', ReadList(Pg, 578), 'WideCodeWord');
        Assert.AreEqual('0', ReadList(Pg, 579), 'WideIntValue');
        Pg.Close();
    end;

    // AsDecimal of each type with no row and then a filter of the TestPage, on a List (97682).
    [Test]
    procedure List_FilterOnNoRow_AsDecimal()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('0', ReadList(Pg, 580), 'TextWord');
        Assert.AreEqual('0', ReadList(Pg, 581), 'TextNumber');
        Assert.AreEqual('0', ReadList(Pg, 582), 'CodeWord');
        Assert.AreEqual('0', ReadList(Pg, 583), 'CodeNumber');
        Assert.AreEqual('0', ReadList(Pg, 584), 'IntValue');
        Assert.AreEqual('0', ReadList(Pg, 585), 'IntZero');
        Assert.AreEqual('0', ReadList(Pg, 586), 'DecValue');
        Assert.AreEqual('0', ReadList(Pg, 587), 'DecBig');
        Assert.AreEqual('0', ReadList(Pg, 588), 'BoolValue');
        Assert.AreEqual('0', ReadList(Pg, 589), 'DayValue');
        Assert.AreEqual('0', ReadList(Pg, 590), 'BigValue');
        Assert.AreEqual('0', ReadList(Pg, 591), 'OptValue');
        Assert.AreEqual('0', ReadList(Pg, 592), 'AtValue');
        Assert.AreEqual('0', ReadList(Pg, 593), 'StampValue');
        Assert.AreEqual('0', ReadList(Pg, 594), 'GuidValue');
        Assert.AreEqual('0', ReadList(Pg, 595), 'KindValue');
        Assert.AreEqual('0', ReadList(Pg, 596), 'SpanValue');
        Assert.AreEqual('0', ReadList(Pg, 597), 'WideCodeWord');
        Assert.AreEqual('0', ReadList(Pg, 598), 'WideIntValue');
        Pg.Close();
    end;

    // AsBoolean of each type with no row and then a filter of the TestPage, on a List (97682).
    [Test]
    procedure List_FilterOnNoRow_AsBoolean()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 599), 'TextWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 600), 'TextNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 601), 'CodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 602), 'CodeNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 603), 'IntValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 604), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 605), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 606), 'DecBig');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 607), 'BoolValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 608), 'DayValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 609), 'BigValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 610), 'OptValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 611), 'AtValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 612), 'StampValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 613), 'GuidValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 614), 'KindValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 615), 'SpanValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 616), 'WideCodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 617), 'WideIntValue');
        Pg.Close();
    end;

    // AsDate of each type with no row and then a filter of the TestPage, on a List (97682).
    [Test]
    procedure List_FilterOnNoRow_AsDate()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('', ReadList(Pg, 618), 'TextWord');
        Assert.AreEqual('', ReadList(Pg, 619), 'TextNumber');
        Assert.AreEqual('', ReadList(Pg, 620), 'CodeWord');
        Assert.AreEqual('', ReadList(Pg, 621), 'CodeNumber');
        Assert.AreEqual('', ReadList(Pg, 622), 'IntValue');
        Assert.AreEqual('', ReadList(Pg, 623), 'IntZero');
        Assert.AreEqual('', ReadList(Pg, 624), 'DecValue');
        Assert.AreEqual('', ReadList(Pg, 625), 'DecBig');
        Assert.AreEqual('', ReadList(Pg, 626), 'BoolValue');
        Assert.AreEqual('', ReadList(Pg, 627), 'DayValue');
        Assert.AreEqual('', ReadList(Pg, 628), 'BigValue');
        Assert.AreEqual('', ReadList(Pg, 629), 'OptValue');
        Assert.AreEqual('', ReadList(Pg, 630), 'AtValue');
        Assert.AreEqual('', ReadList(Pg, 631), 'StampValue');
        Assert.AreEqual('', ReadList(Pg, 632), 'GuidValue');
        Assert.AreEqual('', ReadList(Pg, 633), 'KindValue');
        Assert.AreEqual('', ReadList(Pg, 634), 'SpanValue');
        Assert.AreEqual('', ReadList(Pg, 635), 'WideCodeWord');
        Assert.AreEqual('', ReadList(Pg, 636), 'WideIntValue');
        Pg.Close();
    end;

    // AsTime of each type with no row and then a filter of the TestPage, on a List (97682).
    [Test]
    procedure List_FilterOnNoRow_AsTime()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('', ReadList(Pg, 637), 'TextWord');
        Assert.AreEqual('', ReadList(Pg, 638), 'TextNumber');
        Assert.AreEqual('', ReadList(Pg, 639), 'CodeWord');
        Assert.AreEqual('', ReadList(Pg, 640), 'CodeNumber');
        Assert.AreEqual('', ReadList(Pg, 641), 'IntValue');
        Assert.AreEqual('', ReadList(Pg, 642), 'IntZero');
        Assert.AreEqual('', ReadList(Pg, 643), 'DecValue');
        Assert.AreEqual('', ReadList(Pg, 644), 'DecBig');
        Assert.AreEqual('', ReadList(Pg, 645), 'BoolValue');
        Assert.AreEqual('', ReadList(Pg, 646), 'DayValue');
        Assert.AreEqual('', ReadList(Pg, 647), 'BigValue');
        Assert.AreEqual('', ReadList(Pg, 648), 'OptValue');
        Assert.AreEqual('', ReadList(Pg, 649), 'AtValue');
        Assert.AreEqual('', ReadList(Pg, 650), 'StampValue');
        Assert.AreEqual('', ReadList(Pg, 651), 'GuidValue');
        Assert.AreEqual('', ReadList(Pg, 652), 'KindValue');
        Assert.AreEqual('', ReadList(Pg, 653), 'SpanValue');
        Assert.AreEqual('', ReadList(Pg, 654), 'WideCodeWord');
        Assert.AreEqual('', ReadList(Pg, 655), 'WideIntValue');
        Pg.Close();
    end;

    // AssertEquals of '0' and of an empty text with no row and then a filter of the TestPage, on a List (97682).
    [Test]
    procedure List_FilterOnNoRow_AssertEquals()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('equal', ReadList(Pg, 656), 'TextWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadList(Pg, 657), 'TextWordBlank');
        Assert.AreEqual('equal', ReadList(Pg, 658), 'TextNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''', ReadList(Pg, 659), 'TextNumberBlank');
        Assert.AreEqual('equal', ReadList(Pg, 660), 'CodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''', ReadList(Pg, 661), 'CodeWordBlank');
        Assert.AreEqual('equal', ReadList(Pg, 662), 'CodeNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''', ReadList(Pg, 663), 'CodeNumberBlank');
        Assert.AreEqual('equal', ReadList(Pg, 664), 'IntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''', ReadList(Pg, 665), 'IntValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 666), 'IntZeroZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadList(Pg, 667), 'IntZeroBlank');
        Assert.AreEqual('equal', ReadList(Pg, 668), 'DecValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0''', ReadList(Pg, 669), 'DecValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 670), 'DecBigZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0''', ReadList(Pg, 671), 'DecBigBlank');
        Assert.AreEqual('equal', ReadList(Pg, 672), 'BoolValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''', ReadList(Pg, 673), 'BoolValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 674), 'DayValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''', ReadList(Pg, 675), 'DayValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 676), 'BigValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''', ReadList(Pg, 677), 'BigValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 678), 'OptValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''', ReadList(Pg, 679), 'OptValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 680), 'AtValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''', ReadList(Pg, 681), 'AtValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 682), 'StampValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''', ReadList(Pg, 683), 'StampValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 684), 'GuidValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''', ReadList(Pg, 685), 'GuidValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 686), 'KindValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''', ReadList(Pg, 687), 'KindValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 688), 'SpanValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''', ReadList(Pg, 689), 'SpanValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 690), 'WideCodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''', ReadList(Pg, 691), 'WideCodeWordBlank');
        Assert.AreEqual('equal', ReadList(Pg, 692), 'WideIntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''', ReadList(Pg, 693), 'WideIntValueBlank');
        Pg.Close();
    end;

    // AssertEquals of the number 0 on a Text and a Code and of '0.00' on a Decimal with no row and then a filter of the TestPage, on a List (97682).
    [Test]
    procedure List_FilterOnNoRow_AssertEquals_Number()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual('equal', ReadList(Pg, 694), 'TextWord');
        Assert.AreEqual('equal', ReadList(Pg, 695), 'CodeWord');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0.00'', Actual = ''0''', ReadList(Pg, 696), 'DecValueText');
        Pg.Close();
    end;

    // AsInteger of each type with a new row that OpenNew starts, on a List (97682).
    [Test]
    procedure List_OpenNew_AsInteger()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        Pg.OpenNew();
        Assert.AreEqual('0', ReadList(Pg, 716), 'TextWord');
        Assert.AreEqual('0', ReadList(Pg, 717), 'TextNumber');
        Assert.AreEqual('0', ReadList(Pg, 718), 'CodeWord');
        Assert.AreEqual('0', ReadList(Pg, 719), 'CodeNumber');
        Assert.AreEqual('0', ReadList(Pg, 720), 'IntValue');
        Assert.AreEqual('0', ReadList(Pg, 721), 'IntZero');
        Assert.AreEqual('0', ReadList(Pg, 722), 'DecValue');
        Assert.AreEqual('0', ReadList(Pg, 723), 'DecBig');
        Assert.AreEqual('0', ReadList(Pg, 724), 'BoolValue');
        Assert.AreEqual('0', ReadList(Pg, 725), 'DayValue');
        Assert.AreEqual('0', ReadList(Pg, 726), 'BigValue');
        Assert.AreEqual('0', ReadList(Pg, 727), 'OptValue');
        Assert.AreEqual('0', ReadList(Pg, 728), 'AtValue');
        Assert.AreEqual('0', ReadList(Pg, 729), 'StampValue');
        Assert.AreEqual('0', ReadList(Pg, 730), 'GuidValue');
        Assert.AreEqual('0', ReadList(Pg, 731), 'KindValue');
        Assert.AreEqual('0', ReadList(Pg, 732), 'SpanValue');
        Assert.AreEqual('0', ReadList(Pg, 733), 'WideCodeWord');
        Assert.AreEqual('0', ReadList(Pg, 734), 'WideIntValue');
        Pg.Close();
    end;

    // AsDecimal of each type with a new row that OpenNew starts, on a List (97682).
    [Test]
    procedure List_OpenNew_AsDecimal()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        Pg.OpenNew();
        Assert.AreEqual('0', ReadList(Pg, 735), 'TextWord');
        Assert.AreEqual('0', ReadList(Pg, 736), 'TextNumber');
        Assert.AreEqual('0', ReadList(Pg, 737), 'CodeWord');
        Assert.AreEqual('0', ReadList(Pg, 738), 'CodeNumber');
        Assert.AreEqual('0', ReadList(Pg, 739), 'IntValue');
        Assert.AreEqual('0', ReadList(Pg, 740), 'IntZero');
        Assert.AreEqual('0', ReadList(Pg, 741), 'DecValue');
        Assert.AreEqual('0', ReadList(Pg, 742), 'DecBig');
        Assert.AreEqual('0', ReadList(Pg, 743), 'BoolValue');
        Assert.AreEqual('0', ReadList(Pg, 744), 'DayValue');
        Assert.AreEqual('0', ReadList(Pg, 745), 'BigValue');
        Assert.AreEqual('0', ReadList(Pg, 746), 'OptValue');
        Assert.AreEqual('0', ReadList(Pg, 747), 'AtValue');
        Assert.AreEqual('0', ReadList(Pg, 748), 'StampValue');
        Assert.AreEqual('0', ReadList(Pg, 749), 'GuidValue');
        Assert.AreEqual('0', ReadList(Pg, 750), 'KindValue');
        Assert.AreEqual('0', ReadList(Pg, 751), 'SpanValue');
        Assert.AreEqual('0', ReadList(Pg, 752), 'WideCodeWord');
        Assert.AreEqual('0', ReadList(Pg, 753), 'WideIntValue');
        Pg.Close();
    end;

    // AsBoolean of each type with a new row that OpenNew starts, on a List (97682).
    [Test]
    procedure List_OpenNew_AsBoolean()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        Pg.OpenNew();
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 754), 'TextWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 755), 'TextNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 756), 'CodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 757), 'CodeNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 758), 'IntValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 759), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.', ReadList(Pg, 760), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.', ReadList(Pg, 761), 'DecBig');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 762), 'BoolValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 763), 'DayValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 764), 'BigValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 765), 'OptValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 766), 'AtValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 767), 'StampValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 768), 'GuidValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 769), 'KindValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 770), 'SpanValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 771), 'WideCodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadList(Pg, 772), 'WideIntValue');
        Pg.Close();
    end;

    // AsDate of each type with a new row that OpenNew starts, on a List (97682).
    [Test]
    procedure List_OpenNew_AsDate()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        Pg.OpenNew();
        Assert.AreEqual('', ReadList(Pg, 773), 'TextWord');
        Assert.AreEqual('', ReadList(Pg, 774), 'TextNumber');
        Assert.AreEqual('', ReadList(Pg, 775), 'CodeWord');
        Assert.AreEqual('', ReadList(Pg, 776), 'CodeNumber');
        Assert.AreEqual('', ReadList(Pg, 777), 'IntValue');
        Assert.AreEqual('', ReadList(Pg, 778), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.', ReadList(Pg, 779), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.', ReadList(Pg, 780), 'DecBig');
        Assert.AreEqual('', ReadList(Pg, 781), 'BoolValue');
        Assert.AreEqual('', ReadList(Pg, 782), 'DayValue');
        Assert.AreEqual('', ReadList(Pg, 783), 'BigValue');
        Assert.AreEqual('', ReadList(Pg, 784), 'OptValue');
        Assert.AreEqual('', ReadList(Pg, 785), 'AtValue');
        Assert.AreEqual('', ReadList(Pg, 786), 'StampValue');
        Assert.AreEqual('', ReadList(Pg, 787), 'GuidValue');
        Assert.AreEqual('', ReadList(Pg, 788), 'KindValue');
        Assert.AreEqual('', ReadList(Pg, 789), 'SpanValue');
        Assert.AreEqual('', ReadList(Pg, 790), 'WideCodeWord');
        Assert.AreEqual('', ReadList(Pg, 791), 'WideIntValue');
        Pg.Close();
    end;

    // AsTime of each type with a new row that OpenNew starts, on a List (97682).
    [Test]
    procedure List_OpenNew_AsTime()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        Pg.OpenNew();
        Assert.AreEqual('', ReadList(Pg, 792), 'TextWord');
        Assert.AreEqual('', ReadList(Pg, 793), 'TextNumber');
        Assert.AreEqual('', ReadList(Pg, 794), 'CodeWord');
        Assert.AreEqual('', ReadList(Pg, 795), 'CodeNumber');
        Assert.AreEqual('', ReadList(Pg, 796), 'IntValue');
        Assert.AreEqual('', ReadList(Pg, 797), 'IntZero');
        Assert.AreEqual('', ReadList(Pg, 798), 'DecValue');
        Assert.AreEqual('', ReadList(Pg, 799), 'DecBig');
        Assert.AreEqual('', ReadList(Pg, 800), 'BoolValue');
        Assert.AreEqual('', ReadList(Pg, 801), 'DayValue');
        Assert.AreEqual('', ReadList(Pg, 802), 'BigValue');
        Assert.AreEqual('', ReadList(Pg, 803), 'OptValue');
        Assert.AreEqual('', ReadList(Pg, 804), 'AtValue');
        Assert.AreEqual('', ReadList(Pg, 805), 'StampValue');
        Assert.AreEqual('', ReadList(Pg, 806), 'GuidValue');
        Assert.AreEqual('', ReadList(Pg, 807), 'KindValue');
        Assert.AreEqual('', ReadList(Pg, 808), 'SpanValue');
        Assert.AreEqual('', ReadList(Pg, 809), 'WideCodeWord');
        Assert.AreEqual('', ReadList(Pg, 810), 'WideIntValue');
        Pg.Close();
    end;

    // AssertEquals of '0' and of an empty text with a new row that OpenNew starts, on a List (97682).
    [Test]
    procedure List_OpenNew_AssertEquals()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        Pg.OpenNew();
        Assert.AreEqual('equal', ReadList(Pg, 811), 'TextWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadList(Pg, 812), 'TextWordBlank');
        Assert.AreEqual('equal', ReadList(Pg, 813), 'TextNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''', ReadList(Pg, 814), 'TextNumberBlank');
        Assert.AreEqual('equal', ReadList(Pg, 815), 'CodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''', ReadList(Pg, 816), 'CodeWordBlank');
        Assert.AreEqual('equal', ReadList(Pg, 817), 'CodeNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''', ReadList(Pg, 818), 'CodeNumberBlank');
        Assert.AreEqual('equal', ReadList(Pg, 819), 'IntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''', ReadList(Pg, 820), 'IntValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 821), 'IntZeroZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadList(Pg, 822), 'IntZeroBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0'', Actual = ''0.00''', ReadList(Pg, 823), 'DecValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0.00''', ReadList(Pg, 824), 'DecValueBlank');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''0'', Actual = ''0.00''', ReadList(Pg, 825), 'DecBigZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0.00''', ReadList(Pg, 826), 'DecBigBlank');
        Assert.AreEqual('equal', ReadList(Pg, 827), 'BoolValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''', ReadList(Pg, 828), 'BoolValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 829), 'DayValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''', ReadList(Pg, 830), 'DayValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 831), 'BigValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''', ReadList(Pg, 832), 'BigValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 833), 'OptValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''', ReadList(Pg, 834), 'OptValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 835), 'AtValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''', ReadList(Pg, 836), 'AtValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 837), 'StampValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''', ReadList(Pg, 838), 'StampValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 839), 'GuidValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''', ReadList(Pg, 840), 'GuidValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 841), 'KindValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''', ReadList(Pg, 842), 'KindValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 843), 'SpanValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''', ReadList(Pg, 844), 'SpanValueBlank');
        Assert.AreEqual('equal', ReadList(Pg, 845), 'WideCodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''', ReadList(Pg, 846), 'WideCodeWordBlank');
        Assert.AreEqual('equal', ReadList(Pg, 847), 'WideIntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''', ReadList(Pg, 848), 'WideIntValueBlank');
        Pg.Close();
    end;

    // AssertEquals of the number 0 or 1 with a new row that OpenNew starts, on a List (97682).
    [Test]
    procedure List_OpenNew_AssertEquals_Number()
    var
        Pg: TestPage "LT GFI Cue List";
    begin
        Initialize(true);
        Pg.OpenNew();
        Assert.AreEqual('equal', ReadList(Pg, 849), 'TextWord');
        Assert.AreEqual('equal', ReadList(Pg, 850), 'CodeWord');
        Assert.AreEqual('equal', ReadList(Pg, 851), 'IntValue');
        Assert.AreEqual('equal', ReadList(Pg, 852), 'DecValue');
        Assert.AreEqual('equal', ReadList(Pg, 853), 'OptValue');
        Assert.AreEqual('equal', ReadList(Pg, 854), 'KindValue');
        Assert.AreEqual('equal', ReadList(Pg, 855), 'DecValueText');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1'', Actual = ''0''', ReadList(Pg, 856), 'IntValueOne');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''1'', Actual = ''0''', ReadList(Pg, 857), 'OptValueOne');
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

    // AsDecimal of each type with no row, on a Document (97734).
    [Test]
    procedure Document_NoRow_AsDecimal()
    var
        Pg: TestPage "LT GFI Cue Doc";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('0', ReadDocument(Pg, 270), 'TextWord');
        Assert.AreEqual('0', ReadDocument(Pg, 271), 'TextNumber');
        Assert.AreEqual('0', ReadDocument(Pg, 272), 'CodeWord');
        Assert.AreEqual('0', ReadDocument(Pg, 273), 'CodeNumber');
        Assert.AreEqual('0', ReadDocument(Pg, 274), 'IntValue');
        Assert.AreEqual('0', ReadDocument(Pg, 275), 'IntZero');
        Assert.AreEqual('0', ReadDocument(Pg, 276), 'DecValue');
        Assert.AreEqual('0', ReadDocument(Pg, 277), 'DecBig');
        Assert.AreEqual('0', ReadDocument(Pg, 278), 'BoolValue');
        Assert.AreEqual('0', ReadDocument(Pg, 279), 'DayValue');
        Assert.AreEqual('0', ReadDocument(Pg, 280), 'BigValue');
        Assert.AreEqual('0', ReadDocument(Pg, 281), 'OptValue');
        Assert.AreEqual('0', ReadDocument(Pg, 282), 'AtValue');
        Assert.AreEqual('0', ReadDocument(Pg, 283), 'StampValue');
        Assert.AreEqual('0', ReadDocument(Pg, 284), 'GuidValue');
        Assert.AreEqual('0', ReadDocument(Pg, 285), 'KindValue');
        Assert.AreEqual('0', ReadDocument(Pg, 286), 'SpanValue');
        Assert.AreEqual('0', ReadDocument(Pg, 287), 'WideCodeWord');
        Assert.AreEqual('0', ReadDocument(Pg, 288), 'WideIntValue');
        Pg.Close();
    end;

    // AsBoolean of each type with no row, on a Document (97734).
    [Test]
    procedure Document_NoRow_AsBoolean()
    var
        Pg: TestPage "LT GFI Cue Doc";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 289), 'TextWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 290), 'TextNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 291), 'CodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 292), 'CodeNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 293), 'IntValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 294), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 295), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 296), 'DecBig');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 297), 'BoolValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 298), 'DayValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 299), 'BigValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 300), 'OptValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 301), 'AtValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 302), 'StampValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 303), 'GuidValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 304), 'KindValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 305), 'SpanValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 306), 'WideCodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadDocument(Pg, 307), 'WideIntValue');
        Pg.Close();
    end;

    // AsDate of each type with no row, on a Document (97734).
    [Test]
    procedure Document_NoRow_AsDate()
    var
        Pg: TestPage "LT GFI Cue Doc";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('', ReadDocument(Pg, 308), 'TextWord');
        Assert.AreEqual('', ReadDocument(Pg, 309), 'TextNumber');
        Assert.AreEqual('', ReadDocument(Pg, 310), 'CodeWord');
        Assert.AreEqual('', ReadDocument(Pg, 311), 'CodeNumber');
        Assert.AreEqual('', ReadDocument(Pg, 312), 'IntValue');
        Assert.AreEqual('', ReadDocument(Pg, 313), 'IntZero');
        Assert.AreEqual('', ReadDocument(Pg, 314), 'DecValue');
        Assert.AreEqual('', ReadDocument(Pg, 315), 'DecBig');
        Assert.AreEqual('', ReadDocument(Pg, 316), 'BoolValue');
        Assert.AreEqual('', ReadDocument(Pg, 317), 'DayValue');
        Assert.AreEqual('', ReadDocument(Pg, 318), 'BigValue');
        Assert.AreEqual('', ReadDocument(Pg, 319), 'OptValue');
        Assert.AreEqual('', ReadDocument(Pg, 320), 'AtValue');
        Assert.AreEqual('', ReadDocument(Pg, 321), 'StampValue');
        Assert.AreEqual('', ReadDocument(Pg, 322), 'GuidValue');
        Assert.AreEqual('', ReadDocument(Pg, 323), 'KindValue');
        Assert.AreEqual('', ReadDocument(Pg, 324), 'SpanValue');
        Assert.AreEqual('', ReadDocument(Pg, 325), 'WideCodeWord');
        Assert.AreEqual('', ReadDocument(Pg, 326), 'WideIntValue');
        Pg.Close();
    end;

    // AsTime of each type with no row, on a Document (97734).
    [Test]
    procedure Document_NoRow_AsTime()
    var
        Pg: TestPage "LT GFI Cue Doc";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('', ReadDocument(Pg, 327), 'TextWord');
        Assert.AreEqual('', ReadDocument(Pg, 328), 'TextNumber');
        Assert.AreEqual('', ReadDocument(Pg, 329), 'CodeWord');
        Assert.AreEqual('', ReadDocument(Pg, 330), 'CodeNumber');
        Assert.AreEqual('', ReadDocument(Pg, 331), 'IntValue');
        Assert.AreEqual('', ReadDocument(Pg, 332), 'IntZero');
        Assert.AreEqual('', ReadDocument(Pg, 333), 'DecValue');
        Assert.AreEqual('', ReadDocument(Pg, 334), 'DecBig');
        Assert.AreEqual('', ReadDocument(Pg, 335), 'BoolValue');
        Assert.AreEqual('', ReadDocument(Pg, 336), 'DayValue');
        Assert.AreEqual('', ReadDocument(Pg, 337), 'BigValue');
        Assert.AreEqual('', ReadDocument(Pg, 338), 'OptValue');
        Assert.AreEqual('', ReadDocument(Pg, 339), 'AtValue');
        Assert.AreEqual('', ReadDocument(Pg, 340), 'StampValue');
        Assert.AreEqual('', ReadDocument(Pg, 341), 'GuidValue');
        Assert.AreEqual('', ReadDocument(Pg, 342), 'KindValue');
        Assert.AreEqual('', ReadDocument(Pg, 343), 'SpanValue');
        Assert.AreEqual('', ReadDocument(Pg, 344), 'WideCodeWord');
        Assert.AreEqual('', ReadDocument(Pg, 345), 'WideIntValue');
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
        Assert.AreEqual('equal', ReadDocument(Pg, 346), 'TextWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadDocument(Pg, 347), 'TextWordBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 348), 'TextNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''', ReadDocument(Pg, 349), 'TextNumberBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 350), 'CodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''', ReadDocument(Pg, 351), 'CodeWordBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 352), 'CodeNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''', ReadDocument(Pg, 353), 'CodeNumberBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 354), 'IntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 355), 'IntValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 356), 'IntZeroZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadDocument(Pg, 357), 'IntZeroBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 358), 'DecValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 359), 'DecValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 360), 'DecBigZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0''', ReadDocument(Pg, 361), 'DecBigBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 362), 'BoolValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 363), 'BoolValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 364), 'DayValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 365), 'DayValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 366), 'BigValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 367), 'BigValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 368), 'OptValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 369), 'OptValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 370), 'AtValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 371), 'AtValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 372), 'StampValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 373), 'StampValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 374), 'GuidValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 375), 'GuidValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 376), 'KindValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 377), 'KindValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 378), 'SpanValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 379), 'SpanValueBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 380), 'WideCodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''', ReadDocument(Pg, 381), 'WideCodeWordBlank');
        Assert.AreEqual('equal', ReadDocument(Pg, 382), 'WideIntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''', ReadDocument(Pg, 383), 'WideIntValueBlank');
        Pg.Close();
    end;

    // AssertEquals of the number 0 on a Text and a Code and of '0.00' on a Decimal with no row, on a Document (97734).
    [Test]
    procedure Document_NoRow_AssertEquals_Number()
    var
        Pg: TestPage "LT GFI Cue Doc";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('equal', ReadDocument(Pg, 384), 'TextWord');
        Assert.AreEqual('equal', ReadDocument(Pg, 385), 'CodeWord');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0.00'', Actual = ''0''', ReadDocument(Pg, 386), 'DecValueText');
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

    // AsDecimal of each type with no row, on a CardPart shown by a Card (97735).
    [Test]
    procedure CardPartOfCard_NoRow_AsDecimal()
    var
        Pg: TestPage "LT GFI Cue Part Host";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 270), 'TextWord');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 271), 'TextNumber');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 272), 'CodeWord');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 273), 'CodeNumber');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 274), 'IntValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 275), 'IntZero');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 276), 'DecValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 277), 'DecBig');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 278), 'BoolValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 279), 'DayValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 280), 'BigValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 281), 'OptValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 282), 'AtValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 283), 'StampValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 284), 'GuidValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 285), 'KindValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 286), 'SpanValue');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 287), 'WideCodeWord');
        Assert.AreEqual('0', ReadCardPartOfCard(Pg, 288), 'WideIntValue');
        Pg.Close();
    end;

    // AsBoolean of each type with no row, on a CardPart shown by a Card (97735).
    [Test]
    procedure CardPartOfCard_NoRow_AsBoolean()
    var
        Pg: TestPage "LT GFI Cue Part Host";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 289), 'TextWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 290), 'TextNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 291), 'CodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 292), 'CodeNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 293), 'IntValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 294), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 295), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 296), 'DecBig');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 297), 'BoolValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 298), 'DayValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 299), 'BigValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 300), 'OptValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 301), 'AtValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 302), 'StampValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 303), 'GuidValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 304), 'KindValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 305), 'SpanValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 306), 'WideCodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadCardPartOfCard(Pg, 307), 'WideIntValue');
        Pg.Close();
    end;

    // AsDate of each type with no row, on a CardPart shown by a Card (97735).
    [Test]
    procedure CardPartOfCard_NoRow_AsDate()
    var
        Pg: TestPage "LT GFI Cue Part Host";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 308), 'TextWord');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 309), 'TextNumber');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 310), 'CodeWord');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 311), 'CodeNumber');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 312), 'IntValue');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 313), 'IntZero');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 314), 'DecValue');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 315), 'DecBig');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 316), 'BoolValue');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 317), 'DayValue');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 318), 'BigValue');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 319), 'OptValue');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 320), 'AtValue');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 321), 'StampValue');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 322), 'GuidValue');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 323), 'KindValue');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 324), 'SpanValue');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 325), 'WideCodeWord');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 326), 'WideIntValue');
        Pg.Close();
    end;

    // AsTime of each type with no row, on a CardPart shown by a Card (97735).
    [Test]
    procedure CardPartOfCard_NoRow_AsTime()
    var
        Pg: TestPage "LT GFI Cue Part Host";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 327), 'TextWord');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 328), 'TextNumber');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 329), 'CodeWord');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 330), 'CodeNumber');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 331), 'IntValue');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 332), 'IntZero');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 333), 'DecValue');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 334), 'DecBig');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 335), 'BoolValue');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 336), 'DayValue');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 337), 'BigValue');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 338), 'OptValue');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 339), 'AtValue');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 340), 'StampValue');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 341), 'GuidValue');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 342), 'KindValue');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 343), 'SpanValue');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 344), 'WideCodeWord');
        Assert.AreEqual('', ReadCardPartOfCard(Pg, 345), 'WideIntValue');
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
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 346), 'TextWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 347), 'TextWordBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 348), 'TextNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 349), 'TextNumberBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 350), 'CodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 351), 'CodeWordBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 352), 'CodeNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 353), 'CodeNumberBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 354), 'IntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 355), 'IntValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 356), 'IntZeroZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 357), 'IntZeroBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 358), 'DecValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 359), 'DecValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 360), 'DecBigZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 361), 'DecBigBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 362), 'BoolValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 363), 'BoolValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 364), 'DayValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 365), 'DayValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 366), 'BigValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 367), 'BigValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 368), 'OptValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 369), 'OptValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 370), 'AtValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 371), 'AtValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 372), 'StampValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 373), 'StampValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 374), 'GuidValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 375), 'GuidValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 376), 'KindValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 377), 'KindValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 378), 'SpanValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 379), 'SpanValueBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 380), 'WideCodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 381), 'WideCodeWordBlank');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 382), 'WideIntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''', ReadCardPartOfCard(Pg, 383), 'WideIntValueBlank');
        Pg.Close();
    end;

    // AssertEquals of the number 0 on a Text and a Code and of '0.00' on a Decimal with no row, on a CardPart shown by a Card (97735).
    [Test]
    procedure CardPartOfCard_NoRow_AssertEquals_Number()
    var
        Pg: TestPage "LT GFI Cue Part Host";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 384), 'TextWord');
        Assert.AreEqual('equal', ReadCardPartOfCard(Pg, 385), 'CodeWord');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0.00'', Actual = ''0''', ReadCardPartOfCard(Pg, 386), 'DecValueText');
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

    // AsDecimal of each type with no row, on a Card with every type in a wide cuegroup (97781).
    [Test]
    procedure WideCard_NoRow_AsDecimal()
    var
        Pg: TestPage "LT CTR Wide Cues";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('0', ReadWideCard(Pg, 254), 'TextWord');
        Assert.AreEqual('0', ReadWideCard(Pg, 255), 'TextNumber');
        Assert.AreEqual('0', ReadWideCard(Pg, 256), 'CodeWord');
        Assert.AreEqual('0', ReadWideCard(Pg, 257), 'CodeNumber');
        Assert.AreEqual('0', ReadWideCard(Pg, 258), 'IntValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 259), 'IntZero');
        Assert.AreEqual('0', ReadWideCard(Pg, 260), 'DecValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 261), 'DecBig');
        Assert.AreEqual('0', ReadWideCard(Pg, 262), 'BoolValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 263), 'DayValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 264), 'BigValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 265), 'OptValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 266), 'AtValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 267), 'StampValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 268), 'GuidValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 269), 'KindValue');
        Assert.AreEqual('0', ReadWideCard(Pg, 270), 'SpanValue');
        Pg.Close();
    end;

    // AsBoolean of each type with no row, on a Card with every type in a wide cuegroup (97781).
    [Test]
    procedure WideCard_NoRow_AsBoolean()
    var
        Pg: TestPage "LT CTR Wide Cues";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 271), 'TextWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 272), 'TextNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 273), 'CodeWord');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 274), 'CodeNumber');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 275), 'IntValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 276), 'IntZero');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 277), 'DecValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 278), 'DecBig');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 279), 'BoolValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 280), 'DayValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 281), 'BigValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 282), 'OptValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 283), 'AtValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 284), 'StampValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 285), 'GuidValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 286), 'KindValue');
        Assert.AreEqual('error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.', ReadWideCard(Pg, 287), 'SpanValue');
        Pg.Close();
    end;

    // AsDate of each type with no row, on a Card with every type in a wide cuegroup (97781).
    [Test]
    procedure WideCard_NoRow_AsDate()
    var
        Pg: TestPage "LT CTR Wide Cues";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('', ReadWideCard(Pg, 288), 'TextWord');
        Assert.AreEqual('', ReadWideCard(Pg, 289), 'TextNumber');
        Assert.AreEqual('', ReadWideCard(Pg, 290), 'CodeWord');
        Assert.AreEqual('', ReadWideCard(Pg, 291), 'CodeNumber');
        Assert.AreEqual('', ReadWideCard(Pg, 292), 'IntValue');
        Assert.AreEqual('', ReadWideCard(Pg, 293), 'IntZero');
        Assert.AreEqual('', ReadWideCard(Pg, 294), 'DecValue');
        Assert.AreEqual('', ReadWideCard(Pg, 295), 'DecBig');
        Assert.AreEqual('', ReadWideCard(Pg, 296), 'BoolValue');
        Assert.AreEqual('', ReadWideCard(Pg, 297), 'DayValue');
        Assert.AreEqual('', ReadWideCard(Pg, 298), 'BigValue');
        Assert.AreEqual('', ReadWideCard(Pg, 299), 'OptValue');
        Assert.AreEqual('', ReadWideCard(Pg, 300), 'AtValue');
        Assert.AreEqual('', ReadWideCard(Pg, 301), 'StampValue');
        Assert.AreEqual('', ReadWideCard(Pg, 302), 'GuidValue');
        Assert.AreEqual('', ReadWideCard(Pg, 303), 'KindValue');
        Assert.AreEqual('', ReadWideCard(Pg, 304), 'SpanValue');
        Pg.Close();
    end;

    // AsTime of each type with no row, on a Card with every type in a wide cuegroup (97781).
    [Test]
    procedure WideCard_NoRow_AsTime()
    var
        Pg: TestPage "LT CTR Wide Cues";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('', ReadWideCard(Pg, 305), 'TextWord');
        Assert.AreEqual('', ReadWideCard(Pg, 306), 'TextNumber');
        Assert.AreEqual('', ReadWideCard(Pg, 307), 'CodeWord');
        Assert.AreEqual('', ReadWideCard(Pg, 308), 'CodeNumber');
        Assert.AreEqual('', ReadWideCard(Pg, 309), 'IntValue');
        Assert.AreEqual('', ReadWideCard(Pg, 310), 'IntZero');
        Assert.AreEqual('', ReadWideCard(Pg, 311), 'DecValue');
        Assert.AreEqual('', ReadWideCard(Pg, 312), 'DecBig');
        Assert.AreEqual('', ReadWideCard(Pg, 313), 'BoolValue');
        Assert.AreEqual('', ReadWideCard(Pg, 314), 'DayValue');
        Assert.AreEqual('', ReadWideCard(Pg, 315), 'BigValue');
        Assert.AreEqual('', ReadWideCard(Pg, 316), 'OptValue');
        Assert.AreEqual('', ReadWideCard(Pg, 317), 'AtValue');
        Assert.AreEqual('', ReadWideCard(Pg, 318), 'StampValue');
        Assert.AreEqual('', ReadWideCard(Pg, 319), 'GuidValue');
        Assert.AreEqual('', ReadWideCard(Pg, 320), 'KindValue');
        Assert.AreEqual('', ReadWideCard(Pg, 321), 'SpanValue');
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
        Assert.AreEqual('equal', ReadWideCard(Pg, 322), 'TextWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''', ReadWideCard(Pg, 323), 'TextWordBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 324), 'TextNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''', ReadWideCard(Pg, 325), 'TextNumberBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 326), 'CodeWordZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''', ReadWideCard(Pg, 327), 'CodeWordBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 328), 'CodeNumberZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''', ReadWideCard(Pg, 329), 'CodeNumberBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 330), 'IntValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 331), 'IntValueBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 332), 'IntZeroZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''', ReadWideCard(Pg, 333), 'IntZeroBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 334), 'DecValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 335), 'DecValueBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 336), 'DecBigZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0''', ReadWideCard(Pg, 337), 'DecBigBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 338), 'BoolValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 339), 'BoolValueBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 340), 'DayValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 341), 'DayValueBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 342), 'BigValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 343), 'BigValueBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 344), 'OptValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 345), 'OptValueBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 346), 'AtValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 347), 'AtValueBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 348), 'StampValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 349), 'StampValueBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 350), 'GuidValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 351), 'GuidValueBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 352), 'KindValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 353), 'KindValueBlank');
        Assert.AreEqual('equal', ReadWideCard(Pg, 354), 'SpanValueZero');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''', ReadWideCard(Pg, 355), 'SpanValueBlank');
        Pg.Close();
    end;

    // AssertEquals of the number 0 on a Text and a Code and of '0.00' on a Decimal with no row, on a Card with every type in a wide cuegroup (97781).
    [Test]
    procedure WideCard_NoRow_AssertEquals_Number()
    var
        Pg: TestPage "LT CTR Wide Cues";
    begin
        Initialize(true);
        DeleteRow();
        Pg.OpenView();
        Assert.AreEqual('equal', ReadWideCard(Pg, 356), 'TextWord');
        Assert.AreEqual('equal', ReadWideCard(Pg, 357), 'CodeWord');
        Assert.AreEqual('error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0.00'', Actual = ''0''', ReadWideCard(Pg, 358), 'DecValueText');
        Pg.Close();
    end;

    [TryFunction]
    local procedure TryCard1(var Pg: TestPage "LT GFI Cue Types"; Cell: Integer; var Shown: Text)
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
        end;
    end;

    [TryFunction]
    local procedure TryCard2(var Pg: TestPage "LT GFI Cue Types"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryCard3(var Pg: TestPage "LT GFI Cue Types"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryCard4(var Pg: TestPage "LT GFI Cue Types"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryCard5(var Pg: TestPage "LT GFI Cue Types"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryCard6(var Pg: TestPage "LT GFI Cue Types"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryCard7(var Pg: TestPage "LT GFI Cue Types"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryCard8(var Pg: TestPage "LT GFI Cue Types"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
            306: Shown := Format(Pg.CueTextWord.AsDecimal(), 0, 9);
            307: Shown := Format(Pg.CueTextNumber.AsDecimal(), 0, 9);
            308: Shown := Format(Pg.CueCodeWord.AsDecimal(), 0, 9);
            309: Shown := Format(Pg.CueCodeNumber.AsDecimal(), 0, 9);
            310: Shown := Format(Pg.CueIntValue.AsDecimal(), 0, 9);
            311: Shown := Format(Pg.CueIntZero.AsDecimal(), 0, 9);
            312: Shown := Format(Pg.CueDecValue.AsDecimal(), 0, 9);
            313: Shown := Format(Pg.CueDecBig.AsDecimal(), 0, 9);
            314: Shown := Format(Pg.CueBoolValue.AsDecimal(), 0, 9);
            315: Shown := Format(Pg.CueDayValue.AsDecimal(), 0, 9);
            316: Shown := Format(Pg.CueBigValue.AsDecimal(), 0, 9);
            317: Shown := Format(Pg.CueOptValue.AsDecimal(), 0, 9);
            318: Shown := Format(Pg.CueAtValue.AsDecimal(), 0, 9);
            319: Shown := Format(Pg.CueStampValue.AsDecimal(), 0, 9);
            320: Shown := Format(Pg.CueGuidValue.AsDecimal(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryCard9(var Pg: TestPage "LT GFI Cue Types"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            321: Shown := Format(Pg.CueKindValue.AsDecimal(), 0, 9);
            322: Shown := Format(Pg.CueSpanValue.AsDecimal(), 0, 9);
            323: Shown := Format(Pg.WideCodeWord.AsDecimal(), 0, 9);
            324: Shown := Format(Pg.WideIntValue.AsDecimal(), 0, 9);
            325: Shown := Format(Pg.CueTextWord.AsBoolean(), 0, 9);
            326: Shown := Format(Pg.CueTextNumber.AsBoolean(), 0, 9);
            327: Shown := Format(Pg.CueCodeWord.AsBoolean(), 0, 9);
            328: Shown := Format(Pg.CueCodeNumber.AsBoolean(), 0, 9);
            329: Shown := Format(Pg.CueIntValue.AsBoolean(), 0, 9);
            330: Shown := Format(Pg.CueIntZero.AsBoolean(), 0, 9);
            331: Shown := Format(Pg.CueDecValue.AsBoolean(), 0, 9);
            332: Shown := Format(Pg.CueDecBig.AsBoolean(), 0, 9);
            333: Shown := Format(Pg.CueBoolValue.AsBoolean(), 0, 9);
            334: Shown := Format(Pg.CueDayValue.AsBoolean(), 0, 9);
            335: Shown := Format(Pg.CueBigValue.AsBoolean(), 0, 9);
            336: Shown := Format(Pg.CueOptValue.AsBoolean(), 0, 9);
            337: Shown := Format(Pg.CueAtValue.AsBoolean(), 0, 9);
            338: Shown := Format(Pg.CueStampValue.AsBoolean(), 0, 9);
            339: Shown := Format(Pg.CueGuidValue.AsBoolean(), 0, 9);
            340: Shown := Format(Pg.CueKindValue.AsBoolean(), 0, 9);
            341: Shown := Format(Pg.CueSpanValue.AsBoolean(), 0, 9);
            342: Shown := Format(Pg.WideCodeWord.AsBoolean(), 0, 9);
            343: Shown := Format(Pg.WideIntValue.AsBoolean(), 0, 9);
            344: Shown := Format(Pg.CueTextWord.AsDate(), 0, 9);
            345: Shown := Format(Pg.CueTextNumber.AsDate(), 0, 9);
            346: Shown := Format(Pg.CueCodeWord.AsDate(), 0, 9);
            347: Shown := Format(Pg.CueCodeNumber.AsDate(), 0, 9);
            348: Shown := Format(Pg.CueIntValue.AsDate(), 0, 9);
            349: Shown := Format(Pg.CueIntZero.AsDate(), 0, 9);
            350: Shown := Format(Pg.CueDecValue.AsDate(), 0, 9);
            351: Shown := Format(Pg.CueDecBig.AsDate(), 0, 9);
            352: Shown := Format(Pg.CueBoolValue.AsDate(), 0, 9);
            353: Shown := Format(Pg.CueDayValue.AsDate(), 0, 9);
            354: Shown := Format(Pg.CueBigValue.AsDate(), 0, 9);
            355: Shown := Format(Pg.CueOptValue.AsDate(), 0, 9);
            356: Shown := Format(Pg.CueAtValue.AsDate(), 0, 9);
            357: Shown := Format(Pg.CueStampValue.AsDate(), 0, 9);
            358: Shown := Format(Pg.CueGuidValue.AsDate(), 0, 9);
            359: Shown := Format(Pg.CueKindValue.AsDate(), 0, 9);
            360: Shown := Format(Pg.CueSpanValue.AsDate(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryCard10(var Pg: TestPage "LT GFI Cue Types"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            361: Shown := Format(Pg.WideCodeWord.AsDate(), 0, 9);
            362: Shown := Format(Pg.WideIntValue.AsDate(), 0, 9);
            363: Shown := Format(Pg.CueTextWord.AsTime(), 0, 9);
            364: Shown := Format(Pg.CueTextNumber.AsTime(), 0, 9);
            365: Shown := Format(Pg.CueCodeWord.AsTime(), 0, 9);
            366: Shown := Format(Pg.CueCodeNumber.AsTime(), 0, 9);
            367: Shown := Format(Pg.CueIntValue.AsTime(), 0, 9);
            368: Shown := Format(Pg.CueIntZero.AsTime(), 0, 9);
            369: Shown := Format(Pg.CueDecValue.AsTime(), 0, 9);
            370: Shown := Format(Pg.CueDecBig.AsTime(), 0, 9);
            371: Shown := Format(Pg.CueBoolValue.AsTime(), 0, 9);
            372: Shown := Format(Pg.CueDayValue.AsTime(), 0, 9);
            373: Shown := Format(Pg.CueBigValue.AsTime(), 0, 9);
            374: Shown := Format(Pg.CueOptValue.AsTime(), 0, 9);
            375: Shown := Format(Pg.CueAtValue.AsTime(), 0, 9);
            376: Shown := Format(Pg.CueStampValue.AsTime(), 0, 9);
            377: Shown := Format(Pg.CueGuidValue.AsTime(), 0, 9);
            378: Shown := Format(Pg.CueKindValue.AsTime(), 0, 9);
            379: Shown := Format(Pg.CueSpanValue.AsTime(), 0, 9);
            380: Shown := Format(Pg.WideCodeWord.AsTime(), 0, 9);
            381: Shown := Format(Pg.WideIntValue.AsTime(), 0, 9);
            382: Pg.CueTextWord.AssertEquals('0');
            383: Pg.CueTextWord.AssertEquals('');
            384: Pg.CueTextNumber.AssertEquals('0');
            385: Pg.CueTextNumber.AssertEquals('');
            386: Pg.CueCodeWord.AssertEquals('0');
            387: Pg.CueCodeWord.AssertEquals('');
            388: Pg.CueCodeNumber.AssertEquals('0');
            389: Pg.CueCodeNumber.AssertEquals('');
            390: Pg.CueIntValue.AssertEquals('0');
            391: Pg.CueIntValue.AssertEquals('');
            392: Pg.CueIntZero.AssertEquals('0');
            393: Pg.CueIntZero.AssertEquals('');
            394: Pg.CueDecValue.AssertEquals('0');
            395: Pg.CueDecValue.AssertEquals('');
            396: Pg.CueDecBig.AssertEquals('0');
            397: Pg.CueDecBig.AssertEquals('');
            398: Pg.CueBoolValue.AssertEquals('0');
            399: Pg.CueBoolValue.AssertEquals('');
            400: Pg.CueDayValue.AssertEquals('0');
        end;
    end;

    [TryFunction]
    local procedure TryCard11(var Pg: TestPage "LT GFI Cue Types"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            401: Pg.CueDayValue.AssertEquals('');
            402: Pg.CueBigValue.AssertEquals('0');
            403: Pg.CueBigValue.AssertEquals('');
            404: Pg.CueOptValue.AssertEquals('0');
            405: Pg.CueOptValue.AssertEquals('');
            406: Pg.CueAtValue.AssertEquals('0');
            407: Pg.CueAtValue.AssertEquals('');
            408: Pg.CueStampValue.AssertEquals('0');
            409: Pg.CueStampValue.AssertEquals('');
            410: Pg.CueGuidValue.AssertEquals('0');
            411: Pg.CueGuidValue.AssertEquals('');
            412: Pg.CueKindValue.AssertEquals('0');
            413: Pg.CueKindValue.AssertEquals('');
            414: Pg.CueSpanValue.AssertEquals('0');
            415: Pg.CueSpanValue.AssertEquals('');
            416: Pg.WideCodeWord.AssertEquals('0');
            417: Pg.WideCodeWord.AssertEquals('');
            418: Pg.WideIntValue.AssertEquals('0');
            419: Pg.WideIntValue.AssertEquals('');
            420: Pg.CueTextWord.AssertEquals(0);
            421: Pg.CueCodeWord.AssertEquals(0);
            422: Pg.CueDecValue.AssertEquals('0.00');
            423: Shown := Pg.CueTextWord.Value();
            424: Shown := Pg.CueTextNumber.Value();
            425: Shown := Pg.CueCodeWord.Value();
            426: Shown := Pg.CueCodeNumber.Value();
            427: Shown := Pg.CueIntValue.Value();
            428: Shown := Pg.CueIntZero.Value();
            429: Shown := Pg.CueDecValue.Value();
            430: Shown := Pg.CueDecBig.Value();
            431: Shown := Pg.CueBoolValue.Value();
            432: Shown := Pg.CueDayValue.Value();
            433: Shown := Pg.CueBigValue.Value();
            434: Shown := Pg.CueOptValue.Value();
            435: Shown := Pg.CueAtValue.Value();
            436: Shown := Pg.CueStampValue.Value();
            437: Shown := Pg.CueGuidValue.Value();
            438: Shown := Pg.CueKindValue.Value();
            439: Shown := Pg.CueSpanValue.Value();
            440: Shown := Pg.WideCodeWord.Value();
        end;
    end;

    [TryFunction]
    local procedure TryCard12(var Pg: TestPage "LT GFI Cue Types"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            441: Shown := Pg.WideIntValue.Value();
            442: Shown := Format(Pg.CueTextWord.AsInteger(), 0, 9);
            443: Shown := Format(Pg.CueTextNumber.AsInteger(), 0, 9);
            444: Shown := Format(Pg.CueCodeWord.AsInteger(), 0, 9);
            445: Shown := Format(Pg.CueCodeNumber.AsInteger(), 0, 9);
            446: Shown := Format(Pg.CueIntValue.AsInteger(), 0, 9);
            447: Shown := Format(Pg.CueIntZero.AsInteger(), 0, 9);
            448: Shown := Format(Pg.CueDecValue.AsInteger(), 0, 9);
            449: Shown := Format(Pg.CueDecBig.AsInteger(), 0, 9);
            450: Shown := Format(Pg.CueBoolValue.AsInteger(), 0, 9);
            451: Shown := Format(Pg.CueDayValue.AsInteger(), 0, 9);
            452: Shown := Format(Pg.CueBigValue.AsInteger(), 0, 9);
            453: Shown := Format(Pg.CueOptValue.AsInteger(), 0, 9);
            454: Shown := Format(Pg.CueAtValue.AsInteger(), 0, 9);
            455: Shown := Format(Pg.CueStampValue.AsInteger(), 0, 9);
            456: Shown := Format(Pg.CueGuidValue.AsInteger(), 0, 9);
            457: Shown := Format(Pg.CueKindValue.AsInteger(), 0, 9);
            458: Shown := Format(Pg.CueSpanValue.AsInteger(), 0, 9);
            459: Shown := Format(Pg.WideCodeWord.AsInteger(), 0, 9);
            460: Shown := Format(Pg.WideIntValue.AsInteger(), 0, 9);
            461: Shown := Format(Pg.CueTextWord.AsDecimal(), 0, 9);
            462: Shown := Format(Pg.CueTextNumber.AsDecimal(), 0, 9);
            463: Shown := Format(Pg.CueCodeWord.AsDecimal(), 0, 9);
            464: Shown := Format(Pg.CueCodeNumber.AsDecimal(), 0, 9);
            465: Shown := Format(Pg.CueIntValue.AsDecimal(), 0, 9);
            466: Shown := Format(Pg.CueIntZero.AsDecimal(), 0, 9);
            467: Shown := Format(Pg.CueDecValue.AsDecimal(), 0, 9);
            468: Shown := Format(Pg.CueDecBig.AsDecimal(), 0, 9);
            469: Shown := Format(Pg.CueBoolValue.AsDecimal(), 0, 9);
            470: Shown := Format(Pg.CueDayValue.AsDecimal(), 0, 9);
            471: Shown := Format(Pg.CueBigValue.AsDecimal(), 0, 9);
            472: Shown := Format(Pg.CueOptValue.AsDecimal(), 0, 9);
            473: Shown := Format(Pg.CueAtValue.AsDecimal(), 0, 9);
            474: Shown := Format(Pg.CueStampValue.AsDecimal(), 0, 9);
            475: Shown := Format(Pg.CueGuidValue.AsDecimal(), 0, 9);
            476: Shown := Format(Pg.CueKindValue.AsDecimal(), 0, 9);
            477: Shown := Format(Pg.CueSpanValue.AsDecimal(), 0, 9);
            478: Shown := Format(Pg.WideCodeWord.AsDecimal(), 0, 9);
            479: Shown := Format(Pg.WideIntValue.AsDecimal(), 0, 9);
            480: Shown := Format(Pg.CueTextWord.AsBoolean(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryCard13(var Pg: TestPage "LT GFI Cue Types"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            481: Shown := Format(Pg.CueTextNumber.AsBoolean(), 0, 9);
            482: Shown := Format(Pg.CueCodeWord.AsBoolean(), 0, 9);
            483: Shown := Format(Pg.CueCodeNumber.AsBoolean(), 0, 9);
            484: Shown := Format(Pg.CueIntValue.AsBoolean(), 0, 9);
            485: Shown := Format(Pg.CueIntZero.AsBoolean(), 0, 9);
            486: Shown := Format(Pg.CueDecValue.AsBoolean(), 0, 9);
            487: Shown := Format(Pg.CueDecBig.AsBoolean(), 0, 9);
            488: Shown := Format(Pg.CueBoolValue.AsBoolean(), 0, 9);
            489: Shown := Format(Pg.CueDayValue.AsBoolean(), 0, 9);
            490: Shown := Format(Pg.CueBigValue.AsBoolean(), 0, 9);
            491: Shown := Format(Pg.CueOptValue.AsBoolean(), 0, 9);
            492: Shown := Format(Pg.CueAtValue.AsBoolean(), 0, 9);
            493: Shown := Format(Pg.CueStampValue.AsBoolean(), 0, 9);
            494: Shown := Format(Pg.CueGuidValue.AsBoolean(), 0, 9);
            495: Shown := Format(Pg.CueKindValue.AsBoolean(), 0, 9);
            496: Shown := Format(Pg.CueSpanValue.AsBoolean(), 0, 9);
            497: Shown := Format(Pg.WideCodeWord.AsBoolean(), 0, 9);
            498: Shown := Format(Pg.WideIntValue.AsBoolean(), 0, 9);
            499: Shown := Format(Pg.CueTextWord.AsDate(), 0, 9);
            500: Shown := Format(Pg.CueTextNumber.AsDate(), 0, 9);
            501: Shown := Format(Pg.CueCodeWord.AsDate(), 0, 9);
            502: Shown := Format(Pg.CueCodeNumber.AsDate(), 0, 9);
            503: Shown := Format(Pg.CueIntValue.AsDate(), 0, 9);
            504: Shown := Format(Pg.CueIntZero.AsDate(), 0, 9);
            505: Shown := Format(Pg.CueDecValue.AsDate(), 0, 9);
            506: Shown := Format(Pg.CueDecBig.AsDate(), 0, 9);
            507: Shown := Format(Pg.CueBoolValue.AsDate(), 0, 9);
            508: Shown := Format(Pg.CueDayValue.AsDate(), 0, 9);
            509: Shown := Format(Pg.CueBigValue.AsDate(), 0, 9);
            510: Shown := Format(Pg.CueOptValue.AsDate(), 0, 9);
            511: Shown := Format(Pg.CueAtValue.AsDate(), 0, 9);
            512: Shown := Format(Pg.CueStampValue.AsDate(), 0, 9);
            513: Shown := Format(Pg.CueGuidValue.AsDate(), 0, 9);
            514: Shown := Format(Pg.CueKindValue.AsDate(), 0, 9);
            515: Shown := Format(Pg.CueSpanValue.AsDate(), 0, 9);
            516: Shown := Format(Pg.WideCodeWord.AsDate(), 0, 9);
            517: Shown := Format(Pg.WideIntValue.AsDate(), 0, 9);
            518: Shown := Format(Pg.CueTextWord.AsTime(), 0, 9);
            519: Shown := Format(Pg.CueTextNumber.AsTime(), 0, 9);
            520: Shown := Format(Pg.CueCodeWord.AsTime(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryCard14(var Pg: TestPage "LT GFI Cue Types"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            521: Shown := Format(Pg.CueCodeNumber.AsTime(), 0, 9);
            522: Shown := Format(Pg.CueIntValue.AsTime(), 0, 9);
            523: Shown := Format(Pg.CueIntZero.AsTime(), 0, 9);
            524: Shown := Format(Pg.CueDecValue.AsTime(), 0, 9);
            525: Shown := Format(Pg.CueDecBig.AsTime(), 0, 9);
            526: Shown := Format(Pg.CueBoolValue.AsTime(), 0, 9);
            527: Shown := Format(Pg.CueDayValue.AsTime(), 0, 9);
            528: Shown := Format(Pg.CueBigValue.AsTime(), 0, 9);
            529: Shown := Format(Pg.CueOptValue.AsTime(), 0, 9);
            530: Shown := Format(Pg.CueAtValue.AsTime(), 0, 9);
            531: Shown := Format(Pg.CueStampValue.AsTime(), 0, 9);
            532: Shown := Format(Pg.CueGuidValue.AsTime(), 0, 9);
            533: Shown := Format(Pg.CueKindValue.AsTime(), 0, 9);
            534: Shown := Format(Pg.CueSpanValue.AsTime(), 0, 9);
            535: Shown := Format(Pg.WideCodeWord.AsTime(), 0, 9);
            536: Shown := Format(Pg.WideIntValue.AsTime(), 0, 9);
            537: Pg.CueTextWord.AssertEquals('0');
            538: Pg.CueTextWord.AssertEquals('');
            539: Pg.CueTextNumber.AssertEquals('0');
            540: Pg.CueTextNumber.AssertEquals('');
            541: Pg.CueCodeWord.AssertEquals('0');
            542: Pg.CueCodeWord.AssertEquals('');
            543: Pg.CueCodeNumber.AssertEquals('0');
            544: Pg.CueCodeNumber.AssertEquals('');
            545: Pg.CueIntValue.AssertEquals('0');
            546: Pg.CueIntValue.AssertEquals('');
            547: Pg.CueIntZero.AssertEquals('0');
            548: Pg.CueIntZero.AssertEquals('');
            549: Pg.CueDecValue.AssertEquals('0');
            550: Pg.CueDecValue.AssertEquals('');
            551: Pg.CueDecBig.AssertEquals('0');
            552: Pg.CueDecBig.AssertEquals('');
            553: Pg.CueBoolValue.AssertEquals('0');
            554: Pg.CueBoolValue.AssertEquals('');
            555: Pg.CueDayValue.AssertEquals('0');
            556: Pg.CueDayValue.AssertEquals('');
            557: Pg.CueBigValue.AssertEquals('0');
            558: Pg.CueBigValue.AssertEquals('');
            559: Pg.CueOptValue.AssertEquals('0');
            560: Pg.CueOptValue.AssertEquals('');
        end;
    end;

    [TryFunction]
    local procedure TryCard15(var Pg: TestPage "LT GFI Cue Types"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            561: Pg.CueAtValue.AssertEquals('0');
            562: Pg.CueAtValue.AssertEquals('');
            563: Pg.CueStampValue.AssertEquals('0');
            564: Pg.CueStampValue.AssertEquals('');
            565: Pg.CueGuidValue.AssertEquals('0');
            566: Pg.CueGuidValue.AssertEquals('');
            567: Pg.CueKindValue.AssertEquals('0');
            568: Pg.CueKindValue.AssertEquals('');
            569: Pg.CueSpanValue.AssertEquals('0');
            570: Pg.CueSpanValue.AssertEquals('');
            571: Pg.WideCodeWord.AssertEquals('0');
            572: Pg.WideCodeWord.AssertEquals('');
            573: Pg.WideIntValue.AssertEquals('0');
            574: Pg.WideIntValue.AssertEquals('');
            575: Pg.CueTextWord.AssertEquals(0);
            576: Pg.CueCodeWord.AssertEquals(0);
            577: Pg.CueDecValue.AssertEquals('0.00');
            578: Shown := Pg.CueTextWord.Value();
            579: Shown := Pg.CueTextNumber.Value();
            580: Shown := Pg.CueCodeWord.Value();
            581: Shown := Pg.CueCodeNumber.Value();
            582: Shown := Pg.CueIntValue.Value();
            583: Shown := Pg.CueIntZero.Value();
            584: Shown := Pg.CueDecValue.Value();
            585: Shown := Pg.CueDecBig.Value();
            586: Shown := Pg.CueBoolValue.Value();
            587: Shown := Pg.CueDayValue.Value();
            588: Shown := Pg.CueBigValue.Value();
            589: Shown := Pg.CueOptValue.Value();
            590: Shown := Pg.CueAtValue.Value();
            591: Shown := Pg.CueStampValue.Value();
            592: Shown := Pg.CueGuidValue.Value();
            593: Shown := Pg.CueKindValue.Value();
            594: Shown := Pg.CueSpanValue.Value();
            595: Shown := Pg.WideCodeWord.Value();
            596: Shown := Pg.WideIntValue.Value();
            597: Shown := Format(Pg.CueTextWord.AsInteger(), 0, 9);
            598: Shown := Format(Pg.CueTextNumber.AsInteger(), 0, 9);
            599: Shown := Format(Pg.CueCodeWord.AsInteger(), 0, 9);
            600: Shown := Format(Pg.CueCodeNumber.AsInteger(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryCard16(var Pg: TestPage "LT GFI Cue Types"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            601: Shown := Format(Pg.CueIntValue.AsInteger(), 0, 9);
            602: Shown := Format(Pg.CueIntZero.AsInteger(), 0, 9);
            603: Shown := Format(Pg.CueDecValue.AsInteger(), 0, 9);
            604: Shown := Format(Pg.CueDecBig.AsInteger(), 0, 9);
            605: Shown := Format(Pg.CueBoolValue.AsInteger(), 0, 9);
            606: Shown := Format(Pg.CueDayValue.AsInteger(), 0, 9);
            607: Shown := Format(Pg.CueBigValue.AsInteger(), 0, 9);
            608: Shown := Format(Pg.CueOptValue.AsInteger(), 0, 9);
            609: Shown := Format(Pg.CueAtValue.AsInteger(), 0, 9);
            610: Shown := Format(Pg.CueStampValue.AsInteger(), 0, 9);
            611: Shown := Format(Pg.CueGuidValue.AsInteger(), 0, 9);
            612: Shown := Format(Pg.CueKindValue.AsInteger(), 0, 9);
            613: Shown := Format(Pg.CueSpanValue.AsInteger(), 0, 9);
            614: Shown := Format(Pg.WideCodeWord.AsInteger(), 0, 9);
            615: Shown := Format(Pg.WideIntValue.AsInteger(), 0, 9);
            616: Shown := Format(Pg.CueTextWord.AsDecimal(), 0, 9);
            617: Shown := Format(Pg.CueTextNumber.AsDecimal(), 0, 9);
            618: Shown := Format(Pg.CueCodeWord.AsDecimal(), 0, 9);
            619: Shown := Format(Pg.CueCodeNumber.AsDecimal(), 0, 9);
            620: Shown := Format(Pg.CueIntValue.AsDecimal(), 0, 9);
            621: Shown := Format(Pg.CueIntZero.AsDecimal(), 0, 9);
            622: Shown := Format(Pg.CueDecValue.AsDecimal(), 0, 9);
            623: Shown := Format(Pg.CueDecBig.AsDecimal(), 0, 9);
            624: Shown := Format(Pg.CueBoolValue.AsDecimal(), 0, 9);
            625: Shown := Format(Pg.CueDayValue.AsDecimal(), 0, 9);
            626: Shown := Format(Pg.CueBigValue.AsDecimal(), 0, 9);
            627: Shown := Format(Pg.CueOptValue.AsDecimal(), 0, 9);
            628: Shown := Format(Pg.CueAtValue.AsDecimal(), 0, 9);
            629: Shown := Format(Pg.CueStampValue.AsDecimal(), 0, 9);
            630: Shown := Format(Pg.CueGuidValue.AsDecimal(), 0, 9);
            631: Shown := Format(Pg.CueKindValue.AsDecimal(), 0, 9);
            632: Shown := Format(Pg.CueSpanValue.AsDecimal(), 0, 9);
            633: Shown := Format(Pg.WideCodeWord.AsDecimal(), 0, 9);
            634: Shown := Format(Pg.WideIntValue.AsDecimal(), 0, 9);
            635: Shown := Format(Pg.CueTextWord.AsBoolean(), 0, 9);
            636: Shown := Format(Pg.CueTextNumber.AsBoolean(), 0, 9);
            637: Shown := Format(Pg.CueCodeWord.AsBoolean(), 0, 9);
            638: Shown := Format(Pg.CueCodeNumber.AsBoolean(), 0, 9);
            639: Shown := Format(Pg.CueIntValue.AsBoolean(), 0, 9);
            640: Shown := Format(Pg.CueIntZero.AsBoolean(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryCard17(var Pg: TestPage "LT GFI Cue Types"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            641: Shown := Format(Pg.CueDecValue.AsBoolean(), 0, 9);
            642: Shown := Format(Pg.CueDecBig.AsBoolean(), 0, 9);
            643: Shown := Format(Pg.CueBoolValue.AsBoolean(), 0, 9);
            644: Shown := Format(Pg.CueDayValue.AsBoolean(), 0, 9);
            645: Shown := Format(Pg.CueBigValue.AsBoolean(), 0, 9);
            646: Shown := Format(Pg.CueOptValue.AsBoolean(), 0, 9);
            647: Shown := Format(Pg.CueAtValue.AsBoolean(), 0, 9);
            648: Shown := Format(Pg.CueStampValue.AsBoolean(), 0, 9);
            649: Shown := Format(Pg.CueGuidValue.AsBoolean(), 0, 9);
            650: Shown := Format(Pg.CueKindValue.AsBoolean(), 0, 9);
            651: Shown := Format(Pg.CueSpanValue.AsBoolean(), 0, 9);
            652: Shown := Format(Pg.WideCodeWord.AsBoolean(), 0, 9);
            653: Shown := Format(Pg.WideIntValue.AsBoolean(), 0, 9);
            654: Shown := Format(Pg.CueTextWord.AsDate(), 0, 9);
            655: Shown := Format(Pg.CueTextNumber.AsDate(), 0, 9);
            656: Shown := Format(Pg.CueCodeWord.AsDate(), 0, 9);
            657: Shown := Format(Pg.CueCodeNumber.AsDate(), 0, 9);
            658: Shown := Format(Pg.CueIntValue.AsDate(), 0, 9);
            659: Shown := Format(Pg.CueIntZero.AsDate(), 0, 9);
            660: Shown := Format(Pg.CueDecValue.AsDate(), 0, 9);
            661: Shown := Format(Pg.CueDecBig.AsDate(), 0, 9);
            662: Shown := Format(Pg.CueBoolValue.AsDate(), 0, 9);
            663: Shown := Format(Pg.CueDayValue.AsDate(), 0, 9);
            664: Shown := Format(Pg.CueBigValue.AsDate(), 0, 9);
            665: Shown := Format(Pg.CueOptValue.AsDate(), 0, 9);
            666: Shown := Format(Pg.CueAtValue.AsDate(), 0, 9);
            667: Shown := Format(Pg.CueStampValue.AsDate(), 0, 9);
            668: Shown := Format(Pg.CueGuidValue.AsDate(), 0, 9);
            669: Shown := Format(Pg.CueKindValue.AsDate(), 0, 9);
            670: Shown := Format(Pg.CueSpanValue.AsDate(), 0, 9);
            671: Shown := Format(Pg.WideCodeWord.AsDate(), 0, 9);
            672: Shown := Format(Pg.WideIntValue.AsDate(), 0, 9);
            673: Shown := Format(Pg.CueTextWord.AsTime(), 0, 9);
            674: Shown := Format(Pg.CueTextNumber.AsTime(), 0, 9);
            675: Shown := Format(Pg.CueCodeWord.AsTime(), 0, 9);
            676: Shown := Format(Pg.CueCodeNumber.AsTime(), 0, 9);
            677: Shown := Format(Pg.CueIntValue.AsTime(), 0, 9);
            678: Shown := Format(Pg.CueIntZero.AsTime(), 0, 9);
            679: Shown := Format(Pg.CueDecValue.AsTime(), 0, 9);
            680: Shown := Format(Pg.CueDecBig.AsTime(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryCard18(var Pg: TestPage "LT GFI Cue Types"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            681: Shown := Format(Pg.CueBoolValue.AsTime(), 0, 9);
            682: Shown := Format(Pg.CueDayValue.AsTime(), 0, 9);
            683: Shown := Format(Pg.CueBigValue.AsTime(), 0, 9);
            684: Shown := Format(Pg.CueOptValue.AsTime(), 0, 9);
            685: Shown := Format(Pg.CueAtValue.AsTime(), 0, 9);
            686: Shown := Format(Pg.CueStampValue.AsTime(), 0, 9);
            687: Shown := Format(Pg.CueGuidValue.AsTime(), 0, 9);
            688: Shown := Format(Pg.CueKindValue.AsTime(), 0, 9);
            689: Shown := Format(Pg.CueSpanValue.AsTime(), 0, 9);
            690: Shown := Format(Pg.WideCodeWord.AsTime(), 0, 9);
            691: Shown := Format(Pg.WideIntValue.AsTime(), 0, 9);
            692: Pg.CueTextWord.AssertEquals('0');
            693: Pg.CueTextWord.AssertEquals('');
            694: Pg.CueTextNumber.AssertEquals('0');
            695: Pg.CueTextNumber.AssertEquals('');
            696: Pg.CueCodeWord.AssertEquals('0');
            697: Pg.CueCodeWord.AssertEquals('');
            698: Pg.CueCodeNumber.AssertEquals('0');
            699: Pg.CueCodeNumber.AssertEquals('');
            700: Pg.CueIntValue.AssertEquals('0');
            701: Pg.CueIntValue.AssertEquals('');
            702: Pg.CueIntZero.AssertEquals('0');
            703: Pg.CueIntZero.AssertEquals('');
            704: Pg.CueDecValue.AssertEquals('0');
            705: Pg.CueDecValue.AssertEquals('');
            706: Pg.CueDecBig.AssertEquals('0');
            707: Pg.CueDecBig.AssertEquals('');
            708: Pg.CueBoolValue.AssertEquals('0');
            709: Pg.CueBoolValue.AssertEquals('');
            710: Pg.CueDayValue.AssertEquals('0');
            711: Pg.CueDayValue.AssertEquals('');
            712: Pg.CueBigValue.AssertEquals('0');
            713: Pg.CueBigValue.AssertEquals('');
            714: Pg.CueOptValue.AssertEquals('0');
            715: Pg.CueOptValue.AssertEquals('');
            716: Pg.CueAtValue.AssertEquals('0');
            717: Pg.CueAtValue.AssertEquals('');
            718: Pg.CueStampValue.AssertEquals('0');
            719: Pg.CueStampValue.AssertEquals('');
            720: Pg.CueGuidValue.AssertEquals('0');
        end;
    end;

    [TryFunction]
    local procedure TryCard19(var Pg: TestPage "LT GFI Cue Types"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            721: Pg.CueGuidValue.AssertEquals('');
            722: Pg.CueKindValue.AssertEquals('0');
            723: Pg.CueKindValue.AssertEquals('');
            724: Pg.CueSpanValue.AssertEquals('0');
            725: Pg.CueSpanValue.AssertEquals('');
            726: Pg.WideCodeWord.AssertEquals('0');
            727: Pg.WideCodeWord.AssertEquals('');
            728: Pg.WideIntValue.AssertEquals('0');
            729: Pg.WideIntValue.AssertEquals('');
            730: Pg.CueTextWord.AssertEquals(0);
            731: Pg.CueCodeWord.AssertEquals(0);
            732: Pg.CueDecValue.AssertEquals('0.00');
            733: Shown := Pg.CueTextWord.Value();
            734: Shown := Pg.CueTextNumber.Value();
            735: Shown := Pg.CueCodeWord.Value();
            736: Shown := Pg.CueCodeNumber.Value();
            737: Shown := Pg.CueIntValue.Value();
            738: Shown := Pg.CueIntZero.Value();
            739: Shown := Pg.CueDecValue.Value();
            740: Shown := Pg.CueDecBig.Value();
            741: Shown := Pg.CueBoolValue.Value();
            742: Shown := Pg.CueDayValue.Value();
            743: Shown := Pg.CueBigValue.Value();
            744: Shown := Pg.CueOptValue.Value();
            745: Shown := Pg.CueAtValue.Value();
            746: Shown := Pg.CueStampValue.Value();
            747: Shown := Pg.CueGuidValue.Value();
            748: Shown := Pg.CueKindValue.Value();
            749: Shown := Pg.CueSpanValue.Value();
            750: Shown := Pg.WideCodeWord.Value();
            751: Shown := Pg.WideIntValue.Value();
            752: Shown := Format(Pg.CueTextWord.AsInteger(), 0, 9);
            753: Shown := Format(Pg.CueTextNumber.AsInteger(), 0, 9);
            754: Shown := Format(Pg.CueCodeWord.AsInteger(), 0, 9);
            755: Shown := Format(Pg.CueCodeNumber.AsInteger(), 0, 9);
            756: Shown := Format(Pg.CueIntValue.AsInteger(), 0, 9);
            757: Shown := Format(Pg.CueIntZero.AsInteger(), 0, 9);
            758: Shown := Format(Pg.CueDecValue.AsInteger(), 0, 9);
            759: Shown := Format(Pg.CueDecBig.AsInteger(), 0, 9);
            760: Shown := Format(Pg.CueBoolValue.AsInteger(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryCard20(var Pg: TestPage "LT GFI Cue Types"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            761: Shown := Format(Pg.CueDayValue.AsInteger(), 0, 9);
            762: Shown := Format(Pg.CueBigValue.AsInteger(), 0, 9);
            763: Shown := Format(Pg.CueOptValue.AsInteger(), 0, 9);
            764: Shown := Format(Pg.CueAtValue.AsInteger(), 0, 9);
            765: Shown := Format(Pg.CueStampValue.AsInteger(), 0, 9);
            766: Shown := Format(Pg.CueGuidValue.AsInteger(), 0, 9);
            767: Shown := Format(Pg.CueKindValue.AsInteger(), 0, 9);
            768: Shown := Format(Pg.CueSpanValue.AsInteger(), 0, 9);
            769: Shown := Format(Pg.WideCodeWord.AsInteger(), 0, 9);
            770: Shown := Format(Pg.WideIntValue.AsInteger(), 0, 9);
            771: Shown := Format(Pg.CueTextWord.AsDecimal(), 0, 9);
            772: Shown := Format(Pg.CueTextNumber.AsDecimal(), 0, 9);
            773: Shown := Format(Pg.CueCodeWord.AsDecimal(), 0, 9);
            774: Shown := Format(Pg.CueCodeNumber.AsDecimal(), 0, 9);
            775: Shown := Format(Pg.CueIntValue.AsDecimal(), 0, 9);
            776: Shown := Format(Pg.CueIntZero.AsDecimal(), 0, 9);
            777: Shown := Format(Pg.CueDecValue.AsDecimal(), 0, 9);
            778: Shown := Format(Pg.CueDecBig.AsDecimal(), 0, 9);
            779: Shown := Format(Pg.CueBoolValue.AsDecimal(), 0, 9);
            780: Shown := Format(Pg.CueDayValue.AsDecimal(), 0, 9);
            781: Shown := Format(Pg.CueBigValue.AsDecimal(), 0, 9);
            782: Shown := Format(Pg.CueOptValue.AsDecimal(), 0, 9);
            783: Shown := Format(Pg.CueAtValue.AsDecimal(), 0, 9);
            784: Shown := Format(Pg.CueStampValue.AsDecimal(), 0, 9);
            785: Shown := Format(Pg.CueGuidValue.AsDecimal(), 0, 9);
            786: Shown := Format(Pg.CueKindValue.AsDecimal(), 0, 9);
            787: Shown := Format(Pg.CueSpanValue.AsDecimal(), 0, 9);
            788: Shown := Format(Pg.WideCodeWord.AsDecimal(), 0, 9);
            789: Shown := Format(Pg.WideIntValue.AsDecimal(), 0, 9);
            790: Shown := Format(Pg.CueTextWord.AsBoolean(), 0, 9);
            791: Shown := Format(Pg.CueTextNumber.AsBoolean(), 0, 9);
            792: Shown := Format(Pg.CueCodeWord.AsBoolean(), 0, 9);
            793: Shown := Format(Pg.CueCodeNumber.AsBoolean(), 0, 9);
            794: Shown := Format(Pg.CueIntValue.AsBoolean(), 0, 9);
            795: Shown := Format(Pg.CueIntZero.AsBoolean(), 0, 9);
            796: Shown := Format(Pg.CueDecValue.AsBoolean(), 0, 9);
            797: Shown := Format(Pg.CueDecBig.AsBoolean(), 0, 9);
            798: Shown := Format(Pg.CueBoolValue.AsBoolean(), 0, 9);
            799: Shown := Format(Pg.CueDayValue.AsBoolean(), 0, 9);
            800: Shown := Format(Pg.CueBigValue.AsBoolean(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryCard21(var Pg: TestPage "LT GFI Cue Types"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            801: Shown := Format(Pg.CueOptValue.AsBoolean(), 0, 9);
            802: Shown := Format(Pg.CueAtValue.AsBoolean(), 0, 9);
            803: Shown := Format(Pg.CueStampValue.AsBoolean(), 0, 9);
            804: Shown := Format(Pg.CueGuidValue.AsBoolean(), 0, 9);
            805: Shown := Format(Pg.CueKindValue.AsBoolean(), 0, 9);
            806: Shown := Format(Pg.CueSpanValue.AsBoolean(), 0, 9);
            807: Shown := Format(Pg.WideCodeWord.AsBoolean(), 0, 9);
            808: Shown := Format(Pg.WideIntValue.AsBoolean(), 0, 9);
            809: Shown := Format(Pg.CueTextWord.AsDate(), 0, 9);
            810: Shown := Format(Pg.CueTextNumber.AsDate(), 0, 9);
            811: Shown := Format(Pg.CueCodeWord.AsDate(), 0, 9);
            812: Shown := Format(Pg.CueCodeNumber.AsDate(), 0, 9);
            813: Shown := Format(Pg.CueIntValue.AsDate(), 0, 9);
            814: Shown := Format(Pg.CueIntZero.AsDate(), 0, 9);
            815: Shown := Format(Pg.CueDecValue.AsDate(), 0, 9);
            816: Shown := Format(Pg.CueDecBig.AsDate(), 0, 9);
            817: Shown := Format(Pg.CueBoolValue.AsDate(), 0, 9);
            818: Shown := Format(Pg.CueDayValue.AsDate(), 0, 9);
            819: Shown := Format(Pg.CueBigValue.AsDate(), 0, 9);
            820: Shown := Format(Pg.CueOptValue.AsDate(), 0, 9);
            821: Shown := Format(Pg.CueAtValue.AsDate(), 0, 9);
            822: Shown := Format(Pg.CueStampValue.AsDate(), 0, 9);
            823: Shown := Format(Pg.CueGuidValue.AsDate(), 0, 9);
            824: Shown := Format(Pg.CueKindValue.AsDate(), 0, 9);
            825: Shown := Format(Pg.CueSpanValue.AsDate(), 0, 9);
            826: Shown := Format(Pg.WideCodeWord.AsDate(), 0, 9);
            827: Shown := Format(Pg.WideIntValue.AsDate(), 0, 9);
            828: Shown := Format(Pg.CueTextWord.AsTime(), 0, 9);
            829: Shown := Format(Pg.CueTextNumber.AsTime(), 0, 9);
            830: Shown := Format(Pg.CueCodeWord.AsTime(), 0, 9);
            831: Shown := Format(Pg.CueCodeNumber.AsTime(), 0, 9);
            832: Shown := Format(Pg.CueIntValue.AsTime(), 0, 9);
            833: Shown := Format(Pg.CueIntZero.AsTime(), 0, 9);
            834: Shown := Format(Pg.CueDecValue.AsTime(), 0, 9);
            835: Shown := Format(Pg.CueDecBig.AsTime(), 0, 9);
            836: Shown := Format(Pg.CueBoolValue.AsTime(), 0, 9);
            837: Shown := Format(Pg.CueDayValue.AsTime(), 0, 9);
            838: Shown := Format(Pg.CueBigValue.AsTime(), 0, 9);
            839: Shown := Format(Pg.CueOptValue.AsTime(), 0, 9);
            840: Shown := Format(Pg.CueAtValue.AsTime(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryCard22(var Pg: TestPage "LT GFI Cue Types"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            841: Shown := Format(Pg.CueStampValue.AsTime(), 0, 9);
            842: Shown := Format(Pg.CueGuidValue.AsTime(), 0, 9);
            843: Shown := Format(Pg.CueKindValue.AsTime(), 0, 9);
            844: Shown := Format(Pg.CueSpanValue.AsTime(), 0, 9);
            845: Shown := Format(Pg.WideCodeWord.AsTime(), 0, 9);
            846: Shown := Format(Pg.WideIntValue.AsTime(), 0, 9);
            847: Pg.CueTextWord.AssertEquals('0');
            848: Pg.CueTextWord.AssertEquals('');
            849: Pg.CueTextNumber.AssertEquals('0');
            850: Pg.CueTextNumber.AssertEquals('');
            851: Pg.CueCodeWord.AssertEquals('0');
            852: Pg.CueCodeWord.AssertEquals('');
            853: Pg.CueCodeNumber.AssertEquals('0');
            854: Pg.CueCodeNumber.AssertEquals('');
            855: Pg.CueIntValue.AssertEquals('0');
            856: Pg.CueIntValue.AssertEquals('');
            857: Pg.CueIntZero.AssertEquals('0');
            858: Pg.CueIntZero.AssertEquals('');
            859: Pg.CueDecValue.AssertEquals('0');
            860: Pg.CueDecValue.AssertEquals('');
            861: Pg.CueDecBig.AssertEquals('0');
            862: Pg.CueDecBig.AssertEquals('');
            863: Pg.CueBoolValue.AssertEquals('0');
            864: Pg.CueBoolValue.AssertEquals('');
            865: Pg.CueDayValue.AssertEquals('0');
            866: Pg.CueDayValue.AssertEquals('');
            867: Pg.CueBigValue.AssertEquals('0');
            868: Pg.CueBigValue.AssertEquals('');
            869: Pg.CueOptValue.AssertEquals('0');
            870: Pg.CueOptValue.AssertEquals('');
            871: Pg.CueAtValue.AssertEquals('0');
            872: Pg.CueAtValue.AssertEquals('');
            873: Pg.CueStampValue.AssertEquals('0');
            874: Pg.CueStampValue.AssertEquals('');
            875: Pg.CueGuidValue.AssertEquals('0');
            876: Pg.CueGuidValue.AssertEquals('');
            877: Pg.CueKindValue.AssertEquals('0');
            878: Pg.CueKindValue.AssertEquals('');
            879: Pg.CueSpanValue.AssertEquals('0');
            880: Pg.CueSpanValue.AssertEquals('');
        end;
    end;

    [TryFunction]
    local procedure TryCard23(var Pg: TestPage "LT GFI Cue Types"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            881: Pg.WideCodeWord.AssertEquals('0');
            882: Pg.WideCodeWord.AssertEquals('');
            883: Pg.WideIntValue.AssertEquals('0');
            884: Pg.WideIntValue.AssertEquals('');
            885: Pg.CueTextWord.AssertEquals(0);
            886: Pg.CueCodeWord.AssertEquals(0);
            887: Pg.CueIntValue.AssertEquals(0);
            888: Pg.CueDecValue.AssertEquals(0);
            889: Pg.CueOptValue.AssertEquals(0);
            890: Pg.CueKindValue.AssertEquals(0);
            891: Pg.CueDecValue.AssertEquals('0.00');
            892: Pg.CueIntValue.AssertEquals(1);
            893: Pg.CueOptValue.AssertEquals(1);
        end;
    end;

    local procedure ReadCard(var Pg: TestPage "LT GFI Cue Types"; Cell: Integer): Text
    var
        Shown: Text;
        Done: Boolean;
    begin
        ClearLastError();
        case (Cell - 1) div 40 of
            0: Done := TryCard1(Pg, Cell, Shown);
            1: Done := TryCard2(Pg, Cell, Shown);
            2: Done := TryCard3(Pg, Cell, Shown);
            3: Done := TryCard4(Pg, Cell, Shown);
            4: Done := TryCard5(Pg, Cell, Shown);
            5: Done := TryCard6(Pg, Cell, Shown);
            6: Done := TryCard7(Pg, Cell, Shown);
            7: Done := TryCard8(Pg, Cell, Shown);
            8: Done := TryCard9(Pg, Cell, Shown);
            9: Done := TryCard10(Pg, Cell, Shown);
            10: Done := TryCard11(Pg, Cell, Shown);
            11: Done := TryCard12(Pg, Cell, Shown);
            12: Done := TryCard13(Pg, Cell, Shown);
            13: Done := TryCard14(Pg, Cell, Shown);
            14: Done := TryCard15(Pg, Cell, Shown);
            15: Done := TryCard16(Pg, Cell, Shown);
            16: Done := TryCard17(Pg, Cell, Shown);
            17: Done := TryCard18(Pg, Cell, Shown);
            18: Done := TryCard19(Pg, Cell, Shown);
            19: Done := TryCard20(Pg, Cell, Shown);
            20: Done := TryCard21(Pg, Cell, Shown);
            21: Done := TryCard22(Pg, Cell, Shown);
            22: Done := TryCard23(Pg, Cell, Shown);
        end;
        if Done then
            exit(Shown);
        exit(Failure());
    end;

    [TryFunction]
    local procedure TryCardPart1(var Pg: TestPage "LT GFI Cue Part"; Cell: Integer; var Shown: Text)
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
        end;
    end;

    [TryFunction]
    local procedure TryCardPart2(var Pg: TestPage "LT GFI Cue Part"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryCardPart3(var Pg: TestPage "LT GFI Cue Part"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryCardPart4(var Pg: TestPage "LT GFI Cue Part"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryCardPart5(var Pg: TestPage "LT GFI Cue Part"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryCardPart6(var Pg: TestPage "LT GFI Cue Part"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryCardPart7(var Pg: TestPage "LT GFI Cue Part"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
            270: Shown := Format(Pg.CueTextWord.AsDecimal(), 0, 9);
            271: Shown := Format(Pg.CueTextNumber.AsDecimal(), 0, 9);
            272: Shown := Format(Pg.CueCodeWord.AsDecimal(), 0, 9);
            273: Shown := Format(Pg.CueCodeNumber.AsDecimal(), 0, 9);
            274: Shown := Format(Pg.CueIntValue.AsDecimal(), 0, 9);
            275: Shown := Format(Pg.CueIntZero.AsDecimal(), 0, 9);
            276: Shown := Format(Pg.CueDecValue.AsDecimal(), 0, 9);
            277: Shown := Format(Pg.CueDecBig.AsDecimal(), 0, 9);
            278: Shown := Format(Pg.CueBoolValue.AsDecimal(), 0, 9);
            279: Shown := Format(Pg.CueDayValue.AsDecimal(), 0, 9);
            280: Shown := Format(Pg.CueBigValue.AsDecimal(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryCardPart8(var Pg: TestPage "LT GFI Cue Part"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            281: Shown := Format(Pg.CueOptValue.AsDecimal(), 0, 9);
            282: Shown := Format(Pg.CueAtValue.AsDecimal(), 0, 9);
            283: Shown := Format(Pg.CueStampValue.AsDecimal(), 0, 9);
            284: Shown := Format(Pg.CueGuidValue.AsDecimal(), 0, 9);
            285: Shown := Format(Pg.CueKindValue.AsDecimal(), 0, 9);
            286: Shown := Format(Pg.CueSpanValue.AsDecimal(), 0, 9);
            287: Shown := Format(Pg.WideCodeWord.AsDecimal(), 0, 9);
            288: Shown := Format(Pg.WideIntValue.AsDecimal(), 0, 9);
            289: Shown := Format(Pg.CueTextWord.AsBoolean(), 0, 9);
            290: Shown := Format(Pg.CueTextNumber.AsBoolean(), 0, 9);
            291: Shown := Format(Pg.CueCodeWord.AsBoolean(), 0, 9);
            292: Shown := Format(Pg.CueCodeNumber.AsBoolean(), 0, 9);
            293: Shown := Format(Pg.CueIntValue.AsBoolean(), 0, 9);
            294: Shown := Format(Pg.CueIntZero.AsBoolean(), 0, 9);
            295: Shown := Format(Pg.CueDecValue.AsBoolean(), 0, 9);
            296: Shown := Format(Pg.CueDecBig.AsBoolean(), 0, 9);
            297: Shown := Format(Pg.CueBoolValue.AsBoolean(), 0, 9);
            298: Shown := Format(Pg.CueDayValue.AsBoolean(), 0, 9);
            299: Shown := Format(Pg.CueBigValue.AsBoolean(), 0, 9);
            300: Shown := Format(Pg.CueOptValue.AsBoolean(), 0, 9);
            301: Shown := Format(Pg.CueAtValue.AsBoolean(), 0, 9);
            302: Shown := Format(Pg.CueStampValue.AsBoolean(), 0, 9);
            303: Shown := Format(Pg.CueGuidValue.AsBoolean(), 0, 9);
            304: Shown := Format(Pg.CueKindValue.AsBoolean(), 0, 9);
            305: Shown := Format(Pg.CueSpanValue.AsBoolean(), 0, 9);
            306: Shown := Format(Pg.WideCodeWord.AsBoolean(), 0, 9);
            307: Shown := Format(Pg.WideIntValue.AsBoolean(), 0, 9);
            308: Shown := Format(Pg.CueTextWord.AsDate(), 0, 9);
            309: Shown := Format(Pg.CueTextNumber.AsDate(), 0, 9);
            310: Shown := Format(Pg.CueCodeWord.AsDate(), 0, 9);
            311: Shown := Format(Pg.CueCodeNumber.AsDate(), 0, 9);
            312: Shown := Format(Pg.CueIntValue.AsDate(), 0, 9);
            313: Shown := Format(Pg.CueIntZero.AsDate(), 0, 9);
            314: Shown := Format(Pg.CueDecValue.AsDate(), 0, 9);
            315: Shown := Format(Pg.CueDecBig.AsDate(), 0, 9);
            316: Shown := Format(Pg.CueBoolValue.AsDate(), 0, 9);
            317: Shown := Format(Pg.CueDayValue.AsDate(), 0, 9);
            318: Shown := Format(Pg.CueBigValue.AsDate(), 0, 9);
            319: Shown := Format(Pg.CueOptValue.AsDate(), 0, 9);
            320: Shown := Format(Pg.CueAtValue.AsDate(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryCardPart9(var Pg: TestPage "LT GFI Cue Part"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            321: Shown := Format(Pg.CueStampValue.AsDate(), 0, 9);
            322: Shown := Format(Pg.CueGuidValue.AsDate(), 0, 9);
            323: Shown := Format(Pg.CueKindValue.AsDate(), 0, 9);
            324: Shown := Format(Pg.CueSpanValue.AsDate(), 0, 9);
            325: Shown := Format(Pg.WideCodeWord.AsDate(), 0, 9);
            326: Shown := Format(Pg.WideIntValue.AsDate(), 0, 9);
            327: Shown := Format(Pg.CueTextWord.AsTime(), 0, 9);
            328: Shown := Format(Pg.CueTextNumber.AsTime(), 0, 9);
            329: Shown := Format(Pg.CueCodeWord.AsTime(), 0, 9);
            330: Shown := Format(Pg.CueCodeNumber.AsTime(), 0, 9);
            331: Shown := Format(Pg.CueIntValue.AsTime(), 0, 9);
            332: Shown := Format(Pg.CueIntZero.AsTime(), 0, 9);
            333: Shown := Format(Pg.CueDecValue.AsTime(), 0, 9);
            334: Shown := Format(Pg.CueDecBig.AsTime(), 0, 9);
            335: Shown := Format(Pg.CueBoolValue.AsTime(), 0, 9);
            336: Shown := Format(Pg.CueDayValue.AsTime(), 0, 9);
            337: Shown := Format(Pg.CueBigValue.AsTime(), 0, 9);
            338: Shown := Format(Pg.CueOptValue.AsTime(), 0, 9);
            339: Shown := Format(Pg.CueAtValue.AsTime(), 0, 9);
            340: Shown := Format(Pg.CueStampValue.AsTime(), 0, 9);
            341: Shown := Format(Pg.CueGuidValue.AsTime(), 0, 9);
            342: Shown := Format(Pg.CueKindValue.AsTime(), 0, 9);
            343: Shown := Format(Pg.CueSpanValue.AsTime(), 0, 9);
            344: Shown := Format(Pg.WideCodeWord.AsTime(), 0, 9);
            345: Shown := Format(Pg.WideIntValue.AsTime(), 0, 9);
            346: Pg.CueTextWord.AssertEquals('0');
            347: Pg.CueTextWord.AssertEquals('');
            348: Pg.CueTextNumber.AssertEquals('0');
            349: Pg.CueTextNumber.AssertEquals('');
            350: Pg.CueCodeWord.AssertEquals('0');
            351: Pg.CueCodeWord.AssertEquals('');
            352: Pg.CueCodeNumber.AssertEquals('0');
            353: Pg.CueCodeNumber.AssertEquals('');
            354: Pg.CueIntValue.AssertEquals('0');
            355: Pg.CueIntValue.AssertEquals('');
            356: Pg.CueIntZero.AssertEquals('0');
            357: Pg.CueIntZero.AssertEquals('');
            358: Pg.CueDecValue.AssertEquals('0');
            359: Pg.CueDecValue.AssertEquals('');
            360: Pg.CueDecBig.AssertEquals('0');
        end;
    end;

    [TryFunction]
    local procedure TryCardPart10(var Pg: TestPage "LT GFI Cue Part"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            361: Pg.CueDecBig.AssertEquals('');
            362: Pg.CueBoolValue.AssertEquals('0');
            363: Pg.CueBoolValue.AssertEquals('');
            364: Pg.CueDayValue.AssertEquals('0');
            365: Pg.CueDayValue.AssertEquals('');
            366: Pg.CueBigValue.AssertEquals('0');
            367: Pg.CueBigValue.AssertEquals('');
            368: Pg.CueOptValue.AssertEquals('0');
            369: Pg.CueOptValue.AssertEquals('');
            370: Pg.CueAtValue.AssertEquals('0');
            371: Pg.CueAtValue.AssertEquals('');
            372: Pg.CueStampValue.AssertEquals('0');
            373: Pg.CueStampValue.AssertEquals('');
            374: Pg.CueGuidValue.AssertEquals('0');
            375: Pg.CueGuidValue.AssertEquals('');
            376: Pg.CueKindValue.AssertEquals('0');
            377: Pg.CueKindValue.AssertEquals('');
            378: Pg.CueSpanValue.AssertEquals('0');
            379: Pg.CueSpanValue.AssertEquals('');
            380: Pg.WideCodeWord.AssertEquals('0');
            381: Pg.WideCodeWord.AssertEquals('');
            382: Pg.WideIntValue.AssertEquals('0');
            383: Pg.WideIntValue.AssertEquals('');
            384: Pg.CueTextWord.AssertEquals(0);
            385: Pg.CueCodeWord.AssertEquals(0);
            386: Pg.CueDecValue.AssertEquals('0.00');
        end;
    end;

    local procedure ReadCardPart(var Pg: TestPage "LT GFI Cue Part"; Cell: Integer): Text
    var
        Shown: Text;
        Done: Boolean;
    begin
        ClearLastError();
        case (Cell - 1) div 40 of
            0: Done := TryCardPart1(Pg, Cell, Shown);
            1: Done := TryCardPart2(Pg, Cell, Shown);
            2: Done := TryCardPart3(Pg, Cell, Shown);
            3: Done := TryCardPart4(Pg, Cell, Shown);
            4: Done := TryCardPart5(Pg, Cell, Shown);
            5: Done := TryCardPart6(Pg, Cell, Shown);
            6: Done := TryCardPart7(Pg, Cell, Shown);
            7: Done := TryCardPart8(Pg, Cell, Shown);
            8: Done := TryCardPart9(Pg, Cell, Shown);
            9: Done := TryCardPart10(Pg, Cell, Shown);
        end;
        if Done then
            exit(Shown);
        exit(Failure());
    end;

    [TryFunction]
    local procedure TryListPart1(var Pg: TestPage "LT GFI Cue List Part"; Cell: Integer; var Shown: Text)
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
        end;
    end;

    [TryFunction]
    local procedure TryListPart2(var Pg: TestPage "LT GFI Cue List Part"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryListPart3(var Pg: TestPage "LT GFI Cue List Part"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryListPart4(var Pg: TestPage "LT GFI Cue List Part"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryListPart5(var Pg: TestPage "LT GFI Cue List Part"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryListPart6(var Pg: TestPage "LT GFI Cue List Part"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryListPart7(var Pg: TestPage "LT GFI Cue List Part"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
            270: Shown := Format(Pg.CueTextWord.AsDecimal(), 0, 9);
            271: Shown := Format(Pg.CueTextNumber.AsDecimal(), 0, 9);
            272: Shown := Format(Pg.CueCodeWord.AsDecimal(), 0, 9);
            273: Shown := Format(Pg.CueCodeNumber.AsDecimal(), 0, 9);
            274: Shown := Format(Pg.CueIntValue.AsDecimal(), 0, 9);
            275: Shown := Format(Pg.CueIntZero.AsDecimal(), 0, 9);
            276: Shown := Format(Pg.CueDecValue.AsDecimal(), 0, 9);
            277: Shown := Format(Pg.CueDecBig.AsDecimal(), 0, 9);
            278: Shown := Format(Pg.CueBoolValue.AsDecimal(), 0, 9);
            279: Shown := Format(Pg.CueDayValue.AsDecimal(), 0, 9);
            280: Shown := Format(Pg.CueBigValue.AsDecimal(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryListPart8(var Pg: TestPage "LT GFI Cue List Part"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            281: Shown := Format(Pg.CueOptValue.AsDecimal(), 0, 9);
            282: Shown := Format(Pg.CueAtValue.AsDecimal(), 0, 9);
            283: Shown := Format(Pg.CueStampValue.AsDecimal(), 0, 9);
            284: Shown := Format(Pg.CueGuidValue.AsDecimal(), 0, 9);
            285: Shown := Format(Pg.CueKindValue.AsDecimal(), 0, 9);
            286: Shown := Format(Pg.CueSpanValue.AsDecimal(), 0, 9);
            287: Shown := Format(Pg.WideCodeWord.AsDecimal(), 0, 9);
            288: Shown := Format(Pg.WideIntValue.AsDecimal(), 0, 9);
            289: Shown := Format(Pg.CueTextWord.AsBoolean(), 0, 9);
            290: Shown := Format(Pg.CueTextNumber.AsBoolean(), 0, 9);
            291: Shown := Format(Pg.CueCodeWord.AsBoolean(), 0, 9);
            292: Shown := Format(Pg.CueCodeNumber.AsBoolean(), 0, 9);
            293: Shown := Format(Pg.CueIntValue.AsBoolean(), 0, 9);
            294: Shown := Format(Pg.CueIntZero.AsBoolean(), 0, 9);
            295: Shown := Format(Pg.CueDecValue.AsBoolean(), 0, 9);
            296: Shown := Format(Pg.CueDecBig.AsBoolean(), 0, 9);
            297: Shown := Format(Pg.CueBoolValue.AsBoolean(), 0, 9);
            298: Shown := Format(Pg.CueDayValue.AsBoolean(), 0, 9);
            299: Shown := Format(Pg.CueBigValue.AsBoolean(), 0, 9);
            300: Shown := Format(Pg.CueOptValue.AsBoolean(), 0, 9);
            301: Shown := Format(Pg.CueAtValue.AsBoolean(), 0, 9);
            302: Shown := Format(Pg.CueStampValue.AsBoolean(), 0, 9);
            303: Shown := Format(Pg.CueGuidValue.AsBoolean(), 0, 9);
            304: Shown := Format(Pg.CueKindValue.AsBoolean(), 0, 9);
            305: Shown := Format(Pg.CueSpanValue.AsBoolean(), 0, 9);
            306: Shown := Format(Pg.WideCodeWord.AsBoolean(), 0, 9);
            307: Shown := Format(Pg.WideIntValue.AsBoolean(), 0, 9);
            308: Shown := Format(Pg.CueTextWord.AsDate(), 0, 9);
            309: Shown := Format(Pg.CueTextNumber.AsDate(), 0, 9);
            310: Shown := Format(Pg.CueCodeWord.AsDate(), 0, 9);
            311: Shown := Format(Pg.CueCodeNumber.AsDate(), 0, 9);
            312: Shown := Format(Pg.CueIntValue.AsDate(), 0, 9);
            313: Shown := Format(Pg.CueIntZero.AsDate(), 0, 9);
            314: Shown := Format(Pg.CueDecValue.AsDate(), 0, 9);
            315: Shown := Format(Pg.CueDecBig.AsDate(), 0, 9);
            316: Shown := Format(Pg.CueBoolValue.AsDate(), 0, 9);
            317: Shown := Format(Pg.CueDayValue.AsDate(), 0, 9);
            318: Shown := Format(Pg.CueBigValue.AsDate(), 0, 9);
            319: Shown := Format(Pg.CueOptValue.AsDate(), 0, 9);
            320: Shown := Format(Pg.CueAtValue.AsDate(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryListPart9(var Pg: TestPage "LT GFI Cue List Part"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            321: Shown := Format(Pg.CueStampValue.AsDate(), 0, 9);
            322: Shown := Format(Pg.CueGuidValue.AsDate(), 0, 9);
            323: Shown := Format(Pg.CueKindValue.AsDate(), 0, 9);
            324: Shown := Format(Pg.CueSpanValue.AsDate(), 0, 9);
            325: Shown := Format(Pg.WideCodeWord.AsDate(), 0, 9);
            326: Shown := Format(Pg.WideIntValue.AsDate(), 0, 9);
            327: Shown := Format(Pg.CueTextWord.AsTime(), 0, 9);
            328: Shown := Format(Pg.CueTextNumber.AsTime(), 0, 9);
            329: Shown := Format(Pg.CueCodeWord.AsTime(), 0, 9);
            330: Shown := Format(Pg.CueCodeNumber.AsTime(), 0, 9);
            331: Shown := Format(Pg.CueIntValue.AsTime(), 0, 9);
            332: Shown := Format(Pg.CueIntZero.AsTime(), 0, 9);
            333: Shown := Format(Pg.CueDecValue.AsTime(), 0, 9);
            334: Shown := Format(Pg.CueDecBig.AsTime(), 0, 9);
            335: Shown := Format(Pg.CueBoolValue.AsTime(), 0, 9);
            336: Shown := Format(Pg.CueDayValue.AsTime(), 0, 9);
            337: Shown := Format(Pg.CueBigValue.AsTime(), 0, 9);
            338: Shown := Format(Pg.CueOptValue.AsTime(), 0, 9);
            339: Shown := Format(Pg.CueAtValue.AsTime(), 0, 9);
            340: Shown := Format(Pg.CueStampValue.AsTime(), 0, 9);
            341: Shown := Format(Pg.CueGuidValue.AsTime(), 0, 9);
            342: Shown := Format(Pg.CueKindValue.AsTime(), 0, 9);
            343: Shown := Format(Pg.CueSpanValue.AsTime(), 0, 9);
            344: Shown := Format(Pg.WideCodeWord.AsTime(), 0, 9);
            345: Shown := Format(Pg.WideIntValue.AsTime(), 0, 9);
            346: Pg.CueTextWord.AssertEquals('0');
            347: Pg.CueTextWord.AssertEquals('');
            348: Pg.CueTextNumber.AssertEquals('0');
            349: Pg.CueTextNumber.AssertEquals('');
            350: Pg.CueCodeWord.AssertEquals('0');
            351: Pg.CueCodeWord.AssertEquals('');
            352: Pg.CueCodeNumber.AssertEquals('0');
            353: Pg.CueCodeNumber.AssertEquals('');
            354: Pg.CueIntValue.AssertEquals('0');
            355: Pg.CueIntValue.AssertEquals('');
            356: Pg.CueIntZero.AssertEquals('0');
            357: Pg.CueIntZero.AssertEquals('');
            358: Pg.CueDecValue.AssertEquals('0');
            359: Pg.CueDecValue.AssertEquals('');
            360: Pg.CueDecBig.AssertEquals('0');
        end;
    end;

    [TryFunction]
    local procedure TryListPart10(var Pg: TestPage "LT GFI Cue List Part"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            361: Pg.CueDecBig.AssertEquals('');
            362: Pg.CueBoolValue.AssertEquals('0');
            363: Pg.CueBoolValue.AssertEquals('');
            364: Pg.CueDayValue.AssertEquals('0');
            365: Pg.CueDayValue.AssertEquals('');
            366: Pg.CueBigValue.AssertEquals('0');
            367: Pg.CueBigValue.AssertEquals('');
            368: Pg.CueOptValue.AssertEquals('0');
            369: Pg.CueOptValue.AssertEquals('');
            370: Pg.CueAtValue.AssertEquals('0');
            371: Pg.CueAtValue.AssertEquals('');
            372: Pg.CueStampValue.AssertEquals('0');
            373: Pg.CueStampValue.AssertEquals('');
            374: Pg.CueGuidValue.AssertEquals('0');
            375: Pg.CueGuidValue.AssertEquals('');
            376: Pg.CueKindValue.AssertEquals('0');
            377: Pg.CueKindValue.AssertEquals('');
            378: Pg.CueSpanValue.AssertEquals('0');
            379: Pg.CueSpanValue.AssertEquals('');
            380: Pg.WideCodeWord.AssertEquals('0');
            381: Pg.WideCodeWord.AssertEquals('');
            382: Pg.WideIntValue.AssertEquals('0');
            383: Pg.WideIntValue.AssertEquals('');
            384: Pg.CueTextWord.AssertEquals(0);
            385: Pg.CueCodeWord.AssertEquals(0);
            386: Pg.CueDecValue.AssertEquals('0.00');
        end;
    end;

    local procedure ReadListPart(var Pg: TestPage "LT GFI Cue List Part"; Cell: Integer): Text
    var
        Shown: Text;
        Done: Boolean;
    begin
        ClearLastError();
        case (Cell - 1) div 40 of
            0: Done := TryListPart1(Pg, Cell, Shown);
            1: Done := TryListPart2(Pg, Cell, Shown);
            2: Done := TryListPart3(Pg, Cell, Shown);
            3: Done := TryListPart4(Pg, Cell, Shown);
            4: Done := TryListPart5(Pg, Cell, Shown);
            5: Done := TryListPart6(Pg, Cell, Shown);
            6: Done := TryListPart7(Pg, Cell, Shown);
            7: Done := TryListPart8(Pg, Cell, Shown);
            8: Done := TryListPart9(Pg, Cell, Shown);
            9: Done := TryListPart10(Pg, Cell, Shown);
        end;
        if Done then
            exit(Shown);
        exit(Failure());
    end;

    [TryFunction]
    local procedure TryList1(var Pg: TestPage "LT GFI Cue List"; Cell: Integer; var Shown: Text)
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
        end;
    end;

    [TryFunction]
    local procedure TryList2(var Pg: TestPage "LT GFI Cue List"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryList3(var Pg: TestPage "LT GFI Cue List"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryList4(var Pg: TestPage "LT GFI Cue List"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryList5(var Pg: TestPage "LT GFI Cue List"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryList6(var Pg: TestPage "LT GFI Cue List"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryList7(var Pg: TestPage "LT GFI Cue List"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
            270: Shown := Format(Pg.CueTextWord.AsDecimal(), 0, 9);
            271: Shown := Format(Pg.CueTextNumber.AsDecimal(), 0, 9);
            272: Shown := Format(Pg.CueCodeWord.AsDecimal(), 0, 9);
            273: Shown := Format(Pg.CueCodeNumber.AsDecimal(), 0, 9);
            274: Shown := Format(Pg.CueIntValue.AsDecimal(), 0, 9);
            275: Shown := Format(Pg.CueIntZero.AsDecimal(), 0, 9);
            276: Shown := Format(Pg.CueDecValue.AsDecimal(), 0, 9);
            277: Shown := Format(Pg.CueDecBig.AsDecimal(), 0, 9);
            278: Shown := Format(Pg.CueBoolValue.AsDecimal(), 0, 9);
            279: Shown := Format(Pg.CueDayValue.AsDecimal(), 0, 9);
            280: Shown := Format(Pg.CueBigValue.AsDecimal(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryList8(var Pg: TestPage "LT GFI Cue List"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            281: Shown := Format(Pg.CueOptValue.AsDecimal(), 0, 9);
            282: Shown := Format(Pg.CueAtValue.AsDecimal(), 0, 9);
            283: Shown := Format(Pg.CueStampValue.AsDecimal(), 0, 9);
            284: Shown := Format(Pg.CueGuidValue.AsDecimal(), 0, 9);
            285: Shown := Format(Pg.CueKindValue.AsDecimal(), 0, 9);
            286: Shown := Format(Pg.CueSpanValue.AsDecimal(), 0, 9);
            287: Shown := Format(Pg.WideCodeWord.AsDecimal(), 0, 9);
            288: Shown := Format(Pg.WideIntValue.AsDecimal(), 0, 9);
            289: Shown := Format(Pg.CueTextWord.AsBoolean(), 0, 9);
            290: Shown := Format(Pg.CueTextNumber.AsBoolean(), 0, 9);
            291: Shown := Format(Pg.CueCodeWord.AsBoolean(), 0, 9);
            292: Shown := Format(Pg.CueCodeNumber.AsBoolean(), 0, 9);
            293: Shown := Format(Pg.CueIntValue.AsBoolean(), 0, 9);
            294: Shown := Format(Pg.CueIntZero.AsBoolean(), 0, 9);
            295: Shown := Format(Pg.CueDecValue.AsBoolean(), 0, 9);
            296: Shown := Format(Pg.CueDecBig.AsBoolean(), 0, 9);
            297: Shown := Format(Pg.CueBoolValue.AsBoolean(), 0, 9);
            298: Shown := Format(Pg.CueDayValue.AsBoolean(), 0, 9);
            299: Shown := Format(Pg.CueBigValue.AsBoolean(), 0, 9);
            300: Shown := Format(Pg.CueOptValue.AsBoolean(), 0, 9);
            301: Shown := Format(Pg.CueAtValue.AsBoolean(), 0, 9);
            302: Shown := Format(Pg.CueStampValue.AsBoolean(), 0, 9);
            303: Shown := Format(Pg.CueGuidValue.AsBoolean(), 0, 9);
            304: Shown := Format(Pg.CueKindValue.AsBoolean(), 0, 9);
            305: Shown := Format(Pg.CueSpanValue.AsBoolean(), 0, 9);
            306: Shown := Format(Pg.WideCodeWord.AsBoolean(), 0, 9);
            307: Shown := Format(Pg.WideIntValue.AsBoolean(), 0, 9);
            308: Shown := Format(Pg.CueTextWord.AsDate(), 0, 9);
            309: Shown := Format(Pg.CueTextNumber.AsDate(), 0, 9);
            310: Shown := Format(Pg.CueCodeWord.AsDate(), 0, 9);
            311: Shown := Format(Pg.CueCodeNumber.AsDate(), 0, 9);
            312: Shown := Format(Pg.CueIntValue.AsDate(), 0, 9);
            313: Shown := Format(Pg.CueIntZero.AsDate(), 0, 9);
            314: Shown := Format(Pg.CueDecValue.AsDate(), 0, 9);
            315: Shown := Format(Pg.CueDecBig.AsDate(), 0, 9);
            316: Shown := Format(Pg.CueBoolValue.AsDate(), 0, 9);
            317: Shown := Format(Pg.CueDayValue.AsDate(), 0, 9);
            318: Shown := Format(Pg.CueBigValue.AsDate(), 0, 9);
            319: Shown := Format(Pg.CueOptValue.AsDate(), 0, 9);
            320: Shown := Format(Pg.CueAtValue.AsDate(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryList9(var Pg: TestPage "LT GFI Cue List"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            321: Shown := Format(Pg.CueStampValue.AsDate(), 0, 9);
            322: Shown := Format(Pg.CueGuidValue.AsDate(), 0, 9);
            323: Shown := Format(Pg.CueKindValue.AsDate(), 0, 9);
            324: Shown := Format(Pg.CueSpanValue.AsDate(), 0, 9);
            325: Shown := Format(Pg.WideCodeWord.AsDate(), 0, 9);
            326: Shown := Format(Pg.WideIntValue.AsDate(), 0, 9);
            327: Shown := Format(Pg.CueTextWord.AsTime(), 0, 9);
            328: Shown := Format(Pg.CueTextNumber.AsTime(), 0, 9);
            329: Shown := Format(Pg.CueCodeWord.AsTime(), 0, 9);
            330: Shown := Format(Pg.CueCodeNumber.AsTime(), 0, 9);
            331: Shown := Format(Pg.CueIntValue.AsTime(), 0, 9);
            332: Shown := Format(Pg.CueIntZero.AsTime(), 0, 9);
            333: Shown := Format(Pg.CueDecValue.AsTime(), 0, 9);
            334: Shown := Format(Pg.CueDecBig.AsTime(), 0, 9);
            335: Shown := Format(Pg.CueBoolValue.AsTime(), 0, 9);
            336: Shown := Format(Pg.CueDayValue.AsTime(), 0, 9);
            337: Shown := Format(Pg.CueBigValue.AsTime(), 0, 9);
            338: Shown := Format(Pg.CueOptValue.AsTime(), 0, 9);
            339: Shown := Format(Pg.CueAtValue.AsTime(), 0, 9);
            340: Shown := Format(Pg.CueStampValue.AsTime(), 0, 9);
            341: Shown := Format(Pg.CueGuidValue.AsTime(), 0, 9);
            342: Shown := Format(Pg.CueKindValue.AsTime(), 0, 9);
            343: Shown := Format(Pg.CueSpanValue.AsTime(), 0, 9);
            344: Shown := Format(Pg.WideCodeWord.AsTime(), 0, 9);
            345: Shown := Format(Pg.WideIntValue.AsTime(), 0, 9);
            346: Pg.CueTextWord.AssertEquals('0');
            347: Pg.CueTextWord.AssertEquals('');
            348: Pg.CueTextNumber.AssertEquals('0');
            349: Pg.CueTextNumber.AssertEquals('');
            350: Pg.CueCodeWord.AssertEquals('0');
            351: Pg.CueCodeWord.AssertEquals('');
            352: Pg.CueCodeNumber.AssertEquals('0');
            353: Pg.CueCodeNumber.AssertEquals('');
            354: Pg.CueIntValue.AssertEquals('0');
            355: Pg.CueIntValue.AssertEquals('');
            356: Pg.CueIntZero.AssertEquals('0');
            357: Pg.CueIntZero.AssertEquals('');
            358: Pg.CueDecValue.AssertEquals('0');
            359: Pg.CueDecValue.AssertEquals('');
            360: Pg.CueDecBig.AssertEquals('0');
        end;
    end;

    [TryFunction]
    local procedure TryList10(var Pg: TestPage "LT GFI Cue List"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            361: Pg.CueDecBig.AssertEquals('');
            362: Pg.CueBoolValue.AssertEquals('0');
            363: Pg.CueBoolValue.AssertEquals('');
            364: Pg.CueDayValue.AssertEquals('0');
            365: Pg.CueDayValue.AssertEquals('');
            366: Pg.CueBigValue.AssertEquals('0');
            367: Pg.CueBigValue.AssertEquals('');
            368: Pg.CueOptValue.AssertEquals('0');
            369: Pg.CueOptValue.AssertEquals('');
            370: Pg.CueAtValue.AssertEquals('0');
            371: Pg.CueAtValue.AssertEquals('');
            372: Pg.CueStampValue.AssertEquals('0');
            373: Pg.CueStampValue.AssertEquals('');
            374: Pg.CueGuidValue.AssertEquals('0');
            375: Pg.CueGuidValue.AssertEquals('');
            376: Pg.CueKindValue.AssertEquals('0');
            377: Pg.CueKindValue.AssertEquals('');
            378: Pg.CueSpanValue.AssertEquals('0');
            379: Pg.CueSpanValue.AssertEquals('');
            380: Pg.WideCodeWord.AssertEquals('0');
            381: Pg.WideCodeWord.AssertEquals('');
            382: Pg.WideIntValue.AssertEquals('0');
            383: Pg.WideIntValue.AssertEquals('');
            384: Pg.CueTextWord.AssertEquals(0);
            385: Pg.CueCodeWord.AssertEquals(0);
            386: Pg.CueDecValue.AssertEquals('0.00');
            387: Shown := Pg.CueTextWord.Value();
            388: Shown := Pg.CueTextNumber.Value();
            389: Shown := Pg.CueCodeWord.Value();
            390: Shown := Pg.CueCodeNumber.Value();
            391: Shown := Pg.CueIntValue.Value();
            392: Shown := Pg.CueIntZero.Value();
            393: Shown := Pg.CueDecValue.Value();
            394: Shown := Pg.CueDecBig.Value();
            395: Shown := Pg.CueBoolValue.Value();
            396: Shown := Pg.CueDayValue.Value();
            397: Shown := Pg.CueBigValue.Value();
            398: Shown := Pg.CueOptValue.Value();
            399: Shown := Pg.CueAtValue.Value();
            400: Shown := Pg.CueStampValue.Value();
        end;
    end;

    [TryFunction]
    local procedure TryList11(var Pg: TestPage "LT GFI Cue List"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            401: Shown := Pg.CueGuidValue.Value();
            402: Shown := Pg.CueKindValue.Value();
            403: Shown := Pg.CueSpanValue.Value();
            404: Shown := Pg.WideCodeWord.Value();
            405: Shown := Pg.WideIntValue.Value();
            406: Shown := Format(Pg.CueTextWord.AsInteger(), 0, 9);
            407: Shown := Format(Pg.CueTextNumber.AsInteger(), 0, 9);
            408: Shown := Format(Pg.CueCodeWord.AsInteger(), 0, 9);
            409: Shown := Format(Pg.CueCodeNumber.AsInteger(), 0, 9);
            410: Shown := Format(Pg.CueIntValue.AsInteger(), 0, 9);
            411: Shown := Format(Pg.CueIntZero.AsInteger(), 0, 9);
            412: Shown := Format(Pg.CueDecValue.AsInteger(), 0, 9);
            413: Shown := Format(Pg.CueDecBig.AsInteger(), 0, 9);
            414: Shown := Format(Pg.CueBoolValue.AsInteger(), 0, 9);
            415: Shown := Format(Pg.CueDayValue.AsInteger(), 0, 9);
            416: Shown := Format(Pg.CueBigValue.AsInteger(), 0, 9);
            417: Shown := Format(Pg.CueOptValue.AsInteger(), 0, 9);
            418: Shown := Format(Pg.CueAtValue.AsInteger(), 0, 9);
            419: Shown := Format(Pg.CueStampValue.AsInteger(), 0, 9);
            420: Shown := Format(Pg.CueGuidValue.AsInteger(), 0, 9);
            421: Shown := Format(Pg.CueKindValue.AsInteger(), 0, 9);
            422: Shown := Format(Pg.CueSpanValue.AsInteger(), 0, 9);
            423: Shown := Format(Pg.WideCodeWord.AsInteger(), 0, 9);
            424: Shown := Format(Pg.WideIntValue.AsInteger(), 0, 9);
            425: Shown := Format(Pg.CueTextWord.AsDecimal(), 0, 9);
            426: Shown := Format(Pg.CueTextNumber.AsDecimal(), 0, 9);
            427: Shown := Format(Pg.CueCodeWord.AsDecimal(), 0, 9);
            428: Shown := Format(Pg.CueCodeNumber.AsDecimal(), 0, 9);
            429: Shown := Format(Pg.CueIntValue.AsDecimal(), 0, 9);
            430: Shown := Format(Pg.CueIntZero.AsDecimal(), 0, 9);
            431: Shown := Format(Pg.CueDecValue.AsDecimal(), 0, 9);
            432: Shown := Format(Pg.CueDecBig.AsDecimal(), 0, 9);
            433: Shown := Format(Pg.CueBoolValue.AsDecimal(), 0, 9);
            434: Shown := Format(Pg.CueDayValue.AsDecimal(), 0, 9);
            435: Shown := Format(Pg.CueBigValue.AsDecimal(), 0, 9);
            436: Shown := Format(Pg.CueOptValue.AsDecimal(), 0, 9);
            437: Shown := Format(Pg.CueAtValue.AsDecimal(), 0, 9);
            438: Shown := Format(Pg.CueStampValue.AsDecimal(), 0, 9);
            439: Shown := Format(Pg.CueGuidValue.AsDecimal(), 0, 9);
            440: Shown := Format(Pg.CueKindValue.AsDecimal(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryList12(var Pg: TestPage "LT GFI Cue List"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            441: Shown := Format(Pg.CueSpanValue.AsDecimal(), 0, 9);
            442: Shown := Format(Pg.WideCodeWord.AsDecimal(), 0, 9);
            443: Shown := Format(Pg.WideIntValue.AsDecimal(), 0, 9);
            444: Shown := Format(Pg.CueTextWord.AsBoolean(), 0, 9);
            445: Shown := Format(Pg.CueTextNumber.AsBoolean(), 0, 9);
            446: Shown := Format(Pg.CueCodeWord.AsBoolean(), 0, 9);
            447: Shown := Format(Pg.CueCodeNumber.AsBoolean(), 0, 9);
            448: Shown := Format(Pg.CueIntValue.AsBoolean(), 0, 9);
            449: Shown := Format(Pg.CueIntZero.AsBoolean(), 0, 9);
            450: Shown := Format(Pg.CueDecValue.AsBoolean(), 0, 9);
            451: Shown := Format(Pg.CueDecBig.AsBoolean(), 0, 9);
            452: Shown := Format(Pg.CueBoolValue.AsBoolean(), 0, 9);
            453: Shown := Format(Pg.CueDayValue.AsBoolean(), 0, 9);
            454: Shown := Format(Pg.CueBigValue.AsBoolean(), 0, 9);
            455: Shown := Format(Pg.CueOptValue.AsBoolean(), 0, 9);
            456: Shown := Format(Pg.CueAtValue.AsBoolean(), 0, 9);
            457: Shown := Format(Pg.CueStampValue.AsBoolean(), 0, 9);
            458: Shown := Format(Pg.CueGuidValue.AsBoolean(), 0, 9);
            459: Shown := Format(Pg.CueKindValue.AsBoolean(), 0, 9);
            460: Shown := Format(Pg.CueSpanValue.AsBoolean(), 0, 9);
            461: Shown := Format(Pg.WideCodeWord.AsBoolean(), 0, 9);
            462: Shown := Format(Pg.WideIntValue.AsBoolean(), 0, 9);
            463: Shown := Format(Pg.CueTextWord.AsDate(), 0, 9);
            464: Shown := Format(Pg.CueTextNumber.AsDate(), 0, 9);
            465: Shown := Format(Pg.CueCodeWord.AsDate(), 0, 9);
            466: Shown := Format(Pg.CueCodeNumber.AsDate(), 0, 9);
            467: Shown := Format(Pg.CueIntValue.AsDate(), 0, 9);
            468: Shown := Format(Pg.CueIntZero.AsDate(), 0, 9);
            469: Shown := Format(Pg.CueDecValue.AsDate(), 0, 9);
            470: Shown := Format(Pg.CueDecBig.AsDate(), 0, 9);
            471: Shown := Format(Pg.CueBoolValue.AsDate(), 0, 9);
            472: Shown := Format(Pg.CueDayValue.AsDate(), 0, 9);
            473: Shown := Format(Pg.CueBigValue.AsDate(), 0, 9);
            474: Shown := Format(Pg.CueOptValue.AsDate(), 0, 9);
            475: Shown := Format(Pg.CueAtValue.AsDate(), 0, 9);
            476: Shown := Format(Pg.CueStampValue.AsDate(), 0, 9);
            477: Shown := Format(Pg.CueGuidValue.AsDate(), 0, 9);
            478: Shown := Format(Pg.CueKindValue.AsDate(), 0, 9);
            479: Shown := Format(Pg.CueSpanValue.AsDate(), 0, 9);
            480: Shown := Format(Pg.WideCodeWord.AsDate(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryList13(var Pg: TestPage "LT GFI Cue List"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            481: Shown := Format(Pg.WideIntValue.AsDate(), 0, 9);
            482: Shown := Format(Pg.CueTextWord.AsTime(), 0, 9);
            483: Shown := Format(Pg.CueTextNumber.AsTime(), 0, 9);
            484: Shown := Format(Pg.CueCodeWord.AsTime(), 0, 9);
            485: Shown := Format(Pg.CueCodeNumber.AsTime(), 0, 9);
            486: Shown := Format(Pg.CueIntValue.AsTime(), 0, 9);
            487: Shown := Format(Pg.CueIntZero.AsTime(), 0, 9);
            488: Shown := Format(Pg.CueDecValue.AsTime(), 0, 9);
            489: Shown := Format(Pg.CueDecBig.AsTime(), 0, 9);
            490: Shown := Format(Pg.CueBoolValue.AsTime(), 0, 9);
            491: Shown := Format(Pg.CueDayValue.AsTime(), 0, 9);
            492: Shown := Format(Pg.CueBigValue.AsTime(), 0, 9);
            493: Shown := Format(Pg.CueOptValue.AsTime(), 0, 9);
            494: Shown := Format(Pg.CueAtValue.AsTime(), 0, 9);
            495: Shown := Format(Pg.CueStampValue.AsTime(), 0, 9);
            496: Shown := Format(Pg.CueGuidValue.AsTime(), 0, 9);
            497: Shown := Format(Pg.CueKindValue.AsTime(), 0, 9);
            498: Shown := Format(Pg.CueSpanValue.AsTime(), 0, 9);
            499: Shown := Format(Pg.WideCodeWord.AsTime(), 0, 9);
            500: Shown := Format(Pg.WideIntValue.AsTime(), 0, 9);
            501: Pg.CueTextWord.AssertEquals('0');
            502: Pg.CueTextWord.AssertEquals('');
            503: Pg.CueTextNumber.AssertEquals('0');
            504: Pg.CueTextNumber.AssertEquals('');
            505: Pg.CueCodeWord.AssertEquals('0');
            506: Pg.CueCodeWord.AssertEquals('');
            507: Pg.CueCodeNumber.AssertEquals('0');
            508: Pg.CueCodeNumber.AssertEquals('');
            509: Pg.CueIntValue.AssertEquals('0');
            510: Pg.CueIntValue.AssertEquals('');
            511: Pg.CueIntZero.AssertEquals('0');
            512: Pg.CueIntZero.AssertEquals('');
            513: Pg.CueDecValue.AssertEquals('0');
            514: Pg.CueDecValue.AssertEquals('');
            515: Pg.CueDecBig.AssertEquals('0');
            516: Pg.CueDecBig.AssertEquals('');
            517: Pg.CueBoolValue.AssertEquals('0');
            518: Pg.CueBoolValue.AssertEquals('');
            519: Pg.CueDayValue.AssertEquals('0');
            520: Pg.CueDayValue.AssertEquals('');
        end;
    end;

    [TryFunction]
    local procedure TryList14(var Pg: TestPage "LT GFI Cue List"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            521: Pg.CueBigValue.AssertEquals('0');
            522: Pg.CueBigValue.AssertEquals('');
            523: Pg.CueOptValue.AssertEquals('0');
            524: Pg.CueOptValue.AssertEquals('');
            525: Pg.CueAtValue.AssertEquals('0');
            526: Pg.CueAtValue.AssertEquals('');
            527: Pg.CueStampValue.AssertEquals('0');
            528: Pg.CueStampValue.AssertEquals('');
            529: Pg.CueGuidValue.AssertEquals('0');
            530: Pg.CueGuidValue.AssertEquals('');
            531: Pg.CueKindValue.AssertEquals('0');
            532: Pg.CueKindValue.AssertEquals('');
            533: Pg.CueSpanValue.AssertEquals('0');
            534: Pg.CueSpanValue.AssertEquals('');
            535: Pg.WideCodeWord.AssertEquals('0');
            536: Pg.WideCodeWord.AssertEquals('');
            537: Pg.WideIntValue.AssertEquals('0');
            538: Pg.WideIntValue.AssertEquals('');
            539: Pg.CueTextWord.AssertEquals(0);
            540: Pg.CueCodeWord.AssertEquals(0);
            541: Pg.CueDecValue.AssertEquals('0.00');
            542: Shown := Pg.CueTextWord.Value();
            543: Shown := Pg.CueTextNumber.Value();
            544: Shown := Pg.CueCodeWord.Value();
            545: Shown := Pg.CueCodeNumber.Value();
            546: Shown := Pg.CueIntValue.Value();
            547: Shown := Pg.CueIntZero.Value();
            548: Shown := Pg.CueDecValue.Value();
            549: Shown := Pg.CueDecBig.Value();
            550: Shown := Pg.CueBoolValue.Value();
            551: Shown := Pg.CueDayValue.Value();
            552: Shown := Pg.CueBigValue.Value();
            553: Shown := Pg.CueOptValue.Value();
            554: Shown := Pg.CueAtValue.Value();
            555: Shown := Pg.CueStampValue.Value();
            556: Shown := Pg.CueGuidValue.Value();
            557: Shown := Pg.CueKindValue.Value();
            558: Shown := Pg.CueSpanValue.Value();
            559: Shown := Pg.WideCodeWord.Value();
            560: Shown := Pg.WideIntValue.Value();
        end;
    end;

    [TryFunction]
    local procedure TryList15(var Pg: TestPage "LT GFI Cue List"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            561: Shown := Format(Pg.CueTextWord.AsInteger(), 0, 9);
            562: Shown := Format(Pg.CueTextNumber.AsInteger(), 0, 9);
            563: Shown := Format(Pg.CueCodeWord.AsInteger(), 0, 9);
            564: Shown := Format(Pg.CueCodeNumber.AsInteger(), 0, 9);
            565: Shown := Format(Pg.CueIntValue.AsInteger(), 0, 9);
            566: Shown := Format(Pg.CueIntZero.AsInteger(), 0, 9);
            567: Shown := Format(Pg.CueDecValue.AsInteger(), 0, 9);
            568: Shown := Format(Pg.CueDecBig.AsInteger(), 0, 9);
            569: Shown := Format(Pg.CueBoolValue.AsInteger(), 0, 9);
            570: Shown := Format(Pg.CueDayValue.AsInteger(), 0, 9);
            571: Shown := Format(Pg.CueBigValue.AsInteger(), 0, 9);
            572: Shown := Format(Pg.CueOptValue.AsInteger(), 0, 9);
            573: Shown := Format(Pg.CueAtValue.AsInteger(), 0, 9);
            574: Shown := Format(Pg.CueStampValue.AsInteger(), 0, 9);
            575: Shown := Format(Pg.CueGuidValue.AsInteger(), 0, 9);
            576: Shown := Format(Pg.CueKindValue.AsInteger(), 0, 9);
            577: Shown := Format(Pg.CueSpanValue.AsInteger(), 0, 9);
            578: Shown := Format(Pg.WideCodeWord.AsInteger(), 0, 9);
            579: Shown := Format(Pg.WideIntValue.AsInteger(), 0, 9);
            580: Shown := Format(Pg.CueTextWord.AsDecimal(), 0, 9);
            581: Shown := Format(Pg.CueTextNumber.AsDecimal(), 0, 9);
            582: Shown := Format(Pg.CueCodeWord.AsDecimal(), 0, 9);
            583: Shown := Format(Pg.CueCodeNumber.AsDecimal(), 0, 9);
            584: Shown := Format(Pg.CueIntValue.AsDecimal(), 0, 9);
            585: Shown := Format(Pg.CueIntZero.AsDecimal(), 0, 9);
            586: Shown := Format(Pg.CueDecValue.AsDecimal(), 0, 9);
            587: Shown := Format(Pg.CueDecBig.AsDecimal(), 0, 9);
            588: Shown := Format(Pg.CueBoolValue.AsDecimal(), 0, 9);
            589: Shown := Format(Pg.CueDayValue.AsDecimal(), 0, 9);
            590: Shown := Format(Pg.CueBigValue.AsDecimal(), 0, 9);
            591: Shown := Format(Pg.CueOptValue.AsDecimal(), 0, 9);
            592: Shown := Format(Pg.CueAtValue.AsDecimal(), 0, 9);
            593: Shown := Format(Pg.CueStampValue.AsDecimal(), 0, 9);
            594: Shown := Format(Pg.CueGuidValue.AsDecimal(), 0, 9);
            595: Shown := Format(Pg.CueKindValue.AsDecimal(), 0, 9);
            596: Shown := Format(Pg.CueSpanValue.AsDecimal(), 0, 9);
            597: Shown := Format(Pg.WideCodeWord.AsDecimal(), 0, 9);
            598: Shown := Format(Pg.WideIntValue.AsDecimal(), 0, 9);
            599: Shown := Format(Pg.CueTextWord.AsBoolean(), 0, 9);
            600: Shown := Format(Pg.CueTextNumber.AsBoolean(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryList16(var Pg: TestPage "LT GFI Cue List"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            601: Shown := Format(Pg.CueCodeWord.AsBoolean(), 0, 9);
            602: Shown := Format(Pg.CueCodeNumber.AsBoolean(), 0, 9);
            603: Shown := Format(Pg.CueIntValue.AsBoolean(), 0, 9);
            604: Shown := Format(Pg.CueIntZero.AsBoolean(), 0, 9);
            605: Shown := Format(Pg.CueDecValue.AsBoolean(), 0, 9);
            606: Shown := Format(Pg.CueDecBig.AsBoolean(), 0, 9);
            607: Shown := Format(Pg.CueBoolValue.AsBoolean(), 0, 9);
            608: Shown := Format(Pg.CueDayValue.AsBoolean(), 0, 9);
            609: Shown := Format(Pg.CueBigValue.AsBoolean(), 0, 9);
            610: Shown := Format(Pg.CueOptValue.AsBoolean(), 0, 9);
            611: Shown := Format(Pg.CueAtValue.AsBoolean(), 0, 9);
            612: Shown := Format(Pg.CueStampValue.AsBoolean(), 0, 9);
            613: Shown := Format(Pg.CueGuidValue.AsBoolean(), 0, 9);
            614: Shown := Format(Pg.CueKindValue.AsBoolean(), 0, 9);
            615: Shown := Format(Pg.CueSpanValue.AsBoolean(), 0, 9);
            616: Shown := Format(Pg.WideCodeWord.AsBoolean(), 0, 9);
            617: Shown := Format(Pg.WideIntValue.AsBoolean(), 0, 9);
            618: Shown := Format(Pg.CueTextWord.AsDate(), 0, 9);
            619: Shown := Format(Pg.CueTextNumber.AsDate(), 0, 9);
            620: Shown := Format(Pg.CueCodeWord.AsDate(), 0, 9);
            621: Shown := Format(Pg.CueCodeNumber.AsDate(), 0, 9);
            622: Shown := Format(Pg.CueIntValue.AsDate(), 0, 9);
            623: Shown := Format(Pg.CueIntZero.AsDate(), 0, 9);
            624: Shown := Format(Pg.CueDecValue.AsDate(), 0, 9);
            625: Shown := Format(Pg.CueDecBig.AsDate(), 0, 9);
            626: Shown := Format(Pg.CueBoolValue.AsDate(), 0, 9);
            627: Shown := Format(Pg.CueDayValue.AsDate(), 0, 9);
            628: Shown := Format(Pg.CueBigValue.AsDate(), 0, 9);
            629: Shown := Format(Pg.CueOptValue.AsDate(), 0, 9);
            630: Shown := Format(Pg.CueAtValue.AsDate(), 0, 9);
            631: Shown := Format(Pg.CueStampValue.AsDate(), 0, 9);
            632: Shown := Format(Pg.CueGuidValue.AsDate(), 0, 9);
            633: Shown := Format(Pg.CueKindValue.AsDate(), 0, 9);
            634: Shown := Format(Pg.CueSpanValue.AsDate(), 0, 9);
            635: Shown := Format(Pg.WideCodeWord.AsDate(), 0, 9);
            636: Shown := Format(Pg.WideIntValue.AsDate(), 0, 9);
            637: Shown := Format(Pg.CueTextWord.AsTime(), 0, 9);
            638: Shown := Format(Pg.CueTextNumber.AsTime(), 0, 9);
            639: Shown := Format(Pg.CueCodeWord.AsTime(), 0, 9);
            640: Shown := Format(Pg.CueCodeNumber.AsTime(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryList17(var Pg: TestPage "LT GFI Cue List"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            641: Shown := Format(Pg.CueIntValue.AsTime(), 0, 9);
            642: Shown := Format(Pg.CueIntZero.AsTime(), 0, 9);
            643: Shown := Format(Pg.CueDecValue.AsTime(), 0, 9);
            644: Shown := Format(Pg.CueDecBig.AsTime(), 0, 9);
            645: Shown := Format(Pg.CueBoolValue.AsTime(), 0, 9);
            646: Shown := Format(Pg.CueDayValue.AsTime(), 0, 9);
            647: Shown := Format(Pg.CueBigValue.AsTime(), 0, 9);
            648: Shown := Format(Pg.CueOptValue.AsTime(), 0, 9);
            649: Shown := Format(Pg.CueAtValue.AsTime(), 0, 9);
            650: Shown := Format(Pg.CueStampValue.AsTime(), 0, 9);
            651: Shown := Format(Pg.CueGuidValue.AsTime(), 0, 9);
            652: Shown := Format(Pg.CueKindValue.AsTime(), 0, 9);
            653: Shown := Format(Pg.CueSpanValue.AsTime(), 0, 9);
            654: Shown := Format(Pg.WideCodeWord.AsTime(), 0, 9);
            655: Shown := Format(Pg.WideIntValue.AsTime(), 0, 9);
            656: Pg.CueTextWord.AssertEquals('0');
            657: Pg.CueTextWord.AssertEquals('');
            658: Pg.CueTextNumber.AssertEquals('0');
            659: Pg.CueTextNumber.AssertEquals('');
            660: Pg.CueCodeWord.AssertEquals('0');
            661: Pg.CueCodeWord.AssertEquals('');
            662: Pg.CueCodeNumber.AssertEquals('0');
            663: Pg.CueCodeNumber.AssertEquals('');
            664: Pg.CueIntValue.AssertEquals('0');
            665: Pg.CueIntValue.AssertEquals('');
            666: Pg.CueIntZero.AssertEquals('0');
            667: Pg.CueIntZero.AssertEquals('');
            668: Pg.CueDecValue.AssertEquals('0');
            669: Pg.CueDecValue.AssertEquals('');
            670: Pg.CueDecBig.AssertEquals('0');
            671: Pg.CueDecBig.AssertEquals('');
            672: Pg.CueBoolValue.AssertEquals('0');
            673: Pg.CueBoolValue.AssertEquals('');
            674: Pg.CueDayValue.AssertEquals('0');
            675: Pg.CueDayValue.AssertEquals('');
            676: Pg.CueBigValue.AssertEquals('0');
            677: Pg.CueBigValue.AssertEquals('');
            678: Pg.CueOptValue.AssertEquals('0');
            679: Pg.CueOptValue.AssertEquals('');
            680: Pg.CueAtValue.AssertEquals('0');
        end;
    end;

    [TryFunction]
    local procedure TryList18(var Pg: TestPage "LT GFI Cue List"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            681: Pg.CueAtValue.AssertEquals('');
            682: Pg.CueStampValue.AssertEquals('0');
            683: Pg.CueStampValue.AssertEquals('');
            684: Pg.CueGuidValue.AssertEquals('0');
            685: Pg.CueGuidValue.AssertEquals('');
            686: Pg.CueKindValue.AssertEquals('0');
            687: Pg.CueKindValue.AssertEquals('');
            688: Pg.CueSpanValue.AssertEquals('0');
            689: Pg.CueSpanValue.AssertEquals('');
            690: Pg.WideCodeWord.AssertEquals('0');
            691: Pg.WideCodeWord.AssertEquals('');
            692: Pg.WideIntValue.AssertEquals('0');
            693: Pg.WideIntValue.AssertEquals('');
            694: Pg.CueTextWord.AssertEquals(0);
            695: Pg.CueCodeWord.AssertEquals(0);
            696: Pg.CueDecValue.AssertEquals('0.00');
            697: Shown := Pg.CueTextWord.Value();
            698: Shown := Pg.CueTextNumber.Value();
            699: Shown := Pg.CueCodeWord.Value();
            700: Shown := Pg.CueCodeNumber.Value();
            701: Shown := Pg.CueIntValue.Value();
            702: Shown := Pg.CueIntZero.Value();
            703: Shown := Pg.CueDecValue.Value();
            704: Shown := Pg.CueDecBig.Value();
            705: Shown := Pg.CueBoolValue.Value();
            706: Shown := Pg.CueDayValue.Value();
            707: Shown := Pg.CueBigValue.Value();
            708: Shown := Pg.CueOptValue.Value();
            709: Shown := Pg.CueAtValue.Value();
            710: Shown := Pg.CueStampValue.Value();
            711: Shown := Pg.CueGuidValue.Value();
            712: Shown := Pg.CueKindValue.Value();
            713: Shown := Pg.CueSpanValue.Value();
            714: Shown := Pg.WideCodeWord.Value();
            715: Shown := Pg.WideIntValue.Value();
            716: Shown := Format(Pg.CueTextWord.AsInteger(), 0, 9);
            717: Shown := Format(Pg.CueTextNumber.AsInteger(), 0, 9);
            718: Shown := Format(Pg.CueCodeWord.AsInteger(), 0, 9);
            719: Shown := Format(Pg.CueCodeNumber.AsInteger(), 0, 9);
            720: Shown := Format(Pg.CueIntValue.AsInteger(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryList19(var Pg: TestPage "LT GFI Cue List"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            721: Shown := Format(Pg.CueIntZero.AsInteger(), 0, 9);
            722: Shown := Format(Pg.CueDecValue.AsInteger(), 0, 9);
            723: Shown := Format(Pg.CueDecBig.AsInteger(), 0, 9);
            724: Shown := Format(Pg.CueBoolValue.AsInteger(), 0, 9);
            725: Shown := Format(Pg.CueDayValue.AsInteger(), 0, 9);
            726: Shown := Format(Pg.CueBigValue.AsInteger(), 0, 9);
            727: Shown := Format(Pg.CueOptValue.AsInteger(), 0, 9);
            728: Shown := Format(Pg.CueAtValue.AsInteger(), 0, 9);
            729: Shown := Format(Pg.CueStampValue.AsInteger(), 0, 9);
            730: Shown := Format(Pg.CueGuidValue.AsInteger(), 0, 9);
            731: Shown := Format(Pg.CueKindValue.AsInteger(), 0, 9);
            732: Shown := Format(Pg.CueSpanValue.AsInteger(), 0, 9);
            733: Shown := Format(Pg.WideCodeWord.AsInteger(), 0, 9);
            734: Shown := Format(Pg.WideIntValue.AsInteger(), 0, 9);
            735: Shown := Format(Pg.CueTextWord.AsDecimal(), 0, 9);
            736: Shown := Format(Pg.CueTextNumber.AsDecimal(), 0, 9);
            737: Shown := Format(Pg.CueCodeWord.AsDecimal(), 0, 9);
            738: Shown := Format(Pg.CueCodeNumber.AsDecimal(), 0, 9);
            739: Shown := Format(Pg.CueIntValue.AsDecimal(), 0, 9);
            740: Shown := Format(Pg.CueIntZero.AsDecimal(), 0, 9);
            741: Shown := Format(Pg.CueDecValue.AsDecimal(), 0, 9);
            742: Shown := Format(Pg.CueDecBig.AsDecimal(), 0, 9);
            743: Shown := Format(Pg.CueBoolValue.AsDecimal(), 0, 9);
            744: Shown := Format(Pg.CueDayValue.AsDecimal(), 0, 9);
            745: Shown := Format(Pg.CueBigValue.AsDecimal(), 0, 9);
            746: Shown := Format(Pg.CueOptValue.AsDecimal(), 0, 9);
            747: Shown := Format(Pg.CueAtValue.AsDecimal(), 0, 9);
            748: Shown := Format(Pg.CueStampValue.AsDecimal(), 0, 9);
            749: Shown := Format(Pg.CueGuidValue.AsDecimal(), 0, 9);
            750: Shown := Format(Pg.CueKindValue.AsDecimal(), 0, 9);
            751: Shown := Format(Pg.CueSpanValue.AsDecimal(), 0, 9);
            752: Shown := Format(Pg.WideCodeWord.AsDecimal(), 0, 9);
            753: Shown := Format(Pg.WideIntValue.AsDecimal(), 0, 9);
            754: Shown := Format(Pg.CueTextWord.AsBoolean(), 0, 9);
            755: Shown := Format(Pg.CueTextNumber.AsBoolean(), 0, 9);
            756: Shown := Format(Pg.CueCodeWord.AsBoolean(), 0, 9);
            757: Shown := Format(Pg.CueCodeNumber.AsBoolean(), 0, 9);
            758: Shown := Format(Pg.CueIntValue.AsBoolean(), 0, 9);
            759: Shown := Format(Pg.CueIntZero.AsBoolean(), 0, 9);
            760: Shown := Format(Pg.CueDecValue.AsBoolean(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryList20(var Pg: TestPage "LT GFI Cue List"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            761: Shown := Format(Pg.CueDecBig.AsBoolean(), 0, 9);
            762: Shown := Format(Pg.CueBoolValue.AsBoolean(), 0, 9);
            763: Shown := Format(Pg.CueDayValue.AsBoolean(), 0, 9);
            764: Shown := Format(Pg.CueBigValue.AsBoolean(), 0, 9);
            765: Shown := Format(Pg.CueOptValue.AsBoolean(), 0, 9);
            766: Shown := Format(Pg.CueAtValue.AsBoolean(), 0, 9);
            767: Shown := Format(Pg.CueStampValue.AsBoolean(), 0, 9);
            768: Shown := Format(Pg.CueGuidValue.AsBoolean(), 0, 9);
            769: Shown := Format(Pg.CueKindValue.AsBoolean(), 0, 9);
            770: Shown := Format(Pg.CueSpanValue.AsBoolean(), 0, 9);
            771: Shown := Format(Pg.WideCodeWord.AsBoolean(), 0, 9);
            772: Shown := Format(Pg.WideIntValue.AsBoolean(), 0, 9);
            773: Shown := Format(Pg.CueTextWord.AsDate(), 0, 9);
            774: Shown := Format(Pg.CueTextNumber.AsDate(), 0, 9);
            775: Shown := Format(Pg.CueCodeWord.AsDate(), 0, 9);
            776: Shown := Format(Pg.CueCodeNumber.AsDate(), 0, 9);
            777: Shown := Format(Pg.CueIntValue.AsDate(), 0, 9);
            778: Shown := Format(Pg.CueIntZero.AsDate(), 0, 9);
            779: Shown := Format(Pg.CueDecValue.AsDate(), 0, 9);
            780: Shown := Format(Pg.CueDecBig.AsDate(), 0, 9);
            781: Shown := Format(Pg.CueBoolValue.AsDate(), 0, 9);
            782: Shown := Format(Pg.CueDayValue.AsDate(), 0, 9);
            783: Shown := Format(Pg.CueBigValue.AsDate(), 0, 9);
            784: Shown := Format(Pg.CueOptValue.AsDate(), 0, 9);
            785: Shown := Format(Pg.CueAtValue.AsDate(), 0, 9);
            786: Shown := Format(Pg.CueStampValue.AsDate(), 0, 9);
            787: Shown := Format(Pg.CueGuidValue.AsDate(), 0, 9);
            788: Shown := Format(Pg.CueKindValue.AsDate(), 0, 9);
            789: Shown := Format(Pg.CueSpanValue.AsDate(), 0, 9);
            790: Shown := Format(Pg.WideCodeWord.AsDate(), 0, 9);
            791: Shown := Format(Pg.WideIntValue.AsDate(), 0, 9);
            792: Shown := Format(Pg.CueTextWord.AsTime(), 0, 9);
            793: Shown := Format(Pg.CueTextNumber.AsTime(), 0, 9);
            794: Shown := Format(Pg.CueCodeWord.AsTime(), 0, 9);
            795: Shown := Format(Pg.CueCodeNumber.AsTime(), 0, 9);
            796: Shown := Format(Pg.CueIntValue.AsTime(), 0, 9);
            797: Shown := Format(Pg.CueIntZero.AsTime(), 0, 9);
            798: Shown := Format(Pg.CueDecValue.AsTime(), 0, 9);
            799: Shown := Format(Pg.CueDecBig.AsTime(), 0, 9);
            800: Shown := Format(Pg.CueBoolValue.AsTime(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryList21(var Pg: TestPage "LT GFI Cue List"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            801: Shown := Format(Pg.CueDayValue.AsTime(), 0, 9);
            802: Shown := Format(Pg.CueBigValue.AsTime(), 0, 9);
            803: Shown := Format(Pg.CueOptValue.AsTime(), 0, 9);
            804: Shown := Format(Pg.CueAtValue.AsTime(), 0, 9);
            805: Shown := Format(Pg.CueStampValue.AsTime(), 0, 9);
            806: Shown := Format(Pg.CueGuidValue.AsTime(), 0, 9);
            807: Shown := Format(Pg.CueKindValue.AsTime(), 0, 9);
            808: Shown := Format(Pg.CueSpanValue.AsTime(), 0, 9);
            809: Shown := Format(Pg.WideCodeWord.AsTime(), 0, 9);
            810: Shown := Format(Pg.WideIntValue.AsTime(), 0, 9);
            811: Pg.CueTextWord.AssertEquals('0');
            812: Pg.CueTextWord.AssertEquals('');
            813: Pg.CueTextNumber.AssertEquals('0');
            814: Pg.CueTextNumber.AssertEquals('');
            815: Pg.CueCodeWord.AssertEquals('0');
            816: Pg.CueCodeWord.AssertEquals('');
            817: Pg.CueCodeNumber.AssertEquals('0');
            818: Pg.CueCodeNumber.AssertEquals('');
            819: Pg.CueIntValue.AssertEquals('0');
            820: Pg.CueIntValue.AssertEquals('');
            821: Pg.CueIntZero.AssertEquals('0');
            822: Pg.CueIntZero.AssertEquals('');
            823: Pg.CueDecValue.AssertEquals('0');
            824: Pg.CueDecValue.AssertEquals('');
            825: Pg.CueDecBig.AssertEquals('0');
            826: Pg.CueDecBig.AssertEquals('');
            827: Pg.CueBoolValue.AssertEquals('0');
            828: Pg.CueBoolValue.AssertEquals('');
            829: Pg.CueDayValue.AssertEquals('0');
            830: Pg.CueDayValue.AssertEquals('');
            831: Pg.CueBigValue.AssertEquals('0');
            832: Pg.CueBigValue.AssertEquals('');
            833: Pg.CueOptValue.AssertEquals('0');
            834: Pg.CueOptValue.AssertEquals('');
            835: Pg.CueAtValue.AssertEquals('0');
            836: Pg.CueAtValue.AssertEquals('');
            837: Pg.CueStampValue.AssertEquals('0');
            838: Pg.CueStampValue.AssertEquals('');
            839: Pg.CueGuidValue.AssertEquals('0');
            840: Pg.CueGuidValue.AssertEquals('');
        end;
    end;

    [TryFunction]
    local procedure TryList22(var Pg: TestPage "LT GFI Cue List"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            841: Pg.CueKindValue.AssertEquals('0');
            842: Pg.CueKindValue.AssertEquals('');
            843: Pg.CueSpanValue.AssertEquals('0');
            844: Pg.CueSpanValue.AssertEquals('');
            845: Pg.WideCodeWord.AssertEquals('0');
            846: Pg.WideCodeWord.AssertEquals('');
            847: Pg.WideIntValue.AssertEquals('0');
            848: Pg.WideIntValue.AssertEquals('');
            849: Pg.CueTextWord.AssertEquals(0);
            850: Pg.CueCodeWord.AssertEquals(0);
            851: Pg.CueIntValue.AssertEquals(0);
            852: Pg.CueDecValue.AssertEquals(0);
            853: Pg.CueOptValue.AssertEquals(0);
            854: Pg.CueKindValue.AssertEquals(0);
            855: Pg.CueDecValue.AssertEquals('0.00');
            856: Pg.CueIntValue.AssertEquals(1);
            857: Pg.CueOptValue.AssertEquals(1);
        end;
    end;

    local procedure ReadList(var Pg: TestPage "LT GFI Cue List"; Cell: Integer): Text
    var
        Shown: Text;
        Done: Boolean;
    begin
        ClearLastError();
        case (Cell - 1) div 40 of
            0: Done := TryList1(Pg, Cell, Shown);
            1: Done := TryList2(Pg, Cell, Shown);
            2: Done := TryList3(Pg, Cell, Shown);
            3: Done := TryList4(Pg, Cell, Shown);
            4: Done := TryList5(Pg, Cell, Shown);
            5: Done := TryList6(Pg, Cell, Shown);
            6: Done := TryList7(Pg, Cell, Shown);
            7: Done := TryList8(Pg, Cell, Shown);
            8: Done := TryList9(Pg, Cell, Shown);
            9: Done := TryList10(Pg, Cell, Shown);
            10: Done := TryList11(Pg, Cell, Shown);
            11: Done := TryList12(Pg, Cell, Shown);
            12: Done := TryList13(Pg, Cell, Shown);
            13: Done := TryList14(Pg, Cell, Shown);
            14: Done := TryList15(Pg, Cell, Shown);
            15: Done := TryList16(Pg, Cell, Shown);
            16: Done := TryList17(Pg, Cell, Shown);
            17: Done := TryList18(Pg, Cell, Shown);
            18: Done := TryList19(Pg, Cell, Shown);
            19: Done := TryList20(Pg, Cell, Shown);
            20: Done := TryList21(Pg, Cell, Shown);
            21: Done := TryList22(Pg, Cell, Shown);
        end;
        if Done then
            exit(Shown);
        exit(Failure());
    end;

    [TryFunction]
    local procedure TryDocument1(var Pg: TestPage "LT GFI Cue Doc"; Cell: Integer; var Shown: Text)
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
        end;
    end;

    [TryFunction]
    local procedure TryDocument2(var Pg: TestPage "LT GFI Cue Doc"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryDocument3(var Pg: TestPage "LT GFI Cue Doc"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryDocument4(var Pg: TestPage "LT GFI Cue Doc"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryDocument5(var Pg: TestPage "LT GFI Cue Doc"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryDocument6(var Pg: TestPage "LT GFI Cue Doc"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryDocument7(var Pg: TestPage "LT GFI Cue Doc"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
            270: Shown := Format(Pg.CueTextWord.AsDecimal(), 0, 9);
            271: Shown := Format(Pg.CueTextNumber.AsDecimal(), 0, 9);
            272: Shown := Format(Pg.CueCodeWord.AsDecimal(), 0, 9);
            273: Shown := Format(Pg.CueCodeNumber.AsDecimal(), 0, 9);
            274: Shown := Format(Pg.CueIntValue.AsDecimal(), 0, 9);
            275: Shown := Format(Pg.CueIntZero.AsDecimal(), 0, 9);
            276: Shown := Format(Pg.CueDecValue.AsDecimal(), 0, 9);
            277: Shown := Format(Pg.CueDecBig.AsDecimal(), 0, 9);
            278: Shown := Format(Pg.CueBoolValue.AsDecimal(), 0, 9);
            279: Shown := Format(Pg.CueDayValue.AsDecimal(), 0, 9);
            280: Shown := Format(Pg.CueBigValue.AsDecimal(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryDocument8(var Pg: TestPage "LT GFI Cue Doc"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            281: Shown := Format(Pg.CueOptValue.AsDecimal(), 0, 9);
            282: Shown := Format(Pg.CueAtValue.AsDecimal(), 0, 9);
            283: Shown := Format(Pg.CueStampValue.AsDecimal(), 0, 9);
            284: Shown := Format(Pg.CueGuidValue.AsDecimal(), 0, 9);
            285: Shown := Format(Pg.CueKindValue.AsDecimal(), 0, 9);
            286: Shown := Format(Pg.CueSpanValue.AsDecimal(), 0, 9);
            287: Shown := Format(Pg.WideCodeWord.AsDecimal(), 0, 9);
            288: Shown := Format(Pg.WideIntValue.AsDecimal(), 0, 9);
            289: Shown := Format(Pg.CueTextWord.AsBoolean(), 0, 9);
            290: Shown := Format(Pg.CueTextNumber.AsBoolean(), 0, 9);
            291: Shown := Format(Pg.CueCodeWord.AsBoolean(), 0, 9);
            292: Shown := Format(Pg.CueCodeNumber.AsBoolean(), 0, 9);
            293: Shown := Format(Pg.CueIntValue.AsBoolean(), 0, 9);
            294: Shown := Format(Pg.CueIntZero.AsBoolean(), 0, 9);
            295: Shown := Format(Pg.CueDecValue.AsBoolean(), 0, 9);
            296: Shown := Format(Pg.CueDecBig.AsBoolean(), 0, 9);
            297: Shown := Format(Pg.CueBoolValue.AsBoolean(), 0, 9);
            298: Shown := Format(Pg.CueDayValue.AsBoolean(), 0, 9);
            299: Shown := Format(Pg.CueBigValue.AsBoolean(), 0, 9);
            300: Shown := Format(Pg.CueOptValue.AsBoolean(), 0, 9);
            301: Shown := Format(Pg.CueAtValue.AsBoolean(), 0, 9);
            302: Shown := Format(Pg.CueStampValue.AsBoolean(), 0, 9);
            303: Shown := Format(Pg.CueGuidValue.AsBoolean(), 0, 9);
            304: Shown := Format(Pg.CueKindValue.AsBoolean(), 0, 9);
            305: Shown := Format(Pg.CueSpanValue.AsBoolean(), 0, 9);
            306: Shown := Format(Pg.WideCodeWord.AsBoolean(), 0, 9);
            307: Shown := Format(Pg.WideIntValue.AsBoolean(), 0, 9);
            308: Shown := Format(Pg.CueTextWord.AsDate(), 0, 9);
            309: Shown := Format(Pg.CueTextNumber.AsDate(), 0, 9);
            310: Shown := Format(Pg.CueCodeWord.AsDate(), 0, 9);
            311: Shown := Format(Pg.CueCodeNumber.AsDate(), 0, 9);
            312: Shown := Format(Pg.CueIntValue.AsDate(), 0, 9);
            313: Shown := Format(Pg.CueIntZero.AsDate(), 0, 9);
            314: Shown := Format(Pg.CueDecValue.AsDate(), 0, 9);
            315: Shown := Format(Pg.CueDecBig.AsDate(), 0, 9);
            316: Shown := Format(Pg.CueBoolValue.AsDate(), 0, 9);
            317: Shown := Format(Pg.CueDayValue.AsDate(), 0, 9);
            318: Shown := Format(Pg.CueBigValue.AsDate(), 0, 9);
            319: Shown := Format(Pg.CueOptValue.AsDate(), 0, 9);
            320: Shown := Format(Pg.CueAtValue.AsDate(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryDocument9(var Pg: TestPage "LT GFI Cue Doc"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            321: Shown := Format(Pg.CueStampValue.AsDate(), 0, 9);
            322: Shown := Format(Pg.CueGuidValue.AsDate(), 0, 9);
            323: Shown := Format(Pg.CueKindValue.AsDate(), 0, 9);
            324: Shown := Format(Pg.CueSpanValue.AsDate(), 0, 9);
            325: Shown := Format(Pg.WideCodeWord.AsDate(), 0, 9);
            326: Shown := Format(Pg.WideIntValue.AsDate(), 0, 9);
            327: Shown := Format(Pg.CueTextWord.AsTime(), 0, 9);
            328: Shown := Format(Pg.CueTextNumber.AsTime(), 0, 9);
            329: Shown := Format(Pg.CueCodeWord.AsTime(), 0, 9);
            330: Shown := Format(Pg.CueCodeNumber.AsTime(), 0, 9);
            331: Shown := Format(Pg.CueIntValue.AsTime(), 0, 9);
            332: Shown := Format(Pg.CueIntZero.AsTime(), 0, 9);
            333: Shown := Format(Pg.CueDecValue.AsTime(), 0, 9);
            334: Shown := Format(Pg.CueDecBig.AsTime(), 0, 9);
            335: Shown := Format(Pg.CueBoolValue.AsTime(), 0, 9);
            336: Shown := Format(Pg.CueDayValue.AsTime(), 0, 9);
            337: Shown := Format(Pg.CueBigValue.AsTime(), 0, 9);
            338: Shown := Format(Pg.CueOptValue.AsTime(), 0, 9);
            339: Shown := Format(Pg.CueAtValue.AsTime(), 0, 9);
            340: Shown := Format(Pg.CueStampValue.AsTime(), 0, 9);
            341: Shown := Format(Pg.CueGuidValue.AsTime(), 0, 9);
            342: Shown := Format(Pg.CueKindValue.AsTime(), 0, 9);
            343: Shown := Format(Pg.CueSpanValue.AsTime(), 0, 9);
            344: Shown := Format(Pg.WideCodeWord.AsTime(), 0, 9);
            345: Shown := Format(Pg.WideIntValue.AsTime(), 0, 9);
            346: Pg.CueTextWord.AssertEquals('0');
            347: Pg.CueTextWord.AssertEquals('');
            348: Pg.CueTextNumber.AssertEquals('0');
            349: Pg.CueTextNumber.AssertEquals('');
            350: Pg.CueCodeWord.AssertEquals('0');
            351: Pg.CueCodeWord.AssertEquals('');
            352: Pg.CueCodeNumber.AssertEquals('0');
            353: Pg.CueCodeNumber.AssertEquals('');
            354: Pg.CueIntValue.AssertEquals('0');
            355: Pg.CueIntValue.AssertEquals('');
            356: Pg.CueIntZero.AssertEquals('0');
            357: Pg.CueIntZero.AssertEquals('');
            358: Pg.CueDecValue.AssertEquals('0');
            359: Pg.CueDecValue.AssertEquals('');
            360: Pg.CueDecBig.AssertEquals('0');
        end;
    end;

    [TryFunction]
    local procedure TryDocument10(var Pg: TestPage "LT GFI Cue Doc"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            361: Pg.CueDecBig.AssertEquals('');
            362: Pg.CueBoolValue.AssertEquals('0');
            363: Pg.CueBoolValue.AssertEquals('');
            364: Pg.CueDayValue.AssertEquals('0');
            365: Pg.CueDayValue.AssertEquals('');
            366: Pg.CueBigValue.AssertEquals('0');
            367: Pg.CueBigValue.AssertEquals('');
            368: Pg.CueOptValue.AssertEquals('0');
            369: Pg.CueOptValue.AssertEquals('');
            370: Pg.CueAtValue.AssertEquals('0');
            371: Pg.CueAtValue.AssertEquals('');
            372: Pg.CueStampValue.AssertEquals('0');
            373: Pg.CueStampValue.AssertEquals('');
            374: Pg.CueGuidValue.AssertEquals('0');
            375: Pg.CueGuidValue.AssertEquals('');
            376: Pg.CueKindValue.AssertEquals('0');
            377: Pg.CueKindValue.AssertEquals('');
            378: Pg.CueSpanValue.AssertEquals('0');
            379: Pg.CueSpanValue.AssertEquals('');
            380: Pg.WideCodeWord.AssertEquals('0');
            381: Pg.WideCodeWord.AssertEquals('');
            382: Pg.WideIntValue.AssertEquals('0');
            383: Pg.WideIntValue.AssertEquals('');
            384: Pg.CueTextWord.AssertEquals(0);
            385: Pg.CueCodeWord.AssertEquals(0);
            386: Pg.CueDecValue.AssertEquals('0.00');
        end;
    end;

    local procedure ReadDocument(var Pg: TestPage "LT GFI Cue Doc"; Cell: Integer): Text
    var
        Shown: Text;
        Done: Boolean;
    begin
        ClearLastError();
        case (Cell - 1) div 40 of
            0: Done := TryDocument1(Pg, Cell, Shown);
            1: Done := TryDocument2(Pg, Cell, Shown);
            2: Done := TryDocument3(Pg, Cell, Shown);
            3: Done := TryDocument4(Pg, Cell, Shown);
            4: Done := TryDocument5(Pg, Cell, Shown);
            5: Done := TryDocument6(Pg, Cell, Shown);
            6: Done := TryDocument7(Pg, Cell, Shown);
            7: Done := TryDocument8(Pg, Cell, Shown);
            8: Done := TryDocument9(Pg, Cell, Shown);
            9: Done := TryDocument10(Pg, Cell, Shown);
        end;
        if Done then
            exit(Shown);
        exit(Failure());
    end;

    [TryFunction]
    local procedure TryCardPartOfCard1(var Pg: TestPage "LT GFI Cue Part Host"; Cell: Integer; var Shown: Text)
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
        end;
    end;

    [TryFunction]
    local procedure TryCardPartOfCard2(var Pg: TestPage "LT GFI Cue Part Host"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryCardPartOfCard3(var Pg: TestPage "LT GFI Cue Part Host"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryCardPartOfCard4(var Pg: TestPage "LT GFI Cue Part Host"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryCardPartOfCard5(var Pg: TestPage "LT GFI Cue Part Host"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryCardPartOfCard6(var Pg: TestPage "LT GFI Cue Part Host"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryCardPartOfCard7(var Pg: TestPage "LT GFI Cue Part Host"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
            270: Shown := Format(Pg.CuePart.CueTextWord.AsDecimal(), 0, 9);
            271: Shown := Format(Pg.CuePart.CueTextNumber.AsDecimal(), 0, 9);
            272: Shown := Format(Pg.CuePart.CueCodeWord.AsDecimal(), 0, 9);
            273: Shown := Format(Pg.CuePart.CueCodeNumber.AsDecimal(), 0, 9);
            274: Shown := Format(Pg.CuePart.CueIntValue.AsDecimal(), 0, 9);
            275: Shown := Format(Pg.CuePart.CueIntZero.AsDecimal(), 0, 9);
            276: Shown := Format(Pg.CuePart.CueDecValue.AsDecimal(), 0, 9);
            277: Shown := Format(Pg.CuePart.CueDecBig.AsDecimal(), 0, 9);
            278: Shown := Format(Pg.CuePart.CueBoolValue.AsDecimal(), 0, 9);
            279: Shown := Format(Pg.CuePart.CueDayValue.AsDecimal(), 0, 9);
            280: Shown := Format(Pg.CuePart.CueBigValue.AsDecimal(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryCardPartOfCard8(var Pg: TestPage "LT GFI Cue Part Host"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            281: Shown := Format(Pg.CuePart.CueOptValue.AsDecimal(), 0, 9);
            282: Shown := Format(Pg.CuePart.CueAtValue.AsDecimal(), 0, 9);
            283: Shown := Format(Pg.CuePart.CueStampValue.AsDecimal(), 0, 9);
            284: Shown := Format(Pg.CuePart.CueGuidValue.AsDecimal(), 0, 9);
            285: Shown := Format(Pg.CuePart.CueKindValue.AsDecimal(), 0, 9);
            286: Shown := Format(Pg.CuePart.CueSpanValue.AsDecimal(), 0, 9);
            287: Shown := Format(Pg.CuePart.WideCodeWord.AsDecimal(), 0, 9);
            288: Shown := Format(Pg.CuePart.WideIntValue.AsDecimal(), 0, 9);
            289: Shown := Format(Pg.CuePart.CueTextWord.AsBoolean(), 0, 9);
            290: Shown := Format(Pg.CuePart.CueTextNumber.AsBoolean(), 0, 9);
            291: Shown := Format(Pg.CuePart.CueCodeWord.AsBoolean(), 0, 9);
            292: Shown := Format(Pg.CuePart.CueCodeNumber.AsBoolean(), 0, 9);
            293: Shown := Format(Pg.CuePart.CueIntValue.AsBoolean(), 0, 9);
            294: Shown := Format(Pg.CuePart.CueIntZero.AsBoolean(), 0, 9);
            295: Shown := Format(Pg.CuePart.CueDecValue.AsBoolean(), 0, 9);
            296: Shown := Format(Pg.CuePart.CueDecBig.AsBoolean(), 0, 9);
            297: Shown := Format(Pg.CuePart.CueBoolValue.AsBoolean(), 0, 9);
            298: Shown := Format(Pg.CuePart.CueDayValue.AsBoolean(), 0, 9);
            299: Shown := Format(Pg.CuePart.CueBigValue.AsBoolean(), 0, 9);
            300: Shown := Format(Pg.CuePart.CueOptValue.AsBoolean(), 0, 9);
            301: Shown := Format(Pg.CuePart.CueAtValue.AsBoolean(), 0, 9);
            302: Shown := Format(Pg.CuePart.CueStampValue.AsBoolean(), 0, 9);
            303: Shown := Format(Pg.CuePart.CueGuidValue.AsBoolean(), 0, 9);
            304: Shown := Format(Pg.CuePart.CueKindValue.AsBoolean(), 0, 9);
            305: Shown := Format(Pg.CuePart.CueSpanValue.AsBoolean(), 0, 9);
            306: Shown := Format(Pg.CuePart.WideCodeWord.AsBoolean(), 0, 9);
            307: Shown := Format(Pg.CuePart.WideIntValue.AsBoolean(), 0, 9);
            308: Shown := Format(Pg.CuePart.CueTextWord.AsDate(), 0, 9);
            309: Shown := Format(Pg.CuePart.CueTextNumber.AsDate(), 0, 9);
            310: Shown := Format(Pg.CuePart.CueCodeWord.AsDate(), 0, 9);
            311: Shown := Format(Pg.CuePart.CueCodeNumber.AsDate(), 0, 9);
            312: Shown := Format(Pg.CuePart.CueIntValue.AsDate(), 0, 9);
            313: Shown := Format(Pg.CuePart.CueIntZero.AsDate(), 0, 9);
            314: Shown := Format(Pg.CuePart.CueDecValue.AsDate(), 0, 9);
            315: Shown := Format(Pg.CuePart.CueDecBig.AsDate(), 0, 9);
            316: Shown := Format(Pg.CuePart.CueBoolValue.AsDate(), 0, 9);
            317: Shown := Format(Pg.CuePart.CueDayValue.AsDate(), 0, 9);
            318: Shown := Format(Pg.CuePart.CueBigValue.AsDate(), 0, 9);
            319: Shown := Format(Pg.CuePart.CueOptValue.AsDate(), 0, 9);
            320: Shown := Format(Pg.CuePart.CueAtValue.AsDate(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryCardPartOfCard9(var Pg: TestPage "LT GFI Cue Part Host"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            321: Shown := Format(Pg.CuePart.CueStampValue.AsDate(), 0, 9);
            322: Shown := Format(Pg.CuePart.CueGuidValue.AsDate(), 0, 9);
            323: Shown := Format(Pg.CuePart.CueKindValue.AsDate(), 0, 9);
            324: Shown := Format(Pg.CuePart.CueSpanValue.AsDate(), 0, 9);
            325: Shown := Format(Pg.CuePart.WideCodeWord.AsDate(), 0, 9);
            326: Shown := Format(Pg.CuePart.WideIntValue.AsDate(), 0, 9);
            327: Shown := Format(Pg.CuePart.CueTextWord.AsTime(), 0, 9);
            328: Shown := Format(Pg.CuePart.CueTextNumber.AsTime(), 0, 9);
            329: Shown := Format(Pg.CuePart.CueCodeWord.AsTime(), 0, 9);
            330: Shown := Format(Pg.CuePart.CueCodeNumber.AsTime(), 0, 9);
            331: Shown := Format(Pg.CuePart.CueIntValue.AsTime(), 0, 9);
            332: Shown := Format(Pg.CuePart.CueIntZero.AsTime(), 0, 9);
            333: Shown := Format(Pg.CuePart.CueDecValue.AsTime(), 0, 9);
            334: Shown := Format(Pg.CuePart.CueDecBig.AsTime(), 0, 9);
            335: Shown := Format(Pg.CuePart.CueBoolValue.AsTime(), 0, 9);
            336: Shown := Format(Pg.CuePart.CueDayValue.AsTime(), 0, 9);
            337: Shown := Format(Pg.CuePart.CueBigValue.AsTime(), 0, 9);
            338: Shown := Format(Pg.CuePart.CueOptValue.AsTime(), 0, 9);
            339: Shown := Format(Pg.CuePart.CueAtValue.AsTime(), 0, 9);
            340: Shown := Format(Pg.CuePart.CueStampValue.AsTime(), 0, 9);
            341: Shown := Format(Pg.CuePart.CueGuidValue.AsTime(), 0, 9);
            342: Shown := Format(Pg.CuePart.CueKindValue.AsTime(), 0, 9);
            343: Shown := Format(Pg.CuePart.CueSpanValue.AsTime(), 0, 9);
            344: Shown := Format(Pg.CuePart.WideCodeWord.AsTime(), 0, 9);
            345: Shown := Format(Pg.CuePart.WideIntValue.AsTime(), 0, 9);
            346: Pg.CuePart.CueTextWord.AssertEquals('0');
            347: Pg.CuePart.CueTextWord.AssertEquals('');
            348: Pg.CuePart.CueTextNumber.AssertEquals('0');
            349: Pg.CuePart.CueTextNumber.AssertEquals('');
            350: Pg.CuePart.CueCodeWord.AssertEquals('0');
            351: Pg.CuePart.CueCodeWord.AssertEquals('');
            352: Pg.CuePart.CueCodeNumber.AssertEquals('0');
            353: Pg.CuePart.CueCodeNumber.AssertEquals('');
            354: Pg.CuePart.CueIntValue.AssertEquals('0');
            355: Pg.CuePart.CueIntValue.AssertEquals('');
            356: Pg.CuePart.CueIntZero.AssertEquals('0');
            357: Pg.CuePart.CueIntZero.AssertEquals('');
            358: Pg.CuePart.CueDecValue.AssertEquals('0');
            359: Pg.CuePart.CueDecValue.AssertEquals('');
            360: Pg.CuePart.CueDecBig.AssertEquals('0');
        end;
    end;

    [TryFunction]
    local procedure TryCardPartOfCard10(var Pg: TestPage "LT GFI Cue Part Host"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            361: Pg.CuePart.CueDecBig.AssertEquals('');
            362: Pg.CuePart.CueBoolValue.AssertEquals('0');
            363: Pg.CuePart.CueBoolValue.AssertEquals('');
            364: Pg.CuePart.CueDayValue.AssertEquals('0');
            365: Pg.CuePart.CueDayValue.AssertEquals('');
            366: Pg.CuePart.CueBigValue.AssertEquals('0');
            367: Pg.CuePart.CueBigValue.AssertEquals('');
            368: Pg.CuePart.CueOptValue.AssertEquals('0');
            369: Pg.CuePart.CueOptValue.AssertEquals('');
            370: Pg.CuePart.CueAtValue.AssertEquals('0');
            371: Pg.CuePart.CueAtValue.AssertEquals('');
            372: Pg.CuePart.CueStampValue.AssertEquals('0');
            373: Pg.CuePart.CueStampValue.AssertEquals('');
            374: Pg.CuePart.CueGuidValue.AssertEquals('0');
            375: Pg.CuePart.CueGuidValue.AssertEquals('');
            376: Pg.CuePart.CueKindValue.AssertEquals('0');
            377: Pg.CuePart.CueKindValue.AssertEquals('');
            378: Pg.CuePart.CueSpanValue.AssertEquals('0');
            379: Pg.CuePart.CueSpanValue.AssertEquals('');
            380: Pg.CuePart.WideCodeWord.AssertEquals('0');
            381: Pg.CuePart.WideCodeWord.AssertEquals('');
            382: Pg.CuePart.WideIntValue.AssertEquals('0');
            383: Pg.CuePart.WideIntValue.AssertEquals('');
            384: Pg.CuePart.CueTextWord.AssertEquals(0);
            385: Pg.CuePart.CueCodeWord.AssertEquals(0);
            386: Pg.CuePart.CueDecValue.AssertEquals('0.00');
        end;
    end;

    local procedure ReadCardPartOfCard(var Pg: TestPage "LT GFI Cue Part Host"; Cell: Integer): Text
    var
        Shown: Text;
        Done: Boolean;
    begin
        ClearLastError();
        case (Cell - 1) div 40 of
            0: Done := TryCardPartOfCard1(Pg, Cell, Shown);
            1: Done := TryCardPartOfCard2(Pg, Cell, Shown);
            2: Done := TryCardPartOfCard3(Pg, Cell, Shown);
            3: Done := TryCardPartOfCard4(Pg, Cell, Shown);
            4: Done := TryCardPartOfCard5(Pg, Cell, Shown);
            5: Done := TryCardPartOfCard6(Pg, Cell, Shown);
            6: Done := TryCardPartOfCard7(Pg, Cell, Shown);
            7: Done := TryCardPartOfCard8(Pg, Cell, Shown);
            8: Done := TryCardPartOfCard9(Pg, Cell, Shown);
            9: Done := TryCardPartOfCard10(Pg, Cell, Shown);
        end;
        if Done then
            exit(Shown);
        exit(Failure());
    end;

    [TryFunction]
    local procedure TryWideCard1(var Pg: TestPage "LT CTR Wide Cues"; Cell: Integer; var Shown: Text)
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
        end;
    end;

    [TryFunction]
    local procedure TryWideCard2(var Pg: TestPage "LT CTR Wide Cues"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryWideCard3(var Pg: TestPage "LT CTR Wide Cues"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryWideCard4(var Pg: TestPage "LT CTR Wide Cues"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryWideCard5(var Pg: TestPage "LT CTR Wide Cues"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryWideCard6(var Pg: TestPage "LT CTR Wide Cues"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
        end;
    end;

    [TryFunction]
    local procedure TryWideCard7(var Pg: TestPage "LT CTR Wide Cues"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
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
            254: Shown := Format(Pg.CueTextWord.AsDecimal(), 0, 9);
            255: Shown := Format(Pg.CueTextNumber.AsDecimal(), 0, 9);
            256: Shown := Format(Pg.CueCodeWord.AsDecimal(), 0, 9);
            257: Shown := Format(Pg.CueCodeNumber.AsDecimal(), 0, 9);
            258: Shown := Format(Pg.CueIntValue.AsDecimal(), 0, 9);
            259: Shown := Format(Pg.CueIntZero.AsDecimal(), 0, 9);
            260: Shown := Format(Pg.CueDecValue.AsDecimal(), 0, 9);
            261: Shown := Format(Pg.CueDecBig.AsDecimal(), 0, 9);
            262: Shown := Format(Pg.CueBoolValue.AsDecimal(), 0, 9);
            263: Shown := Format(Pg.CueDayValue.AsDecimal(), 0, 9);
            264: Shown := Format(Pg.CueBigValue.AsDecimal(), 0, 9);
            265: Shown := Format(Pg.CueOptValue.AsDecimal(), 0, 9);
            266: Shown := Format(Pg.CueAtValue.AsDecimal(), 0, 9);
            267: Shown := Format(Pg.CueStampValue.AsDecimal(), 0, 9);
            268: Shown := Format(Pg.CueGuidValue.AsDecimal(), 0, 9);
            269: Shown := Format(Pg.CueKindValue.AsDecimal(), 0, 9);
            270: Shown := Format(Pg.CueSpanValue.AsDecimal(), 0, 9);
            271: Shown := Format(Pg.CueTextWord.AsBoolean(), 0, 9);
            272: Shown := Format(Pg.CueTextNumber.AsBoolean(), 0, 9);
            273: Shown := Format(Pg.CueCodeWord.AsBoolean(), 0, 9);
            274: Shown := Format(Pg.CueCodeNumber.AsBoolean(), 0, 9);
            275: Shown := Format(Pg.CueIntValue.AsBoolean(), 0, 9);
            276: Shown := Format(Pg.CueIntZero.AsBoolean(), 0, 9);
            277: Shown := Format(Pg.CueDecValue.AsBoolean(), 0, 9);
            278: Shown := Format(Pg.CueDecBig.AsBoolean(), 0, 9);
            279: Shown := Format(Pg.CueBoolValue.AsBoolean(), 0, 9);
            280: Shown := Format(Pg.CueDayValue.AsBoolean(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryWideCard8(var Pg: TestPage "LT CTR Wide Cues"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            281: Shown := Format(Pg.CueBigValue.AsBoolean(), 0, 9);
            282: Shown := Format(Pg.CueOptValue.AsBoolean(), 0, 9);
            283: Shown := Format(Pg.CueAtValue.AsBoolean(), 0, 9);
            284: Shown := Format(Pg.CueStampValue.AsBoolean(), 0, 9);
            285: Shown := Format(Pg.CueGuidValue.AsBoolean(), 0, 9);
            286: Shown := Format(Pg.CueKindValue.AsBoolean(), 0, 9);
            287: Shown := Format(Pg.CueSpanValue.AsBoolean(), 0, 9);
            288: Shown := Format(Pg.CueTextWord.AsDate(), 0, 9);
            289: Shown := Format(Pg.CueTextNumber.AsDate(), 0, 9);
            290: Shown := Format(Pg.CueCodeWord.AsDate(), 0, 9);
            291: Shown := Format(Pg.CueCodeNumber.AsDate(), 0, 9);
            292: Shown := Format(Pg.CueIntValue.AsDate(), 0, 9);
            293: Shown := Format(Pg.CueIntZero.AsDate(), 0, 9);
            294: Shown := Format(Pg.CueDecValue.AsDate(), 0, 9);
            295: Shown := Format(Pg.CueDecBig.AsDate(), 0, 9);
            296: Shown := Format(Pg.CueBoolValue.AsDate(), 0, 9);
            297: Shown := Format(Pg.CueDayValue.AsDate(), 0, 9);
            298: Shown := Format(Pg.CueBigValue.AsDate(), 0, 9);
            299: Shown := Format(Pg.CueOptValue.AsDate(), 0, 9);
            300: Shown := Format(Pg.CueAtValue.AsDate(), 0, 9);
            301: Shown := Format(Pg.CueStampValue.AsDate(), 0, 9);
            302: Shown := Format(Pg.CueGuidValue.AsDate(), 0, 9);
            303: Shown := Format(Pg.CueKindValue.AsDate(), 0, 9);
            304: Shown := Format(Pg.CueSpanValue.AsDate(), 0, 9);
            305: Shown := Format(Pg.CueTextWord.AsTime(), 0, 9);
            306: Shown := Format(Pg.CueTextNumber.AsTime(), 0, 9);
            307: Shown := Format(Pg.CueCodeWord.AsTime(), 0, 9);
            308: Shown := Format(Pg.CueCodeNumber.AsTime(), 0, 9);
            309: Shown := Format(Pg.CueIntValue.AsTime(), 0, 9);
            310: Shown := Format(Pg.CueIntZero.AsTime(), 0, 9);
            311: Shown := Format(Pg.CueDecValue.AsTime(), 0, 9);
            312: Shown := Format(Pg.CueDecBig.AsTime(), 0, 9);
            313: Shown := Format(Pg.CueBoolValue.AsTime(), 0, 9);
            314: Shown := Format(Pg.CueDayValue.AsTime(), 0, 9);
            315: Shown := Format(Pg.CueBigValue.AsTime(), 0, 9);
            316: Shown := Format(Pg.CueOptValue.AsTime(), 0, 9);
            317: Shown := Format(Pg.CueAtValue.AsTime(), 0, 9);
            318: Shown := Format(Pg.CueStampValue.AsTime(), 0, 9);
            319: Shown := Format(Pg.CueGuidValue.AsTime(), 0, 9);
            320: Shown := Format(Pg.CueKindValue.AsTime(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure TryWideCard9(var Pg: TestPage "LT CTR Wide Cues"; Cell: Integer; var Shown: Text)
    var
        OptRow: Record "LT GFI Cue Row";
    begin
        Shown := 'equal';
        case Cell of
            321: Shown := Format(Pg.CueSpanValue.AsTime(), 0, 9);
            322: Pg.CueTextWord.AssertEquals('0');
            323: Pg.CueTextWord.AssertEquals('');
            324: Pg.CueTextNumber.AssertEquals('0');
            325: Pg.CueTextNumber.AssertEquals('');
            326: Pg.CueCodeWord.AssertEquals('0');
            327: Pg.CueCodeWord.AssertEquals('');
            328: Pg.CueCodeNumber.AssertEquals('0');
            329: Pg.CueCodeNumber.AssertEquals('');
            330: Pg.CueIntValue.AssertEquals('0');
            331: Pg.CueIntValue.AssertEquals('');
            332: Pg.CueIntZero.AssertEquals('0');
            333: Pg.CueIntZero.AssertEquals('');
            334: Pg.CueDecValue.AssertEquals('0');
            335: Pg.CueDecValue.AssertEquals('');
            336: Pg.CueDecBig.AssertEquals('0');
            337: Pg.CueDecBig.AssertEquals('');
            338: Pg.CueBoolValue.AssertEquals('0');
            339: Pg.CueBoolValue.AssertEquals('');
            340: Pg.CueDayValue.AssertEquals('0');
            341: Pg.CueDayValue.AssertEquals('');
            342: Pg.CueBigValue.AssertEquals('0');
            343: Pg.CueBigValue.AssertEquals('');
            344: Pg.CueOptValue.AssertEquals('0');
            345: Pg.CueOptValue.AssertEquals('');
            346: Pg.CueAtValue.AssertEquals('0');
            347: Pg.CueAtValue.AssertEquals('');
            348: Pg.CueStampValue.AssertEquals('0');
            349: Pg.CueStampValue.AssertEquals('');
            350: Pg.CueGuidValue.AssertEquals('0');
            351: Pg.CueGuidValue.AssertEquals('');
            352: Pg.CueKindValue.AssertEquals('0');
            353: Pg.CueKindValue.AssertEquals('');
            354: Pg.CueSpanValue.AssertEquals('0');
            355: Pg.CueSpanValue.AssertEquals('');
            356: Pg.CueTextWord.AssertEquals(0);
            357: Pg.CueCodeWord.AssertEquals(0);
            358: Pg.CueDecValue.AssertEquals('0.00');
        end;
    end;

    local procedure ReadWideCard(var Pg: TestPage "LT CTR Wide Cues"; Cell: Integer): Text
    var
        Shown: Text;
        Done: Boolean;
    begin
        ClearLastError();
        case (Cell - 1) div 40 of
            0: Done := TryWideCard1(Pg, Cell, Shown);
            1: Done := TryWideCard2(Pg, Cell, Shown);
            2: Done := TryWideCard3(Pg, Cell, Shown);
            3: Done := TryWideCard4(Pg, Cell, Shown);
            4: Done := TryWideCard5(Pg, Cell, Shown);
            5: Done := TryWideCard6(Pg, Cell, Shown);
            6: Done := TryWideCard7(Pg, Cell, Shown);
            7: Done := TryWideCard8(Pg, Cell, Shown);
            8: Done := TryWideCard9(Pg, Cell, Shown);
        end;
        if Done then
            exit(Shown);
        exit(Failure());
    end;
}
