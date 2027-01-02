// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/
//   dev-itpro/developer/methods-auto/testfield/testfield-assertequals-method (and Value, AsInteger, AsDecimal, AsBoolean, AsDate, AsTime)
// Scope: in-scope (Cloud-compatible)
// Fixtures used: Assert; BC versions: 27.5+
//
// Area: the typed reads and AssertEquals of a control in a cuegroup of a Card on a stored row, by what the control shows: a page variable,
// an expression, a FlowField, a field or a variable of a page extension, a field with HideValue and one with a number format, for
// thirteen types.
// Result: the source, the format and HideValue change nothing: every read takes the whole number the cue holds, as with a plain field.
// Left out: AsDateTime, and AssertEquals of a value that is no Text on a control that shows 0 for its type: BC then ends the test with an
// exception no AL code catches.
// local object: the sources and properties of the controls are what is under test
enum 70275 "TP Cue Read Kind"
{
    Extensible = false;

    value(0; Zero) { }
    value(1; One) { }
    value(1000; Long) { }
}

table 70275 "TP Cue Read Row"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(10; TextValue; Text[30]) { }
        field(11; CodeValue; Code[20]) { }
        field(12; IntValue; Integer) { }
        field(13; OptValue; Option) { OptionMembers = Zero,One; }
        field(14; EnumValue; Enum "TP Cue Read Kind") { }
        field(15; DecValue; Decimal) { }
        field(16; BoolValue; Boolean) { }
        field(17; DateValue; Date) { }
        field(18; BigValue; BigInteger) { }
        field(19; TimeValue; Time) { }
        field(20; DateTimeValue; DateTime) { }
        field(21; GuidValue; Guid) { }
        field(22; DurValue; Duration) { }
        field(30; IntBlank; Integer) { BlankNumbers = BlankPos; }
        field(40; TextFlow; Text[30]) { FieldClass = FlowField; CalcFormula = lookup("TP Cue Read Row".TextValue where("No." = field("No."))); }
        field(41; CodeFlow; Code[20]) { FieldClass = FlowField; CalcFormula = lookup("TP Cue Read Row".CodeValue where("No." = field("No."))); }
        field(42; IntFlow; Integer) { FieldClass = FlowField; CalcFormula = lookup("TP Cue Read Row".IntValue where("No." = field("No."))); }
        field(43; OptFlow; Option) { OptionMembers = Zero,One; FieldClass = FlowField; CalcFormula = lookup("TP Cue Read Row".OptValue where("No." = field("No."))); }
        field(44; EnumFlow; Enum "TP Cue Read Kind") { FieldClass = FlowField; CalcFormula = lookup("TP Cue Read Row".EnumValue where("No." = field("No."))); }
        field(45; DecFlow; Decimal) { FieldClass = FlowField; CalcFormula = lookup("TP Cue Read Row".DecValue where("No." = field("No."))); }
        field(46; BoolFlow; Boolean) { FieldClass = FlowField; CalcFormula = lookup("TP Cue Read Row".BoolValue where("No." = field("No."))); }
        field(47; DateFlow; Date) { FieldClass = FlowField; CalcFormula = lookup("TP Cue Read Row".DateValue where("No." = field("No."))); }
        field(48; BigFlow; BigInteger) { FieldClass = FlowField; CalcFormula = lookup("TP Cue Read Row".BigValue where("No." = field("No."))); }
        field(49; TimeFlow; Time) { FieldClass = FlowField; CalcFormula = lookup("TP Cue Read Row".TimeValue where("No." = field("No."))); }
        field(50; DateTimeFlow; DateTime) { FieldClass = FlowField; CalcFormula = lookup("TP Cue Read Row".DateTimeValue where("No." = field("No."))); }
        field(51; GuidFlow; Guid) { FieldClass = FlowField; CalcFormula = lookup("TP Cue Read Row".GuidValue where("No." = field("No."))); }
        field(52; DurFlow; Duration) { FieldClass = FlowField; CalcFormula = lookup("TP Cue Read Row".DurValue where("No." = field("No."))); }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 70275 "TP Cue Read Card"
{
    PageType = Card;
    SourceTable = "TP Cue Read Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                field(ExpressionText; TextOf()) { }
                field(ExpressionCode; CodeOf()) { }
                field(ExpressionInt; IntOf()) { }
                field(ExpressionOpt; OptOf()) { }
                field(ExpressionEnum; EnumOf()) { }
                field(ExpressionDec; DecOf()) { }
                field(ExpressionBool; BoolOf()) { }
                field(ExpressionDate; DateOf()) { }
                field(ExpressionBig; BigOf()) { }
                field(ExpressionTime; TimeOf()) { }
                field(ExpressionDateTime; DateTimeOf()) { }
                field(ExpressionGuid; GuidOf()) { }
                field(ExpressionDur; DurOf()) { }
                field(ExpressionSum; Rec.IntValue + 0) { }
                field(FlowFieldText; Rec.TextFlow) { }
                field(FlowFieldCode; Rec.CodeFlow) { }
                field(FlowFieldInt; Rec.IntFlow) { }
                field(FlowFieldOpt; Rec.OptFlow) { }
                field(FlowFieldEnum; Rec.EnumFlow) { }
                field(FlowFieldDec; Rec.DecFlow) { }
                field(FlowFieldBool; Rec.BoolFlow) { }
                field(FlowFieldDate; Rec.DateFlow) { }
                field(FlowFieldBig; Rec.BigFlow) { }
                field(FlowFieldTime; Rec.TimeFlow) { }
                field(FlowFieldDateTime; Rec.DateTimeFlow) { }
                field(FlowFieldGuid; Rec.GuidFlow) { }
                field(FlowFieldDur; Rec.DurFlow) { }
                field(HideValueText; Rec.TextValue) { HideValue = true; }
                field(HideValueCode; Rec.CodeValue) { HideValue = true; }
                field(HideValueInt; Rec.IntValue) { HideValue = true; }
                field(HideValueOpt; Rec.OptValue) { HideValue = true; }
                field(HideValueEnum; Rec.EnumValue) { HideValue = true; }
                field(HideValueDec; Rec.DecValue) { HideValue = true; }
                field(HideValueBool; Rec.BoolValue) { HideValue = true; }
                field(HideValueDate; Rec.DateValue) { HideValue = true; }
                field(HideValueBig; Rec.BigValue) { HideValue = true; }
                field(HideValueTime; Rec.TimeValue) { HideValue = true; }
                field(HideValueDateTime; Rec.DateTimeValue) { HideValue = true; }
                field(HideValueGuid; Rec.GuidValue) { HideValue = true; }
                field(HideValueDur; Rec.DurValue) { HideValue = true; }
                field(FormatInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(FormatIntAuto; Rec.IntValue) { AutoFormatType = 11; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(FormatIntFld; Rec.IntBlank) { }
                field(FormatOpt; Rec.OptValue) { BlankNumbers = BlankPos; }
                field(FormatDec; Rec.DecValue) { BlankNumbers = BlankPos; }
                field(FormatDecPlaces; Rec.DecValue) { DecimalPlaces = 3 : 3; }
                field(FormatBig; Rec.BigValue) { BlankNumbers = BlankPos; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        VarText := Rec.TextValue;
        VarCode := Rec.CodeValue;
        VarInt := Rec.IntValue;
        VarOpt := Rec.OptValue;
        VarEnum := Rec.EnumValue;
        VarDec := Rec.DecValue;
        VarBool := Rec.BoolValue;
        VarDate := Rec.DateValue;
        VarBig := Rec.BigValue;
        VarTime := Rec.TimeValue;
        VarDateTime := Rec.DateTimeValue;
        VarGuid := Rec.GuidValue;
        VarDur := Rec.DurValue;
    end;

    var
        VarText: Text[30];
        VarCode: Code[20];
        VarInt: Integer;
        VarOpt: Option Zero,One;
        VarEnum: Enum "TP Cue Read Kind";
        VarDec: Decimal;
        VarBool: Boolean;
        VarDate: Date;
        VarBig: BigInteger;
        VarTime: Time;
        VarDateTime: DateTime;
        VarGuid: Guid;
        VarDur: Duration;

    local procedure TextOf(): Text[30]
    begin
        exit(Rec.TextValue);
    end;

    local procedure CodeOf(): Code[20]
    begin
        exit(Rec.CodeValue);
    end;

    local procedure IntOf(): Integer
    begin
        exit(Rec.IntValue);
    end;

    local procedure OptOf(): Option
    begin
        exit(Rec.OptValue);
    end;

    local procedure EnumOf(): Enum "TP Cue Read Kind"
    begin
        exit(Rec.EnumValue);
    end;

    local procedure DecOf(): Decimal
    begin
        exit(Rec.DecValue);
    end;

    local procedure BoolOf(): Boolean
    begin
        exit(Rec.BoolValue);
    end;

    local procedure DateOf(): Date
    begin
        exit(Rec.DateValue);
    end;

    local procedure BigOf(): BigInteger
    begin
        exit(Rec.BigValue);
    end;

    local procedure TimeOf(): Time
    begin
        exit(Rec.TimeValue);
    end;

    local procedure DateTimeOf(): DateTime
    begin
        exit(Rec.DateTimeValue);
    end;

    local procedure GuidOf(): Guid
    begin
        exit(Rec.GuidValue);
    end;

    local procedure DurOf(): Duration
    begin
        exit(Rec.DurValue);
    end;
}

pageextension 70275 "TP Cue Read Card Ext" extends "TP Cue Read Card"
{
    layout
    {
        addlast(Cues)
        {
            field(ExtVariableText; ExtVarText) { ApplicationArea = All; }
            field(ExtVariableCode; ExtVarCode) { ApplicationArea = All; }
            field(ExtVariableInt; ExtVarInt) { ApplicationArea = All; }
            field(ExtVariableOpt; ExtVarOpt) { ApplicationArea = All; }
            field(ExtVariableEnum; ExtVarEnum) { ApplicationArea = All; }
            field(ExtVariableDec; ExtVarDec) { ApplicationArea = All; }
            field(ExtVariableBool; ExtVarBool) { ApplicationArea = All; }
            field(ExtVariableDate; ExtVarDate) { ApplicationArea = All; }
            field(ExtVariableBig; ExtVarBig) { ApplicationArea = All; }
            field(ExtVariableTime; ExtVarTime) { ApplicationArea = All; }
            field(ExtVariableDateTime; ExtVarDateTime) { ApplicationArea = All; }
            field(ExtVariableGuid; ExtVarGuid) { ApplicationArea = All; }
            field(ExtVariableDur; ExtVarDur) { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        ExtVarText := Rec.TextValue;
        ExtVarCode := Rec.CodeValue;
        ExtVarInt := Rec.IntValue;
        ExtVarOpt := Rec.OptValue;
        ExtVarEnum := Rec.EnumValue;
        ExtVarDec := Rec.DecValue;
        ExtVarBool := Rec.BoolValue;
        ExtVarDate := Rec.DateValue;
        ExtVarBig := Rec.BigValue;
        ExtVarTime := Rec.TimeValue;
        ExtVarDateTime := Rec.DateTimeValue;
        ExtVarGuid := Rec.GuidValue;
        ExtVarDur := Rec.DurValue;
    end;

    var
        ExtVarText: Text[30];
        ExtVarCode: Code[20];
        ExtVarInt: Integer;
        ExtVarOpt: Option Zero,One;
        ExtVarEnum: Enum "TP Cue Read Kind";
        ExtVarDec: Decimal;
        ExtVarBool: Boolean;
        ExtVarDate: Date;
        ExtVarBig: BigInteger;
        ExtVarTime: Time;
        ExtVarDateTime: DateTime;
        ExtVarGuid: Guid;
        ExtVarDur: Duration;
}

codeunit 70275 "TP Cue Read Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit Assert;

    local procedure Initialize()
    var
        Row: Record "TP Cue Read Row";
    begin
        Row.DeleteAll();
    end;

    local procedure Store(Number: Integer)
    var
        Row: Record "TP Cue Read Row";
    begin
        Row."No." := 'R1';
        Row.TextValue := 'Alpha';
        Row.CodeValue := 'BETA';
        Row.IntValue := Number;
        Row.OptValue := Number;
        Row.DecValue := 1.5;
        Row.BoolValue := true;
        Row.DateValue := 20260131D;
        Row.BigValue := 77;
        Row.TimeValue := 101500T;
        Row.DateTimeValue := CreateDateTime(20260131D, 101500T);
        Row.GuidValue := '{11111111-2222-3333-4444-555555555555}';
        Row.DurValue := 60000;
        Row.EnumValue := Enum::"TP Cue Read Kind".FromInteger(Number);
        Row.IntBlank := Number;
        Row.Insert();
    end;

    // AsInteger of each type, source or property: Expression.
    [Test]
    procedure Expression_AsInteger()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Text=' + Read(Pg, 1) + '; ';
        Shown += 'Code=' + Read(Pg, 2) + '; ';
        Shown += 'Int=' + Read(Pg, 3) + '; ';
        Shown += 'Opt=' + Read(Pg, 4) + '; ';
        Shown += 'Enum=' + Read(Pg, 5) + '; ';
        Shown += 'Dec=' + Read(Pg, 6) + '; ';
        Shown += 'Bool=' + Read(Pg, 7) + '; ';
        Shown += 'Date=' + Read(Pg, 8) + '; ';
        Shown += 'Big=' + Read(Pg, 9) + '; ';
        Shown += 'Time=' + Read(Pg, 10) + '; ';
        Shown += 'DateTime=' + Read(Pg, 11) + '; ';
        Shown += 'Guid=' + Read(Pg, 12) + '; ';
        Shown += 'Dur=' + Read(Pg, 13) + '; ';
        Shown += 'Sum=' + Read(Pg, 14) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Text=0; ' +
            'Code=0; ' +
            'Int=1; ' +
            'Opt=1; ' +
            'Enum=1; ' +
            'Dec=2; ' +
            'Bool=0; ' +
            'Date=0; ' +
            'Big=0; ' +
            'Time=0; ' +
            'DateTime=0; ' +
            'Guid=0; ' +
            'Dur=0; ' +
            'Sum=1; ',
            Shown, 'Each read');
    end;

    // AsDecimal of each type, source or property: Expression.
    [Test]
    procedure Expression_AsDecimal()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Text=' + Read(Pg, 15) + '; ';
        Shown += 'Code=' + Read(Pg, 16) + '; ';
        Shown += 'Int=' + Read(Pg, 17) + '; ';
        Shown += 'Opt=' + Read(Pg, 18) + '; ';
        Shown += 'Enum=' + Read(Pg, 19) + '; ';
        Shown += 'Dec=' + Read(Pg, 20) + '; ';
        Shown += 'Bool=' + Read(Pg, 21) + '; ';
        Shown += 'Date=' + Read(Pg, 22) + '; ';
        Shown += 'Big=' + Read(Pg, 23) + '; ';
        Shown += 'Time=' + Read(Pg, 24) + '; ';
        Shown += 'DateTime=' + Read(Pg, 25) + '; ';
        Shown += 'Guid=' + Read(Pg, 26) + '; ';
        Shown += 'Dur=' + Read(Pg, 27) + '; ';
        Shown += 'Sum=' + Read(Pg, 28) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Text=0; ' +
            'Code=0; ' +
            'Int=1; ' +
            'Opt=1; ' +
            'Enum=1; ' +
            'Dec=1.5; ' +
            'Bool=0; ' +
            'Date=0; ' +
            'Big=0; ' +
            'Time=0; ' +
            'DateTime=0; ' +
            'Guid=0; ' +
            'Dur=0; ' +
            'Sum=1; ',
            Shown, 'Each read');
    end;

    // AsBoolean of each type, source or property: Expression.
    [Test]
    procedure Expression_AsBoolean()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Text=' + Read(Pg, 29) + '; ';
        Shown += 'Code=' + Read(Pg, 30) + '; ';
        Shown += 'Int=' + Read(Pg, 31) + '; ';
        Shown += 'Opt=' + Read(Pg, 32) + '; ';
        Shown += 'Enum=' + Read(Pg, 33) + '; ';
        Shown += 'Dec=' + Read(Pg, 34) + '; ';
        Shown += 'Bool=' + Read(Pg, 35) + '; ';
        Shown += 'Date=' + Read(Pg, 36) + '; ';
        Shown += 'Big=' + Read(Pg, 37) + '; ';
        Shown += 'Time=' + Read(Pg, 38) + '; ';
        Shown += 'DateTime=' + Read(Pg, 39) + '; ';
        Shown += 'Guid=' + Read(Pg, 40) + '; ';
        Shown += 'Dur=' + Read(Pg, 41) + '; ';
        Shown += 'Sum=' + Read(Pg, 42) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Text=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Code=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Int=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Opt=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Enum=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Dec=error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.; ' +
            'Bool=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Date=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Big=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Time=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'DateTime=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Guid=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Dur=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Sum=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ',
            Shown, 'Each read');
    end;

    // AsDate of each type, source or property: Expression.
    [Test]
    procedure Expression_AsDate()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Text=' + Read(Pg, 43) + '; ';
        Shown += 'Code=' + Read(Pg, 44) + '; ';
        Shown += 'Int=' + Read(Pg, 45) + '; ';
        Shown += 'Opt=' + Read(Pg, 46) + '; ';
        Shown += 'Enum=' + Read(Pg, 47) + '; ';
        Shown += 'Dec=' + Read(Pg, 48) + '; ';
        Shown += 'Bool=' + Read(Pg, 49) + '; ';
        Shown += 'Date=' + Read(Pg, 50) + '; ';
        Shown += 'Big=' + Read(Pg, 51) + '; ';
        Shown += 'Time=' + Read(Pg, 52) + '; ';
        Shown += 'DateTime=' + Read(Pg, 53) + '; ';
        Shown += 'Guid=' + Read(Pg, 54) + '; ';
        Shown += 'Dur=' + Read(Pg, 55) + '; ';
        Shown += 'Sum=' + Read(Pg, 56) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Text=; ' +
            'Code=; ' +
            'Int=0001-01-02; ' +
            'Opt=0001-01-02; ' +
            'Enum=0001-01-02; ' +
            'Dec=error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.; ' +
            'Bool=; ' +
            'Date=; ' +
            'Big=; ' +
            'Time=; ' +
            'DateTime=; ' +
            'Guid=; ' +
            'Dur=; ' +
            'Sum=0001-01-02; ',
            Shown, 'Each read');
    end;

    // AsTime of each type, source or property: Expression.
    [Test]
    procedure Expression_AsTime()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Text=' + Read(Pg, 57) + '; ';
        Shown += 'Code=' + Read(Pg, 58) + '; ';
        Shown += 'Int=' + Read(Pg, 59) + '; ';
        Shown += 'Opt=' + Read(Pg, 60) + '; ';
        Shown += 'Enum=' + Read(Pg, 61) + '; ';
        Shown += 'Dec=' + Read(Pg, 62) + '; ';
        Shown += 'Bool=' + Read(Pg, 63) + '; ';
        Shown += 'Date=' + Read(Pg, 64) + '; ';
        Shown += 'Big=' + Read(Pg, 65) + '; ';
        Shown += 'Time=' + Read(Pg, 66) + '; ';
        Shown += 'DateTime=' + Read(Pg, 67) + '; ';
        Shown += 'Guid=' + Read(Pg, 68) + '; ';
        Shown += 'Dur=' + Read(Pg, 69) + '; ';
        Shown += 'Sum=' + Read(Pg, 70) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Text=; ' +
            'Code=; ' +
            'Int=00:00:00; ' +
            'Opt=00:00:00; ' +
            'Enum=00:00:00; ' +
            'Dec=00:00:00.001; ' +
            'Bool=; ' +
            'Date=; ' +
            'Big=; ' +
            'Time=; ' +
            'DateTime=; ' +
            'Guid=; ' +
            'Dur=; ' +
            'Sum=00:00:00; ',
            Shown, 'Each read');
    end;

    // AssertEquals of texts and of a number on a control that shows a number, source or property: Expression.
    [Test]
    procedure Expression_AssertEquals_Numbers()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Int_0=' + Read(Pg, 71) + '; ';
        Shown += 'Int_1=' + Read(Pg, 72) + '; ';
        Shown += 'Int_Number=' + Read(Pg, 73) + '; ';
        Shown += 'Int_Empty=' + Read(Pg, 74) + '; ';
        Shown += 'Opt_0=' + Read(Pg, 75) + '; ';
        Shown += 'Opt_1=' + Read(Pg, 76) + '; ';
        Shown += 'Opt_Number=' + Read(Pg, 77) + '; ';
        Shown += 'Opt_Empty=' + Read(Pg, 78) + '; ';
        Shown += 'Opt_Stored=' + Read(Pg, 79) + '; ';
        Shown += 'Enum_0=' + Read(Pg, 80) + '; ';
        Shown += 'Enum_1=' + Read(Pg, 81) + '; ';
        Shown += 'Enum_Number=' + Read(Pg, 82) + '; ';
        Shown += 'Enum_Empty=' + Read(Pg, 83) + '; ';
        Shown += 'Enum_Stored=' + Read(Pg, 84) + '; ';
        Shown += 'Dec_0=' + Read(Pg, 85) + '; ';
        Shown += 'Dec_Number=' + Read(Pg, 86) + '; ';
        Shown += 'Sum_0=' + Read(Pg, 87) + '; ';
        Shown += 'Sum_1=' + Read(Pg, 88) + '; ';
        Shown += 'Sum_Number=' + Read(Pg, 89) + '; ';
        Shown += 'Sum_Empty=' + Read(Pg, 90) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Int_0=error TestAssertEquals: AssertEquals for Field: ExpressionInt Expected = ''0'', Actual = ''1''; ' +
            'Int_1=equal; ' +
            'Int_Number=equal; ' +
            'Int_Empty=error TestAssertEquals: AssertEquals for Field: ExpressionInt Expected = '''', Actual = ''1''; ' +
            'Opt_0=error TestAssertEquals: AssertEquals for Field: ExpressionOpt Expected = ''0'', Actual = ''1''; ' +
            'Opt_1=equal; ' +
            'Opt_Number=equal; ' +
            'Opt_Empty=error TestAssertEquals: AssertEquals for Field: ExpressionOpt Expected = '''', Actual = ''1''; ' +
            'Opt_Stored=error TestAssertEquals: AssertEquals for Field: ExpressionOpt Expected = ''One'', Actual = ''1''; ' +
            'Enum_0=error TestAssertEquals: AssertEquals for Field: ExpressionEnum Expected = ''0'', Actual = ''1''; ' +
            'Enum_1=equal; ' +
            'Enum_Number=equal; ' +
            'Enum_Empty=error TestAssertEquals: AssertEquals for Field: ExpressionEnum Expected = '''', Actual = ''1''; ' +
            'Enum_Stored=error TestAssertEquals: AssertEquals for Field: ExpressionEnum Expected = ''One'', Actual = ''1''; ' +
            'Dec_0=error TestAssertEquals: AssertEquals for Field: ExpressionDec Expected = ''0'', Actual = ''1.50''; ' +
            'Dec_Number=equal; ' +
            'Sum_0=error TestAssertEquals: AssertEquals for Field: ExpressionSum Expected = ''0'', Actual = ''1''; ' +
            'Sum_1=equal; ' +
            'Sum_Number=equal; ' +
            'Sum_Empty=error TestAssertEquals: AssertEquals for Field: ExpressionSum Expected = '''', Actual = ''1''; ',
            Shown, 'Each read');
    end;

    // AssertEquals of texts, 0 and a Boolean on a control that shows 0, source or property: Expression.
    [Test]
    procedure Expression_AssertEquals_OtherTypes()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Text_0=' + Read(Pg, 91) + '; ';
        Shown += 'Text_Stored=' + Read(Pg, 92) + '; ';
        Shown += 'Text_Number=' + Read(Pg, 93) + '; ';
        Shown += 'Text_Boolean=' + Read(Pg, 94) + '; ';
        Shown += 'Code_0=' + Read(Pg, 95) + '; ';
        Shown += 'Code_Stored=' + Read(Pg, 96) + '; ';
        Shown += 'Code_Number=' + Read(Pg, 97) + '; ';
        Shown += 'Code_Boolean=' + Read(Pg, 98) + '; ';
        Shown += 'Bool_0=' + Read(Pg, 99) + '; ';
        Shown += 'Bool_Stored=' + Read(Pg, 100) + '; ';
        Shown += 'Date_0=' + Read(Pg, 101) + '; ';
        Shown += 'Big_0=' + Read(Pg, 102) + '; ';
        Shown += 'Time_0=' + Read(Pg, 103) + '; ';
        Shown += 'DateTime_0=' + Read(Pg, 104) + '; ';
        Shown += 'Guid_0=' + Read(Pg, 105) + '; ';
        Shown += 'Dur_0=' + Read(Pg, 106) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Text_0=equal; ' +
            'Text_Stored=error TestAssertEquals: AssertEquals for Field: ExpressionText Expected = ''Alpha'', Actual = ''0''; ' +
            'Text_Number=equal; ' +
            'Text_Boolean=error TestAssertEquals: AssertEquals for Field: ExpressionText Expected = ''No'', Actual = ''0''; ' +
            'Code_0=equal; ' +
            'Code_Stored=error TestAssertEquals: AssertEquals for Field: ExpressionCode Expected = ''BETA'', Actual = ''0''; ' +
            'Code_Number=equal; ' +
            'Code_Boolean=error TestAssertEquals: AssertEquals for Field: ExpressionCode Expected = ''NO'', Actual = ''0''; ' +
            'Bool_0=equal; ' +
            'Bool_Stored=error TestAssertEquals: AssertEquals for Field: ExpressionBool Expected = ''Yes'', Actual = ''0''; ' +
            'Date_0=equal; ' +
            'Big_0=equal; ' +
            'Time_0=equal; ' +
            'DateTime_0=equal; ' +
            'Guid_0=equal; ' +
            'Dur_0=equal; ',
            Shown, 'Each read');
    end;

    // An Integer and an ordinal of 1000, source or property: Expression.
    [Test]
    procedure Expression_LongNumber()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1000);
        Pg.OpenView();
        Shown += 'Int_Value=' + Read(Pg, 107) + '; ';
        Shown += 'Int_AsInteger=' + Read(Pg, 108) + '; ';
        Shown += 'Int_Short=' + Read(Pg, 109) + '; ';
        Shown += 'Int_Text=' + Read(Pg, 110) + '; ';
        Shown += 'Int_Number=' + Read(Pg, 111) + '; ';
        Shown += 'Opt_Value=' + Read(Pg, 112) + '; ';
        Shown += 'Opt_AsInteger=' + Read(Pg, 113) + '; ';
        Shown += 'Opt_Short=' + Read(Pg, 114) + '; ';
        Shown += 'Opt_Text=' + Read(Pg, 115) + '; ';
        Shown += 'Opt_Number=' + Read(Pg, 116) + '; ';
        Shown += 'Enum_Value=' + Read(Pg, 117) + '; ';
        Shown += 'Enum_AsInteger=' + Read(Pg, 118) + '; ';
        Shown += 'Enum_Short=' + Read(Pg, 119) + '; ';
        Shown += 'Enum_Text=' + Read(Pg, 120) + '; ';
        Shown += 'Enum_Number=' + Read(Pg, 121) + '; ';
        Shown += 'Sum_Value=' + Read(Pg, 122) + '; ';
        Shown += 'Sum_AsInteger=' + Read(Pg, 123) + '; ';
        Shown += 'Sum_Short=' + Read(Pg, 124) + '; ';
        Shown += 'Sum_Text=' + Read(Pg, 125) + '; ';
        Shown += 'Sum_Number=' + Read(Pg, 126) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Int_Value=999+; ' +
            'Int_AsInteger=1000; ' +
            'Int_Short=equal; ' +
            'Int_Text=error TestAssertEquals: AssertEquals for Field: ExpressionInt Expected = ''1000'', Actual = ''999+''; ' +
            'Int_Number=error TestAssertEquals: AssertEquals for Field: ExpressionInt Expected = ''1000'', Actual = ''999+''; ' +
            'Opt_Value=999+; ' +
            'Opt_AsInteger=1000; ' +
            'Opt_Short=equal; ' +
            'Opt_Text=error TestAssertEquals: AssertEquals for Field: ExpressionOpt Expected = ''1000'', Actual = ''999+''; ' +
            'Opt_Number=error TestAssertEquals: AssertEquals for Field: ExpressionOpt Expected = ''1000'', Actual = ''999+''; ' +
            'Enum_Value=999+; ' +
            'Enum_AsInteger=1000; ' +
            'Enum_Short=equal; ' +
            'Enum_Text=error TestAssertEquals: AssertEquals for Field: ExpressionEnum Expected = ''1000'', Actual = ''999+''; ' +
            'Enum_Number=error TestAssertEquals: AssertEquals for Field: ExpressionEnum Expected = ''1000'', Actual = ''999+''; ' +
            'Sum_Value=999+; ' +
            'Sum_AsInteger=1000; ' +
            'Sum_Short=equal; ' +
            'Sum_Text=error TestAssertEquals: AssertEquals for Field: ExpressionSum Expected = ''1000'', Actual = ''999+''; ' +
            'Sum_Number=error TestAssertEquals: AssertEquals for Field: ExpressionSum Expected = ''1000'', Actual = ''999+''; ',
            Shown, 'Each read');
    end;

    // AsInteger of each type, source or property: FlowField.
    [Test]
    procedure FlowField_AsInteger()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Text=' + Read(Pg, 127) + '; ';
        Shown += 'Code=' + Read(Pg, 128) + '; ';
        Shown += 'Int=' + Read(Pg, 129) + '; ';
        Shown += 'Opt=' + Read(Pg, 130) + '; ';
        Shown += 'Enum=' + Read(Pg, 131) + '; ';
        Shown += 'Dec=' + Read(Pg, 132) + '; ';
        Shown += 'Bool=' + Read(Pg, 133) + '; ';
        Shown += 'Date=' + Read(Pg, 134) + '; ';
        Shown += 'Big=' + Read(Pg, 135) + '; ';
        Shown += 'Time=' + Read(Pg, 136) + '; ';
        Shown += 'DateTime=' + Read(Pg, 137) + '; ';
        Shown += 'Guid=' + Read(Pg, 138) + '; ';
        Shown += 'Dur=' + Read(Pg, 139) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Text=0; ' +
            'Code=0; ' +
            'Int=1; ' +
            'Opt=1; ' +
            'Enum=1; ' +
            'Dec=2; ' +
            'Bool=0; ' +
            'Date=0; ' +
            'Big=0; ' +
            'Time=0; ' +
            'DateTime=0; ' +
            'Guid=0; ' +
            'Dur=0; ',
            Shown, 'Each read');
    end;

    // AsDecimal of each type, source or property: FlowField.
    [Test]
    procedure FlowField_AsDecimal()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Text=' + Read(Pg, 140) + '; ';
        Shown += 'Code=' + Read(Pg, 141) + '; ';
        Shown += 'Int=' + Read(Pg, 142) + '; ';
        Shown += 'Opt=' + Read(Pg, 143) + '; ';
        Shown += 'Enum=' + Read(Pg, 144) + '; ';
        Shown += 'Dec=' + Read(Pg, 145) + '; ';
        Shown += 'Bool=' + Read(Pg, 146) + '; ';
        Shown += 'Date=' + Read(Pg, 147) + '; ';
        Shown += 'Big=' + Read(Pg, 148) + '; ';
        Shown += 'Time=' + Read(Pg, 149) + '; ';
        Shown += 'DateTime=' + Read(Pg, 150) + '; ';
        Shown += 'Guid=' + Read(Pg, 151) + '; ';
        Shown += 'Dur=' + Read(Pg, 152) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Text=0; ' +
            'Code=0; ' +
            'Int=1; ' +
            'Opt=1; ' +
            'Enum=1; ' +
            'Dec=1.5; ' +
            'Bool=0; ' +
            'Date=0; ' +
            'Big=0; ' +
            'Time=0; ' +
            'DateTime=0; ' +
            'Guid=0; ' +
            'Dur=0; ',
            Shown, 'Each read');
    end;

    // AsBoolean of each type, source or property: FlowField.
    [Test]
    procedure FlowField_AsBoolean()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Text=' + Read(Pg, 153) + '; ';
        Shown += 'Code=' + Read(Pg, 154) + '; ';
        Shown += 'Int=' + Read(Pg, 155) + '; ';
        Shown += 'Opt=' + Read(Pg, 156) + '; ';
        Shown += 'Enum=' + Read(Pg, 157) + '; ';
        Shown += 'Dec=' + Read(Pg, 158) + '; ';
        Shown += 'Bool=' + Read(Pg, 159) + '; ';
        Shown += 'Date=' + Read(Pg, 160) + '; ';
        Shown += 'Big=' + Read(Pg, 161) + '; ';
        Shown += 'Time=' + Read(Pg, 162) + '; ';
        Shown += 'DateTime=' + Read(Pg, 163) + '; ';
        Shown += 'Guid=' + Read(Pg, 164) + '; ';
        Shown += 'Dur=' + Read(Pg, 165) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Text=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Code=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Int=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Opt=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Enum=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Dec=error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.; ' +
            'Bool=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Date=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Big=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Time=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'DateTime=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Guid=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Dur=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ',
            Shown, 'Each read');
    end;

    // AsDate of each type, source or property: FlowField.
    [Test]
    procedure FlowField_AsDate()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Text=' + Read(Pg, 166) + '; ';
        Shown += 'Code=' + Read(Pg, 167) + '; ';
        Shown += 'Int=' + Read(Pg, 168) + '; ';
        Shown += 'Opt=' + Read(Pg, 169) + '; ';
        Shown += 'Enum=' + Read(Pg, 170) + '; ';
        Shown += 'Dec=' + Read(Pg, 171) + '; ';
        Shown += 'Bool=' + Read(Pg, 172) + '; ';
        Shown += 'Date=' + Read(Pg, 173) + '; ';
        Shown += 'Big=' + Read(Pg, 174) + '; ';
        Shown += 'Time=' + Read(Pg, 175) + '; ';
        Shown += 'DateTime=' + Read(Pg, 176) + '; ';
        Shown += 'Guid=' + Read(Pg, 177) + '; ';
        Shown += 'Dur=' + Read(Pg, 178) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Text=; ' +
            'Code=; ' +
            'Int=0001-01-02; ' +
            'Opt=0001-01-02; ' +
            'Enum=0001-01-02; ' +
            'Dec=error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.; ' +
            'Bool=; ' +
            'Date=; ' +
            'Big=; ' +
            'Time=; ' +
            'DateTime=; ' +
            'Guid=; ' +
            'Dur=; ',
            Shown, 'Each read');
    end;

    // AsTime of each type, source or property: FlowField.
    [Test]
    procedure FlowField_AsTime()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Text=' + Read(Pg, 179) + '; ';
        Shown += 'Code=' + Read(Pg, 180) + '; ';
        Shown += 'Int=' + Read(Pg, 181) + '; ';
        Shown += 'Opt=' + Read(Pg, 182) + '; ';
        Shown += 'Enum=' + Read(Pg, 183) + '; ';
        Shown += 'Dec=' + Read(Pg, 184) + '; ';
        Shown += 'Bool=' + Read(Pg, 185) + '; ';
        Shown += 'Date=' + Read(Pg, 186) + '; ';
        Shown += 'Big=' + Read(Pg, 187) + '; ';
        Shown += 'Time=' + Read(Pg, 188) + '; ';
        Shown += 'DateTime=' + Read(Pg, 189) + '; ';
        Shown += 'Guid=' + Read(Pg, 190) + '; ';
        Shown += 'Dur=' + Read(Pg, 191) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Text=; ' +
            'Code=; ' +
            'Int=00:00:00; ' +
            'Opt=00:00:00; ' +
            'Enum=00:00:00; ' +
            'Dec=00:00:00.001; ' +
            'Bool=; ' +
            'Date=; ' +
            'Big=; ' +
            'Time=; ' +
            'DateTime=; ' +
            'Guid=; ' +
            'Dur=; ',
            Shown, 'Each read');
    end;

    // AssertEquals of texts and of a number on a control that shows a number, source or property: FlowField.
    [Test]
    procedure FlowField_AssertEquals_Numbers()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Int_0=' + Read(Pg, 192) + '; ';
        Shown += 'Int_1=' + Read(Pg, 193) + '; ';
        Shown += 'Int_Number=' + Read(Pg, 194) + '; ';
        Shown += 'Int_Empty=' + Read(Pg, 195) + '; ';
        Shown += 'Opt_0=' + Read(Pg, 196) + '; ';
        Shown += 'Opt_1=' + Read(Pg, 197) + '; ';
        Shown += 'Opt_Number=' + Read(Pg, 198) + '; ';
        Shown += 'Opt_Empty=' + Read(Pg, 199) + '; ';
        Shown += 'Opt_Stored=' + Read(Pg, 200) + '; ';
        Shown += 'Enum_0=' + Read(Pg, 201) + '; ';
        Shown += 'Enum_1=' + Read(Pg, 202) + '; ';
        Shown += 'Enum_Number=' + Read(Pg, 203) + '; ';
        Shown += 'Enum_Empty=' + Read(Pg, 204) + '; ';
        Shown += 'Enum_Stored=' + Read(Pg, 205) + '; ';
        Shown += 'Dec_0=' + Read(Pg, 206) + '; ';
        Shown += 'Dec_Number=' + Read(Pg, 207) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Int_0=error TestAssertEquals: AssertEquals for Field: FlowFieldInt Expected = ''0'', Actual = ''1''; ' +
            'Int_1=equal; ' +
            'Int_Number=equal; ' +
            'Int_Empty=error TestAssertEquals: AssertEquals for Field: FlowFieldInt Expected = '''', Actual = ''1''; ' +
            'Opt_0=error TestAssertEquals: AssertEquals for Field: FlowFieldOpt Expected = ''0'', Actual = ''1''; ' +
            'Opt_1=equal; ' +
            'Opt_Number=equal; ' +
            'Opt_Empty=error TestAssertEquals: AssertEquals for Field: FlowFieldOpt Expected = '''', Actual = ''1''; ' +
            'Opt_Stored=error TestAssertEquals: AssertEquals for Field: FlowFieldOpt Expected = ''One'', Actual = ''1''; ' +
            'Enum_0=error TestAssertEquals: AssertEquals for Field: FlowFieldEnum Expected = ''0'', Actual = ''1''; ' +
            'Enum_1=equal; ' +
            'Enum_Number=equal; ' +
            'Enum_Empty=error TestAssertEquals: AssertEquals for Field: FlowFieldEnum Expected = '''', Actual = ''1''; ' +
            'Enum_Stored=error TestAssertEquals: AssertEquals for Field: FlowFieldEnum Expected = ''One'', Actual = ''1''; ' +
            'Dec_0=error TestAssertEquals: AssertEquals for Field: FlowFieldDec Expected = ''0'', Actual = ''1.50''; ' +
            'Dec_Number=equal; ',
            Shown, 'Each read');
    end;

    // AssertEquals of texts, 0 and a Boolean on a control that shows 0, source or property: FlowField.
    [Test]
    procedure FlowField_AssertEquals_OtherTypes()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Text_0=' + Read(Pg, 208) + '; ';
        Shown += 'Text_Stored=' + Read(Pg, 209) + '; ';
        Shown += 'Text_Number=' + Read(Pg, 210) + '; ';
        Shown += 'Text_Boolean=' + Read(Pg, 211) + '; ';
        Shown += 'Code_0=' + Read(Pg, 212) + '; ';
        Shown += 'Code_Stored=' + Read(Pg, 213) + '; ';
        Shown += 'Code_Number=' + Read(Pg, 214) + '; ';
        Shown += 'Code_Boolean=' + Read(Pg, 215) + '; ';
        Shown += 'Bool_0=' + Read(Pg, 216) + '; ';
        Shown += 'Bool_Stored=' + Read(Pg, 217) + '; ';
        Shown += 'Date_0=' + Read(Pg, 218) + '; ';
        Shown += 'Big_0=' + Read(Pg, 219) + '; ';
        Shown += 'Time_0=' + Read(Pg, 220) + '; ';
        Shown += 'DateTime_0=' + Read(Pg, 221) + '; ';
        Shown += 'Guid_0=' + Read(Pg, 222) + '; ';
        Shown += 'Dur_0=' + Read(Pg, 223) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Text_0=equal; ' +
            'Text_Stored=error TestAssertEquals: AssertEquals for Field: FlowFieldText Expected = ''Alpha'', Actual = ''0''; ' +
            'Text_Number=equal; ' +
            'Text_Boolean=error TestAssertEquals: AssertEquals for Field: FlowFieldText Expected = ''No'', Actual = ''0''; ' +
            'Code_0=equal; ' +
            'Code_Stored=error TestAssertEquals: AssertEquals for Field: FlowFieldCode Expected = ''BETA'', Actual = ''0''; ' +
            'Code_Number=equal; ' +
            'Code_Boolean=error TestAssertEquals: AssertEquals for Field: FlowFieldCode Expected = ''NO'', Actual = ''0''; ' +
            'Bool_0=equal; ' +
            'Bool_Stored=error TestAssertEquals: AssertEquals for Field: FlowFieldBool Expected = ''Yes'', Actual = ''0''; ' +
            'Date_0=equal; ' +
            'Big_0=equal; ' +
            'Time_0=equal; ' +
            'DateTime_0=equal; ' +
            'Guid_0=equal; ' +
            'Dur_0=equal; ',
            Shown, 'Each read');
    end;

    // An Integer and an ordinal of 1000, source or property: FlowField.
    [Test]
    procedure FlowField_LongNumber()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1000);
        Pg.OpenView();
        Shown += 'Int_Value=' + Read(Pg, 224) + '; ';
        Shown += 'Int_AsInteger=' + Read(Pg, 225) + '; ';
        Shown += 'Int_Short=' + Read(Pg, 226) + '; ';
        Shown += 'Int_Text=' + Read(Pg, 227) + '; ';
        Shown += 'Int_Number=' + Read(Pg, 228) + '; ';
        Shown += 'Opt_Value=' + Read(Pg, 229) + '; ';
        Shown += 'Opt_AsInteger=' + Read(Pg, 230) + '; ';
        Shown += 'Opt_Short=' + Read(Pg, 231) + '; ';
        Shown += 'Opt_Text=' + Read(Pg, 232) + '; ';
        Shown += 'Opt_Number=' + Read(Pg, 233) + '; ';
        Shown += 'Enum_Value=' + Read(Pg, 234) + '; ';
        Shown += 'Enum_AsInteger=' + Read(Pg, 235) + '; ';
        Shown += 'Enum_Short=' + Read(Pg, 236) + '; ';
        Shown += 'Enum_Text=' + Read(Pg, 237) + '; ';
        Shown += 'Enum_Number=' + Read(Pg, 238) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Int_Value=999+; ' +
            'Int_AsInteger=1000; ' +
            'Int_Short=equal; ' +
            'Int_Text=error TestAssertEquals: AssertEquals for Field: FlowFieldInt Expected = ''1000'', Actual = ''999+''; ' +
            'Int_Number=error TestAssertEquals: AssertEquals for Field: FlowFieldInt Expected = ''1000'', Actual = ''999+''; ' +
            'Opt_Value=999+; ' +
            'Opt_AsInteger=1000; ' +
            'Opt_Short=equal; ' +
            'Opt_Text=error TestAssertEquals: AssertEquals for Field: FlowFieldOpt Expected = ''1000'', Actual = ''999+''; ' +
            'Opt_Number=error TestAssertEquals: AssertEquals for Field: FlowFieldOpt Expected = ''1000'', Actual = ''999+''; ' +
            'Enum_Value=999+; ' +
            'Enum_AsInteger=1000; ' +
            'Enum_Short=equal; ' +
            'Enum_Text=error TestAssertEquals: AssertEquals for Field: FlowFieldEnum Expected = ''1000'', Actual = ''999+''; ' +
            'Enum_Number=error TestAssertEquals: AssertEquals for Field: FlowFieldEnum Expected = ''1000'', Actual = ''999+''; ',
            Shown, 'Each read');
    end;

    // AsInteger of each type, source or property: HideValue.
    [Test]
    procedure HideValue_AsInteger()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Text=' + Read(Pg, 239) + '; ';
        Shown += 'Code=' + Read(Pg, 240) + '; ';
        Shown += 'Int=' + Read(Pg, 241) + '; ';
        Shown += 'Opt=' + Read(Pg, 242) + '; ';
        Shown += 'Enum=' + Read(Pg, 243) + '; ';
        Shown += 'Dec=' + Read(Pg, 244) + '; ';
        Shown += 'Bool=' + Read(Pg, 245) + '; ';
        Shown += 'Date=' + Read(Pg, 246) + '; ';
        Shown += 'Big=' + Read(Pg, 247) + '; ';
        Shown += 'Time=' + Read(Pg, 248) + '; ';
        Shown += 'DateTime=' + Read(Pg, 249) + '; ';
        Shown += 'Guid=' + Read(Pg, 250) + '; ';
        Shown += 'Dur=' + Read(Pg, 251) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Text=0; ' +
            'Code=0; ' +
            'Int=1; ' +
            'Opt=1; ' +
            'Enum=1; ' +
            'Dec=2; ' +
            'Bool=0; ' +
            'Date=0; ' +
            'Big=0; ' +
            'Time=0; ' +
            'DateTime=0; ' +
            'Guid=0; ' +
            'Dur=0; ',
            Shown, 'Each read');
    end;

    // AsDecimal of each type, source or property: HideValue.
    [Test]
    procedure HideValue_AsDecimal()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Text=' + Read(Pg, 252) + '; ';
        Shown += 'Code=' + Read(Pg, 253) + '; ';
        Shown += 'Int=' + Read(Pg, 254) + '; ';
        Shown += 'Opt=' + Read(Pg, 255) + '; ';
        Shown += 'Enum=' + Read(Pg, 256) + '; ';
        Shown += 'Dec=' + Read(Pg, 257) + '; ';
        Shown += 'Bool=' + Read(Pg, 258) + '; ';
        Shown += 'Date=' + Read(Pg, 259) + '; ';
        Shown += 'Big=' + Read(Pg, 260) + '; ';
        Shown += 'Time=' + Read(Pg, 261) + '; ';
        Shown += 'DateTime=' + Read(Pg, 262) + '; ';
        Shown += 'Guid=' + Read(Pg, 263) + '; ';
        Shown += 'Dur=' + Read(Pg, 264) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Text=0; ' +
            'Code=0; ' +
            'Int=1; ' +
            'Opt=1; ' +
            'Enum=1; ' +
            'Dec=1.5; ' +
            'Bool=0; ' +
            'Date=0; ' +
            'Big=0; ' +
            'Time=0; ' +
            'DateTime=0; ' +
            'Guid=0; ' +
            'Dur=0; ',
            Shown, 'Each read');
    end;

    // AsBoolean of each type, source or property: HideValue.
    [Test]
    procedure HideValue_AsBoolean()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Text=' + Read(Pg, 265) + '; ';
        Shown += 'Code=' + Read(Pg, 266) + '; ';
        Shown += 'Int=' + Read(Pg, 267) + '; ';
        Shown += 'Opt=' + Read(Pg, 268) + '; ';
        Shown += 'Enum=' + Read(Pg, 269) + '; ';
        Shown += 'Dec=' + Read(Pg, 270) + '; ';
        Shown += 'Bool=' + Read(Pg, 271) + '; ';
        Shown += 'Date=' + Read(Pg, 272) + '; ';
        Shown += 'Big=' + Read(Pg, 273) + '; ';
        Shown += 'Time=' + Read(Pg, 274) + '; ';
        Shown += 'DateTime=' + Read(Pg, 275) + '; ';
        Shown += 'Guid=' + Read(Pg, 276) + '; ';
        Shown += 'Dur=' + Read(Pg, 277) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Text=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Code=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Int=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Opt=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Enum=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Dec=error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.; ' +
            'Bool=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Date=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Big=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Time=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'DateTime=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Guid=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Dur=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ',
            Shown, 'Each read');
    end;

    // AsDate of each type, source or property: HideValue.
    [Test]
    procedure HideValue_AsDate()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Text=' + Read(Pg, 278) + '; ';
        Shown += 'Code=' + Read(Pg, 279) + '; ';
        Shown += 'Int=' + Read(Pg, 280) + '; ';
        Shown += 'Opt=' + Read(Pg, 281) + '; ';
        Shown += 'Enum=' + Read(Pg, 282) + '; ';
        Shown += 'Dec=' + Read(Pg, 283) + '; ';
        Shown += 'Bool=' + Read(Pg, 284) + '; ';
        Shown += 'Date=' + Read(Pg, 285) + '; ';
        Shown += 'Big=' + Read(Pg, 286) + '; ';
        Shown += 'Time=' + Read(Pg, 287) + '; ';
        Shown += 'DateTime=' + Read(Pg, 288) + '; ';
        Shown += 'Guid=' + Read(Pg, 289) + '; ';
        Shown += 'Dur=' + Read(Pg, 290) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Text=; ' +
            'Code=; ' +
            'Int=0001-01-02; ' +
            'Opt=0001-01-02; ' +
            'Enum=0001-01-02; ' +
            'Dec=error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.; ' +
            'Bool=; ' +
            'Date=; ' +
            'Big=; ' +
            'Time=; ' +
            'DateTime=; ' +
            'Guid=; ' +
            'Dur=; ',
            Shown, 'Each read');
    end;

    // AsTime of each type, source or property: HideValue.
    [Test]
    procedure HideValue_AsTime()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Text=' + Read(Pg, 291) + '; ';
        Shown += 'Code=' + Read(Pg, 292) + '; ';
        Shown += 'Int=' + Read(Pg, 293) + '; ';
        Shown += 'Opt=' + Read(Pg, 294) + '; ';
        Shown += 'Enum=' + Read(Pg, 295) + '; ';
        Shown += 'Dec=' + Read(Pg, 296) + '; ';
        Shown += 'Bool=' + Read(Pg, 297) + '; ';
        Shown += 'Date=' + Read(Pg, 298) + '; ';
        Shown += 'Big=' + Read(Pg, 299) + '; ';
        Shown += 'Time=' + Read(Pg, 300) + '; ';
        Shown += 'DateTime=' + Read(Pg, 301) + '; ';
        Shown += 'Guid=' + Read(Pg, 302) + '; ';
        Shown += 'Dur=' + Read(Pg, 303) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Text=; ' +
            'Code=; ' +
            'Int=00:00:00; ' +
            'Opt=00:00:00; ' +
            'Enum=00:00:00; ' +
            'Dec=00:00:00.001; ' +
            'Bool=; ' +
            'Date=; ' +
            'Big=; ' +
            'Time=; ' +
            'DateTime=; ' +
            'Guid=; ' +
            'Dur=; ',
            Shown, 'Each read');
    end;

    // AssertEquals of texts and of a number on a control that shows a number, source or property: HideValue.
    [Test]
    procedure HideValue_AssertEquals_Numbers()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Int_0=' + Read(Pg, 304) + '; ';
        Shown += 'Int_1=' + Read(Pg, 305) + '; ';
        Shown += 'Int_Number=' + Read(Pg, 306) + '; ';
        Shown += 'Int_Empty=' + Read(Pg, 307) + '; ';
        Shown += 'Opt_0=' + Read(Pg, 308) + '; ';
        Shown += 'Opt_1=' + Read(Pg, 309) + '; ';
        Shown += 'Opt_Number=' + Read(Pg, 310) + '; ';
        Shown += 'Opt_Empty=' + Read(Pg, 311) + '; ';
        Shown += 'Opt_Stored=' + Read(Pg, 312) + '; ';
        Shown += 'Enum_0=' + Read(Pg, 313) + '; ';
        Shown += 'Enum_1=' + Read(Pg, 314) + '; ';
        Shown += 'Enum_Number=' + Read(Pg, 315) + '; ';
        Shown += 'Enum_Empty=' + Read(Pg, 316) + '; ';
        Shown += 'Enum_Stored=' + Read(Pg, 317) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Int_0=error TestAssertEquals: AssertEquals for Field: HideValueInt Expected = ''0'', Actual = ''1''; ' +
            'Int_1=equal; ' +
            'Int_Number=equal; ' +
            'Int_Empty=error TestAssertEquals: AssertEquals for Field: HideValueInt Expected = '''', Actual = ''1''; ' +
            'Opt_0=error TestAssertEquals: AssertEquals for Field: HideValueOpt Expected = ''0'', Actual = ''1''; ' +
            'Opt_1=equal; ' +
            'Opt_Number=equal; ' +
            'Opt_Empty=error TestAssertEquals: AssertEquals for Field: HideValueOpt Expected = '''', Actual = ''1''; ' +
            'Opt_Stored=error TestAssertEquals: AssertEquals for Field: HideValueOpt Expected = ''One'', Actual = ''1''; ' +
            'Enum_0=error TestAssertEquals: AssertEquals for Field: HideValueEnum Expected = ''0'', Actual = ''1''; ' +
            'Enum_1=equal; ' +
            'Enum_Number=equal; ' +
            'Enum_Empty=error TestAssertEquals: AssertEquals for Field: HideValueEnum Expected = '''', Actual = ''1''; ' +
            'Enum_Stored=error TestAssertEquals: AssertEquals for Field: HideValueEnum Expected = ''One'', Actual = ''1''; ',
            Shown, 'Each read');
    end;

    // AssertEquals of texts, 0 and a Boolean on a control that shows 0, source or property: HideValue.
    [Test]
    procedure HideValue_AssertEquals_OtherTypes()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Text_0=' + Read(Pg, 318) + '; ';
        Shown += 'Text_Stored=' + Read(Pg, 319) + '; ';
        Shown += 'Text_Number=' + Read(Pg, 320) + '; ';
        Shown += 'Text_Boolean=' + Read(Pg, 321) + '; ';
        Shown += 'Code_0=' + Read(Pg, 322) + '; ';
        Shown += 'Code_Stored=' + Read(Pg, 323) + '; ';
        Shown += 'Code_Number=' + Read(Pg, 324) + '; ';
        Shown += 'Code_Boolean=' + Read(Pg, 325) + '; ';
        Shown += 'Bool_0=' + Read(Pg, 326) + '; ';
        Shown += 'Bool_Stored=' + Read(Pg, 327) + '; ';
        Shown += 'Date_0=' + Read(Pg, 328) + '; ';
        Shown += 'Big_0=' + Read(Pg, 329) + '; ';
        Shown += 'Time_0=' + Read(Pg, 330) + '; ';
        Shown += 'DateTime_0=' + Read(Pg, 331) + '; ';
        Shown += 'Guid_0=' + Read(Pg, 332) + '; ';
        Shown += 'Dur_0=' + Read(Pg, 333) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Text_0=equal; ' +
            'Text_Stored=error TestAssertEquals: AssertEquals for Field: HideValueText Expected = ''Alpha'', Actual = ''0''; ' +
            'Text_Number=equal; ' +
            'Text_Boolean=error TestAssertEquals: AssertEquals for Field: HideValueText Expected = ''No'', Actual = ''0''; ' +
            'Code_0=equal; ' +
            'Code_Stored=error TestAssertEquals: AssertEquals for Field: HideValueCode Expected = ''BETA'', Actual = ''0''; ' +
            'Code_Number=equal; ' +
            'Code_Boolean=error TestAssertEquals: AssertEquals for Field: HideValueCode Expected = ''NO'', Actual = ''0''; ' +
            'Bool_0=equal; ' +
            'Bool_Stored=error TestAssertEquals: AssertEquals for Field: HideValueBool Expected = ''Yes'', Actual = ''0''; ' +
            'Date_0=equal; ' +
            'Big_0=equal; ' +
            'Time_0=equal; ' +
            'DateTime_0=equal; ' +
            'Guid_0=equal; ' +
            'Dur_0=equal; ',
            Shown, 'Each read');
    end;

    // An Integer and an ordinal of 1000, source or property: HideValue.
    [Test]
    procedure HideValue_LongNumber()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1000);
        Pg.OpenView();
        Shown += 'Int_Value=' + Read(Pg, 334) + '; ';
        Shown += 'Int_AsInteger=' + Read(Pg, 335) + '; ';
        Shown += 'Int_Short=' + Read(Pg, 336) + '; ';
        Shown += 'Int_Text=' + Read(Pg, 337) + '; ';
        Shown += 'Int_Number=' + Read(Pg, 338) + '; ';
        Shown += 'Opt_Value=' + Read(Pg, 339) + '; ';
        Shown += 'Opt_AsInteger=' + Read(Pg, 340) + '; ';
        Shown += 'Opt_Short=' + Read(Pg, 341) + '; ';
        Shown += 'Opt_Text=' + Read(Pg, 342) + '; ';
        Shown += 'Opt_Number=' + Read(Pg, 343) + '; ';
        Shown += 'Enum_Value=' + Read(Pg, 344) + '; ';
        Shown += 'Enum_AsInteger=' + Read(Pg, 345) + '; ';
        Shown += 'Enum_Short=' + Read(Pg, 346) + '; ';
        Shown += 'Enum_Text=' + Read(Pg, 347) + '; ';
        Shown += 'Enum_Number=' + Read(Pg, 348) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Int_Value=999+; ' +
            'Int_AsInteger=1000; ' +
            'Int_Short=equal; ' +
            'Int_Text=error TestAssertEquals: AssertEquals for Field: HideValueInt Expected = ''1000'', Actual = ''999+''; ' +
            'Int_Number=error TestAssertEquals: AssertEquals for Field: HideValueInt Expected = ''1000'', Actual = ''999+''; ' +
            'Opt_Value=999+; ' +
            'Opt_AsInteger=1000; ' +
            'Opt_Short=equal; ' +
            'Opt_Text=error TestAssertEquals: AssertEquals for Field: HideValueOpt Expected = ''1000'', Actual = ''999+''; ' +
            'Opt_Number=error TestAssertEquals: AssertEquals for Field: HideValueOpt Expected = ''1000'', Actual = ''999+''; ' +
            'Enum_Value=999+; ' +
            'Enum_AsInteger=1000; ' +
            'Enum_Short=equal; ' +
            'Enum_Text=error TestAssertEquals: AssertEquals for Field: HideValueEnum Expected = ''1000'', Actual = ''999+''; ' +
            'Enum_Number=error TestAssertEquals: AssertEquals for Field: HideValueEnum Expected = ''1000'', Actual = ''999+''; ',
            Shown, 'Each read');
    end;

    // AsInteger of each type, source or property: Format.
    [Test]
    procedure Format_AsInteger()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Int=' + Read(Pg, 349) + '; ';
        Shown += 'IntAuto=' + Read(Pg, 350) + '; ';
        Shown += 'IntFld=' + Read(Pg, 351) + '; ';
        Shown += 'Opt=' + Read(Pg, 352) + '; ';
        Shown += 'Dec=' + Read(Pg, 353) + '; ';
        Shown += 'DecPlaces=' + Read(Pg, 354) + '; ';
        Shown += 'Big=' + Read(Pg, 355) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Int=1; ' +
            'IntAuto=1; ' +
            'IntFld=1; ' +
            'Opt=1; ' +
            'Dec=2; ' +
            'DecPlaces=2; ' +
            'Big=0; ',
            Shown, 'Each read');
    end;

    // AsDecimal of each type, source or property: Format.
    [Test]
    procedure Format_AsDecimal()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Int=' + Read(Pg, 356) + '; ';
        Shown += 'IntAuto=' + Read(Pg, 357) + '; ';
        Shown += 'IntFld=' + Read(Pg, 358) + '; ';
        Shown += 'Opt=' + Read(Pg, 359) + '; ';
        Shown += 'Dec=' + Read(Pg, 360) + '; ';
        Shown += 'DecPlaces=' + Read(Pg, 361) + '; ';
        Shown += 'Big=' + Read(Pg, 362) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Int=1; ' +
            'IntAuto=1; ' +
            'IntFld=1; ' +
            'Opt=1; ' +
            'Dec=1.5; ' +
            'DecPlaces=1.5; ' +
            'Big=0; ',
            Shown, 'Each read');
    end;

    // AsBoolean of each type, source or property: Format.
    [Test]
    procedure Format_AsBoolean()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Int=' + Read(Pg, 363) + '; ';
        Shown += 'IntAuto=' + Read(Pg, 364) + '; ';
        Shown += 'IntFld=' + Read(Pg, 365) + '; ';
        Shown += 'Opt=' + Read(Pg, 366) + '; ';
        Shown += 'Dec=' + Read(Pg, 367) + '; ';
        Shown += 'DecPlaces=' + Read(Pg, 368) + '; ';
        Shown += 'Big=' + Read(Pg, 369) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Int=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'IntAuto=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'IntFld=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Opt=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Dec=error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.; ' +
            'DecPlaces=error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.; ' +
            'Big=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ',
            Shown, 'Each read');
    end;

    // AsDate of each type, source or property: Format.
    [Test]
    procedure Format_AsDate()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Int=' + Read(Pg, 370) + '; ';
        Shown += 'IntAuto=' + Read(Pg, 371) + '; ';
        Shown += 'IntFld=' + Read(Pg, 372) + '; ';
        Shown += 'Opt=' + Read(Pg, 373) + '; ';
        Shown += 'Dec=' + Read(Pg, 374) + '; ';
        Shown += 'DecPlaces=' + Read(Pg, 375) + '; ';
        Shown += 'Big=' + Read(Pg, 376) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Int=0001-01-02; ' +
            'IntAuto=0001-01-02; ' +
            'IntFld=0001-01-02; ' +
            'Opt=0001-01-02; ' +
            'Dec=error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.; ' +
            'DecPlaces=error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.; ' +
            'Big=; ',
            Shown, 'Each read');
    end;

    // AsTime of each type, source or property: Format.
    [Test]
    procedure Format_AsTime()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Int=' + Read(Pg, 377) + '; ';
        Shown += 'IntAuto=' + Read(Pg, 378) + '; ';
        Shown += 'IntFld=' + Read(Pg, 379) + '; ';
        Shown += 'Opt=' + Read(Pg, 380) + '; ';
        Shown += 'Dec=' + Read(Pg, 381) + '; ';
        Shown += 'DecPlaces=' + Read(Pg, 382) + '; ';
        Shown += 'Big=' + Read(Pg, 383) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Int=00:00:00; ' +
            'IntAuto=00:00:00; ' +
            'IntFld=00:00:00; ' +
            'Opt=00:00:00; ' +
            'Dec=00:00:00.001; ' +
            'DecPlaces=00:00:00.001; ' +
            'Big=; ',
            Shown, 'Each read');
    end;

    // AssertEquals of texts and of a number on a control that shows a number, source or property: Format.
    [Test]
    procedure Format_AssertEquals_Numbers()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Int_0=' + Read(Pg, 384) + '; ';
        Shown += 'Int_1=' + Read(Pg, 385) + '; ';
        Shown += 'Int_Number=' + Read(Pg, 386) + '; ';
        Shown += 'Int_Empty=' + Read(Pg, 387) + '; ';
        Shown += 'IntAuto_0=' + Read(Pg, 388) + '; ';
        Shown += 'IntAuto_1=' + Read(Pg, 389) + '; ';
        Shown += 'IntAuto_Number=' + Read(Pg, 390) + '; ';
        Shown += 'IntAuto_Empty=' + Read(Pg, 391) + '; ';
        Shown += 'IntFld_0=' + Read(Pg, 392) + '; ';
        Shown += 'IntFld_1=' + Read(Pg, 393) + '; ';
        Shown += 'IntFld_Number=' + Read(Pg, 394) + '; ';
        Shown += 'IntFld_Empty=' + Read(Pg, 395) + '; ';
        Shown += 'Opt_0=' + Read(Pg, 396) + '; ';
        Shown += 'Opt_1=' + Read(Pg, 397) + '; ';
        Shown += 'Opt_Number=' + Read(Pg, 398) + '; ';
        Shown += 'Opt_Empty=' + Read(Pg, 399) + '; ';
        Shown += 'Opt_Stored=' + Read(Pg, 400) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Int_0=error TestAssertEquals: AssertEquals for Field: FormatInt Expected = ''0'', Actual = ''1''; ' +
            'Int_1=equal; ' +
            'Int_Number=equal; ' +
            'Int_Empty=error TestAssertEquals: AssertEquals for Field: FormatInt Expected = '''', Actual = ''1''; ' +
            'IntAuto_0=error TestAssertEquals: AssertEquals for Field: FormatIntAuto Expected = ''0'', Actual = ''1''; ' +
            'IntAuto_1=equal; ' +
            'IntAuto_Number=equal; ' +
            'IntAuto_Empty=error TestAssertEquals: AssertEquals for Field: FormatIntAuto Expected = '''', Actual = ''1''; ' +
            'IntFld_0=error TestAssertEquals: AssertEquals for Field: FormatIntFld Expected = ''0'', Actual = ''1''; ' +
            'IntFld_1=equal; ' +
            'IntFld_Number=equal; ' +
            'IntFld_Empty=error TestAssertEquals: AssertEquals for Field: FormatIntFld Expected = '''', Actual = ''1''; ' +
            'Opt_0=error TestAssertEquals: AssertEquals for Field: FormatOpt Expected = ''0'', Actual = ''1''; ' +
            'Opt_1=equal; ' +
            'Opt_Number=equal; ' +
            'Opt_Empty=error TestAssertEquals: AssertEquals for Field: FormatOpt Expected = '''', Actual = ''1''; ' +
            'Opt_Stored=error TestAssertEquals: AssertEquals for Field: FormatOpt Expected = ''One'', Actual = ''1''; ',
            Shown, 'Each read');
    end;

    // AssertEquals of texts, 0 and a Boolean on a control that shows 0, source or property: Format.
    [Test]
    procedure Format_AssertEquals_OtherTypes()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Big_0=' + Read(Pg, 401) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Big_0=equal; ',
            Shown, 'Each read');
    end;

    // An Integer and an ordinal of 1000, source or property: Format.
    [Test]
    procedure Format_LongNumber()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1000);
        Pg.OpenView();
        Shown += 'Int_Value=' + Read(Pg, 402) + '; ';
        Shown += 'Int_AsInteger=' + Read(Pg, 403) + '; ';
        Shown += 'Int_Short=' + Read(Pg, 404) + '; ';
        Shown += 'Int_Text=' + Read(Pg, 405) + '; ';
        Shown += 'Int_Number=' + Read(Pg, 406) + '; ';
        Shown += 'IntAuto_Value=' + Read(Pg, 407) + '; ';
        Shown += 'IntAuto_AsInteger=' + Read(Pg, 408) + '; ';
        Shown += 'IntAuto_Short=' + Read(Pg, 409) + '; ';
        Shown += 'IntAuto_Text=' + Read(Pg, 410) + '; ';
        Shown += 'IntAuto_Number=' + Read(Pg, 411) + '; ';
        Shown += 'IntFld_Value=' + Read(Pg, 412) + '; ';
        Shown += 'IntFld_AsInteger=' + Read(Pg, 413) + '; ';
        Shown += 'IntFld_Short=' + Read(Pg, 414) + '; ';
        Shown += 'IntFld_Text=' + Read(Pg, 415) + '; ';
        Shown += 'IntFld_Number=' + Read(Pg, 416) + '; ';
        Shown += 'Opt_Value=' + Read(Pg, 417) + '; ';
        Shown += 'Opt_AsInteger=' + Read(Pg, 418) + '; ';
        Shown += 'Opt_Short=' + Read(Pg, 419) + '; ';
        Shown += 'Opt_Text=' + Read(Pg, 420) + '; ';
        Shown += 'Opt_Number=' + Read(Pg, 421) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Int_Value=999+; ' +
            'Int_AsInteger=1000; ' +
            'Int_Short=equal; ' +
            'Int_Text=error TestAssertEquals: AssertEquals for Field: FormatInt Expected = ''1000'', Actual = ''999+''; ' +
            'Int_Number=error TestAssertEquals: AssertEquals for Field: FormatInt Expected = ''1000'', Actual = ''999+''; ' +
            'IntAuto_Value=999+; ' +
            'IntAuto_AsInteger=1000; ' +
            'IntAuto_Short=equal; ' +
            'IntAuto_Text=error TestAssertEquals: AssertEquals for Field: FormatIntAuto Expected = ''1000'', Actual = ''999+''; ' +
            'IntAuto_Number=error TestAssertEquals: AssertEquals for Field: FormatIntAuto Expected = ''1000'', Actual = ''999+''; ' +
            'IntFld_Value=999+; ' +
            'IntFld_AsInteger=1000; ' +
            'IntFld_Short=equal; ' +
            'IntFld_Text=error TestAssertEquals: AssertEquals for Field: FormatIntFld Expected = ''1000'', Actual = ''999+''; ' +
            'IntFld_Number=error TestAssertEquals: AssertEquals for Field: FormatIntFld Expected = ''1000'', Actual = ''999+''; ' +
            'Opt_Value=999+; ' +
            'Opt_AsInteger=1000; ' +
            'Opt_Short=equal; ' +
            'Opt_Text=error TestAssertEquals: AssertEquals for Field: FormatOpt Expected = ''1000'', Actual = ''999+''; ' +
            'Opt_Number=error TestAssertEquals: AssertEquals for Field: FormatOpt Expected = ''1000'', Actual = ''999+''; ',
            Shown, 'Each read');
    end;

    // AsInteger of each type, source or property: ExtVariable.
    [Test]
    procedure ExtVariable_AsInteger()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Text=' + Read(Pg, 422) + '; ';
        Shown += 'Code=' + Read(Pg, 423) + '; ';
        Shown += 'Int=' + Read(Pg, 424) + '; ';
        Shown += 'Opt=' + Read(Pg, 425) + '; ';
        Shown += 'Enum=' + Read(Pg, 426) + '; ';
        Shown += 'Dec=' + Read(Pg, 427) + '; ';
        Shown += 'Bool=' + Read(Pg, 428) + '; ';
        Shown += 'Date=' + Read(Pg, 429) + '; ';
        Shown += 'Big=' + Read(Pg, 430) + '; ';
        Shown += 'Time=' + Read(Pg, 431) + '; ';
        Shown += 'DateTime=' + Read(Pg, 432) + '; ';
        Shown += 'Guid=' + Read(Pg, 433) + '; ';
        Shown += 'Dur=' + Read(Pg, 434) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Text=0; ' +
            'Code=0; ' +
            'Int=1; ' +
            'Opt=1; ' +
            'Enum=1; ' +
            'Dec=2; ' +
            'Bool=0; ' +
            'Date=0; ' +
            'Big=0; ' +
            'Time=0; ' +
            'DateTime=0; ' +
            'Guid=0; ' +
            'Dur=0; ',
            Shown, 'Each read');
    end;

    // AsDecimal of each type, source or property: ExtVariable.
    [Test]
    procedure ExtVariable_AsDecimal()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Text=' + Read(Pg, 435) + '; ';
        Shown += 'Code=' + Read(Pg, 436) + '; ';
        Shown += 'Int=' + Read(Pg, 437) + '; ';
        Shown += 'Opt=' + Read(Pg, 438) + '; ';
        Shown += 'Enum=' + Read(Pg, 439) + '; ';
        Shown += 'Dec=' + Read(Pg, 440) + '; ';
        Shown += 'Bool=' + Read(Pg, 441) + '; ';
        Shown += 'Date=' + Read(Pg, 442) + '; ';
        Shown += 'Big=' + Read(Pg, 443) + '; ';
        Shown += 'Time=' + Read(Pg, 444) + '; ';
        Shown += 'DateTime=' + Read(Pg, 445) + '; ';
        Shown += 'Guid=' + Read(Pg, 446) + '; ';
        Shown += 'Dur=' + Read(Pg, 447) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Text=0; ' +
            'Code=0; ' +
            'Int=1; ' +
            'Opt=1; ' +
            'Enum=1; ' +
            'Dec=1.5; ' +
            'Bool=0; ' +
            'Date=0; ' +
            'Big=0; ' +
            'Time=0; ' +
            'DateTime=0; ' +
            'Guid=0; ' +
            'Dur=0; ',
            Shown, 'Each read');
    end;

    // AsBoolean of each type, source or property: ExtVariable.
    [Test]
    procedure ExtVariable_AsBoolean()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Text=' + Read(Pg, 448) + '; ';
        Shown += 'Code=' + Read(Pg, 449) + '; ';
        Shown += 'Int=' + Read(Pg, 450) + '; ';
        Shown += 'Opt=' + Read(Pg, 451) + '; ';
        Shown += 'Enum=' + Read(Pg, 452) + '; ';
        Shown += 'Dec=' + Read(Pg, 453) + '; ';
        Shown += 'Bool=' + Read(Pg, 454) + '; ';
        Shown += 'Date=' + Read(Pg, 455) + '; ';
        Shown += 'Big=' + Read(Pg, 456) + '; ';
        Shown += 'Time=' + Read(Pg, 457) + '; ';
        Shown += 'DateTime=' + Read(Pg, 458) + '; ';
        Shown += 'Guid=' + Read(Pg, 459) + '; ';
        Shown += 'Dur=' + Read(Pg, 460) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Text=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Code=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Int=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Opt=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Enum=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Dec=error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.; ' +
            'Bool=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Date=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Big=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Time=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'DateTime=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Guid=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Dur=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ',
            Shown, 'Each read');
    end;

    // AsDate of each type, source or property: ExtVariable.
    [Test]
    procedure ExtVariable_AsDate()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Text=' + Read(Pg, 461) + '; ';
        Shown += 'Code=' + Read(Pg, 462) + '; ';
        Shown += 'Int=' + Read(Pg, 463) + '; ';
        Shown += 'Opt=' + Read(Pg, 464) + '; ';
        Shown += 'Enum=' + Read(Pg, 465) + '; ';
        Shown += 'Dec=' + Read(Pg, 466) + '; ';
        Shown += 'Bool=' + Read(Pg, 467) + '; ';
        Shown += 'Date=' + Read(Pg, 468) + '; ';
        Shown += 'Big=' + Read(Pg, 469) + '; ';
        Shown += 'Time=' + Read(Pg, 470) + '; ';
        Shown += 'DateTime=' + Read(Pg, 471) + '; ';
        Shown += 'Guid=' + Read(Pg, 472) + '; ';
        Shown += 'Dur=' + Read(Pg, 473) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Text=; ' +
            'Code=; ' +
            'Int=0001-01-02; ' +
            'Opt=0001-01-02; ' +
            'Enum=0001-01-02; ' +
            'Dec=error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.; ' +
            'Bool=; ' +
            'Date=; ' +
            'Big=; ' +
            'Time=; ' +
            'DateTime=; ' +
            'Guid=; ' +
            'Dur=; ',
            Shown, 'Each read');
    end;

    // AsTime of each type, source or property: ExtVariable.
    [Test]
    procedure ExtVariable_AsTime()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Text=' + Read(Pg, 474) + '; ';
        Shown += 'Code=' + Read(Pg, 475) + '; ';
        Shown += 'Int=' + Read(Pg, 476) + '; ';
        Shown += 'Opt=' + Read(Pg, 477) + '; ';
        Shown += 'Enum=' + Read(Pg, 478) + '; ';
        Shown += 'Dec=' + Read(Pg, 479) + '; ';
        Shown += 'Bool=' + Read(Pg, 480) + '; ';
        Shown += 'Date=' + Read(Pg, 481) + '; ';
        Shown += 'Big=' + Read(Pg, 482) + '; ';
        Shown += 'Time=' + Read(Pg, 483) + '; ';
        Shown += 'DateTime=' + Read(Pg, 484) + '; ';
        Shown += 'Guid=' + Read(Pg, 485) + '; ';
        Shown += 'Dur=' + Read(Pg, 486) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Text=; ' +
            'Code=; ' +
            'Int=00:00:00; ' +
            'Opt=00:00:00; ' +
            'Enum=00:00:00; ' +
            'Dec=00:00:00.001; ' +
            'Bool=; ' +
            'Date=; ' +
            'Big=; ' +
            'Time=; ' +
            'DateTime=; ' +
            'Guid=; ' +
            'Dur=; ',
            Shown, 'Each read');
    end;

    // AssertEquals of texts and of a number on a control that shows a number, source or property: ExtVariable.
    [Test]
    procedure ExtVariable_AssertEquals_Numbers()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Int_0=' + Read(Pg, 487) + '; ';
        Shown += 'Int_1=' + Read(Pg, 488) + '; ';
        Shown += 'Int_Number=' + Read(Pg, 489) + '; ';
        Shown += 'Int_Empty=' + Read(Pg, 490) + '; ';
        Shown += 'Opt_0=' + Read(Pg, 491) + '; ';
        Shown += 'Opt_1=' + Read(Pg, 492) + '; ';
        Shown += 'Opt_Number=' + Read(Pg, 493) + '; ';
        Shown += 'Opt_Empty=' + Read(Pg, 494) + '; ';
        Shown += 'Opt_Stored=' + Read(Pg, 495) + '; ';
        Shown += 'Enum_0=' + Read(Pg, 496) + '; ';
        Shown += 'Enum_1=' + Read(Pg, 497) + '; ';
        Shown += 'Enum_Number=' + Read(Pg, 498) + '; ';
        Shown += 'Enum_Empty=' + Read(Pg, 499) + '; ';
        Shown += 'Enum_Stored=' + Read(Pg, 500) + '; ';
        Shown += 'Dec_0=' + Read(Pg, 501) + '; ';
        Shown += 'Dec_Number=' + Read(Pg, 502) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Int_0=error TestAssertEquals: AssertEquals for Field: ExtVariableInt Expected = ''0'', Actual = ''1''; ' +
            'Int_1=equal; ' +
            'Int_Number=equal; ' +
            'Int_Empty=error TestAssertEquals: AssertEquals for Field: ExtVariableInt Expected = '''', Actual = ''1''; ' +
            'Opt_0=error TestAssertEquals: AssertEquals for Field: ExtVariableOpt Expected = ''0'', Actual = ''1''; ' +
            'Opt_1=equal; ' +
            'Opt_Number=equal; ' +
            'Opt_Empty=error TestAssertEquals: AssertEquals for Field: ExtVariableOpt Expected = '''', Actual = ''1''; ' +
            'Opt_Stored=error TestAssertEquals: AssertEquals for Field: ExtVariableOpt Expected = ''One'', Actual = ''1''; ' +
            'Enum_0=error TestAssertEquals: AssertEquals for Field: ExtVariableEnum Expected = ''0'', Actual = ''1''; ' +
            'Enum_1=equal; ' +
            'Enum_Number=equal; ' +
            'Enum_Empty=error TestAssertEquals: AssertEquals for Field: ExtVariableEnum Expected = '''', Actual = ''1''; ' +
            'Enum_Stored=error TestAssertEquals: AssertEquals for Field: ExtVariableEnum Expected = ''One'', Actual = ''1''; ' +
            'Dec_0=error TestAssertEquals: AssertEquals for Field: ExtVariableDec Expected = ''0'', Actual = ''1.50''; ' +
            'Dec_Number=equal; ',
            Shown, 'Each read');
    end;

    // AssertEquals of texts, 0 and a Boolean on a control that shows 0, source or property: ExtVariable.
    [Test]
    procedure ExtVariable_AssertEquals_OtherTypes()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Shown += 'Text_0=' + Read(Pg, 503) + '; ';
        Shown += 'Text_Stored=' + Read(Pg, 504) + '; ';
        Shown += 'Text_Number=' + Read(Pg, 505) + '; ';
        Shown += 'Text_Boolean=' + Read(Pg, 506) + '; ';
        Shown += 'Code_0=' + Read(Pg, 507) + '; ';
        Shown += 'Code_Stored=' + Read(Pg, 508) + '; ';
        Shown += 'Code_Number=' + Read(Pg, 509) + '; ';
        Shown += 'Code_Boolean=' + Read(Pg, 510) + '; ';
        Shown += 'Bool_0=' + Read(Pg, 511) + '; ';
        Shown += 'Bool_Stored=' + Read(Pg, 512) + '; ';
        Shown += 'Date_0=' + Read(Pg, 513) + '; ';
        Shown += 'Big_0=' + Read(Pg, 514) + '; ';
        Shown += 'Time_0=' + Read(Pg, 515) + '; ';
        Shown += 'DateTime_0=' + Read(Pg, 516) + '; ';
        Shown += 'Guid_0=' + Read(Pg, 517) + '; ';
        Shown += 'Dur_0=' + Read(Pg, 518) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Text_0=equal; ' +
            'Text_Stored=error TestAssertEquals: AssertEquals for Field: ExtVariableText Expected = ''Alpha'', Actual = ''0''; ' +
            'Text_Number=equal; ' +
            'Text_Boolean=error TestAssertEquals: AssertEquals for Field: ExtVariableText Expected = ''No'', Actual = ''0''; ' +
            'Code_0=equal; ' +
            'Code_Stored=error TestAssertEquals: AssertEquals for Field: ExtVariableCode Expected = ''BETA'', Actual = ''0''; ' +
            'Code_Number=equal; ' +
            'Code_Boolean=error TestAssertEquals: AssertEquals for Field: ExtVariableCode Expected = ''NO'', Actual = ''0''; ' +
            'Bool_0=equal; ' +
            'Bool_Stored=error TestAssertEquals: AssertEquals for Field: ExtVariableBool Expected = ''Yes'', Actual = ''0''; ' +
            'Date_0=equal; ' +
            'Big_0=equal; ' +
            'Time_0=equal; ' +
            'DateTime_0=equal; ' +
            'Guid_0=equal; ' +
            'Dur_0=equal; ',
            Shown, 'Each read');
    end;

    // An Integer and an ordinal of 1000, source or property: ExtVariable.
    [Test]
    procedure ExtVariable_LongNumber()
    var
        Pg: TestPage "TP Cue Read Card";
        Shown: Text;
    begin
        Initialize();
        Store(1000);
        Pg.OpenView();
        Shown += 'Int_Value=' + Read(Pg, 519) + '; ';
        Shown += 'Int_AsInteger=' + Read(Pg, 520) + '; ';
        Shown += 'Int_Short=' + Read(Pg, 521) + '; ';
        Shown += 'Int_Text=' + Read(Pg, 522) + '; ';
        Shown += 'Int_Number=' + Read(Pg, 523) + '; ';
        Shown += 'Opt_Value=' + Read(Pg, 524) + '; ';
        Shown += 'Opt_AsInteger=' + Read(Pg, 525) + '; ';
        Shown += 'Opt_Short=' + Read(Pg, 526) + '; ';
        Shown += 'Opt_Text=' + Read(Pg, 527) + '; ';
        Shown += 'Opt_Number=' + Read(Pg, 528) + '; ';
        Shown += 'Enum_Value=' + Read(Pg, 529) + '; ';
        Shown += 'Enum_AsInteger=' + Read(Pg, 530) + '; ';
        Shown += 'Enum_Short=' + Read(Pg, 531) + '; ';
        Shown += 'Enum_Text=' + Read(Pg, 532) + '; ';
        Shown += 'Enum_Number=' + Read(Pg, 533) + '; ';
        Pg.Close();
        Assert.AreEqual(
            'Int_Value=999+; ' +
            'Int_AsInteger=1000; ' +
            'Int_Short=equal; ' +
            'Int_Text=error TestAssertEquals: AssertEquals for Field: ExtVariableInt Expected = ''1000'', Actual = ''999+''; ' +
            'Int_Number=error TestAssertEquals: AssertEquals for Field: ExtVariableInt Expected = ''1000'', Actual = ''999+''; ' +
            'Opt_Value=999+; ' +
            'Opt_AsInteger=1000; ' +
            'Opt_Short=equal; ' +
            'Opt_Text=error TestAssertEquals: AssertEquals for Field: ExtVariableOpt Expected = ''1000'', Actual = ''999+''; ' +
            'Opt_Number=error TestAssertEquals: AssertEquals for Field: ExtVariableOpt Expected = ''1000'', Actual = ''999+''; ' +
            'Enum_Value=999+; ' +
            'Enum_AsInteger=1000; ' +
            'Enum_Short=equal; ' +
            'Enum_Text=error TestAssertEquals: AssertEquals for Field: ExtVariableEnum Expected = ''1000'', Actual = ''999+''; ' +
            'Enum_Number=error TestAssertEquals: AssertEquals for Field: ExtVariableEnum Expected = ''1000'', Actual = ''999+''; ',
            Shown, 'Each read');
    end;

    local procedure Read(var Pg: TestPage "TP Cue Read Card"; Cell: Integer): Text
    var
        Shown: Text;
        Done: Boolean;
    begin
        ClearLastError();
        case (Cell - 1) div 40 of
            0:
                Done := Try1(Pg, Cell, Shown);
            1:
                Done := Try2(Pg, Cell, Shown);
            2:
                Done := Try3(Pg, Cell, Shown);
            3:
                Done := Try4(Pg, Cell, Shown);
            4:
                Done := Try5(Pg, Cell, Shown);
            5:
                Done := Try6(Pg, Cell, Shown);
            6:
                Done := Try7(Pg, Cell, Shown);
            7:
                Done := Try8(Pg, Cell, Shown);
            8:
                Done := Try9(Pg, Cell, Shown);
            9:
                Done := Try10(Pg, Cell, Shown);
            10:
                Done := Try11(Pg, Cell, Shown);
            11:
                Done := Try12(Pg, Cell, Shown);
            12:
                Done := Try13(Pg, Cell, Shown);
            13:
                Done := Try14(Pg, Cell, Shown);
        end;
        if Done then
            exit(Shown);
        exit('error ' + GetLastErrorCode() + ': ' + GetLastErrorText());
    end;

    [TryFunction]
    local procedure Try1(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            1:
                Shown := Format(Pg.ExpressionText.AsInteger(), 0, 9);
            2:
                Shown := Format(Pg.ExpressionCode.AsInteger(), 0, 9);
            3:
                Shown := Format(Pg.ExpressionInt.AsInteger(), 0, 9);
            4:
                Shown := Format(Pg.ExpressionOpt.AsInteger(), 0, 9);
            5:
                Shown := Format(Pg.ExpressionEnum.AsInteger(), 0, 9);
            6:
                Shown := Format(Pg.ExpressionDec.AsInteger(), 0, 9);
            7:
                Shown := Format(Pg.ExpressionBool.AsInteger(), 0, 9);
            8:
                Shown := Format(Pg.ExpressionDate.AsInteger(), 0, 9);
            9:
                Shown := Format(Pg.ExpressionBig.AsInteger(), 0, 9);
            10:
                Shown := Format(Pg.ExpressionTime.AsInteger(), 0, 9);
            11:
                Shown := Format(Pg.ExpressionDateTime.AsInteger(), 0, 9);
            12:
                Shown := Format(Pg.ExpressionGuid.AsInteger(), 0, 9);
            13:
                Shown := Format(Pg.ExpressionDur.AsInteger(), 0, 9);
            14:
                Shown := Format(Pg.ExpressionSum.AsInteger(), 0, 9);
            15:
                Shown := Format(Pg.ExpressionText.AsDecimal(), 0, 9);
            16:
                Shown := Format(Pg.ExpressionCode.AsDecimal(), 0, 9);
            17:
                Shown := Format(Pg.ExpressionInt.AsDecimal(), 0, 9);
            18:
                Shown := Format(Pg.ExpressionOpt.AsDecimal(), 0, 9);
            19:
                Shown := Format(Pg.ExpressionEnum.AsDecimal(), 0, 9);
            20:
                Shown := Format(Pg.ExpressionDec.AsDecimal(), 0, 9);
            21:
                Shown := Format(Pg.ExpressionBool.AsDecimal(), 0, 9);
            22:
                Shown := Format(Pg.ExpressionDate.AsDecimal(), 0, 9);
            23:
                Shown := Format(Pg.ExpressionBig.AsDecimal(), 0, 9);
            24:
                Shown := Format(Pg.ExpressionTime.AsDecimal(), 0, 9);
            25:
                Shown := Format(Pg.ExpressionDateTime.AsDecimal(), 0, 9);
            26:
                Shown := Format(Pg.ExpressionGuid.AsDecimal(), 0, 9);
            27:
                Shown := Format(Pg.ExpressionDur.AsDecimal(), 0, 9);
            28:
                Shown := Format(Pg.ExpressionSum.AsDecimal(), 0, 9);
            29:
                Shown := Format(Pg.ExpressionText.AsBoolean(), 0, 9);
            30:
                Shown := Format(Pg.ExpressionCode.AsBoolean(), 0, 9);
            31:
                Shown := Format(Pg.ExpressionInt.AsBoolean(), 0, 9);
            32:
                Shown := Format(Pg.ExpressionOpt.AsBoolean(), 0, 9);
            33:
                Shown := Format(Pg.ExpressionEnum.AsBoolean(), 0, 9);
            34:
                Shown := Format(Pg.ExpressionDec.AsBoolean(), 0, 9);
            35:
                Shown := Format(Pg.ExpressionBool.AsBoolean(), 0, 9);
            36:
                Shown := Format(Pg.ExpressionDate.AsBoolean(), 0, 9);
            37:
                Shown := Format(Pg.ExpressionBig.AsBoolean(), 0, 9);
            38:
                Shown := Format(Pg.ExpressionTime.AsBoolean(), 0, 9);
            39:
                Shown := Format(Pg.ExpressionDateTime.AsBoolean(), 0, 9);
            40:
                Shown := Format(Pg.ExpressionGuid.AsBoolean(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure Try2(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            41:
                Shown := Format(Pg.ExpressionDur.AsBoolean(), 0, 9);
            42:
                Shown := Format(Pg.ExpressionSum.AsBoolean(), 0, 9);
            43:
                Shown := Format(Pg.ExpressionText.AsDate(), 0, 9);
            44:
                Shown := Format(Pg.ExpressionCode.AsDate(), 0, 9);
            45:
                Shown := Format(Pg.ExpressionInt.AsDate(), 0, 9);
            46:
                Shown := Format(Pg.ExpressionOpt.AsDate(), 0, 9);
            47:
                Shown := Format(Pg.ExpressionEnum.AsDate(), 0, 9);
            48:
                Shown := Format(Pg.ExpressionDec.AsDate(), 0, 9);
            49:
                Shown := Format(Pg.ExpressionBool.AsDate(), 0, 9);
            50:
                Shown := Format(Pg.ExpressionDate.AsDate(), 0, 9);
            51:
                Shown := Format(Pg.ExpressionBig.AsDate(), 0, 9);
            52:
                Shown := Format(Pg.ExpressionTime.AsDate(), 0, 9);
            53:
                Shown := Format(Pg.ExpressionDateTime.AsDate(), 0, 9);
            54:
                Shown := Format(Pg.ExpressionGuid.AsDate(), 0, 9);
            55:
                Shown := Format(Pg.ExpressionDur.AsDate(), 0, 9);
            56:
                Shown := Format(Pg.ExpressionSum.AsDate(), 0, 9);
            57:
                Shown := Format(Pg.ExpressionText.AsTime(), 0, 9);
            58:
                Shown := Format(Pg.ExpressionCode.AsTime(), 0, 9);
            59:
                Shown := Format(Pg.ExpressionInt.AsTime(), 0, 9);
            60:
                Shown := Format(Pg.ExpressionOpt.AsTime(), 0, 9);
            61:
                Shown := Format(Pg.ExpressionEnum.AsTime(), 0, 9);
            62:
                Shown := Format(Pg.ExpressionDec.AsTime(), 0, 9);
            63:
                Shown := Format(Pg.ExpressionBool.AsTime(), 0, 9);
            64:
                Shown := Format(Pg.ExpressionDate.AsTime(), 0, 9);
            65:
                Shown := Format(Pg.ExpressionBig.AsTime(), 0, 9);
            66:
                Shown := Format(Pg.ExpressionTime.AsTime(), 0, 9);
            67:
                Shown := Format(Pg.ExpressionDateTime.AsTime(), 0, 9);
            68:
                Shown := Format(Pg.ExpressionGuid.AsTime(), 0, 9);
            69:
                Shown := Format(Pg.ExpressionDur.AsTime(), 0, 9);
            70:
                Shown := Format(Pg.ExpressionSum.AsTime(), 0, 9);
            71:
                Pg.ExpressionInt.AssertEquals('0');
            72:
                Pg.ExpressionInt.AssertEquals('1');
            73:
                Pg.ExpressionInt.AssertEquals(1);
            74:
                Pg.ExpressionInt.AssertEquals('');
            75:
                Pg.ExpressionOpt.AssertEquals('0');
            76:
                Pg.ExpressionOpt.AssertEquals('1');
            77:
                Pg.ExpressionOpt.AssertEquals(1);
            78:
                Pg.ExpressionOpt.AssertEquals('');
            79:
                Pg.ExpressionOpt.AssertEquals('One');
            80:
                Pg.ExpressionEnum.AssertEquals('0');
        end;
    end;

    [TryFunction]
    local procedure Try3(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            81:
                Pg.ExpressionEnum.AssertEquals('1');
            82:
                Pg.ExpressionEnum.AssertEquals(1);
            83:
                Pg.ExpressionEnum.AssertEquals('');
            84:
                Pg.ExpressionEnum.AssertEquals('One');
            85:
                Pg.ExpressionDec.AssertEquals('0');
            86:
                Pg.ExpressionDec.AssertEquals(1.5);
            87:
                Pg.ExpressionSum.AssertEquals('0');
            88:
                Pg.ExpressionSum.AssertEquals('1');
            89:
                Pg.ExpressionSum.AssertEquals(1);
            90:
                Pg.ExpressionSum.AssertEquals('');
            91:
                Pg.ExpressionText.AssertEquals('0');
            92:
                Pg.ExpressionText.AssertEquals('Alpha');
            93:
                Pg.ExpressionText.AssertEquals(0);
            94:
                Pg.ExpressionText.AssertEquals(false);
            95:
                Pg.ExpressionCode.AssertEquals('0');
            96:
                Pg.ExpressionCode.AssertEquals('BETA');
            97:
                Pg.ExpressionCode.AssertEquals(0);
            98:
                Pg.ExpressionCode.AssertEquals(false);
            99:
                Pg.ExpressionBool.AssertEquals('0');
            100:
                Pg.ExpressionBool.AssertEquals('Yes');
            101:
                Pg.ExpressionDate.AssertEquals('0');
            102:
                Pg.ExpressionBig.AssertEquals('0');
            103:
                Pg.ExpressionTime.AssertEquals('0');
            104:
                Pg.ExpressionDateTime.AssertEquals('0');
            105:
                Pg.ExpressionGuid.AssertEquals('0');
            106:
                Pg.ExpressionDur.AssertEquals('0');
            107:
                Shown := Pg.ExpressionInt.Value();
            108:
                Shown := Format(Pg.ExpressionInt.AsInteger(), 0, 9);
            109:
                Pg.ExpressionInt.AssertEquals('999+');
            110:
                Pg.ExpressionInt.AssertEquals('1000');
            111:
                Pg.ExpressionInt.AssertEquals(1000);
            112:
                Shown := Pg.ExpressionOpt.Value();
            113:
                Shown := Format(Pg.ExpressionOpt.AsInteger(), 0, 9);
            114:
                Pg.ExpressionOpt.AssertEquals('999+');
            115:
                Pg.ExpressionOpt.AssertEquals('1000');
            116:
                Pg.ExpressionOpt.AssertEquals(1000);
            117:
                Shown := Pg.ExpressionEnum.Value();
            118:
                Shown := Format(Pg.ExpressionEnum.AsInteger(), 0, 9);
            119:
                Pg.ExpressionEnum.AssertEquals('999+');
            120:
                Pg.ExpressionEnum.AssertEquals('1000');
        end;
    end;

    [TryFunction]
    local procedure Try4(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            121:
                Pg.ExpressionEnum.AssertEquals(1000);
            122:
                Shown := Pg.ExpressionSum.Value();
            123:
                Shown := Format(Pg.ExpressionSum.AsInteger(), 0, 9);
            124:
                Pg.ExpressionSum.AssertEquals('999+');
            125:
                Pg.ExpressionSum.AssertEquals('1000');
            126:
                Pg.ExpressionSum.AssertEquals(1000);
            127:
                Shown := Format(Pg.FlowFieldText.AsInteger(), 0, 9);
            128:
                Shown := Format(Pg.FlowFieldCode.AsInteger(), 0, 9);
            129:
                Shown := Format(Pg.FlowFieldInt.AsInteger(), 0, 9);
            130:
                Shown := Format(Pg.FlowFieldOpt.AsInteger(), 0, 9);
            131:
                Shown := Format(Pg.FlowFieldEnum.AsInteger(), 0, 9);
            132:
                Shown := Format(Pg.FlowFieldDec.AsInteger(), 0, 9);
            133:
                Shown := Format(Pg.FlowFieldBool.AsInteger(), 0, 9);
            134:
                Shown := Format(Pg.FlowFieldDate.AsInteger(), 0, 9);
            135:
                Shown := Format(Pg.FlowFieldBig.AsInteger(), 0, 9);
            136:
                Shown := Format(Pg.FlowFieldTime.AsInteger(), 0, 9);
            137:
                Shown := Format(Pg.FlowFieldDateTime.AsInteger(), 0, 9);
            138:
                Shown := Format(Pg.FlowFieldGuid.AsInteger(), 0, 9);
            139:
                Shown := Format(Pg.FlowFieldDur.AsInteger(), 0, 9);
            140:
                Shown := Format(Pg.FlowFieldText.AsDecimal(), 0, 9);
            141:
                Shown := Format(Pg.FlowFieldCode.AsDecimal(), 0, 9);
            142:
                Shown := Format(Pg.FlowFieldInt.AsDecimal(), 0, 9);
            143:
                Shown := Format(Pg.FlowFieldOpt.AsDecimal(), 0, 9);
            144:
                Shown := Format(Pg.FlowFieldEnum.AsDecimal(), 0, 9);
            145:
                Shown := Format(Pg.FlowFieldDec.AsDecimal(), 0, 9);
            146:
                Shown := Format(Pg.FlowFieldBool.AsDecimal(), 0, 9);
            147:
                Shown := Format(Pg.FlowFieldDate.AsDecimal(), 0, 9);
            148:
                Shown := Format(Pg.FlowFieldBig.AsDecimal(), 0, 9);
            149:
                Shown := Format(Pg.FlowFieldTime.AsDecimal(), 0, 9);
            150:
                Shown := Format(Pg.FlowFieldDateTime.AsDecimal(), 0, 9);
            151:
                Shown := Format(Pg.FlowFieldGuid.AsDecimal(), 0, 9);
            152:
                Shown := Format(Pg.FlowFieldDur.AsDecimal(), 0, 9);
            153:
                Shown := Format(Pg.FlowFieldText.AsBoolean(), 0, 9);
            154:
                Shown := Format(Pg.FlowFieldCode.AsBoolean(), 0, 9);
            155:
                Shown := Format(Pg.FlowFieldInt.AsBoolean(), 0, 9);
            156:
                Shown := Format(Pg.FlowFieldOpt.AsBoolean(), 0, 9);
            157:
                Shown := Format(Pg.FlowFieldEnum.AsBoolean(), 0, 9);
            158:
                Shown := Format(Pg.FlowFieldDec.AsBoolean(), 0, 9);
            159:
                Shown := Format(Pg.FlowFieldBool.AsBoolean(), 0, 9);
            160:
                Shown := Format(Pg.FlowFieldDate.AsBoolean(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure Try5(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            161:
                Shown := Format(Pg.FlowFieldBig.AsBoolean(), 0, 9);
            162:
                Shown := Format(Pg.FlowFieldTime.AsBoolean(), 0, 9);
            163:
                Shown := Format(Pg.FlowFieldDateTime.AsBoolean(), 0, 9);
            164:
                Shown := Format(Pg.FlowFieldGuid.AsBoolean(), 0, 9);
            165:
                Shown := Format(Pg.FlowFieldDur.AsBoolean(), 0, 9);
            166:
                Shown := Format(Pg.FlowFieldText.AsDate(), 0, 9);
            167:
                Shown := Format(Pg.FlowFieldCode.AsDate(), 0, 9);
            168:
                Shown := Format(Pg.FlowFieldInt.AsDate(), 0, 9);
            169:
                Shown := Format(Pg.FlowFieldOpt.AsDate(), 0, 9);
            170:
                Shown := Format(Pg.FlowFieldEnum.AsDate(), 0, 9);
            171:
                Shown := Format(Pg.FlowFieldDec.AsDate(), 0, 9);
            172:
                Shown := Format(Pg.FlowFieldBool.AsDate(), 0, 9);
            173:
                Shown := Format(Pg.FlowFieldDate.AsDate(), 0, 9);
            174:
                Shown := Format(Pg.FlowFieldBig.AsDate(), 0, 9);
            175:
                Shown := Format(Pg.FlowFieldTime.AsDate(), 0, 9);
            176:
                Shown := Format(Pg.FlowFieldDateTime.AsDate(), 0, 9);
            177:
                Shown := Format(Pg.FlowFieldGuid.AsDate(), 0, 9);
            178:
                Shown := Format(Pg.FlowFieldDur.AsDate(), 0, 9);
            179:
                Shown := Format(Pg.FlowFieldText.AsTime(), 0, 9);
            180:
                Shown := Format(Pg.FlowFieldCode.AsTime(), 0, 9);
            181:
                Shown := Format(Pg.FlowFieldInt.AsTime(), 0, 9);
            182:
                Shown := Format(Pg.FlowFieldOpt.AsTime(), 0, 9);
            183:
                Shown := Format(Pg.FlowFieldEnum.AsTime(), 0, 9);
            184:
                Shown := Format(Pg.FlowFieldDec.AsTime(), 0, 9);
            185:
                Shown := Format(Pg.FlowFieldBool.AsTime(), 0, 9);
            186:
                Shown := Format(Pg.FlowFieldDate.AsTime(), 0, 9);
            187:
                Shown := Format(Pg.FlowFieldBig.AsTime(), 0, 9);
            188:
                Shown := Format(Pg.FlowFieldTime.AsTime(), 0, 9);
            189:
                Shown := Format(Pg.FlowFieldDateTime.AsTime(), 0, 9);
            190:
                Shown := Format(Pg.FlowFieldGuid.AsTime(), 0, 9);
            191:
                Shown := Format(Pg.FlowFieldDur.AsTime(), 0, 9);
            192:
                Pg.FlowFieldInt.AssertEquals('0');
            193:
                Pg.FlowFieldInt.AssertEquals('1');
            194:
                Pg.FlowFieldInt.AssertEquals(1);
            195:
                Pg.FlowFieldInt.AssertEquals('');
            196:
                Pg.FlowFieldOpt.AssertEquals('0');
            197:
                Pg.FlowFieldOpt.AssertEquals('1');
            198:
                Pg.FlowFieldOpt.AssertEquals(1);
            199:
                Pg.FlowFieldOpt.AssertEquals('');
            200:
                Pg.FlowFieldOpt.AssertEquals('One');
        end;
    end;

    [TryFunction]
    local procedure Try6(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            201:
                Pg.FlowFieldEnum.AssertEquals('0');
            202:
                Pg.FlowFieldEnum.AssertEquals('1');
            203:
                Pg.FlowFieldEnum.AssertEquals(1);
            204:
                Pg.FlowFieldEnum.AssertEquals('');
            205:
                Pg.FlowFieldEnum.AssertEquals('One');
            206:
                Pg.FlowFieldDec.AssertEquals('0');
            207:
                Pg.FlowFieldDec.AssertEquals(1.5);
            208:
                Pg.FlowFieldText.AssertEquals('0');
            209:
                Pg.FlowFieldText.AssertEquals('Alpha');
            210:
                Pg.FlowFieldText.AssertEquals(0);
            211:
                Pg.FlowFieldText.AssertEquals(false);
            212:
                Pg.FlowFieldCode.AssertEquals('0');
            213:
                Pg.FlowFieldCode.AssertEquals('BETA');
            214:
                Pg.FlowFieldCode.AssertEquals(0);
            215:
                Pg.FlowFieldCode.AssertEquals(false);
            216:
                Pg.FlowFieldBool.AssertEquals('0');
            217:
                Pg.FlowFieldBool.AssertEquals('Yes');
            218:
                Pg.FlowFieldDate.AssertEquals('0');
            219:
                Pg.FlowFieldBig.AssertEquals('0');
            220:
                Pg.FlowFieldTime.AssertEquals('0');
            221:
                Pg.FlowFieldDateTime.AssertEquals('0');
            222:
                Pg.FlowFieldGuid.AssertEquals('0');
            223:
                Pg.FlowFieldDur.AssertEquals('0');
            224:
                Shown := Pg.FlowFieldInt.Value();
            225:
                Shown := Format(Pg.FlowFieldInt.AsInteger(), 0, 9);
            226:
                Pg.FlowFieldInt.AssertEquals('999+');
            227:
                Pg.FlowFieldInt.AssertEquals('1000');
            228:
                Pg.FlowFieldInt.AssertEquals(1000);
            229:
                Shown := Pg.FlowFieldOpt.Value();
            230:
                Shown := Format(Pg.FlowFieldOpt.AsInteger(), 0, 9);
            231:
                Pg.FlowFieldOpt.AssertEquals('999+');
            232:
                Pg.FlowFieldOpt.AssertEquals('1000');
            233:
                Pg.FlowFieldOpt.AssertEquals(1000);
            234:
                Shown := Pg.FlowFieldEnum.Value();
            235:
                Shown := Format(Pg.FlowFieldEnum.AsInteger(), 0, 9);
            236:
                Pg.FlowFieldEnum.AssertEquals('999+');
            237:
                Pg.FlowFieldEnum.AssertEquals('1000');
            238:
                Pg.FlowFieldEnum.AssertEquals(1000);
            239:
                Shown := Format(Pg.HideValueText.AsInteger(), 0, 9);
            240:
                Shown := Format(Pg.HideValueCode.AsInteger(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure Try7(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            241:
                Shown := Format(Pg.HideValueInt.AsInteger(), 0, 9);
            242:
                Shown := Format(Pg.HideValueOpt.AsInteger(), 0, 9);
            243:
                Shown := Format(Pg.HideValueEnum.AsInteger(), 0, 9);
            244:
                Shown := Format(Pg.HideValueDec.AsInteger(), 0, 9);
            245:
                Shown := Format(Pg.HideValueBool.AsInteger(), 0, 9);
            246:
                Shown := Format(Pg.HideValueDate.AsInteger(), 0, 9);
            247:
                Shown := Format(Pg.HideValueBig.AsInteger(), 0, 9);
            248:
                Shown := Format(Pg.HideValueTime.AsInteger(), 0, 9);
            249:
                Shown := Format(Pg.HideValueDateTime.AsInteger(), 0, 9);
            250:
                Shown := Format(Pg.HideValueGuid.AsInteger(), 0, 9);
            251:
                Shown := Format(Pg.HideValueDur.AsInteger(), 0, 9);
            252:
                Shown := Format(Pg.HideValueText.AsDecimal(), 0, 9);
            253:
                Shown := Format(Pg.HideValueCode.AsDecimal(), 0, 9);
            254:
                Shown := Format(Pg.HideValueInt.AsDecimal(), 0, 9);
            255:
                Shown := Format(Pg.HideValueOpt.AsDecimal(), 0, 9);
            256:
                Shown := Format(Pg.HideValueEnum.AsDecimal(), 0, 9);
            257:
                Shown := Format(Pg.HideValueDec.AsDecimal(), 0, 9);
            258:
                Shown := Format(Pg.HideValueBool.AsDecimal(), 0, 9);
            259:
                Shown := Format(Pg.HideValueDate.AsDecimal(), 0, 9);
            260:
                Shown := Format(Pg.HideValueBig.AsDecimal(), 0, 9);
            261:
                Shown := Format(Pg.HideValueTime.AsDecimal(), 0, 9);
            262:
                Shown := Format(Pg.HideValueDateTime.AsDecimal(), 0, 9);
            263:
                Shown := Format(Pg.HideValueGuid.AsDecimal(), 0, 9);
            264:
                Shown := Format(Pg.HideValueDur.AsDecimal(), 0, 9);
            265:
                Shown := Format(Pg.HideValueText.AsBoolean(), 0, 9);
            266:
                Shown := Format(Pg.HideValueCode.AsBoolean(), 0, 9);
            267:
                Shown := Format(Pg.HideValueInt.AsBoolean(), 0, 9);
            268:
                Shown := Format(Pg.HideValueOpt.AsBoolean(), 0, 9);
            269:
                Shown := Format(Pg.HideValueEnum.AsBoolean(), 0, 9);
            270:
                Shown := Format(Pg.HideValueDec.AsBoolean(), 0, 9);
            271:
                Shown := Format(Pg.HideValueBool.AsBoolean(), 0, 9);
            272:
                Shown := Format(Pg.HideValueDate.AsBoolean(), 0, 9);
            273:
                Shown := Format(Pg.HideValueBig.AsBoolean(), 0, 9);
            274:
                Shown := Format(Pg.HideValueTime.AsBoolean(), 0, 9);
            275:
                Shown := Format(Pg.HideValueDateTime.AsBoolean(), 0, 9);
            276:
                Shown := Format(Pg.HideValueGuid.AsBoolean(), 0, 9);
            277:
                Shown := Format(Pg.HideValueDur.AsBoolean(), 0, 9);
            278:
                Shown := Format(Pg.HideValueText.AsDate(), 0, 9);
            279:
                Shown := Format(Pg.HideValueCode.AsDate(), 0, 9);
            280:
                Shown := Format(Pg.HideValueInt.AsDate(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure Try8(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            281:
                Shown := Format(Pg.HideValueOpt.AsDate(), 0, 9);
            282:
                Shown := Format(Pg.HideValueEnum.AsDate(), 0, 9);
            283:
                Shown := Format(Pg.HideValueDec.AsDate(), 0, 9);
            284:
                Shown := Format(Pg.HideValueBool.AsDate(), 0, 9);
            285:
                Shown := Format(Pg.HideValueDate.AsDate(), 0, 9);
            286:
                Shown := Format(Pg.HideValueBig.AsDate(), 0, 9);
            287:
                Shown := Format(Pg.HideValueTime.AsDate(), 0, 9);
            288:
                Shown := Format(Pg.HideValueDateTime.AsDate(), 0, 9);
            289:
                Shown := Format(Pg.HideValueGuid.AsDate(), 0, 9);
            290:
                Shown := Format(Pg.HideValueDur.AsDate(), 0, 9);
            291:
                Shown := Format(Pg.HideValueText.AsTime(), 0, 9);
            292:
                Shown := Format(Pg.HideValueCode.AsTime(), 0, 9);
            293:
                Shown := Format(Pg.HideValueInt.AsTime(), 0, 9);
            294:
                Shown := Format(Pg.HideValueOpt.AsTime(), 0, 9);
            295:
                Shown := Format(Pg.HideValueEnum.AsTime(), 0, 9);
            296:
                Shown := Format(Pg.HideValueDec.AsTime(), 0, 9);
            297:
                Shown := Format(Pg.HideValueBool.AsTime(), 0, 9);
            298:
                Shown := Format(Pg.HideValueDate.AsTime(), 0, 9);
            299:
                Shown := Format(Pg.HideValueBig.AsTime(), 0, 9);
            300:
                Shown := Format(Pg.HideValueTime.AsTime(), 0, 9);
            301:
                Shown := Format(Pg.HideValueDateTime.AsTime(), 0, 9);
            302:
                Shown := Format(Pg.HideValueGuid.AsTime(), 0, 9);
            303:
                Shown := Format(Pg.HideValueDur.AsTime(), 0, 9);
            304:
                Pg.HideValueInt.AssertEquals('0');
            305:
                Pg.HideValueInt.AssertEquals('1');
            306:
                Pg.HideValueInt.AssertEquals(1);
            307:
                Pg.HideValueInt.AssertEquals('');
            308:
                Pg.HideValueOpt.AssertEquals('0');
            309:
                Pg.HideValueOpt.AssertEquals('1');
            310:
                Pg.HideValueOpt.AssertEquals(1);
            311:
                Pg.HideValueOpt.AssertEquals('');
            312:
                Pg.HideValueOpt.AssertEquals('One');
            313:
                Pg.HideValueEnum.AssertEquals('0');
            314:
                Pg.HideValueEnum.AssertEquals('1');
            315:
                Pg.HideValueEnum.AssertEquals(1);
            316:
                Pg.HideValueEnum.AssertEquals('');
            317:
                Pg.HideValueEnum.AssertEquals('One');
            318:
                Pg.HideValueText.AssertEquals('0');
            319:
                Pg.HideValueText.AssertEquals('Alpha');
            320:
                Pg.HideValueText.AssertEquals(0);
        end;
    end;

    [TryFunction]
    local procedure Try9(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            321:
                Pg.HideValueText.AssertEquals(false);
            322:
                Pg.HideValueCode.AssertEquals('0');
            323:
                Pg.HideValueCode.AssertEquals('BETA');
            324:
                Pg.HideValueCode.AssertEquals(0);
            325:
                Pg.HideValueCode.AssertEquals(false);
            326:
                Pg.HideValueBool.AssertEquals('0');
            327:
                Pg.HideValueBool.AssertEquals('Yes');
            328:
                Pg.HideValueDate.AssertEquals('0');
            329:
                Pg.HideValueBig.AssertEquals('0');
            330:
                Pg.HideValueTime.AssertEquals('0');
            331:
                Pg.HideValueDateTime.AssertEquals('0');
            332:
                Pg.HideValueGuid.AssertEquals('0');
            333:
                Pg.HideValueDur.AssertEquals('0');
            334:
                Shown := Pg.HideValueInt.Value();
            335:
                Shown := Format(Pg.HideValueInt.AsInteger(), 0, 9);
            336:
                Pg.HideValueInt.AssertEquals('999+');
            337:
                Pg.HideValueInt.AssertEquals('1000');
            338:
                Pg.HideValueInt.AssertEquals(1000);
            339:
                Shown := Pg.HideValueOpt.Value();
            340:
                Shown := Format(Pg.HideValueOpt.AsInteger(), 0, 9);
            341:
                Pg.HideValueOpt.AssertEquals('999+');
            342:
                Pg.HideValueOpt.AssertEquals('1000');
            343:
                Pg.HideValueOpt.AssertEquals(1000);
            344:
                Shown := Pg.HideValueEnum.Value();
            345:
                Shown := Format(Pg.HideValueEnum.AsInteger(), 0, 9);
            346:
                Pg.HideValueEnum.AssertEquals('999+');
            347:
                Pg.HideValueEnum.AssertEquals('1000');
            348:
                Pg.HideValueEnum.AssertEquals(1000);
            349:
                Shown := Format(Pg.FormatInt.AsInteger(), 0, 9);
            350:
                Shown := Format(Pg.FormatIntAuto.AsInteger(), 0, 9);
            351:
                Shown := Format(Pg.FormatIntFld.AsInteger(), 0, 9);
            352:
                Shown := Format(Pg.FormatOpt.AsInteger(), 0, 9);
            353:
                Shown := Format(Pg.FormatDec.AsInteger(), 0, 9);
            354:
                Shown := Format(Pg.FormatDecPlaces.AsInteger(), 0, 9);
            355:
                Shown := Format(Pg.FormatBig.AsInteger(), 0, 9);
            356:
                Shown := Format(Pg.FormatInt.AsDecimal(), 0, 9);
            357:
                Shown := Format(Pg.FormatIntAuto.AsDecimal(), 0, 9);
            358:
                Shown := Format(Pg.FormatIntFld.AsDecimal(), 0, 9);
            359:
                Shown := Format(Pg.FormatOpt.AsDecimal(), 0, 9);
            360:
                Shown := Format(Pg.FormatDec.AsDecimal(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure Try10(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            361:
                Shown := Format(Pg.FormatDecPlaces.AsDecimal(), 0, 9);
            362:
                Shown := Format(Pg.FormatBig.AsDecimal(), 0, 9);
            363:
                Shown := Format(Pg.FormatInt.AsBoolean(), 0, 9);
            364:
                Shown := Format(Pg.FormatIntAuto.AsBoolean(), 0, 9);
            365:
                Shown := Format(Pg.FormatIntFld.AsBoolean(), 0, 9);
            366:
                Shown := Format(Pg.FormatOpt.AsBoolean(), 0, 9);
            367:
                Shown := Format(Pg.FormatDec.AsBoolean(), 0, 9);
            368:
                Shown := Format(Pg.FormatDecPlaces.AsBoolean(), 0, 9);
            369:
                Shown := Format(Pg.FormatBig.AsBoolean(), 0, 9);
            370:
                Shown := Format(Pg.FormatInt.AsDate(), 0, 9);
            371:
                Shown := Format(Pg.FormatIntAuto.AsDate(), 0, 9);
            372:
                Shown := Format(Pg.FormatIntFld.AsDate(), 0, 9);
            373:
                Shown := Format(Pg.FormatOpt.AsDate(), 0, 9);
            374:
                Shown := Format(Pg.FormatDec.AsDate(), 0, 9);
            375:
                Shown := Format(Pg.FormatDecPlaces.AsDate(), 0, 9);
            376:
                Shown := Format(Pg.FormatBig.AsDate(), 0, 9);
            377:
                Shown := Format(Pg.FormatInt.AsTime(), 0, 9);
            378:
                Shown := Format(Pg.FormatIntAuto.AsTime(), 0, 9);
            379:
                Shown := Format(Pg.FormatIntFld.AsTime(), 0, 9);
            380:
                Shown := Format(Pg.FormatOpt.AsTime(), 0, 9);
            381:
                Shown := Format(Pg.FormatDec.AsTime(), 0, 9);
            382:
                Shown := Format(Pg.FormatDecPlaces.AsTime(), 0, 9);
            383:
                Shown := Format(Pg.FormatBig.AsTime(), 0, 9);
            384:
                Pg.FormatInt.AssertEquals('0');
            385:
                Pg.FormatInt.AssertEquals('1');
            386:
                Pg.FormatInt.AssertEquals(1);
            387:
                Pg.FormatInt.AssertEquals('');
            388:
                Pg.FormatIntAuto.AssertEquals('0');
            389:
                Pg.FormatIntAuto.AssertEquals('1');
            390:
                Pg.FormatIntAuto.AssertEquals(1);
            391:
                Pg.FormatIntAuto.AssertEquals('');
            392:
                Pg.FormatIntFld.AssertEquals('0');
            393:
                Pg.FormatIntFld.AssertEquals('1');
            394:
                Pg.FormatIntFld.AssertEquals(1);
            395:
                Pg.FormatIntFld.AssertEquals('');
            396:
                Pg.FormatOpt.AssertEquals('0');
            397:
                Pg.FormatOpt.AssertEquals('1');
            398:
                Pg.FormatOpt.AssertEquals(1);
            399:
                Pg.FormatOpt.AssertEquals('');
            400:
                Pg.FormatOpt.AssertEquals('One');
        end;
    end;

    [TryFunction]
    local procedure Try11(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            401:
                Pg.FormatBig.AssertEquals('0');
            402:
                Shown := Pg.FormatInt.Value();
            403:
                Shown := Format(Pg.FormatInt.AsInteger(), 0, 9);
            404:
                Pg.FormatInt.AssertEquals('999+');
            405:
                Pg.FormatInt.AssertEquals('1000');
            406:
                Pg.FormatInt.AssertEquals(1000);
            407:
                Shown := Pg.FormatIntAuto.Value();
            408:
                Shown := Format(Pg.FormatIntAuto.AsInteger(), 0, 9);
            409:
                Pg.FormatIntAuto.AssertEquals('999+');
            410:
                Pg.FormatIntAuto.AssertEquals('1000');
            411:
                Pg.FormatIntAuto.AssertEquals(1000);
            412:
                Shown := Pg.FormatIntFld.Value();
            413:
                Shown := Format(Pg.FormatIntFld.AsInteger(), 0, 9);
            414:
                Pg.FormatIntFld.AssertEquals('999+');
            415:
                Pg.FormatIntFld.AssertEquals('1000');
            416:
                Pg.FormatIntFld.AssertEquals(1000);
            417:
                Shown := Pg.FormatOpt.Value();
            418:
                Shown := Format(Pg.FormatOpt.AsInteger(), 0, 9);
            419:
                Pg.FormatOpt.AssertEquals('999+');
            420:
                Pg.FormatOpt.AssertEquals('1000');
            421:
                Pg.FormatOpt.AssertEquals(1000);
            422:
                Shown := Format(Pg.ExtVariableText.AsInteger(), 0, 9);
            423:
                Shown := Format(Pg.ExtVariableCode.AsInteger(), 0, 9);
            424:
                Shown := Format(Pg.ExtVariableInt.AsInteger(), 0, 9);
            425:
                Shown := Format(Pg.ExtVariableOpt.AsInteger(), 0, 9);
            426:
                Shown := Format(Pg.ExtVariableEnum.AsInteger(), 0, 9);
            427:
                Shown := Format(Pg.ExtVariableDec.AsInteger(), 0, 9);
            428:
                Shown := Format(Pg.ExtVariableBool.AsInteger(), 0, 9);
            429:
                Shown := Format(Pg.ExtVariableDate.AsInteger(), 0, 9);
            430:
                Shown := Format(Pg.ExtVariableBig.AsInteger(), 0, 9);
            431:
                Shown := Format(Pg.ExtVariableTime.AsInteger(), 0, 9);
            432:
                Shown := Format(Pg.ExtVariableDateTime.AsInteger(), 0, 9);
            433:
                Shown := Format(Pg.ExtVariableGuid.AsInteger(), 0, 9);
            434:
                Shown := Format(Pg.ExtVariableDur.AsInteger(), 0, 9);
            435:
                Shown := Format(Pg.ExtVariableText.AsDecimal(), 0, 9);
            436:
                Shown := Format(Pg.ExtVariableCode.AsDecimal(), 0, 9);
            437:
                Shown := Format(Pg.ExtVariableInt.AsDecimal(), 0, 9);
            438:
                Shown := Format(Pg.ExtVariableOpt.AsDecimal(), 0, 9);
            439:
                Shown := Format(Pg.ExtVariableEnum.AsDecimal(), 0, 9);
            440:
                Shown := Format(Pg.ExtVariableDec.AsDecimal(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure Try12(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            441:
                Shown := Format(Pg.ExtVariableBool.AsDecimal(), 0, 9);
            442:
                Shown := Format(Pg.ExtVariableDate.AsDecimal(), 0, 9);
            443:
                Shown := Format(Pg.ExtVariableBig.AsDecimal(), 0, 9);
            444:
                Shown := Format(Pg.ExtVariableTime.AsDecimal(), 0, 9);
            445:
                Shown := Format(Pg.ExtVariableDateTime.AsDecimal(), 0, 9);
            446:
                Shown := Format(Pg.ExtVariableGuid.AsDecimal(), 0, 9);
            447:
                Shown := Format(Pg.ExtVariableDur.AsDecimal(), 0, 9);
            448:
                Shown := Format(Pg.ExtVariableText.AsBoolean(), 0, 9);
            449:
                Shown := Format(Pg.ExtVariableCode.AsBoolean(), 0, 9);
            450:
                Shown := Format(Pg.ExtVariableInt.AsBoolean(), 0, 9);
            451:
                Shown := Format(Pg.ExtVariableOpt.AsBoolean(), 0, 9);
            452:
                Shown := Format(Pg.ExtVariableEnum.AsBoolean(), 0, 9);
            453:
                Shown := Format(Pg.ExtVariableDec.AsBoolean(), 0, 9);
            454:
                Shown := Format(Pg.ExtVariableBool.AsBoolean(), 0, 9);
            455:
                Shown := Format(Pg.ExtVariableDate.AsBoolean(), 0, 9);
            456:
                Shown := Format(Pg.ExtVariableBig.AsBoolean(), 0, 9);
            457:
                Shown := Format(Pg.ExtVariableTime.AsBoolean(), 0, 9);
            458:
                Shown := Format(Pg.ExtVariableDateTime.AsBoolean(), 0, 9);
            459:
                Shown := Format(Pg.ExtVariableGuid.AsBoolean(), 0, 9);
            460:
                Shown := Format(Pg.ExtVariableDur.AsBoolean(), 0, 9);
            461:
                Shown := Format(Pg.ExtVariableText.AsDate(), 0, 9);
            462:
                Shown := Format(Pg.ExtVariableCode.AsDate(), 0, 9);
            463:
                Shown := Format(Pg.ExtVariableInt.AsDate(), 0, 9);
            464:
                Shown := Format(Pg.ExtVariableOpt.AsDate(), 0, 9);
            465:
                Shown := Format(Pg.ExtVariableEnum.AsDate(), 0, 9);
            466:
                Shown := Format(Pg.ExtVariableDec.AsDate(), 0, 9);
            467:
                Shown := Format(Pg.ExtVariableBool.AsDate(), 0, 9);
            468:
                Shown := Format(Pg.ExtVariableDate.AsDate(), 0, 9);
            469:
                Shown := Format(Pg.ExtVariableBig.AsDate(), 0, 9);
            470:
                Shown := Format(Pg.ExtVariableTime.AsDate(), 0, 9);
            471:
                Shown := Format(Pg.ExtVariableDateTime.AsDate(), 0, 9);
            472:
                Shown := Format(Pg.ExtVariableGuid.AsDate(), 0, 9);
            473:
                Shown := Format(Pg.ExtVariableDur.AsDate(), 0, 9);
            474:
                Shown := Format(Pg.ExtVariableText.AsTime(), 0, 9);
            475:
                Shown := Format(Pg.ExtVariableCode.AsTime(), 0, 9);
            476:
                Shown := Format(Pg.ExtVariableInt.AsTime(), 0, 9);
            477:
                Shown := Format(Pg.ExtVariableOpt.AsTime(), 0, 9);
            478:
                Shown := Format(Pg.ExtVariableEnum.AsTime(), 0, 9);
            479:
                Shown := Format(Pg.ExtVariableDec.AsTime(), 0, 9);
            480:
                Shown := Format(Pg.ExtVariableBool.AsTime(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure Try13(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            481:
                Shown := Format(Pg.ExtVariableDate.AsTime(), 0, 9);
            482:
                Shown := Format(Pg.ExtVariableBig.AsTime(), 0, 9);
            483:
                Shown := Format(Pg.ExtVariableTime.AsTime(), 0, 9);
            484:
                Shown := Format(Pg.ExtVariableDateTime.AsTime(), 0, 9);
            485:
                Shown := Format(Pg.ExtVariableGuid.AsTime(), 0, 9);
            486:
                Shown := Format(Pg.ExtVariableDur.AsTime(), 0, 9);
            487:
                Pg.ExtVariableInt.AssertEquals('0');
            488:
                Pg.ExtVariableInt.AssertEquals('1');
            489:
                Pg.ExtVariableInt.AssertEquals(1);
            490:
                Pg.ExtVariableInt.AssertEquals('');
            491:
                Pg.ExtVariableOpt.AssertEquals('0');
            492:
                Pg.ExtVariableOpt.AssertEquals('1');
            493:
                Pg.ExtVariableOpt.AssertEquals(1);
            494:
                Pg.ExtVariableOpt.AssertEquals('');
            495:
                Pg.ExtVariableOpt.AssertEquals('One');
            496:
                Pg.ExtVariableEnum.AssertEquals('0');
            497:
                Pg.ExtVariableEnum.AssertEquals('1');
            498:
                Pg.ExtVariableEnum.AssertEquals(1);
            499:
                Pg.ExtVariableEnum.AssertEquals('');
            500:
                Pg.ExtVariableEnum.AssertEquals('One');
            501:
                Pg.ExtVariableDec.AssertEquals('0');
            502:
                Pg.ExtVariableDec.AssertEquals(1.5);
            503:
                Pg.ExtVariableText.AssertEquals('0');
            504:
                Pg.ExtVariableText.AssertEquals('Alpha');
            505:
                Pg.ExtVariableText.AssertEquals(0);
            506:
                Pg.ExtVariableText.AssertEquals(false);
            507:
                Pg.ExtVariableCode.AssertEquals('0');
            508:
                Pg.ExtVariableCode.AssertEquals('BETA');
            509:
                Pg.ExtVariableCode.AssertEquals(0);
            510:
                Pg.ExtVariableCode.AssertEquals(false);
            511:
                Pg.ExtVariableBool.AssertEquals('0');
            512:
                Pg.ExtVariableBool.AssertEquals('Yes');
            513:
                Pg.ExtVariableDate.AssertEquals('0');
            514:
                Pg.ExtVariableBig.AssertEquals('0');
            515:
                Pg.ExtVariableTime.AssertEquals('0');
            516:
                Pg.ExtVariableDateTime.AssertEquals('0');
            517:
                Pg.ExtVariableGuid.AssertEquals('0');
            518:
                Pg.ExtVariableDur.AssertEquals('0');
            519:
                Shown := Pg.ExtVariableInt.Value();
            520:
                Shown := Format(Pg.ExtVariableInt.AsInteger(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure Try14(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            521:
                Pg.ExtVariableInt.AssertEquals('999+');
            522:
                Pg.ExtVariableInt.AssertEquals('1000');
            523:
                Pg.ExtVariableInt.AssertEquals(1000);
            524:
                Shown := Pg.ExtVariableOpt.Value();
            525:
                Shown := Format(Pg.ExtVariableOpt.AsInteger(), 0, 9);
            526:
                Pg.ExtVariableOpt.AssertEquals('999+');
            527:
                Pg.ExtVariableOpt.AssertEquals('1000');
            528:
                Pg.ExtVariableOpt.AssertEquals(1000);
            529:
                Shown := Pg.ExtVariableEnum.Value();
            530:
                Shown := Format(Pg.ExtVariableEnum.AsInteger(), 0, 9);
            531:
                Pg.ExtVariableEnum.AssertEquals('999+');
            532:
                Pg.ExtVariableEnum.AssertEquals('1000');
            533:
                Pg.ExtVariableEnum.AssertEquals(1000);
        end;
    end;
}
