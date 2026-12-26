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
        CheckCard(Pg, 1, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0|0|0|0|5|0|2|1234|0|0|0|1|0|0|0|1|0|0|5');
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
        CheckCard(Pg, 20, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0|0|0|0|5|0|1.5|1234.5|0|0|0|1|0|0|0|1|0|0|5');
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
        CheckCard(Pg, 39, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.');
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
        CheckCard(Pg, 58, 'TextWord|TextNumber|CodeWord|CodeNumber|BoolValue|DayValue|BigValue|AtValue|StampValue|GuidValue|SpanValue|WideCodeWord',
            '');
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
        CheckCard(Pg, 70, 'IntValue|IntZero|DecValue|DecBig|OptValue|KindValue|WideIntValue',
            'error DateInvalid: The date is not valid.||error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.|' +
            'error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.|0001-01-02|0001-01-02|' +
            'error DateInvalid: The date is not valid.');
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
        CheckCard(Pg, 77, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '||||00:00:00.004||00:00:00.001|00:00:01.233||||00:00:00||||00:00:00|||00:00:00.004');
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
        CheckCard(Pg, 96, 'stored|zero|blank|int',
            'error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = ''Alpha'', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''|equal');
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
        CheckCard(Pg, 100, 'stored|zero|int',
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = ''42'', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = ''42'', Actual = ''0''');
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
        CheckCard(Pg, 103, 'stored|zero|int',
            'error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = ''R1'', Actual = ''0''|equal|equal');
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
        CheckCard(Pg, 106, 'stored|zero|int',
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = ''7'', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = ''7'', Actual = ''0''');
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
        CheckCard(Pg, 109, 'stored|text|other|decimal|textother',
            'equal|equal|error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''6'', Actual = ''5''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''6'', Actual = ''5''');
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
        CheckCard(Pg, 114, 'stored|text|blank',
            'equal|equal|error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''');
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
        CheckCard(Pg, 117, 'stored|text|short|other|int',
            'equal|equal|error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''1.5'', Actual = ''1.50''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''2.00'', Actual = ''1.50''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''1.00'', Actual = ''1.50''');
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
        CheckCard(Pg, 122, 'stored|text|plain',
            'equal|equal|error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''1234.5'', Actual = ''1,234.50''');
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
        CheckCard(Pg, 125, 'zero|text',
            'equal|error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = ''Yes'', Actual = ''0''');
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
        CheckCard(Pg, 127, 'zero|text',
            'equal|error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = ''03/03/26'', Actual = ''0''');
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
        CheckCard(Pg, 129, 'text|zero',
            'error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = ''77'', Actual = ''0''|equal');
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
        CheckCard(Pg, 131, 'stored|text|name|other',
            'equal|equal|error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''Beta'', Actual = ''1''|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''2'', Actual = ''1''');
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
        CheckCard(Pg, 135, 'zero|text',
            'equal|error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = ''10:30:00 AM'', Actual = ''0''');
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
        CheckCard(Pg, 137, 'zero|text',
            'equal|error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = ''03/03/26 10:30 AM'', Actual = ''0''');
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
        CheckCard(Pg, 139, 'text|zero',
            'error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = ''{0F2E7C52-6E0B-4F51-9C3A-1B2C3D4E5F60}'', Actual = ''0''|' +
            'equal');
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
        CheckCard(Pg, 141, 'stored|ordinal|text|name|other',
            'equal|equal|equal|error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''Beta'', Actual = ''1''|' +
            'error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''2'', Actual = ''1''');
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
        CheckCard(Pg, 146, 'zero|text',
            'equal|error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = ''1 minute 30 seconds'', Actual = ''0''');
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
        CheckCard(Pg, 148, 'stored|zero|int',
            'error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = ''R1'', Actual = ''0''|equal|equal');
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
        CheckCard(Pg, 151, 'stored|text|other',
            'equal|equal|error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''6'', Actual = ''5''');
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
        CheckCard(Pg, 154, 'BooleanOnText|BooleanOnCode|DateOnText|BigIntegerOnInteger|DecimalOnText|ZeroDecimalOnCode|OptionOnOption|OtherOptionOnOption',
            'error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = ''Yes'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = ''YES'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = ''03/03/26'', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = ''1.5'', Actual = ''0''|equal|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''0'', Actual = ''1''');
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
        CheckCard(Pg, 162, 'EnumOnText',
            'error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = ''Alpha'', Actual = ''0''');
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
        CheckCard(Pg, 163, 'BooleanOnInteger|BooleanOnDecimal|BooleanOnOption|DecimalOnInteger',
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1'', Actual = ''5''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''1.00'', Actual = ''1.50''|equal|' +
            'error ConversionCast: Overflow under conversion of Microsoft.Dynamics.Nav.Runtime.Decimal18 value 5.5 to System.Int32.');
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
        CheckCard(Pg, 167, 'DayValue|AtValue|StampValue|GuidValue',
            'error Evaluate:Conversion: The format of the Date ''0'' does not match your device''s date settings.\\Make sure that the day, month, and year are in the correct order and use the correct separator (such as - or /). Alternatively, you can always use the format ''yyyy-mm-dd''.|' +
            'error Evaluate:Conversion: The value "0" can''t be evaluated into type Time.|' +
            'error Evaluate:Conversion: The value "0" can''t be evaluated into type DateTime.|' +
            'error Evaluate:Argument: The value "0" can''t be evaluated into type GUID.');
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
        CheckCard(Pg, 171, 'IntValueAsInteger|IntValueAsDecimal|IntValueAsBoolean|IntZeroAsInteger|IntZeroAsDecimal|IntZeroAsBoolean|WideIntValueAsInteger|WideIntValueAsDecimal|WideIntValueAsBoolean',
            '1000|1000|error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|-100|-100|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|1000|1000|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.');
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
        CheckCard(Pg, 180, 'IntValue|IntZero|WideIntValue',
            '0001-05-14|error DateInvalid: The date is not valid.|0001-05-14');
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
        CheckCard(Pg, 183, 'IntValueStored|IntValueStoredText|IntValueShown|IntZeroStored|IntZeroStoredText|IntZeroShown|WideIntValueStored|WideIntValueStoredText|WideIntValueShown',
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1000'', Actual = ''999+''|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1000'', Actual = ''999+''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''-100'', Actual = ''999+''|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''-100'', Actual = ''999+''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''1000'', Actual = ''999+''|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''1000'', Actual = ''999+''|equal');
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
        CheckCard(Pg, 211, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0');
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
        CheckCard(Pg, 230, 'TextWordZero|TextWordBlank|TextNumberZero|TextNumberBlank|CodeWordZero|CodeWordBlank|CodeNumberZero|CodeNumberBlank|IntValueZero|IntValueBlank|IntZeroZero|IntZeroBlank|DecValueZero|DecValueBlank|DecBigZero|DecBigBlank|BoolValueZero|BoolValueBlank|DayValueZero|DayValueBlank|BigValueZero|BigValueBlank|OptValueZero|OptValueBlank|AtValueZero|AtValueBlank|StampValueZero|StampValueBlank|GuidValueZero|GuidValueBlank|KindValueZero|KindValueBlank|SpanValueZero|SpanValueBlank|WideCodeWordZero|WideCodeWordBlank|WideIntValueZero|WideIntValueBlank',
            'equal|error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0'', Actual = ''0.00''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0.00''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''0'', Actual = ''0.00''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0.00''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''');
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
        CheckCard(Pg, 268, 'TextWordValue|TextNumberValue|CodeWordValue|CodeNumberValue|IntValueValue|IntZeroValue|DecValueValue|DecBigValue|BoolValueValue|DayValueValue|BigValueValue|OptValueValue|AtValueValue|StampValueValue|GuidValueValue|KindValueValue|SpanValueValue|WideCodeWordValue|WideIntValueValue',
            '0');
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
        CheckCard(Pg, 287, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0');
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
        CheckCard(Pg, 306, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0');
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
        CheckCard(Pg, 325, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.');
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
        CheckCard(Pg, 344, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '');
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
        CheckCard(Pg, 363, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '');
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
        CheckCard(Pg, 382, 'TextWordZero|TextWordBlank|TextNumberZero|TextNumberBlank|CodeWordZero|CodeWordBlank|CodeNumberZero|CodeNumberBlank|IntValueZero|IntValueBlank|IntZeroZero|IntZeroBlank|DecValueZero|DecValueBlank|DecBigZero|DecBigBlank|BoolValueZero|BoolValueBlank|DayValueZero|DayValueBlank|BigValueZero|BigValueBlank|OptValueZero|OptValueBlank|AtValueZero|AtValueBlank|StampValueZero|StampValueBlank|GuidValueZero|GuidValueBlank|KindValueZero|KindValueBlank|SpanValueZero|SpanValueBlank|WideCodeWordZero|WideCodeWordBlank|WideIntValueZero|WideIntValueBlank',
            'equal|error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''');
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
        CheckCard(Pg, 420, 'TextWord|CodeWord|DecValueText',
            'equal|equal|error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0.00'', Actual = ''0''');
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
        CheckCard(Pg, 423, 'TextWordValue|TextNumberValue|CodeWordValue|CodeNumberValue|IntValueValue|IntZeroValue|DecValueValue|DecBigValue|BoolValueValue|DayValueValue|BigValueValue|OptValueValue|AtValueValue|StampValueValue|GuidValueValue|KindValueValue|SpanValueValue|WideCodeWordValue|WideIntValueValue',
            '0|0|0|0|||||0|0|0||0|0|0||0|0|');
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
        CheckCard(Pg, 442, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0|0|0|0|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavInteger.|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavInteger.|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavInteger.|0|0|0|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavInteger.|0|0|0|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavInteger.|0|0|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavInteger.');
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
        CheckCard(Pg, 461, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0|0|0|0|error AL:Format: The input string '''' was not in a correct format.|' +
            'error AL:Format: The input string '''' was not in a correct format.|' +
            'error AL:Format: The input string '''' was not in a correct format.|' +
            'error AL:Format: The input string '''' was not in a correct format.|0|0|0|' +
            'error AL:Format: The input string '''' was not in a correct format.|0|0|0|' +
            'error AL:Format: The input string '''' was not in a correct format.|0|0|' +
            'error AL:Format: The input string '''' was not in a correct format.');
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
        CheckCard(Pg, 480, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.');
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
        CheckCard(Pg, 499, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '||||error Argument: Invalid Conversion. Source: String, Destination: NavDate.|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavDate.|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavDate.|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavDate.||||' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavDate.||||' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavDate.|||' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavDate.');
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
        CheckCard(Pg, 518, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '||||error AL:Format: The input string '''' was not in a correct format.|' +
            'error AL:Format: The input string '''' was not in a correct format.|' +
            'error AL:Format: The input string '''' was not in a correct format.|' +
            'error AL:Format: The input string '''' was not in a correct format.||||' +
            'error AL:Format: The input string '''' was not in a correct format.||||' +
            'error AL:Format: The input string '''' was not in a correct format.|||' +
            'error AL:Format: The input string '''' was not in a correct format.');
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
        CheckCard(Pg, 537, 'TextWordZero|TextWordBlank|TextNumberZero|TextNumberBlank|CodeWordZero|CodeWordBlank|CodeNumberZero|CodeNumberBlank|IntValueZero|IntValueBlank|IntZeroZero|IntZeroBlank|DecValueZero|DecValueBlank|DecBigZero|DecBigBlank|BoolValueZero|BoolValueBlank|DayValueZero|DayValueBlank|BigValueZero|BigValueBlank|OptValueZero|OptValueBlank|AtValueZero|AtValueBlank|StampValueZero|StampValueBlank|GuidValueZero|GuidValueBlank|KindValueZero|KindValueBlank|SpanValueZero|SpanValueBlank|WideCodeWordZero|WideCodeWordBlank|WideIntValueZero|WideIntValueBlank',
            'equal|error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''0'', Actual = ''''|equal|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''0'', Actual = ''''|equal|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''0'', Actual = ''''|equal|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''0'', Actual = ''''|equal');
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
        CheckCard(Pg, 575, 'TextWord|CodeWord|DecValueText',
            'equal|equal|error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0.00'', Actual = ''''');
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
        CheckCard(Pg, 578, 'TextWordValue|TextNumberValue|CodeWordValue|CodeNumberValue|IntValueValue|IntZeroValue|DecValueValue|DecBigValue|BoolValueValue|DayValueValue|BigValueValue|OptValueValue|AtValueValue|StampValueValue|GuidValueValue|KindValueValue|SpanValueValue|WideCodeWordValue|WideIntValueValue',
            '0');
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
        CheckCard(Pg, 597, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0');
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
        CheckCard(Pg, 616, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0');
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
        CheckCard(Pg, 635, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.');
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
        CheckCard(Pg, 654, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '');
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
        CheckCard(Pg, 673, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '');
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
        CheckCard(Pg, 692, 'TextWordZero|TextWordBlank|TextNumberZero|TextNumberBlank|CodeWordZero|CodeWordBlank|CodeNumberZero|CodeNumberBlank|IntValueZero|IntValueBlank|IntZeroZero|IntZeroBlank|DecValueZero|DecValueBlank|DecBigZero|DecBigBlank|BoolValueZero|BoolValueBlank|DayValueZero|DayValueBlank|BigValueZero|BigValueBlank|OptValueZero|OptValueBlank|AtValueZero|AtValueBlank|StampValueZero|StampValueBlank|GuidValueZero|GuidValueBlank|KindValueZero|KindValueBlank|SpanValueZero|SpanValueBlank|WideCodeWordZero|WideCodeWordBlank|WideIntValueZero|WideIntValueBlank',
            'equal|error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''');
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
        CheckCard(Pg, 730, 'TextWord|CodeWord|DecValueText',
            'equal|equal|error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0.00'', Actual = ''0''');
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
        CheckCard(Pg, 752, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0');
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
        CheckCard(Pg, 771, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0');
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
        CheckCard(Pg, 790, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.');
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
        CheckCard(Pg, 809, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '||||||error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.|' +
            'error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.|||||||||||');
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
        CheckCard(Pg, 828, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '');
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
        CheckCard(Pg, 847, 'TextWordZero|TextWordBlank|TextNumberZero|TextNumberBlank|CodeWordZero|CodeWordBlank|CodeNumberZero|CodeNumberBlank|IntValueZero|IntValueBlank|IntZeroZero|IntZeroBlank|DecValueZero|DecValueBlank|DecBigZero|DecBigBlank|BoolValueZero|BoolValueBlank|DayValueZero|DayValueBlank|BigValueZero|BigValueBlank|OptValueZero|OptValueBlank|AtValueZero|AtValueBlank|StampValueZero|StampValueBlank|GuidValueZero|GuidValueBlank|KindValueZero|KindValueBlank|SpanValueZero|SpanValueBlank|WideCodeWordZero|WideCodeWordBlank|WideIntValueZero|WideIntValueBlank',
            'equal|error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0'', Actual = ''0.00''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0.00''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''0'', Actual = ''0.00''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0.00''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''');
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
        CheckCard(Pg, 885, 'TextWord|CodeWord|IntValue|DecValue|OptValue|KindValue|DecValueText|IntValueOne|OptValueOne',
            'equal|equal|equal|equal|equal|equal|equal|error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''1'', Actual = ''0''');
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
        CheckCardPart(Pg, 1, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0|0|0|0|5|0|2|1234|0|0|0|1|0|0|0|1|0|0|5');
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
        CheckCardPart(Pg, 20, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0|0|0|0|5|0|1.5|1234.5|0|0|0|1|0|0|0|1|0|0|5');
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
        CheckCardPart(Pg, 39, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.');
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
        CheckCardPart(Pg, 58, 'TextWord|TextNumber|CodeWord|CodeNumber|BoolValue|DayValue|BigValue|AtValue|StampValue|GuidValue|SpanValue|WideCodeWord',
            '');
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
        CheckCardPart(Pg, 70, 'IntValue|IntZero|DecValue|DecBig|OptValue|KindValue|WideIntValue',
            'error DateInvalid: The date is not valid.||error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.|' +
            'error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.|0001-01-02|0001-01-02|' +
            'error DateInvalid: The date is not valid.');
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
        CheckCardPart(Pg, 77, 'TextWord_zero|TextNumber_zero|CodeWord_zero|CodeNumber_zero|BoolValue_zero|DayValue_zero|BigValue_zero|AtValue_zero|StampValue_zero|GuidValue_zero|SpanValue_zero|WideCodeWord_zero',
            'equal');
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
        CheckCardPart(Pg, 89, 'TextWord_stored|TextNumber_stored|CodeWord_stored|CodeNumber_stored|IntValue_stored|IntZero_stored|DecValue_stored|DecBig_stored|OptValue_stored|KindValue_stored|KindValue_ordinal|WideCodeWord_stored|WideIntValue_stored',
            'error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = ''Alpha'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = ''42'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = ''R1'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = ''7'', Actual = ''0''|equal|equal|equal|equal|equal|equal|' +
            'equal|error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = ''R1'', Actual = ''0''|equal');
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
        CheckCardPart(Pg, 102, 'TextWord_blank|TextWord_int|TextNumber_int|CodeWord_int|CodeNumber_int|IntValue_text|IntValue_other|IntValue_decimal|IntValue_textother|IntZero_text|IntZero_blank|DecValue_text|DecValue_short|DecValue_other|DecValue_int|DecBig_text|DecBig_plain|BoolValue_text|DayValue_text|BigValue_text|OptValue_text|OptValue_name|OptValue_other|AtValue_text|StampValue_text|GuidValue_text|KindValue_text|KindValue_name|KindValue_other|SpanValue_text|WideCodeWord_int|WideIntValue_text|WideIntValue_other',
            'error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = ''42'', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = ''7'', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''6'', Actual = ''5''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''6'', Actual = ''5''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''1.5'', Actual = ''1.50''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''2.00'', Actual = ''1.50''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''1.00'', Actual = ''1.50''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''1234.5'', Actual = ''1,234.50''|' +
            'error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = ''Yes'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = ''03/03/26'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = ''77'', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''Beta'', Actual = ''1''|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''2'', Actual = ''1''|' +
            'error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = ''10:30:00 AM'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = ''03/03/26 10:30 AM'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = ''{0F2E7C52-6E0B-4F51-9C3A-1B2C3D4E5F60}'', Actual = ''0''|' +
            'equal|error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''Beta'', Actual = ''1''|' +
            'error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''2'', Actual = ''1''|' +
            'error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = ''1 minute 30 seconds'', Actual = ''0''|equal|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''6'', Actual = ''5''');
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
        CheckCardPart(Pg, 135, 'IntValueAsInteger|IntValueAsDecimal|IntValueAsBoolean|IntZeroAsInteger|IntZeroAsDecimal|IntZeroAsBoolean|WideIntValueAsInteger|WideIntValueAsDecimal|WideIntValueAsBoolean',
            '1000|1000|error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|-100|-100|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|1000|1000|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.');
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
        CheckCardPart(Pg, 144, 'IntValue|IntZero|WideIntValue',
            '0001-05-14|error DateInvalid: The date is not valid.|0001-05-14');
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
        CheckCardPart(Pg, 147, 'IntValueStored|IntValueStoredText|IntValueShown|IntZeroStored|IntZeroStoredText|IntZeroShown|WideIntValueStored|WideIntValueStoredText|WideIntValueShown',
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1000'', Actual = ''999+''|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1000'', Actual = ''999+''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''-100'', Actual = ''999+''|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''-100'', Actual = ''999+''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''1000'', Actual = ''999+''|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''1000'', Actual = ''999+''|equal');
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
        CheckCardPart(Pg, 175, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0');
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
        CheckCardPart(Pg, 194, 'TextWordZero|TextWordBlank|TextNumberZero|TextNumberBlank|CodeWordZero|CodeWordBlank|CodeNumberZero|CodeNumberBlank|IntValueZero|IntValueBlank|IntZeroZero|IntZeroBlank|DecValueZero|DecValueBlank|DecBigZero|DecBigBlank|BoolValueZero|BoolValueBlank|DayValueZero|DayValueBlank|BigValueZero|BigValueBlank|OptValueZero|OptValueBlank|AtValueZero|AtValueBlank|StampValueZero|StampValueBlank|GuidValueZero|GuidValueBlank|KindValueZero|KindValueBlank|SpanValueZero|SpanValueBlank|WideCodeWordZero|WideCodeWordBlank|WideIntValueZero|WideIntValueBlank',
            'equal|error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0'', Actual = ''0.00''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0.00''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''0'', Actual = ''0.00''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0.00''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''');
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
        CheckCardPart(Pg, 232, 'TextWordValue|TextNumberValue|CodeWordValue|CodeNumberValue|IntValueValue|IntZeroValue|DecValueValue|DecBigValue|BoolValueValue|DayValueValue|BigValueValue|OptValueValue|AtValueValue|StampValueValue|GuidValueValue|KindValueValue|SpanValueValue|WideCodeWordValue|WideIntValueValue',
            '0');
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
        CheckCardPart(Pg, 251, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0');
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
        CheckCardPart(Pg, 270, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0');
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
        CheckCardPart(Pg, 289, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.');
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
        CheckCardPart(Pg, 308, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '');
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
        CheckCardPart(Pg, 327, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '');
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
        CheckCardPart(Pg, 346, 'TextWordZero|TextWordBlank|TextNumberZero|TextNumberBlank|CodeWordZero|CodeWordBlank|CodeNumberZero|CodeNumberBlank|IntValueZero|IntValueBlank|IntZeroZero|IntZeroBlank|DecValueZero|DecValueBlank|DecBigZero|DecBigBlank|BoolValueZero|BoolValueBlank|DayValueZero|DayValueBlank|BigValueZero|BigValueBlank|OptValueZero|OptValueBlank|AtValueZero|AtValueBlank|StampValueZero|StampValueBlank|GuidValueZero|GuidValueBlank|KindValueZero|KindValueBlank|SpanValueZero|SpanValueBlank|WideCodeWordZero|WideCodeWordBlank|WideIntValueZero|WideIntValueBlank',
            'equal|error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''');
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
        CheckCardPart(Pg, 384, 'TextWord|CodeWord|DecValueText',
            'equal|equal|error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0.00'', Actual = ''0''');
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
        CheckListPart(Pg, 1, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0|0|0|0|5|0|2|1234|0|0|0|1|0|0|0|1|0|0|5');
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
        CheckListPart(Pg, 20, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0|0|0|0|5|0|1.5|1234.5|0|0|0|1|0|0|0|1|0|0|5');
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
        CheckListPart(Pg, 39, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.');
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
        CheckListPart(Pg, 58, 'TextWord|TextNumber|CodeWord|CodeNumber|BoolValue|DayValue|BigValue|AtValue|StampValue|GuidValue|SpanValue|WideCodeWord',
            '');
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
        CheckListPart(Pg, 70, 'IntValue|IntZero|DecValue|DecBig|OptValue|KindValue|WideIntValue',
            'error DateInvalid: The date is not valid.||error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.|' +
            'error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.|0001-01-02|0001-01-02|' +
            'error DateInvalid: The date is not valid.');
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
        CheckListPart(Pg, 77, 'TextWord_zero|TextNumber_zero|CodeWord_zero|CodeNumber_zero|BoolValue_zero|DayValue_zero|BigValue_zero|AtValue_zero|StampValue_zero|GuidValue_zero|SpanValue_zero|WideCodeWord_zero',
            'equal');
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
        CheckListPart(Pg, 89, 'TextWord_stored|TextNumber_stored|CodeWord_stored|CodeNumber_stored|IntValue_stored|IntZero_stored|DecValue_stored|DecBig_stored|OptValue_stored|KindValue_stored|KindValue_ordinal|WideCodeWord_stored|WideIntValue_stored',
            'error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = ''Alpha'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = ''42'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = ''R1'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = ''7'', Actual = ''0''|equal|equal|equal|equal|equal|equal|' +
            'equal|error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = ''R1'', Actual = ''0''|equal');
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
        CheckListPart(Pg, 102, 'TextWord_blank|TextWord_int|TextNumber_int|CodeWord_int|CodeNumber_int|IntValue_text|IntValue_other|IntValue_decimal|IntValue_textother|IntZero_text|IntZero_blank|DecValue_text|DecValue_short|DecValue_other|DecValue_int|DecBig_text|DecBig_plain|BoolValue_text|DayValue_text|BigValue_text|OptValue_text|OptValue_name|OptValue_other|AtValue_text|StampValue_text|GuidValue_text|KindValue_text|KindValue_name|KindValue_other|SpanValue_text|WideCodeWord_int|WideIntValue_text|WideIntValue_other',
            'error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = ''42'', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = ''7'', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''6'', Actual = ''5''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''6'', Actual = ''5''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''1.5'', Actual = ''1.50''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''2.00'', Actual = ''1.50''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''1.00'', Actual = ''1.50''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''1234.5'', Actual = ''1,234.50''|' +
            'error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = ''Yes'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = ''03/03/26'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = ''77'', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''Beta'', Actual = ''1''|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''2'', Actual = ''1''|' +
            'error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = ''10:30:00 AM'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = ''03/03/26 10:30 AM'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = ''{0F2E7C52-6E0B-4F51-9C3A-1B2C3D4E5F60}'', Actual = ''0''|' +
            'equal|error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''Beta'', Actual = ''1''|' +
            'error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''2'', Actual = ''1''|' +
            'error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = ''1 minute 30 seconds'', Actual = ''0''|equal|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''6'', Actual = ''5''');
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
        CheckListPart(Pg, 135, 'IntValueAsInteger|IntValueAsDecimal|IntValueAsBoolean|IntZeroAsInteger|IntZeroAsDecimal|IntZeroAsBoolean|WideIntValueAsInteger|WideIntValueAsDecimal|WideIntValueAsBoolean',
            '1000|1000|error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|-100|-100|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|1000|1000|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.');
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
        CheckListPart(Pg, 144, 'IntValue|IntZero|WideIntValue',
            '0001-05-14|error DateInvalid: The date is not valid.|0001-05-14');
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
        CheckListPart(Pg, 147, 'IntValueStored|IntValueStoredText|IntValueShown|IntZeroStored|IntZeroStoredText|IntZeroShown|WideIntValueStored|WideIntValueStoredText|WideIntValueShown',
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1000'', Actual = ''999+''|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1000'', Actual = ''999+''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''-100'', Actual = ''999+''|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''-100'', Actual = ''999+''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''1000'', Actual = ''999+''|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''1000'', Actual = ''999+''|equal');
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
        CheckListPart(Pg, 175, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0');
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
        CheckListPart(Pg, 194, 'TextWordZero|TextWordBlank|TextNumberZero|TextNumberBlank|CodeWordZero|CodeWordBlank|CodeNumberZero|CodeNumberBlank|IntValueZero|IntValueBlank|IntZeroZero|IntZeroBlank|DecValueZero|DecValueBlank|DecBigZero|DecBigBlank|BoolValueZero|BoolValueBlank|DayValueZero|DayValueBlank|BigValueZero|BigValueBlank|OptValueZero|OptValueBlank|AtValueZero|AtValueBlank|StampValueZero|StampValueBlank|GuidValueZero|GuidValueBlank|KindValueZero|KindValueBlank|SpanValueZero|SpanValueBlank|WideCodeWordZero|WideCodeWordBlank|WideIntValueZero|WideIntValueBlank',
            'equal|error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0'', Actual = ''0.00''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0.00''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''0'', Actual = ''0.00''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0.00''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''');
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
        CheckListPart(Pg, 232, 'TextWordValue|TextNumberValue|CodeWordValue|CodeNumberValue|IntValueValue|IntZeroValue|DecValueValue|DecBigValue|BoolValueValue|DayValueValue|BigValueValue|OptValueValue|AtValueValue|StampValueValue|GuidValueValue|KindValueValue|SpanValueValue|WideCodeWordValue|WideIntValueValue',
            '0');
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
        CheckListPart(Pg, 251, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0');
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
        CheckListPart(Pg, 270, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0');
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
        CheckListPart(Pg, 289, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.');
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
        CheckListPart(Pg, 308, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '');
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
        CheckListPart(Pg, 327, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '');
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
        CheckListPart(Pg, 346, 'TextWordZero|TextWordBlank|TextNumberZero|TextNumberBlank|CodeWordZero|CodeWordBlank|CodeNumberZero|CodeNumberBlank|IntValueZero|IntValueBlank|IntZeroZero|IntZeroBlank|DecValueZero|DecValueBlank|DecBigZero|DecBigBlank|BoolValueZero|BoolValueBlank|DayValueZero|DayValueBlank|BigValueZero|BigValueBlank|OptValueZero|OptValueBlank|AtValueZero|AtValueBlank|StampValueZero|StampValueBlank|GuidValueZero|GuidValueBlank|KindValueZero|KindValueBlank|SpanValueZero|SpanValueBlank|WideCodeWordZero|WideCodeWordBlank|WideIntValueZero|WideIntValueBlank',
            'equal|error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''');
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
        CheckListPart(Pg, 384, 'TextWord|CodeWord|DecValueText',
            'equal|equal|error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0.00'', Actual = ''0''');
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
        CheckList(Pg, 1, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0|0|0|0|5|0|2|1234|0|0|0|1|0|0|0|1|0|0|5');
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
        CheckList(Pg, 20, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0|0|0|0|5|0|1.5|1234.5|0|0|0|1|0|0|0|1|0|0|5');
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
        CheckList(Pg, 39, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.');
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
        CheckList(Pg, 58, 'TextWord|TextNumber|CodeWord|CodeNumber|BoolValue|DayValue|BigValue|AtValue|StampValue|GuidValue|SpanValue|WideCodeWord',
            '');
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
        CheckList(Pg, 70, 'IntValue|IntZero|DecValue|DecBig|OptValue|KindValue|WideIntValue',
            'error DateInvalid: The date is not valid.||error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.|' +
            'error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.|0001-01-02|0001-01-02|' +
            'error DateInvalid: The date is not valid.');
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
        CheckList(Pg, 77, 'TextWord_zero|TextNumber_zero|CodeWord_zero|CodeNumber_zero|BoolValue_zero|DayValue_zero|BigValue_zero|AtValue_zero|StampValue_zero|GuidValue_zero|SpanValue_zero|WideCodeWord_zero',
            'equal');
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
        CheckList(Pg, 89, 'TextWord_stored|TextNumber_stored|CodeWord_stored|CodeNumber_stored|IntValue_stored|IntZero_stored|DecValue_stored|DecBig_stored|OptValue_stored|KindValue_stored|KindValue_ordinal|WideCodeWord_stored|WideIntValue_stored',
            'error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = ''Alpha'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = ''42'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = ''R1'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = ''7'', Actual = ''0''|equal|equal|equal|equal|equal|equal|' +
            'equal|error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = ''R1'', Actual = ''0''|equal');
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
        CheckList(Pg, 102, 'TextWord_blank|TextWord_int|TextNumber_int|CodeWord_int|CodeNumber_int|IntValue_text|IntValue_other|IntValue_decimal|IntValue_textother|IntZero_text|IntZero_blank|DecValue_text|DecValue_short|DecValue_other|DecValue_int|DecBig_text|DecBig_plain|BoolValue_text|DayValue_text|BigValue_text|OptValue_text|OptValue_name|OptValue_other|AtValue_text|StampValue_text|GuidValue_text|KindValue_text|KindValue_name|KindValue_other|SpanValue_text|WideCodeWord_int|WideIntValue_text|WideIntValue_other',
            'error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = ''42'', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = ''7'', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''6'', Actual = ''5''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''6'', Actual = ''5''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''1.5'', Actual = ''1.50''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''2.00'', Actual = ''1.50''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''1.00'', Actual = ''1.50''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''1234.5'', Actual = ''1,234.50''|' +
            'error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = ''Yes'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = ''03/03/26'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = ''77'', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''Beta'', Actual = ''1''|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''2'', Actual = ''1''|' +
            'error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = ''10:30:00 AM'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = ''03/03/26 10:30 AM'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = ''{0F2E7C52-6E0B-4F51-9C3A-1B2C3D4E5F60}'', Actual = ''0''|' +
            'equal|error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''Beta'', Actual = ''1''|' +
            'error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''2'', Actual = ''1''|' +
            'error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = ''1 minute 30 seconds'', Actual = ''0''|equal|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''6'', Actual = ''5''');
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
        CheckList(Pg, 135, 'IntValueAsInteger|IntValueAsDecimal|IntValueAsBoolean|IntZeroAsInteger|IntZeroAsDecimal|IntZeroAsBoolean|WideIntValueAsInteger|WideIntValueAsDecimal|WideIntValueAsBoolean',
            '1000|1000|error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|-100|-100|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|1000|1000|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.');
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
        CheckList(Pg, 144, 'IntValue|IntZero|WideIntValue',
            '0001-05-14|error DateInvalid: The date is not valid.|0001-05-14');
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
        CheckList(Pg, 147, 'IntValueStored|IntValueStoredText|IntValueShown|IntZeroStored|IntZeroStoredText|IntZeroShown|WideIntValueStored|WideIntValueStoredText|WideIntValueShown',
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1000'', Actual = ''999+''|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1000'', Actual = ''999+''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''-100'', Actual = ''999+''|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''-100'', Actual = ''999+''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''1000'', Actual = ''999+''|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''1000'', Actual = ''999+''|equal');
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
        CheckList(Pg, 175, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0');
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
        CheckList(Pg, 194, 'TextWordZero|TextWordBlank|TextNumberZero|TextNumberBlank|CodeWordZero|CodeWordBlank|CodeNumberZero|CodeNumberBlank|IntValueZero|IntValueBlank|IntZeroZero|IntZeroBlank|DecValueZero|DecValueBlank|DecBigZero|DecBigBlank|BoolValueZero|BoolValueBlank|DayValueZero|DayValueBlank|BigValueZero|BigValueBlank|OptValueZero|OptValueBlank|AtValueZero|AtValueBlank|StampValueZero|StampValueBlank|GuidValueZero|GuidValueBlank|KindValueZero|KindValueBlank|SpanValueZero|SpanValueBlank|WideCodeWordZero|WideCodeWordBlank|WideIntValueZero|WideIntValueBlank',
            'equal|error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0'', Actual = ''0.00''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0.00''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''0'', Actual = ''0.00''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0.00''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''');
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
        CheckList(Pg, 232, 'TextWordValue|TextNumberValue|CodeWordValue|CodeNumberValue|IntValueValue|IntZeroValue|DecValueValue|DecBigValue|BoolValueValue|DayValueValue|BigValueValue|OptValueValue|AtValueValue|StampValueValue|GuidValueValue|KindValueValue|SpanValueValue|WideCodeWordValue|WideIntValueValue',
            '0');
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
        CheckList(Pg, 251, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0');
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
        CheckList(Pg, 270, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0');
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
        CheckList(Pg, 289, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.');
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
        CheckList(Pg, 308, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '');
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
        CheckList(Pg, 327, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '');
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
        CheckList(Pg, 346, 'TextWordZero|TextWordBlank|TextNumberZero|TextNumberBlank|CodeWordZero|CodeWordBlank|CodeNumberZero|CodeNumberBlank|IntValueZero|IntValueBlank|IntZeroZero|IntZeroBlank|DecValueZero|DecValueBlank|DecBigZero|DecBigBlank|BoolValueZero|BoolValueBlank|DayValueZero|DayValueBlank|BigValueZero|BigValueBlank|OptValueZero|OptValueBlank|AtValueZero|AtValueBlank|StampValueZero|StampValueBlank|GuidValueZero|GuidValueBlank|KindValueZero|KindValueBlank|SpanValueZero|SpanValueBlank|WideCodeWordZero|WideCodeWordBlank|WideIntValueZero|WideIntValueBlank',
            'equal|error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''');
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
        CheckList(Pg, 384, 'TextWord|CodeWord|DecValueText',
            'equal|equal|error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0.00'', Actual = ''0''');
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
        CheckList(Pg, 387, 'TextWordValue|TextNumberValue|CodeWordValue|CodeNumberValue|IntValueValue|IntZeroValue|DecValueValue|DecBigValue|BoolValueValue|DayValueValue|BigValueValue|OptValueValue|AtValueValue|StampValueValue|GuidValueValue|KindValueValue|SpanValueValue|WideCodeWordValue|WideIntValueValue',
            '0|0|0|0|||||0|0|0||0|0|0||0|0|');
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
        CheckList(Pg, 406, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0|0|0|0|error Argument: Invalid Conversion. Source: String, Destination: NavInteger.|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavInteger.|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavInteger.|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavInteger.|0|0|0|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavInteger.|0|0|0|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavInteger.|0|0|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavInteger.');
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
        CheckList(Pg, 425, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0|0|0|0|error AL:Format: The input string '''' was not in a correct format.|' +
            'error AL:Format: The input string '''' was not in a correct format.|' +
            'error AL:Format: The input string '''' was not in a correct format.|' +
            'error AL:Format: The input string '''' was not in a correct format.|0|0|0|' +
            'error AL:Format: The input string '''' was not in a correct format.|0|0|0|' +
            'error AL:Format: The input string '''' was not in a correct format.|0|0|' +
            'error AL:Format: The input string '''' was not in a correct format.');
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
        CheckList(Pg, 444, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.');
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
        CheckList(Pg, 463, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '||||error Argument: Invalid Conversion. Source: String, Destination: NavDate.|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavDate.|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavDate.|' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavDate.||||' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavDate.||||' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavDate.|||' +
            'error Argument: Invalid Conversion. Source: String, Destination: NavDate.');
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
        CheckList(Pg, 482, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '||||error AL:Format: The input string '''' was not in a correct format.|' +
            'error AL:Format: The input string '''' was not in a correct format.|' +
            'error AL:Format: The input string '''' was not in a correct format.|' +
            'error AL:Format: The input string '''' was not in a correct format.||||' +
            'error AL:Format: The input string '''' was not in a correct format.||||' +
            'error AL:Format: The input string '''' was not in a correct format.|||' +
            'error AL:Format: The input string '''' was not in a correct format.');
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
        CheckList(Pg, 501, 'TextWordZero|TextWordBlank|TextNumberZero|TextNumberBlank|CodeWordZero|CodeWordBlank|CodeNumberZero|CodeNumberBlank|IntValueZero|IntValueBlank|IntZeroZero|IntZeroBlank|DecValueZero|DecValueBlank|DecBigZero|DecBigBlank|BoolValueZero|BoolValueBlank|DayValueZero|DayValueBlank|BigValueZero|BigValueBlank|OptValueZero|OptValueBlank|AtValueZero|AtValueBlank|StampValueZero|StampValueBlank|GuidValueZero|GuidValueBlank|KindValueZero|KindValueBlank|SpanValueZero|SpanValueBlank|WideCodeWordZero|WideCodeWordBlank|WideIntValueZero|WideIntValueBlank',
            'equal|error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0'', Actual = ''''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''0'', Actual = ''''|equal|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''0'', Actual = ''''|equal|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''0'', Actual = ''''|equal|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''0'', Actual = ''''|equal');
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
        CheckList(Pg, 539, 'TextWord|CodeWord|DecValueText',
            'equal|equal|error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0.00'', Actual = ''''');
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
        CheckList(Pg, 542, 'TextWordValue|TextNumberValue|CodeWordValue|CodeNumberValue|IntValueValue|IntZeroValue|DecValueValue|DecBigValue|BoolValueValue|DayValueValue|BigValueValue|OptValueValue|AtValueValue|StampValueValue|GuidValueValue|KindValueValue|SpanValueValue|WideCodeWordValue|WideIntValueValue',
            '0');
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
        CheckList(Pg, 561, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0');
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
        CheckList(Pg, 580, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0');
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
        CheckList(Pg, 599, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.');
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
        CheckList(Pg, 618, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '');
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
        CheckList(Pg, 637, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '');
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
        CheckList(Pg, 656, 'TextWordZero|TextWordBlank|TextNumberZero|TextNumberBlank|CodeWordZero|CodeWordBlank|CodeNumberZero|CodeNumberBlank|IntValueZero|IntValueBlank|IntZeroZero|IntZeroBlank|DecValueZero|DecValueBlank|DecBigZero|DecBigBlank|BoolValueZero|BoolValueBlank|DayValueZero|DayValueBlank|BigValueZero|BigValueBlank|OptValueZero|OptValueBlank|AtValueZero|AtValueBlank|StampValueZero|StampValueBlank|GuidValueZero|GuidValueBlank|KindValueZero|KindValueBlank|SpanValueZero|SpanValueBlank|WideCodeWordZero|WideCodeWordBlank|WideIntValueZero|WideIntValueBlank',
            'equal|error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''');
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
        CheckList(Pg, 694, 'TextWord|CodeWord|DecValueText',
            'equal|equal|error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0.00'', Actual = ''0''');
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
        CheckList(Pg, 716, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0');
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
        CheckList(Pg, 735, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0');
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
        CheckList(Pg, 754, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.');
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
        CheckList(Pg, 773, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '||||||error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.|' +
            'error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.|||||||||||');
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
        CheckList(Pg, 792, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '');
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
        CheckList(Pg, 811, 'TextWordZero|TextWordBlank|TextNumberZero|TextNumberBlank|CodeWordZero|CodeWordBlank|CodeNumberZero|CodeNumberBlank|IntValueZero|IntValueBlank|IntZeroZero|IntZeroBlank|DecValueZero|DecValueBlank|DecBigZero|DecBigBlank|BoolValueZero|BoolValueBlank|DayValueZero|DayValueBlank|BigValueZero|BigValueBlank|OptValueZero|OptValueBlank|AtValueZero|AtValueBlank|StampValueZero|StampValueBlank|GuidValueZero|GuidValueBlank|KindValueZero|KindValueBlank|SpanValueZero|SpanValueBlank|WideCodeWordZero|WideCodeWordBlank|WideIntValueZero|WideIntValueBlank',
            'equal|error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0'', Actual = ''0.00''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0.00''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''0'', Actual = ''0.00''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0.00''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''');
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
        CheckList(Pg, 849, 'TextWord|CodeWord|IntValue|DecValue|OptValue|KindValue|DecValueText|IntValueOne|OptValueOne',
            'equal|equal|equal|equal|equal|equal|equal|error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''1'', Actual = ''0''');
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
        CheckDocument(Pg, 1, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0|0|0|0|5|0|2|1234|0|0|0|1|0|0|0|1|0|0|5');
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
        CheckDocument(Pg, 20, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0|0|0|0|5|0|1.5|1234.5|0|0|0|1|0|0|0|1|0|0|5');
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
        CheckDocument(Pg, 39, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.');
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
        CheckDocument(Pg, 58, 'TextWord|TextNumber|CodeWord|CodeNumber|BoolValue|DayValue|BigValue|AtValue|StampValue|GuidValue|SpanValue|WideCodeWord',
            '');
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
        CheckDocument(Pg, 70, 'IntValue|IntZero|DecValue|DecBig|OptValue|KindValue|WideIntValue',
            'error DateInvalid: The date is not valid.||error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.|' +
            'error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.|0001-01-02|0001-01-02|' +
            'error DateInvalid: The date is not valid.');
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
        CheckDocument(Pg, 77, 'TextWord_zero|TextNumber_zero|CodeWord_zero|CodeNumber_zero|BoolValue_zero|DayValue_zero|BigValue_zero|AtValue_zero|StampValue_zero|GuidValue_zero|SpanValue_zero|WideCodeWord_zero',
            'equal');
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
        CheckDocument(Pg, 89, 'TextWord_stored|TextNumber_stored|CodeWord_stored|CodeNumber_stored|IntValue_stored|IntZero_stored|DecValue_stored|DecBig_stored|OptValue_stored|KindValue_stored|KindValue_ordinal|WideCodeWord_stored|WideIntValue_stored',
            'error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = ''Alpha'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = ''42'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = ''R1'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = ''7'', Actual = ''0''|equal|equal|equal|equal|equal|equal|' +
            'equal|error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = ''R1'', Actual = ''0''|equal');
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
        CheckDocument(Pg, 102, 'TextWord_blank|TextWord_int|TextNumber_int|CodeWord_int|CodeNumber_int|IntValue_text|IntValue_other|IntValue_decimal|IntValue_textother|IntZero_text|IntZero_blank|DecValue_text|DecValue_short|DecValue_other|DecValue_int|DecBig_text|DecBig_plain|BoolValue_text|DayValue_text|BigValue_text|OptValue_text|OptValue_name|OptValue_other|AtValue_text|StampValue_text|GuidValue_text|KindValue_text|KindValue_name|KindValue_other|SpanValue_text|WideCodeWord_int|WideIntValue_text|WideIntValue_other',
            'error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = ''42'', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = ''7'', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''6'', Actual = ''5''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''6'', Actual = ''5''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''1.5'', Actual = ''1.50''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''2.00'', Actual = ''1.50''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''1.00'', Actual = ''1.50''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''1234.5'', Actual = ''1,234.50''|' +
            'error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = ''Yes'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = ''03/03/26'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = ''77'', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''Beta'', Actual = ''1''|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''2'', Actual = ''1''|' +
            'error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = ''10:30:00 AM'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = ''03/03/26 10:30 AM'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = ''{0F2E7C52-6E0B-4F51-9C3A-1B2C3D4E5F60}'', Actual = ''0''|' +
            'equal|error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''Beta'', Actual = ''1''|' +
            'error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''2'', Actual = ''1''|' +
            'error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = ''1 minute 30 seconds'', Actual = ''0''|equal|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''6'', Actual = ''5''');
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
        CheckDocument(Pg, 135, 'IntValueAsInteger|IntValueAsDecimal|IntValueAsBoolean|IntZeroAsInteger|IntZeroAsDecimal|IntZeroAsBoolean|WideIntValueAsInteger|WideIntValueAsDecimal|WideIntValueAsBoolean',
            '1000|1000|error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|-100|-100|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|1000|1000|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.');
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
        CheckDocument(Pg, 144, 'IntValue|IntZero|WideIntValue',
            '0001-05-14|error DateInvalid: The date is not valid.|0001-05-14');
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
        CheckDocument(Pg, 147, 'IntValueStored|IntValueStoredText|IntValueShown|IntZeroStored|IntZeroStoredText|IntZeroShown|WideIntValueStored|WideIntValueStoredText|WideIntValueShown',
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1000'', Actual = ''999+''|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1000'', Actual = ''999+''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''-100'', Actual = ''999+''|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''-100'', Actual = ''999+''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''1000'', Actual = ''999+''|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''1000'', Actual = ''999+''|equal');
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
        CheckDocument(Pg, 175, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0');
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
        CheckDocument(Pg, 194, 'TextWordZero|TextWordBlank|TextNumberZero|TextNumberBlank|CodeWordZero|CodeWordBlank|CodeNumberZero|CodeNumberBlank|IntValueZero|IntValueBlank|IntZeroZero|IntZeroBlank|DecValueZero|DecValueBlank|DecBigZero|DecBigBlank|BoolValueZero|BoolValueBlank|DayValueZero|DayValueBlank|BigValueZero|BigValueBlank|OptValueZero|OptValueBlank|AtValueZero|AtValueBlank|StampValueZero|StampValueBlank|GuidValueZero|GuidValueBlank|KindValueZero|KindValueBlank|SpanValueZero|SpanValueBlank|WideCodeWordZero|WideCodeWordBlank|WideIntValueZero|WideIntValueBlank',
            'equal|error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0'', Actual = ''0.00''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0.00''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''0'', Actual = ''0.00''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0.00''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''');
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
        CheckDocument(Pg, 232, 'TextWordValue|TextNumberValue|CodeWordValue|CodeNumberValue|IntValueValue|IntZeroValue|DecValueValue|DecBigValue|BoolValueValue|DayValueValue|BigValueValue|OptValueValue|AtValueValue|StampValueValue|GuidValueValue|KindValueValue|SpanValueValue|WideCodeWordValue|WideIntValueValue',
            '0');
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
        CheckDocument(Pg, 251, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0');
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
        CheckDocument(Pg, 270, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0');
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
        CheckDocument(Pg, 289, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.');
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
        CheckDocument(Pg, 308, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '');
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
        CheckDocument(Pg, 327, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '');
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
        CheckDocument(Pg, 346, 'TextWordZero|TextWordBlank|TextNumberZero|TextNumberBlank|CodeWordZero|CodeWordBlank|CodeNumberZero|CodeNumberBlank|IntValueZero|IntValueBlank|IntZeroZero|IntZeroBlank|DecValueZero|DecValueBlank|DecBigZero|DecBigBlank|BoolValueZero|BoolValueBlank|DayValueZero|DayValueBlank|BigValueZero|BigValueBlank|OptValueZero|OptValueBlank|AtValueZero|AtValueBlank|StampValueZero|StampValueBlank|GuidValueZero|GuidValueBlank|KindValueZero|KindValueBlank|SpanValueZero|SpanValueBlank|WideCodeWordZero|WideCodeWordBlank|WideIntValueZero|WideIntValueBlank',
            'equal|error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''');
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
        CheckDocument(Pg, 384, 'TextWord|CodeWord|DecValueText',
            'equal|equal|error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0.00'', Actual = ''0''');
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
        CheckCardPartOfCard(Pg, 1, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0|0|0|0|5|0|2|1234|0|0|0|1|0|0|0|1|0|0|5');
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
        CheckCardPartOfCard(Pg, 20, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0|0|0|0|5|0|1.5|1234.5|0|0|0|1|0|0|0|1|0|0|5');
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
        CheckCardPartOfCard(Pg, 39, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.');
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
        CheckCardPartOfCard(Pg, 58, 'TextWord|TextNumber|CodeWord|CodeNumber|BoolValue|DayValue|BigValue|AtValue|StampValue|GuidValue|SpanValue|WideCodeWord',
            '');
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
        CheckCardPartOfCard(Pg, 70, 'IntValue|IntZero|DecValue|DecBig|OptValue|KindValue|WideIntValue',
            'error DateInvalid: The date is not valid.||error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.|' +
            'error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.|0001-01-02|0001-01-02|' +
            'error DateInvalid: The date is not valid.');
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
        CheckCardPartOfCard(Pg, 77, 'TextWord_zero|TextNumber_zero|CodeWord_zero|CodeNumber_zero|BoolValue_zero|DayValue_zero|BigValue_zero|AtValue_zero|StampValue_zero|GuidValue_zero|SpanValue_zero|WideCodeWord_zero',
            'equal');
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
        CheckCardPartOfCard(Pg, 89, 'TextWord_stored|TextNumber_stored|CodeWord_stored|CodeNumber_stored|IntValue_stored|IntZero_stored|DecValue_stored|DecBig_stored|OptValue_stored|KindValue_stored|KindValue_ordinal|WideCodeWord_stored|WideIntValue_stored',
            'error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = ''Alpha'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = ''42'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = ''R1'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = ''7'', Actual = ''0''|equal|equal|equal|equal|equal|equal|' +
            'equal|error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = ''R1'', Actual = ''0''|equal');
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
        CheckCardPartOfCard(Pg, 102, 'TextWord_blank|TextWord_int|TextNumber_int|CodeWord_int|CodeNumber_int|IntValue_text|IntValue_other|IntValue_decimal|IntValue_textother|IntZero_text|IntZero_blank|DecValue_text|DecValue_short|DecValue_other|DecValue_int|DecBig_text|DecBig_plain|BoolValue_text|DayValue_text|BigValue_text|OptValue_text|OptValue_name|OptValue_other|AtValue_text|StampValue_text|GuidValue_text|KindValue_text|KindValue_name|KindValue_other|SpanValue_text|WideCodeWord_int|WideIntValue_text|WideIntValue_other',
            'error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = ''42'', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = ''7'', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''6'', Actual = ''5''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''6'', Actual = ''5''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''1.5'', Actual = ''1.50''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''2.00'', Actual = ''1.50''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''1.00'', Actual = ''1.50''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''1234.5'', Actual = ''1,234.50''|' +
            'error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = ''Yes'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = ''03/03/26'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = ''77'', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''Beta'', Actual = ''1''|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''2'', Actual = ''1''|' +
            'error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = ''10:30:00 AM'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = ''03/03/26 10:30 AM'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = ''{0F2E7C52-6E0B-4F51-9C3A-1B2C3D4E5F60}'', Actual = ''0''|' +
            'equal|error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''Beta'', Actual = ''1''|' +
            'error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''2'', Actual = ''1''|' +
            'error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = ''1 minute 30 seconds'', Actual = ''0''|equal|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''6'', Actual = ''5''');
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
        CheckCardPartOfCard(Pg, 135, 'IntValueAsInteger|IntValueAsDecimal|IntValueAsBoolean|IntZeroAsInteger|IntZeroAsDecimal|IntZeroAsBoolean|WideIntValueAsInteger|WideIntValueAsDecimal|WideIntValueAsBoolean',
            '1000|1000|error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|-100|-100|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|1000|1000|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.');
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
        CheckCardPartOfCard(Pg, 144, 'IntValue|IntZero|WideIntValue',
            '0001-05-14|error DateInvalid: The date is not valid.|0001-05-14');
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
        CheckCardPartOfCard(Pg, 147, 'IntValueStored|IntValueStoredText|IntValueShown|IntZeroStored|IntZeroStoredText|IntZeroShown|WideIntValueStored|WideIntValueStoredText|WideIntValueShown',
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1000'', Actual = ''999+''|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1000'', Actual = ''999+''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''-100'', Actual = ''999+''|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''-100'', Actual = ''999+''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''1000'', Actual = ''999+''|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = ''1000'', Actual = ''999+''|equal');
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
        CheckCardPartOfCard(Pg, 175, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0');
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
        CheckCardPartOfCard(Pg, 194, 'TextWordZero|TextWordBlank|TextNumberZero|TextNumberBlank|CodeWordZero|CodeWordBlank|CodeNumberZero|CodeNumberBlank|IntValueZero|IntValueBlank|IntZeroZero|IntZeroBlank|DecValueZero|DecValueBlank|DecBigZero|DecBigBlank|BoolValueZero|BoolValueBlank|DayValueZero|DayValueBlank|BigValueZero|BigValueBlank|OptValueZero|OptValueBlank|AtValueZero|AtValueBlank|StampValueZero|StampValueBlank|GuidValueZero|GuidValueBlank|KindValueZero|KindValueBlank|SpanValueZero|SpanValueBlank|WideCodeWordZero|WideCodeWordBlank|WideIntValueZero|WideIntValueBlank',
            'equal|error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0'', Actual = ''0.00''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0.00''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''0'', Actual = ''0.00''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0.00''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''');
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
        CheckCardPartOfCard(Pg, 232, 'TextWordValue|TextNumberValue|CodeWordValue|CodeNumberValue|IntValueValue|IntZeroValue|DecValueValue|DecBigValue|BoolValueValue|DayValueValue|BigValueValue|OptValueValue|AtValueValue|StampValueValue|GuidValueValue|KindValueValue|SpanValueValue|WideCodeWordValue|WideIntValueValue',
            '0');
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
        CheckCardPartOfCard(Pg, 251, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0');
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
        CheckCardPartOfCard(Pg, 270, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '0');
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
        CheckCardPartOfCard(Pg, 289, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.');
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
        CheckCardPartOfCard(Pg, 308, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '');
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
        CheckCardPartOfCard(Pg, 327, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue|WideCodeWord|WideIntValue',
            '');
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
        CheckCardPartOfCard(Pg, 346, 'TextWordZero|TextWordBlank|TextNumberZero|TextNumberBlank|CodeWordZero|CodeWordBlank|CodeNumberZero|CodeNumberBlank|IntValueZero|IntValueBlank|IntZeroZero|IntZeroBlank|DecValueZero|DecValueBlank|DecBigZero|DecBigBlank|BoolValueZero|BoolValueBlank|DayValueZero|DayValueBlank|BigValueZero|BigValueBlank|OptValueZero|OptValueBlank|AtValueZero|AtValueBlank|StampValueZero|StampValueBlank|GuidValueZero|GuidValueBlank|KindValueZero|KindValueBlank|SpanValueZero|SpanValueBlank|WideCodeWordZero|WideCodeWordBlank|WideIntValueZero|WideIntValueBlank',
            'equal|error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: WideIntValue Expected = '''', Actual = ''0''');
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
        CheckCardPartOfCard(Pg, 384, 'TextWord|CodeWord|DecValueText',
            'equal|equal|error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0.00'', Actual = ''0''');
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
        CheckWideCard(Pg, 1, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue',
            '0|0|0|0|5|0|2|1234|0|0|0|1|0|0|0|1|0');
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
        CheckWideCard(Pg, 18, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue',
            '0|0|0|0|5|0|1.5|1234.5|0|0|0|1|0|0|0|1|0');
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
        CheckWideCard(Pg, 35, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue',
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.');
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
        CheckWideCard(Pg, 52, 'TextWord|TextNumber|CodeWord|CodeNumber|BoolValue|DayValue|BigValue|AtValue|StampValue|GuidValue|SpanValue',
            '');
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
        CheckWideCard(Pg, 63, 'IntValue|IntZero|DecValue|DecBig|OptValue|KindValue',
            'error DateInvalid: The date is not valid.||error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.|' +
            'error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.|0001-01-02|0001-01-02');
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
        CheckWideCard(Pg, 69, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue',
            '0|0|0|0|5|0|1.50|1,234.50|0|0|0|1|0|0|0|1|0');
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
        CheckWideCard(Pg, 86, 'TextWord_zero|TextNumber_zero|CodeWord_zero|CodeNumber_zero|BoolValue_zero|DayValue_zero|BigValue_zero|AtValue_zero|StampValue_zero|GuidValue_zero|SpanValue_zero',
            'equal');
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
        CheckWideCard(Pg, 97, 'TextWord_stored|TextNumber_stored|CodeWord_stored|CodeNumber_stored|IntValue_stored|IntZero_stored|DecValue_stored|DecBig_stored|OptValue_stored|KindValue_stored|KindValue_ordinal',
            'error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = ''Alpha'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = ''42'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = ''R1'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = ''7'', Actual = ''0''|equal|equal|equal|equal|equal|equal|' +
            'equal');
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
        CheckWideCard(Pg, 108, 'TextWord_blank|TextWord_int|TextNumber_int|CodeWord_int|CodeNumber_int|IntValue_text|IntValue_other|IntValue_decimal|IntValue_textother|IntZero_text|IntZero_blank|DecValue_text|DecValue_short|DecValue_other|DecValue_int|DecBig_text|DecBig_plain|BoolValue_text|DayValue_text|BigValue_text|OptValue_text|OptValue_name|OptValue_other|AtValue_text|StampValue_text|GuidValue_text|KindValue_text|KindValue_name|KindValue_other|SpanValue_text',
            'error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = ''42'', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = ''7'', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''6'', Actual = ''5''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''6'', Actual = ''5''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''1.5'', Actual = ''1.50''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''2.00'', Actual = ''1.50''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''1.00'', Actual = ''1.50''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''1234.5'', Actual = ''1,234.50''|' +
            'error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = ''Yes'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = ''03/03/26'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = ''77'', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''Beta'', Actual = ''1''|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = ''2'', Actual = ''1''|' +
            'error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = ''10:30:00 AM'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = ''03/03/26 10:30 AM'', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = ''{0F2E7C52-6E0B-4F51-9C3A-1B2C3D4E5F60}'', Actual = ''0''|' +
            'equal|error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''Beta'', Actual = ''1''|' +
            'error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = ''2'', Actual = ''1''|' +
            'error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = ''1 minute 30 seconds'', Actual = ''0''');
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
        CheckWideCard(Pg, 138, 'IntValueAsInteger|IntValueAsDecimal|IntValueAsBoolean|IntZeroAsInteger|IntZeroAsDecimal|IntZeroAsBoolean',
            '1000|1000|error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.|-100|-100|' +
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.');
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
        CheckWideCard(Pg, 144, 'IntValue|IntZero',
            '0001-05-14|error DateInvalid: The date is not valid.');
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
        CheckWideCard(Pg, 146, 'IntValueStored|IntValueStoredText|IntValueShown|IntZeroStored|IntZeroStoredText|IntZeroShown',
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1000'', Actual = ''999+''|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = ''1000'', Actual = ''999+''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''-100'', Actual = ''999+''|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = ''-100'', Actual = ''999+''|equal');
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
        CheckWideCard(Pg, 152, 'TextWordValue|TextNumberValue|CodeWordValue|CodeNumberValue|IntValueValue|IntZeroValue|DecValueValue|DecBigValue|BoolValueValue|DayValueValue|BigValueValue|OptValueValue|AtValueValue|StampValueValue|GuidValueValue|KindValueValue|SpanValueValue',
            '0|0|0|0|0|0|0.00|0.00|0|0|0|0|0|0|0|0|0');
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
        CheckWideCard(Pg, 169, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue',
            '0');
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
        CheckWideCard(Pg, 186, 'TextWordZero|TextWordBlank|TextNumberZero|TextNumberBlank|CodeWordZero|CodeWordBlank|CodeNumberZero|CodeNumberBlank|IntValueZero|IntValueBlank|IntZeroZero|IntZeroBlank|DecValueZero|DecValueBlank|DecBigZero|DecBigBlank|BoolValueZero|BoolValueBlank|DayValueZero|DayValueBlank|BigValueZero|BigValueBlank|OptValueZero|OptValueBlank|AtValueZero|AtValueBlank|StampValueZero|StampValueBlank|GuidValueZero|GuidValueBlank|KindValueZero|KindValueBlank|SpanValueZero|SpanValueBlank',
            'equal|error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0'', Actual = ''0.00''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0.00''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = ''0'', Actual = ''0.00''|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0.00''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''');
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
        CheckWideCard(Pg, 220, 'TextWordValue|TextNumberValue|CodeWordValue|CodeNumberValue|IntValueValue|IntZeroValue|DecValueValue|DecBigValue|BoolValueValue|DayValueValue|BigValueValue|OptValueValue|AtValueValue|StampValueValue|GuidValueValue|KindValueValue|SpanValueValue',
            '0');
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
        CheckWideCard(Pg, 237, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue',
            '0');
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
        CheckWideCard(Pg, 254, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue',
            '0');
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
        CheckWideCard(Pg, 271, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue',
            'error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.');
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
        CheckWideCard(Pg, 288, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue',
            '');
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
        CheckWideCard(Pg, 305, 'TextWord|TextNumber|CodeWord|CodeNumber|IntValue|IntZero|DecValue|DecBig|BoolValue|DayValue|BigValue|OptValue|AtValue|StampValue|GuidValue|KindValue|SpanValue',
            '');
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
        CheckWideCard(Pg, 322, 'TextWordZero|TextWordBlank|TextNumberZero|TextNumberBlank|CodeWordZero|CodeWordBlank|CodeNumberZero|CodeNumberBlank|IntValueZero|IntValueBlank|IntZeroZero|IntZeroBlank|DecValueZero|DecValueBlank|DecBigZero|DecBigBlank|BoolValueZero|BoolValueBlank|DayValueZero|DayValueBlank|BigValueZero|BigValueBlank|OptValueZero|OptValueBlank|AtValueZero|AtValueBlank|StampValueZero|StampValueBlank|GuidValueZero|GuidValueBlank|KindValueZero|KindValueBlank|SpanValueZero|SpanValueBlank',
            'equal|error TestAssertEquals: AssertEquals for Field: CueTextWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueTextNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeWord Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueCodeNumber Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueIntZero Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDecBig Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBoolValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueDayValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueBigValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueOptValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueAtValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueStampValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueGuidValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueKindValue Expected = '''', Actual = ''0''|equal|' +
            'error TestAssertEquals: AssertEquals for Field: CueSpanValue Expected = '''', Actual = ''0''');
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
        CheckWideCard(Pg, 356, 'TextWord|CodeWord|DecValueText',
            'equal|equal|error TestAssertEquals: AssertEquals for Field: CueDecValue Expected = ''0.00'', Actual = ''0''');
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

    /// Reads the cells from First on, one for each name in Cells, and compares each with its value in Expected (one value: for all).
    local procedure CheckCard(var Pg: TestPage "LT GFI Cue Types"; First: Integer; Cells: Text; Expected: Text)
    var
        Names: List of [Text];
        Values: List of [Text];
        i: Integer;
    begin
        Names := Cells.Split('|');
        Values := Expected.Split('|');
        Assert.IsTrue(Values.Count() in [1, Names.Count()], 'one value, or one for each cell');
        for i := 1 to Names.Count() do
            if Values.Count() = 1 then
                Assert.AreEqual(Values.Get(1), ReadCard(Pg, First + i - 1), Names.Get(i))
            else
                Assert.AreEqual(Values.Get(i), ReadCard(Pg, First + i - 1), Names.Get(i));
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

    /// Reads the cells from First on, one for each name in Cells, and compares each with its value in Expected (one value: for all).
    local procedure CheckCardPart(var Pg: TestPage "LT GFI Cue Part"; First: Integer; Cells: Text; Expected: Text)
    var
        Names: List of [Text];
        Values: List of [Text];
        i: Integer;
    begin
        Names := Cells.Split('|');
        Values := Expected.Split('|');
        Assert.IsTrue(Values.Count() in [1, Names.Count()], 'one value, or one for each cell');
        for i := 1 to Names.Count() do
            if Values.Count() = 1 then
                Assert.AreEqual(Values.Get(1), ReadCardPart(Pg, First + i - 1), Names.Get(i))
            else
                Assert.AreEqual(Values.Get(i), ReadCardPart(Pg, First + i - 1), Names.Get(i));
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

    /// Reads the cells from First on, one for each name in Cells, and compares each with its value in Expected (one value: for all).
    local procedure CheckListPart(var Pg: TestPage "LT GFI Cue List Part"; First: Integer; Cells: Text; Expected: Text)
    var
        Names: List of [Text];
        Values: List of [Text];
        i: Integer;
    begin
        Names := Cells.Split('|');
        Values := Expected.Split('|');
        Assert.IsTrue(Values.Count() in [1, Names.Count()], 'one value, or one for each cell');
        for i := 1 to Names.Count() do
            if Values.Count() = 1 then
                Assert.AreEqual(Values.Get(1), ReadListPart(Pg, First + i - 1), Names.Get(i))
            else
                Assert.AreEqual(Values.Get(i), ReadListPart(Pg, First + i - 1), Names.Get(i));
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

    /// Reads the cells from First on, one for each name in Cells, and compares each with its value in Expected (one value: for all).
    local procedure CheckList(var Pg: TestPage "LT GFI Cue List"; First: Integer; Cells: Text; Expected: Text)
    var
        Names: List of [Text];
        Values: List of [Text];
        i: Integer;
    begin
        Names := Cells.Split('|');
        Values := Expected.Split('|');
        Assert.IsTrue(Values.Count() in [1, Names.Count()], 'one value, or one for each cell');
        for i := 1 to Names.Count() do
            if Values.Count() = 1 then
                Assert.AreEqual(Values.Get(1), ReadList(Pg, First + i - 1), Names.Get(i))
            else
                Assert.AreEqual(Values.Get(i), ReadList(Pg, First + i - 1), Names.Get(i));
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

    /// Reads the cells from First on, one for each name in Cells, and compares each with its value in Expected (one value: for all).
    local procedure CheckDocument(var Pg: TestPage "LT GFI Cue Doc"; First: Integer; Cells: Text; Expected: Text)
    var
        Names: List of [Text];
        Values: List of [Text];
        i: Integer;
    begin
        Names := Cells.Split('|');
        Values := Expected.Split('|');
        Assert.IsTrue(Values.Count() in [1, Names.Count()], 'one value, or one for each cell');
        for i := 1 to Names.Count() do
            if Values.Count() = 1 then
                Assert.AreEqual(Values.Get(1), ReadDocument(Pg, First + i - 1), Names.Get(i))
            else
                Assert.AreEqual(Values.Get(i), ReadDocument(Pg, First + i - 1), Names.Get(i));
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

    /// Reads the cells from First on, one for each name in Cells, and compares each with its value in Expected (one value: for all).
    local procedure CheckCardPartOfCard(var Pg: TestPage "LT GFI Cue Part Host"; First: Integer; Cells: Text; Expected: Text)
    var
        Names: List of [Text];
        Values: List of [Text];
        i: Integer;
    begin
        Names := Cells.Split('|');
        Values := Expected.Split('|');
        Assert.IsTrue(Values.Count() in [1, Names.Count()], 'one value, or one for each cell');
        for i := 1 to Names.Count() do
            if Values.Count() = 1 then
                Assert.AreEqual(Values.Get(1), ReadCardPartOfCard(Pg, First + i - 1), Names.Get(i))
            else
                Assert.AreEqual(Values.Get(i), ReadCardPartOfCard(Pg, First + i - 1), Names.Get(i));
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

    /// Reads the cells from First on, one for each name in Cells, and compares each with its value in Expected (one value: for all).
    local procedure CheckWideCard(var Pg: TestPage "LT CTR Wide Cues"; First: Integer; Cells: Text; Expected: Text)
    var
        Names: List of [Text];
        Values: List of [Text];
        i: Integer;
    begin
        Names := Cells.Split('|');
        Values := Expected.Split('|');
        Assert.IsTrue(Values.Count() in [1, Names.Count()], 'one value, or one for each cell');
        for i := 1 to Names.Count() do
            if Values.Count() = 1 then
                Assert.AreEqual(Values.Get(1), ReadWideCard(Pg, First + i - 1), Names.Get(i))
            else
                Assert.AreEqual(Values.Get(i), ReadWideCard(Pg, First + i - 1), Names.Get(i));
    end;
}
