// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/
//   dev-itpro/developer/methods-auto/testfield/testfield-assertequals-method (and Value, AsInteger, AsDecimal, AsBoolean, AsDate, AsTime)
// Scope: in-scope (Cloud-compatible)
// Fixtures used: Assert; BC versions: 27.5+
//
// Area: the typed reads and AssertEquals of a control in a cuegroup of a Card on a stored row, by what the control shows: a page variable,
// an expression, a FlowField, a field or a variable of a page extension, a field with HideValue and one with a number format, for
// thirteen types. Then the same on a page without a row (an empty table, a filter on it, a filter that took the row) and on the new
// row of OpenNew, there also a variable and an expression that OnOpenPage gave a value.
// Result: the source, the format and HideValue change nothing: every read takes the whole number the cue holds, as with a plain field.
// Without a row each control holds 0, also a variable of 1000; after a filter took the row one that shows a number holds an empty text.
// Left out: AsDateTime, and AssertEquals of a value that is no Text on a control that shows 0 for its type
// or, without a row, shows a number: BC then ends the test with an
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
                field(OpenVariableText; OpenText) { }
                field(OpenVariableCode; OpenCode) { }
                field(OpenVariableInt; OpenInt) { }
                field(OpenVariableOpt; OpenOpt) { }
                field(OpenVariableEnum; OpenEnum) { }
                field(OpenVariableDec; OpenDec) { }
                field(OpenVariableBool; OpenBool) { }
                field(OpenVariableDate; OpenDate) { }
                field(OpenVariableBig; OpenBig) { }
                field(OpenVariableTime; OpenTime) { }
                field(OpenVariableDateTime; OpenDateTime) { }
                field(OpenVariableGuid; OpenGuid) { }
                field(OpenVariableDur; OpenDur) { }
                field(OpenExpressionText; OpenTextOf()) { }
                field(OpenExpressionCode; OpenCodeOf()) { }
                field(OpenExpressionInt; OpenIntOf()) { }
                field(OpenExpressionOpt; OpenOptOf()) { }
                field(OpenExpressionEnum; OpenEnumOf()) { }
                field(OpenExpressionDec; OpenDecOf()) { }
                field(OpenExpressionBool; OpenBoolOf()) { }
                field(OpenExpressionDate; OpenDateOf()) { }
                field(OpenExpressionBig; OpenBigOf()) { }
                field(OpenExpressionTime; OpenTimeOf()) { }
                field(OpenExpressionDateTime; OpenDateTimeOf()) { }
                field(OpenExpressionGuid; OpenGuidOf()) { }
                field(OpenExpressionDur; OpenDurOf()) { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        OpenText := 'Alpha';
        OpenCode := 'BETA';
        OpenInt := 1000;
        OpenOpt := OpenOpt::One;
        OpenEnum := OpenEnum::One;
        OpenDec := 1.5;
        OpenBool := true;
        OpenDate := 20260131D;
        OpenBig := 77;
        OpenTime := 101500T;
        OpenDateTime := CreateDateTime(20260131D, 101500T);
        OpenGuid := '{11111111-2222-3333-4444-555555555555}';
        OpenDur := 60000;
    end;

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
        OpenText: Text[30];
        OpenCode: Code[20];
        OpenInt: Integer;
        OpenOpt: Option Zero,One;
        OpenEnum: Enum "TP Cue Read Kind";
        OpenDec: Decimal;
        OpenBool: Boolean;
        OpenDate: Date;
        OpenBig: BigInteger;
        OpenTime: Time;
        OpenDateTime: DateTime;
        OpenGuid: Guid;
        OpenDur: Duration;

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

    local procedure OpenTextOf(): Text[30]
    begin
        exit(OpenText);
    end;

    local procedure OpenCodeOf(): Code[20]
    begin
        exit(OpenCode);
    end;

    local procedure OpenIntOf(): Integer
    begin
        exit(OpenInt);
    end;

    local procedure OpenOptOf(): Option
    begin
        exit(OpenOpt);
    end;

    local procedure OpenEnumOf(): Enum "TP Cue Read Kind"
    begin
        exit(OpenEnum);
    end;

    local procedure OpenDecOf(): Decimal
    begin
        exit(OpenDec);
    end;

    local procedure OpenBoolOf(): Boolean
    begin
        exit(OpenBool);
    end;

    local procedure OpenDateOf(): Date
    begin
        exit(OpenDate);
    end;

    local procedure OpenBigOf(): BigInteger
    begin
        exit(OpenBig);
    end;

    local procedure OpenTimeOf(): Time
    begin
        exit(OpenTime);
    end;

    local procedure OpenDateTimeOf(): DateTime
    begin
        exit(OpenDateTime);
    end;

    local procedure OpenGuidOf(): Guid
    begin
        exit(OpenGuid);
    end;

    local procedure OpenDurOf(): Duration
    begin
        exit(OpenDur);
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
        Shown += 'Int_AsInteger=' + Read(Pg, 3) + '; ';
        Shown += 'Int_Short=' + Read(Pg, 108) + '; ';
        Shown += 'Int_Text=' + Read(Pg, 109) + '; ';
        Shown += 'Int_Number=' + Read(Pg, 110) + '; ';
        Shown += 'Opt_Value=' + Read(Pg, 111) + '; ';
        Shown += 'Opt_AsInteger=' + Read(Pg, 4) + '; ';
        Shown += 'Opt_Short=' + Read(Pg, 112) + '; ';
        Shown += 'Opt_Text=' + Read(Pg, 113) + '; ';
        Shown += 'Opt_Number=' + Read(Pg, 114) + '; ';
        Shown += 'Enum_Value=' + Read(Pg, 115) + '; ';
        Shown += 'Enum_AsInteger=' + Read(Pg, 5) + '; ';
        Shown += 'Enum_Short=' + Read(Pg, 116) + '; ';
        Shown += 'Enum_Text=' + Read(Pg, 117) + '; ';
        Shown += 'Enum_Number=' + Read(Pg, 118) + '; ';
        Shown += 'Sum_Value=' + Read(Pg, 119) + '; ';
        Shown += 'Sum_AsInteger=' + Read(Pg, 14) + '; ';
        Shown += 'Sum_Short=' + Read(Pg, 120) + '; ';
        Shown += 'Sum_Text=' + Read(Pg, 121) + '; ';
        Shown += 'Sum_Number=' + Read(Pg, 122) + '; ';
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
        Shown += 'Text=' + Read(Pg, 123) + '; ';
        Shown += 'Code=' + Read(Pg, 124) + '; ';
        Shown += 'Int=' + Read(Pg, 125) + '; ';
        Shown += 'Opt=' + Read(Pg, 126) + '; ';
        Shown += 'Enum=' + Read(Pg, 127) + '; ';
        Shown += 'Dec=' + Read(Pg, 128) + '; ';
        Shown += 'Bool=' + Read(Pg, 129) + '; ';
        Shown += 'Date=' + Read(Pg, 130) + '; ';
        Shown += 'Big=' + Read(Pg, 131) + '; ';
        Shown += 'Time=' + Read(Pg, 132) + '; ';
        Shown += 'DateTime=' + Read(Pg, 133) + '; ';
        Shown += 'Guid=' + Read(Pg, 134) + '; ';
        Shown += 'Dur=' + Read(Pg, 135) + '; ';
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
        Shown += 'Text=' + Read(Pg, 136) + '; ';
        Shown += 'Code=' + Read(Pg, 137) + '; ';
        Shown += 'Int=' + Read(Pg, 138) + '; ';
        Shown += 'Opt=' + Read(Pg, 139) + '; ';
        Shown += 'Enum=' + Read(Pg, 140) + '; ';
        Shown += 'Dec=' + Read(Pg, 141) + '; ';
        Shown += 'Bool=' + Read(Pg, 142) + '; ';
        Shown += 'Date=' + Read(Pg, 143) + '; ';
        Shown += 'Big=' + Read(Pg, 144) + '; ';
        Shown += 'Time=' + Read(Pg, 145) + '; ';
        Shown += 'DateTime=' + Read(Pg, 146) + '; ';
        Shown += 'Guid=' + Read(Pg, 147) + '; ';
        Shown += 'Dur=' + Read(Pg, 148) + '; ';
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
        Shown += 'Text=' + Read(Pg, 149) + '; ';
        Shown += 'Code=' + Read(Pg, 150) + '; ';
        Shown += 'Int=' + Read(Pg, 151) + '; ';
        Shown += 'Opt=' + Read(Pg, 152) + '; ';
        Shown += 'Enum=' + Read(Pg, 153) + '; ';
        Shown += 'Dec=' + Read(Pg, 154) + '; ';
        Shown += 'Bool=' + Read(Pg, 155) + '; ';
        Shown += 'Date=' + Read(Pg, 156) + '; ';
        Shown += 'Big=' + Read(Pg, 157) + '; ';
        Shown += 'Time=' + Read(Pg, 158) + '; ';
        Shown += 'DateTime=' + Read(Pg, 159) + '; ';
        Shown += 'Guid=' + Read(Pg, 160) + '; ';
        Shown += 'Dur=' + Read(Pg, 161) + '; ';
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
        Shown += 'Text=' + Read(Pg, 162) + '; ';
        Shown += 'Code=' + Read(Pg, 163) + '; ';
        Shown += 'Int=' + Read(Pg, 164) + '; ';
        Shown += 'Opt=' + Read(Pg, 165) + '; ';
        Shown += 'Enum=' + Read(Pg, 166) + '; ';
        Shown += 'Dec=' + Read(Pg, 167) + '; ';
        Shown += 'Bool=' + Read(Pg, 168) + '; ';
        Shown += 'Date=' + Read(Pg, 169) + '; ';
        Shown += 'Big=' + Read(Pg, 170) + '; ';
        Shown += 'Time=' + Read(Pg, 171) + '; ';
        Shown += 'DateTime=' + Read(Pg, 172) + '; ';
        Shown += 'Guid=' + Read(Pg, 173) + '; ';
        Shown += 'Dur=' + Read(Pg, 174) + '; ';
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
        Shown += 'Text=' + Read(Pg, 175) + '; ';
        Shown += 'Code=' + Read(Pg, 176) + '; ';
        Shown += 'Int=' + Read(Pg, 177) + '; ';
        Shown += 'Opt=' + Read(Pg, 178) + '; ';
        Shown += 'Enum=' + Read(Pg, 179) + '; ';
        Shown += 'Dec=' + Read(Pg, 180) + '; ';
        Shown += 'Bool=' + Read(Pg, 181) + '; ';
        Shown += 'Date=' + Read(Pg, 182) + '; ';
        Shown += 'Big=' + Read(Pg, 183) + '; ';
        Shown += 'Time=' + Read(Pg, 184) + '; ';
        Shown += 'DateTime=' + Read(Pg, 185) + '; ';
        Shown += 'Guid=' + Read(Pg, 186) + '; ';
        Shown += 'Dur=' + Read(Pg, 187) + '; ';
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
        Shown += 'Int_0=' + Read(Pg, 188) + '; ';
        Shown += 'Int_1=' + Read(Pg, 189) + '; ';
        Shown += 'Int_Number=' + Read(Pg, 190) + '; ';
        Shown += 'Int_Empty=' + Read(Pg, 191) + '; ';
        Shown += 'Opt_0=' + Read(Pg, 192) + '; ';
        Shown += 'Opt_1=' + Read(Pg, 193) + '; ';
        Shown += 'Opt_Number=' + Read(Pg, 194) + '; ';
        Shown += 'Opt_Empty=' + Read(Pg, 195) + '; ';
        Shown += 'Opt_Stored=' + Read(Pg, 196) + '; ';
        Shown += 'Enum_0=' + Read(Pg, 197) + '; ';
        Shown += 'Enum_1=' + Read(Pg, 198) + '; ';
        Shown += 'Enum_Number=' + Read(Pg, 199) + '; ';
        Shown += 'Enum_Empty=' + Read(Pg, 200) + '; ';
        Shown += 'Enum_Stored=' + Read(Pg, 201) + '; ';
        Shown += 'Dec_0=' + Read(Pg, 202) + '; ';
        Shown += 'Dec_Number=' + Read(Pg, 203) + '; ';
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
        Shown += 'Text_0=' + Read(Pg, 204) + '; ';
        Shown += 'Text_Stored=' + Read(Pg, 205) + '; ';
        Shown += 'Text_Number=' + Read(Pg, 206) + '; ';
        Shown += 'Text_Boolean=' + Read(Pg, 207) + '; ';
        Shown += 'Code_0=' + Read(Pg, 208) + '; ';
        Shown += 'Code_Stored=' + Read(Pg, 209) + '; ';
        Shown += 'Code_Number=' + Read(Pg, 210) + '; ';
        Shown += 'Code_Boolean=' + Read(Pg, 211) + '; ';
        Shown += 'Bool_0=' + Read(Pg, 212) + '; ';
        Shown += 'Bool_Stored=' + Read(Pg, 213) + '; ';
        Shown += 'Date_0=' + Read(Pg, 214) + '; ';
        Shown += 'Big_0=' + Read(Pg, 215) + '; ';
        Shown += 'Time_0=' + Read(Pg, 216) + '; ';
        Shown += 'DateTime_0=' + Read(Pg, 217) + '; ';
        Shown += 'Guid_0=' + Read(Pg, 218) + '; ';
        Shown += 'Dur_0=' + Read(Pg, 219) + '; ';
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
        Shown += 'Int_Value=' + Read(Pg, 220) + '; ';
        Shown += 'Int_AsInteger=' + Read(Pg, 125) + '; ';
        Shown += 'Int_Short=' + Read(Pg, 221) + '; ';
        Shown += 'Int_Text=' + Read(Pg, 222) + '; ';
        Shown += 'Int_Number=' + Read(Pg, 223) + '; ';
        Shown += 'Opt_Value=' + Read(Pg, 224) + '; ';
        Shown += 'Opt_AsInteger=' + Read(Pg, 126) + '; ';
        Shown += 'Opt_Short=' + Read(Pg, 225) + '; ';
        Shown += 'Opt_Text=' + Read(Pg, 226) + '; ';
        Shown += 'Opt_Number=' + Read(Pg, 227) + '; ';
        Shown += 'Enum_Value=' + Read(Pg, 228) + '; ';
        Shown += 'Enum_AsInteger=' + Read(Pg, 127) + '; ';
        Shown += 'Enum_Short=' + Read(Pg, 229) + '; ';
        Shown += 'Enum_Text=' + Read(Pg, 230) + '; ';
        Shown += 'Enum_Number=' + Read(Pg, 231) + '; ';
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
        Shown += 'Text=' + Read(Pg, 232) + '; ';
        Shown += 'Code=' + Read(Pg, 233) + '; ';
        Shown += 'Int=' + Read(Pg, 234) + '; ';
        Shown += 'Opt=' + Read(Pg, 235) + '; ';
        Shown += 'Enum=' + Read(Pg, 236) + '; ';
        Shown += 'Dec=' + Read(Pg, 237) + '; ';
        Shown += 'Bool=' + Read(Pg, 238) + '; ';
        Shown += 'Date=' + Read(Pg, 239) + '; ';
        Shown += 'Big=' + Read(Pg, 240) + '; ';
        Shown += 'Time=' + Read(Pg, 241) + '; ';
        Shown += 'DateTime=' + Read(Pg, 242) + '; ';
        Shown += 'Guid=' + Read(Pg, 243) + '; ';
        Shown += 'Dur=' + Read(Pg, 244) + '; ';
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
        Shown += 'Text=' + Read(Pg, 245) + '; ';
        Shown += 'Code=' + Read(Pg, 246) + '; ';
        Shown += 'Int=' + Read(Pg, 247) + '; ';
        Shown += 'Opt=' + Read(Pg, 248) + '; ';
        Shown += 'Enum=' + Read(Pg, 249) + '; ';
        Shown += 'Dec=' + Read(Pg, 250) + '; ';
        Shown += 'Bool=' + Read(Pg, 251) + '; ';
        Shown += 'Date=' + Read(Pg, 252) + '; ';
        Shown += 'Big=' + Read(Pg, 253) + '; ';
        Shown += 'Time=' + Read(Pg, 254) + '; ';
        Shown += 'DateTime=' + Read(Pg, 255) + '; ';
        Shown += 'Guid=' + Read(Pg, 256) + '; ';
        Shown += 'Dur=' + Read(Pg, 257) + '; ';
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
        Shown += 'Text=' + Read(Pg, 258) + '; ';
        Shown += 'Code=' + Read(Pg, 259) + '; ';
        Shown += 'Int=' + Read(Pg, 260) + '; ';
        Shown += 'Opt=' + Read(Pg, 261) + '; ';
        Shown += 'Enum=' + Read(Pg, 262) + '; ';
        Shown += 'Dec=' + Read(Pg, 263) + '; ';
        Shown += 'Bool=' + Read(Pg, 264) + '; ';
        Shown += 'Date=' + Read(Pg, 265) + '; ';
        Shown += 'Big=' + Read(Pg, 266) + '; ';
        Shown += 'Time=' + Read(Pg, 267) + '; ';
        Shown += 'DateTime=' + Read(Pg, 268) + '; ';
        Shown += 'Guid=' + Read(Pg, 269) + '; ';
        Shown += 'Dur=' + Read(Pg, 270) + '; ';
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
        Shown += 'Text=' + Read(Pg, 271) + '; ';
        Shown += 'Code=' + Read(Pg, 272) + '; ';
        Shown += 'Int=' + Read(Pg, 273) + '; ';
        Shown += 'Opt=' + Read(Pg, 274) + '; ';
        Shown += 'Enum=' + Read(Pg, 275) + '; ';
        Shown += 'Dec=' + Read(Pg, 276) + '; ';
        Shown += 'Bool=' + Read(Pg, 277) + '; ';
        Shown += 'Date=' + Read(Pg, 278) + '; ';
        Shown += 'Big=' + Read(Pg, 279) + '; ';
        Shown += 'Time=' + Read(Pg, 280) + '; ';
        Shown += 'DateTime=' + Read(Pg, 281) + '; ';
        Shown += 'Guid=' + Read(Pg, 282) + '; ';
        Shown += 'Dur=' + Read(Pg, 283) + '; ';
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
        Shown += 'Text=' + Read(Pg, 284) + '; ';
        Shown += 'Code=' + Read(Pg, 285) + '; ';
        Shown += 'Int=' + Read(Pg, 286) + '; ';
        Shown += 'Opt=' + Read(Pg, 287) + '; ';
        Shown += 'Enum=' + Read(Pg, 288) + '; ';
        Shown += 'Dec=' + Read(Pg, 289) + '; ';
        Shown += 'Bool=' + Read(Pg, 290) + '; ';
        Shown += 'Date=' + Read(Pg, 291) + '; ';
        Shown += 'Big=' + Read(Pg, 292) + '; ';
        Shown += 'Time=' + Read(Pg, 293) + '; ';
        Shown += 'DateTime=' + Read(Pg, 294) + '; ';
        Shown += 'Guid=' + Read(Pg, 295) + '; ';
        Shown += 'Dur=' + Read(Pg, 296) + '; ';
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
        Shown += 'Int_0=' + Read(Pg, 297) + '; ';
        Shown += 'Int_1=' + Read(Pg, 298) + '; ';
        Shown += 'Int_Number=' + Read(Pg, 299) + '; ';
        Shown += 'Int_Empty=' + Read(Pg, 300) + '; ';
        Shown += 'Opt_0=' + Read(Pg, 301) + '; ';
        Shown += 'Opt_1=' + Read(Pg, 302) + '; ';
        Shown += 'Opt_Number=' + Read(Pg, 303) + '; ';
        Shown += 'Opt_Empty=' + Read(Pg, 304) + '; ';
        Shown += 'Opt_Stored=' + Read(Pg, 305) + '; ';
        Shown += 'Enum_0=' + Read(Pg, 306) + '; ';
        Shown += 'Enum_1=' + Read(Pg, 307) + '; ';
        Shown += 'Enum_Number=' + Read(Pg, 308) + '; ';
        Shown += 'Enum_Empty=' + Read(Pg, 309) + '; ';
        Shown += 'Enum_Stored=' + Read(Pg, 310) + '; ';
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
        Shown += 'Text_0=' + Read(Pg, 311) + '; ';
        Shown += 'Text_Stored=' + Read(Pg, 312) + '; ';
        Shown += 'Text_Number=' + Read(Pg, 313) + '; ';
        Shown += 'Text_Boolean=' + Read(Pg, 314) + '; ';
        Shown += 'Code_0=' + Read(Pg, 315) + '; ';
        Shown += 'Code_Stored=' + Read(Pg, 316) + '; ';
        Shown += 'Code_Number=' + Read(Pg, 317) + '; ';
        Shown += 'Code_Boolean=' + Read(Pg, 318) + '; ';
        Shown += 'Bool_0=' + Read(Pg, 319) + '; ';
        Shown += 'Bool_Stored=' + Read(Pg, 320) + '; ';
        Shown += 'Date_0=' + Read(Pg, 321) + '; ';
        Shown += 'Big_0=' + Read(Pg, 322) + '; ';
        Shown += 'Time_0=' + Read(Pg, 323) + '; ';
        Shown += 'DateTime_0=' + Read(Pg, 324) + '; ';
        Shown += 'Guid_0=' + Read(Pg, 325) + '; ';
        Shown += 'Dur_0=' + Read(Pg, 326) + '; ';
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
        Shown += 'Int_Value=' + Read(Pg, 327) + '; ';
        Shown += 'Int_AsInteger=' + Read(Pg, 234) + '; ';
        Shown += 'Int_Short=' + Read(Pg, 328) + '; ';
        Shown += 'Int_Text=' + Read(Pg, 329) + '; ';
        Shown += 'Int_Number=' + Read(Pg, 330) + '; ';
        Shown += 'Opt_Value=' + Read(Pg, 331) + '; ';
        Shown += 'Opt_AsInteger=' + Read(Pg, 235) + '; ';
        Shown += 'Opt_Short=' + Read(Pg, 332) + '; ';
        Shown += 'Opt_Text=' + Read(Pg, 333) + '; ';
        Shown += 'Opt_Number=' + Read(Pg, 334) + '; ';
        Shown += 'Enum_Value=' + Read(Pg, 335) + '; ';
        Shown += 'Enum_AsInteger=' + Read(Pg, 236) + '; ';
        Shown += 'Enum_Short=' + Read(Pg, 336) + '; ';
        Shown += 'Enum_Text=' + Read(Pg, 337) + '; ';
        Shown += 'Enum_Number=' + Read(Pg, 338) + '; ';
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
        Shown += 'Int=' + Read(Pg, 339) + '; ';
        Shown += 'IntAuto=' + Read(Pg, 340) + '; ';
        Shown += 'IntFld=' + Read(Pg, 341) + '; ';
        Shown += 'Opt=' + Read(Pg, 342) + '; ';
        Shown += 'Dec=' + Read(Pg, 343) + '; ';
        Shown += 'DecPlaces=' + Read(Pg, 344) + '; ';
        Shown += 'Big=' + Read(Pg, 345) + '; ';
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
        Shown += 'Int=' + Read(Pg, 346) + '; ';
        Shown += 'IntAuto=' + Read(Pg, 347) + '; ';
        Shown += 'IntFld=' + Read(Pg, 348) + '; ';
        Shown += 'Opt=' + Read(Pg, 349) + '; ';
        Shown += 'Dec=' + Read(Pg, 350) + '; ';
        Shown += 'DecPlaces=' + Read(Pg, 351) + '; ';
        Shown += 'Big=' + Read(Pg, 352) + '; ';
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
        Shown += 'Int=' + Read(Pg, 353) + '; ';
        Shown += 'IntAuto=' + Read(Pg, 354) + '; ';
        Shown += 'IntFld=' + Read(Pg, 355) + '; ';
        Shown += 'Opt=' + Read(Pg, 356) + '; ';
        Shown += 'Dec=' + Read(Pg, 357) + '; ';
        Shown += 'DecPlaces=' + Read(Pg, 358) + '; ';
        Shown += 'Big=' + Read(Pg, 359) + '; ';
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
        Shown += 'Int=' + Read(Pg, 360) + '; ';
        Shown += 'IntAuto=' + Read(Pg, 361) + '; ';
        Shown += 'IntFld=' + Read(Pg, 362) + '; ';
        Shown += 'Opt=' + Read(Pg, 363) + '; ';
        Shown += 'Dec=' + Read(Pg, 364) + '; ';
        Shown += 'DecPlaces=' + Read(Pg, 365) + '; ';
        Shown += 'Big=' + Read(Pg, 366) + '; ';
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
        Shown += 'Int=' + Read(Pg, 367) + '; ';
        Shown += 'IntAuto=' + Read(Pg, 368) + '; ';
        Shown += 'IntFld=' + Read(Pg, 369) + '; ';
        Shown += 'Opt=' + Read(Pg, 370) + '; ';
        Shown += 'Dec=' + Read(Pg, 371) + '; ';
        Shown += 'DecPlaces=' + Read(Pg, 372) + '; ';
        Shown += 'Big=' + Read(Pg, 373) + '; ';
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
        Shown += 'Int_0=' + Read(Pg, 374) + '; ';
        Shown += 'Int_1=' + Read(Pg, 375) + '; ';
        Shown += 'Int_Number=' + Read(Pg, 376) + '; ';
        Shown += 'Int_Empty=' + Read(Pg, 377) + '; ';
        Shown += 'IntAuto_0=' + Read(Pg, 378) + '; ';
        Shown += 'IntAuto_1=' + Read(Pg, 379) + '; ';
        Shown += 'IntAuto_Number=' + Read(Pg, 380) + '; ';
        Shown += 'IntAuto_Empty=' + Read(Pg, 381) + '; ';
        Shown += 'IntFld_0=' + Read(Pg, 382) + '; ';
        Shown += 'IntFld_1=' + Read(Pg, 383) + '; ';
        Shown += 'IntFld_Number=' + Read(Pg, 384) + '; ';
        Shown += 'IntFld_Empty=' + Read(Pg, 385) + '; ';
        Shown += 'Opt_0=' + Read(Pg, 386) + '; ';
        Shown += 'Opt_1=' + Read(Pg, 387) + '; ';
        Shown += 'Opt_Number=' + Read(Pg, 388) + '; ';
        Shown += 'Opt_Empty=' + Read(Pg, 389) + '; ';
        Shown += 'Opt_Stored=' + Read(Pg, 390) + '; ';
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
        Shown += 'Big_0=' + Read(Pg, 391) + '; ';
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
        Shown += 'Int_Value=' + Read(Pg, 392) + '; ';
        Shown += 'Int_AsInteger=' + Read(Pg, 339) + '; ';
        Shown += 'Int_Short=' + Read(Pg, 393) + '; ';
        Shown += 'Int_Text=' + Read(Pg, 394) + '; ';
        Shown += 'Int_Number=' + Read(Pg, 395) + '; ';
        Shown += 'IntAuto_Value=' + Read(Pg, 396) + '; ';
        Shown += 'IntAuto_AsInteger=' + Read(Pg, 340) + '; ';
        Shown += 'IntAuto_Short=' + Read(Pg, 397) + '; ';
        Shown += 'IntAuto_Text=' + Read(Pg, 398) + '; ';
        Shown += 'IntAuto_Number=' + Read(Pg, 399) + '; ';
        Shown += 'IntFld_Value=' + Read(Pg, 400) + '; ';
        Shown += 'IntFld_AsInteger=' + Read(Pg, 341) + '; ';
        Shown += 'IntFld_Short=' + Read(Pg, 401) + '; ';
        Shown += 'IntFld_Text=' + Read(Pg, 402) + '; ';
        Shown += 'IntFld_Number=' + Read(Pg, 403) + '; ';
        Shown += 'Opt_Value=' + Read(Pg, 404) + '; ';
        Shown += 'Opt_AsInteger=' + Read(Pg, 342) + '; ';
        Shown += 'Opt_Short=' + Read(Pg, 405) + '; ';
        Shown += 'Opt_Text=' + Read(Pg, 406) + '; ';
        Shown += 'Opt_Number=' + Read(Pg, 407) + '; ';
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
        Shown += 'Text=' + Read(Pg, 408) + '; ';
        Shown += 'Code=' + Read(Pg, 409) + '; ';
        Shown += 'Int=' + Read(Pg, 410) + '; ';
        Shown += 'Opt=' + Read(Pg, 411) + '; ';
        Shown += 'Enum=' + Read(Pg, 412) + '; ';
        Shown += 'Dec=' + Read(Pg, 413) + '; ';
        Shown += 'Bool=' + Read(Pg, 414) + '; ';
        Shown += 'Date=' + Read(Pg, 415) + '; ';
        Shown += 'Big=' + Read(Pg, 416) + '; ';
        Shown += 'Time=' + Read(Pg, 417) + '; ';
        Shown += 'DateTime=' + Read(Pg, 418) + '; ';
        Shown += 'Guid=' + Read(Pg, 419) + '; ';
        Shown += 'Dur=' + Read(Pg, 420) + '; ';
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
        Shown += 'Text=' + Read(Pg, 421) + '; ';
        Shown += 'Code=' + Read(Pg, 422) + '; ';
        Shown += 'Int=' + Read(Pg, 423) + '; ';
        Shown += 'Opt=' + Read(Pg, 424) + '; ';
        Shown += 'Enum=' + Read(Pg, 425) + '; ';
        Shown += 'Dec=' + Read(Pg, 426) + '; ';
        Shown += 'Bool=' + Read(Pg, 427) + '; ';
        Shown += 'Date=' + Read(Pg, 428) + '; ';
        Shown += 'Big=' + Read(Pg, 429) + '; ';
        Shown += 'Time=' + Read(Pg, 430) + '; ';
        Shown += 'DateTime=' + Read(Pg, 431) + '; ';
        Shown += 'Guid=' + Read(Pg, 432) + '; ';
        Shown += 'Dur=' + Read(Pg, 433) + '; ';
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
        Shown += 'Text=' + Read(Pg, 434) + '; ';
        Shown += 'Code=' + Read(Pg, 435) + '; ';
        Shown += 'Int=' + Read(Pg, 436) + '; ';
        Shown += 'Opt=' + Read(Pg, 437) + '; ';
        Shown += 'Enum=' + Read(Pg, 438) + '; ';
        Shown += 'Dec=' + Read(Pg, 439) + '; ';
        Shown += 'Bool=' + Read(Pg, 440) + '; ';
        Shown += 'Date=' + Read(Pg, 441) + '; ';
        Shown += 'Big=' + Read(Pg, 442) + '; ';
        Shown += 'Time=' + Read(Pg, 443) + '; ';
        Shown += 'DateTime=' + Read(Pg, 444) + '; ';
        Shown += 'Guid=' + Read(Pg, 445) + '; ';
        Shown += 'Dur=' + Read(Pg, 446) + '; ';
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
        Shown += 'Text=' + Read(Pg, 447) + '; ';
        Shown += 'Code=' + Read(Pg, 448) + '; ';
        Shown += 'Int=' + Read(Pg, 449) + '; ';
        Shown += 'Opt=' + Read(Pg, 450) + '; ';
        Shown += 'Enum=' + Read(Pg, 451) + '; ';
        Shown += 'Dec=' + Read(Pg, 452) + '; ';
        Shown += 'Bool=' + Read(Pg, 453) + '; ';
        Shown += 'Date=' + Read(Pg, 454) + '; ';
        Shown += 'Big=' + Read(Pg, 455) + '; ';
        Shown += 'Time=' + Read(Pg, 456) + '; ';
        Shown += 'DateTime=' + Read(Pg, 457) + '; ';
        Shown += 'Guid=' + Read(Pg, 458) + '; ';
        Shown += 'Dur=' + Read(Pg, 459) + '; ';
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
        Shown += 'Text=' + Read(Pg, 460) + '; ';
        Shown += 'Code=' + Read(Pg, 461) + '; ';
        Shown += 'Int=' + Read(Pg, 462) + '; ';
        Shown += 'Opt=' + Read(Pg, 463) + '; ';
        Shown += 'Enum=' + Read(Pg, 464) + '; ';
        Shown += 'Dec=' + Read(Pg, 465) + '; ';
        Shown += 'Bool=' + Read(Pg, 466) + '; ';
        Shown += 'Date=' + Read(Pg, 467) + '; ';
        Shown += 'Big=' + Read(Pg, 468) + '; ';
        Shown += 'Time=' + Read(Pg, 469) + '; ';
        Shown += 'DateTime=' + Read(Pg, 470) + '; ';
        Shown += 'Guid=' + Read(Pg, 471) + '; ';
        Shown += 'Dur=' + Read(Pg, 472) + '; ';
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
        Shown += 'Int_0=' + Read(Pg, 473) + '; ';
        Shown += 'Int_1=' + Read(Pg, 474) + '; ';
        Shown += 'Int_Number=' + Read(Pg, 475) + '; ';
        Shown += 'Int_Empty=' + Read(Pg, 476) + '; ';
        Shown += 'Opt_0=' + Read(Pg, 477) + '; ';
        Shown += 'Opt_1=' + Read(Pg, 478) + '; ';
        Shown += 'Opt_Number=' + Read(Pg, 479) + '; ';
        Shown += 'Opt_Empty=' + Read(Pg, 480) + '; ';
        Shown += 'Opt_Stored=' + Read(Pg, 481) + '; ';
        Shown += 'Enum_0=' + Read(Pg, 482) + '; ';
        Shown += 'Enum_1=' + Read(Pg, 483) + '; ';
        Shown += 'Enum_Number=' + Read(Pg, 484) + '; ';
        Shown += 'Enum_Empty=' + Read(Pg, 485) + '; ';
        Shown += 'Enum_Stored=' + Read(Pg, 486) + '; ';
        Shown += 'Dec_0=' + Read(Pg, 487) + '; ';
        Shown += 'Dec_Number=' + Read(Pg, 488) + '; ';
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
        Shown += 'Text_0=' + Read(Pg, 489) + '; ';
        Shown += 'Text_Stored=' + Read(Pg, 490) + '; ';
        Shown += 'Text_Number=' + Read(Pg, 491) + '; ';
        Shown += 'Text_Boolean=' + Read(Pg, 492) + '; ';
        Shown += 'Code_0=' + Read(Pg, 493) + '; ';
        Shown += 'Code_Stored=' + Read(Pg, 494) + '; ';
        Shown += 'Code_Number=' + Read(Pg, 495) + '; ';
        Shown += 'Code_Boolean=' + Read(Pg, 496) + '; ';
        Shown += 'Bool_0=' + Read(Pg, 497) + '; ';
        Shown += 'Bool_Stored=' + Read(Pg, 498) + '; ';
        Shown += 'Date_0=' + Read(Pg, 499) + '; ';
        Shown += 'Big_0=' + Read(Pg, 500) + '; ';
        Shown += 'Time_0=' + Read(Pg, 501) + '; ';
        Shown += 'DateTime_0=' + Read(Pg, 502) + '; ';
        Shown += 'Guid_0=' + Read(Pg, 503) + '; ';
        Shown += 'Dur_0=' + Read(Pg, 504) + '; ';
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
        Shown += 'Int_Value=' + Read(Pg, 505) + '; ';
        Shown += 'Int_AsInteger=' + Read(Pg, 410) + '; ';
        Shown += 'Int_Short=' + Read(Pg, 506) + '; ';
        Shown += 'Int_Text=' + Read(Pg, 507) + '; ';
        Shown += 'Int_Number=' + Read(Pg, 508) + '; ';
        Shown += 'Opt_Value=' + Read(Pg, 509) + '; ';
        Shown += 'Opt_AsInteger=' + Read(Pg, 411) + '; ';
        Shown += 'Opt_Short=' + Read(Pg, 510) + '; ';
        Shown += 'Opt_Text=' + Read(Pg, 511) + '; ';
        Shown += 'Opt_Number=' + Read(Pg, 512) + '; ';
        Shown += 'Enum_Value=' + Read(Pg, 513) + '; ';
        Shown += 'Enum_AsInteger=' + Read(Pg, 412) + '; ';
        Shown += 'Enum_Short=' + Read(Pg, 514) + '; ';
        Shown += 'Enum_Text=' + Read(Pg, 515) + '; ';
        Shown += 'Enum_Number=' + Read(Pg, 516) + '; ';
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

    // Value, AsInteger, AsBoolean on an empty table, source or property: Expression.
    [Test]
    procedure Expression_NoRow_Reads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual(ExpectedNoRowReads('Expression'), ExpressionReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AsDecimal, AsDate, AsTime on an empty table, source or property: Expression.
    [Test]
    procedure Expression_NoRow_MoreReads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual(ExpectedNoRowMoreReads('Expression'), ExpressionMoreReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AssertEquals on an empty table, source or property: Expression.
    [Test]
    procedure Expression_NoRow_AssertEquals()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual(ExpectedNoRowAssertEquals('Expression'), ExpressionAssertEquals(Pg), 'Each read');
        Pg.Close();
    end;

    // Value, AsInteger, AsBoolean after a filter took the row, source or property: Expression.
    [Test]
    procedure Expression_FilterWithoutMatch_Reads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual(ExpectedFilterWithoutMatchReads('Expression'), ExpressionReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AsDecimal, AsDate, AsTime after a filter took the row, source or property: Expression.
    [Test]
    procedure Expression_FilterWithoutMatch_MoreReads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual(ExpectedFilterWithoutMatchMoreReads('Expression'), ExpressionMoreReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AssertEquals after a filter took the row, source or property: Expression.
    [Test]
    procedure Expression_FilterWithoutMatch_AssertEquals()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual(ExpectedFilterWithoutMatchAssertEquals('Expression'), ExpressionAssertEquals(Pg), 'Each read');
        Pg.Close();
    end;

    // Value, AsInteger, AsBoolean on the new row of OpenNew, source or property: Expression.
    [Test]
    procedure Expression_OpenNew_Reads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenNew();
        Assert.AreEqual(ExpectedOpenNewReads('Expression'), ExpressionReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AsDecimal, AsDate, AsTime on the new row of OpenNew, source or property: Expression.
    [Test]
    procedure Expression_OpenNew_MoreReads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenNew();
        Assert.AreEqual(ExpectedOpenNewMoreReads('Expression'), ExpressionMoreReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AssertEquals on the new row of OpenNew, source or property: Expression.
    [Test]
    procedure Expression_OpenNew_AssertEquals()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenNew();
        Assert.AreEqual(ExpectedOpenNewAssertEquals('Expression'), ExpressionAssertEquals2(Pg), 'Each read');
        Pg.Close();
    end;

    // Value, AsInteger, AsBoolean on an empty table, source or property: FlowField.
    [Test]
    procedure FlowField_NoRow_Reads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual(ExpectedNoRowReads('FlowField'), FlowFieldReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AssertEquals on an empty table, source or property: FlowField.
    [Test]
    procedure FlowField_NoRow_AssertEquals()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual(ExpectedNoRowAssertEquals('FlowField'), FlowFieldAssertEquals(Pg), 'Each read');
        Pg.Close();
    end;

    // Value, AsInteger, AsBoolean after a filter took the row, source or property: FlowField.
    [Test]
    procedure FlowField_FilterWithoutMatch_Reads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual(ExpectedFilterWithoutMatchReads('FlowField'), FlowFieldReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AsDecimal, AsDate, AsTime after a filter took the row, source or property: FlowField.
    [Test]
    procedure FlowField_FilterWithoutMatch_MoreReads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual(ExpectedFilterWithoutMatchMoreReads('FlowField'), FlowFieldMoreReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AssertEquals after a filter took the row, source or property: FlowField.
    [Test]
    procedure FlowField_FilterWithoutMatch_AssertEquals()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual(ExpectedFilterWithoutMatchAssertEquals('FlowField'), FlowFieldAssertEquals(Pg), 'Each read');
        Pg.Close();
    end;

    // Value, AsInteger, AsBoolean on the new row of OpenNew, source or property: FlowField.
    [Test]
    procedure FlowField_OpenNew_Reads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenNew();
        Assert.AreEqual(ExpectedOpenNewReads('FlowField'), FlowFieldReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AsDecimal, AsDate, AsTime on the new row of OpenNew, source or property: FlowField.
    [Test]
    procedure FlowField_OpenNew_MoreReads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenNew();
        Assert.AreEqual(ExpectedOpenNewMoreReads('FlowField'), FlowFieldMoreReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AssertEquals on the new row of OpenNew, source or property: FlowField.
    [Test]
    procedure FlowField_OpenNew_AssertEquals()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenNew();
        Assert.AreEqual(ExpectedOpenNewAssertEquals('FlowField'), FlowFieldAssertEquals2(Pg), 'Each read');
        Pg.Close();
    end;

    // Value, AsInteger, AsBoolean on an empty table, source or property: HideValue.
    [Test]
    procedure HideValue_NoRow_Reads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual(ExpectedNoRowReads('HideValue'), HideValueReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AssertEquals on an empty table, source or property: HideValue.
    [Test]
    procedure HideValue_NoRow_AssertEquals()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual(ExpectedNoRowAssertEquals('HideValue'), HideValueAssertEquals(Pg), 'Each read');
        Pg.Close();
    end;

    // Value, AsInteger, AsBoolean after a filter took the row, source or property: HideValue.
    [Test]
    procedure HideValue_FilterWithoutMatch_Reads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual(ExpectedFilterWithoutMatchReads('HideValue'), HideValueReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AsDecimal, AsDate, AsTime after a filter took the row, source or property: HideValue.
    [Test]
    procedure HideValue_FilterWithoutMatch_MoreReads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual(ExpectedFilterWithoutMatchMoreReads('HideValue'), HideValueMoreReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AssertEquals after a filter took the row, source or property: HideValue.
    [Test]
    procedure HideValue_FilterWithoutMatch_AssertEquals()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual(ExpectedFilterWithoutMatchAssertEquals('HideValue'), HideValueAssertEquals(Pg), 'Each read');
        Pg.Close();
    end;

    // Value, AsInteger, AsBoolean on the new row of OpenNew, source or property: HideValue.
    [Test]
    procedure HideValue_OpenNew_Reads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenNew();
        Assert.AreEqual(ExpectedOpenNewReads2('HideValue'), HideValueReads2(Pg), 'Each read');
        Pg.Close();
    end;

    // AsDecimal, AsDate, AsTime on the new row of OpenNew, source or property: HideValue.
    [Test]
    procedure HideValue_OpenNew_MoreReads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenNew();
        Assert.AreEqual(ExpectedOpenNewMoreReads2('HideValue'), HideValueMoreReads2(Pg), 'Each read');
        Pg.Close();
    end;

    // AssertEquals on the new row of OpenNew, source or property: HideValue.
    [Test]
    procedure HideValue_OpenNew_AssertEquals()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenNew();
        Assert.AreEqual(ExpectedOpenNewAssertEquals2('HideValue'), HideValueAssertEquals2(Pg), 'Each read');
        Pg.Close();
    end;

    // Value, AsInteger, AsBoolean on an empty table, source or property: Format.
    [Test]
    procedure Format_NoRow_Reads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual(ExpectedNoRowReads2('Format'), FormatReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AssertEquals on an empty table, source or property: Format.
    [Test]
    procedure Format_NoRow_AssertEquals()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual(ExpectedNoRowAssertEquals2('Format'), FormatAssertEquals(Pg), 'Each read');
        Pg.Close();
    end;

    // Value, AsInteger, AsBoolean after a filter took the row, source or property: Format.
    [Test]
    procedure Format_FilterWithoutMatch_Reads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual(ExpectedFilterWithoutMatchReads2('Format'), FormatReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AsDecimal, AsDate, AsTime after a filter took the row, source or property: Format.
    [Test]
    procedure Format_FilterWithoutMatch_MoreReads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual(ExpectedFilterWithoutMatchMoreReads2('Format'), FormatMoreReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AssertEquals after a filter took the row, source or property: Format.
    [Test]
    procedure Format_FilterWithoutMatch_AssertEquals()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual(ExpectedFilterWithoutMatchAssertEquals2('Format'), FormatAssertEquals(Pg), 'Each read');
        Pg.Close();
    end;

    // Value, AsInteger, AsBoolean on the new row of OpenNew, source or property: Format.
    [Test]
    procedure Format_OpenNew_Reads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenNew();
        Assert.AreEqual(ExpectedOpenNewReads3('Format'), FormatReads2(Pg), 'Each read');
        Pg.Close();
    end;

    // AsDecimal, AsDate, AsTime on the new row of OpenNew, source or property: Format.
    [Test]
    procedure Format_OpenNew_MoreReads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenNew();
        Assert.AreEqual(ExpectedOpenNewMoreReads3('Format'), FormatMoreReads2(Pg), 'Each read');
        Pg.Close();
    end;

    // AssertEquals on the new row of OpenNew, source or property: Format.
    [Test]
    procedure Format_OpenNew_AssertEquals()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenNew();
        Assert.AreEqual(ExpectedOpenNewAssertEquals3('Format'), FormatAssertEquals2(Pg), 'Each read');
        Pg.Close();
    end;

    // Value, AsInteger, AsBoolean on an empty table, source or property: Format.
    [Test]
    procedure FormatMore_NoRow_Reads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual(ExpectedNoRowReads3('Format'), FormatMoreReads3(Pg), 'Each read');
        Pg.Close();
    end;

    // AssertEquals on an empty table, source or property: Format.
    [Test]
    procedure FormatMore_NoRow_AssertEquals()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual(ExpectedNoRowAssertEquals3('Format'), FormatMoreAssertEquals(Pg), 'Each read');
        Pg.Close();
    end;

    // Value, AsInteger, AsBoolean after a filter took the row, source or property: Format.
    [Test]
    procedure FormatMore_FilterWithoutMatch_Reads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual(ExpectedFilterWithoutMatchReads3('Format'), FormatMoreReads3(Pg), 'Each read');
        Pg.Close();
    end;

    // AsDecimal, AsDate, AsTime after a filter took the row, source or property: Format.
    [Test]
    procedure FormatMore_FilterWithoutMatch_MoreReads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual(ExpectedFilterWithoutMatchMoreReads3('Format'), FormatMoreMoreReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AssertEquals on the new row of OpenNew, source or property: Format.
    [Test]
    procedure FormatMore_OpenNew_AssertEquals()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenNew();
        Assert.AreEqual(ExpectedOpenNewAssertEquals4('Format'), FormatMoreAssertEquals2(Pg), 'Each read');
        Pg.Close();
    end;

    // Value, AsInteger, AsBoolean on an empty table, source or property: ExtVariable.
    [Test]
    procedure ExtVariable_NoRow_Reads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual(ExpectedNoRowReads('ExtVariable'), ExtVariableReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AsDecimal, AsDate, AsTime on an empty table, source or property: ExtVariable.
    [Test]
    procedure ExtVariable_NoRow_MoreReads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual(ExpectedNoRowMoreReads('ExtVariable'), ExtVariableMoreReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AssertEquals on an empty table, source or property: ExtVariable.
    [Test]
    procedure ExtVariable_NoRow_AssertEquals()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual(ExpectedNoRowAssertEquals('ExtVariable'), ExtVariableAssertEquals(Pg), 'Each read');
        Pg.Close();
    end;

    // Value, AsInteger, AsBoolean after a filter took the row, source or property: ExtVariable.
    [Test]
    procedure ExtVariable_FilterWithoutMatch_Reads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual(ExpectedFilterWithoutMatchReads('ExtVariable'), ExtVariableReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AsDecimal, AsDate, AsTime after a filter took the row, source or property: ExtVariable.
    [Test]
    procedure ExtVariable_FilterWithoutMatch_MoreReads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual(ExpectedFilterWithoutMatchMoreReads('ExtVariable'), ExtVariableMoreReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AssertEquals after a filter took the row, source or property: ExtVariable.
    [Test]
    procedure ExtVariable_FilterWithoutMatch_AssertEquals()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual(ExpectedFilterWithoutMatchAssertEquals('ExtVariable'), ExtVariableAssertEquals(Pg), 'Each read');
        Pg.Close();
    end;

    // Value, AsInteger, AsBoolean on the new row of OpenNew, source or property: ExtVariable.
    [Test]
    procedure ExtVariable_OpenNew_Reads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenNew();
        Assert.AreEqual(ExpectedOpenNewReads('ExtVariable'), ExtVariableReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AsDecimal, AsDate, AsTime on the new row of OpenNew, source or property: ExtVariable.
    [Test]
    procedure ExtVariable_OpenNew_MoreReads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenNew();
        Assert.AreEqual(ExpectedOpenNewMoreReads('ExtVariable'), ExtVariableMoreReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AssertEquals on the new row of OpenNew, source or property: ExtVariable.
    [Test]
    procedure ExtVariable_OpenNew_AssertEquals()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenNew();
        Assert.AreEqual(ExpectedOpenNewAssertEquals('ExtVariable'), ExtVariableAssertEquals2(Pg), 'Each read');
        Pg.Close();
    end;

    // Value, AsInteger, AsBoolean on an empty table, source or property: OpenVariable.
    [Test]
    procedure OpenVariable_NoRow_Reads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual(ExpectedNoRowReads('OpenVariable'), OpenVariableReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AsDecimal, AsDate, AsTime on an empty table, source or property: OpenVariable.
    [Test]
    procedure OpenVariable_NoRow_MoreReads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual(ExpectedNoRowMoreReads('OpenVariable'), OpenVariableMoreReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AssertEquals on an empty table, source or property: OpenVariable.
    [Test]
    procedure OpenVariable_NoRow_AssertEquals()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual(ExpectedNoRowAssertEquals('OpenVariable'), OpenVariableAssertEquals(Pg), 'Each read');
        Pg.Close();
    end;

    // Value, AsInteger, AsBoolean after a filter took the row, source or property: OpenVariable.
    [Test]
    procedure OpenVariable_FilterWithoutMatch_Reads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual(ExpectedFilterWithoutMatchReads('OpenVariable'), OpenVariableReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AsDecimal, AsDate, AsTime after a filter took the row, source or property: OpenVariable.
    [Test]
    procedure OpenVariable_FilterWithoutMatch_MoreReads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual(ExpectedFilterWithoutMatchMoreReads('OpenVariable'), OpenVariableMoreReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AssertEquals after a filter took the row, source or property: OpenVariable.
    [Test]
    procedure OpenVariable_FilterWithoutMatch_AssertEquals()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual(ExpectedFilterWithoutMatchAssertEquals('OpenVariable'), OpenVariableAssertEquals(Pg), 'Each read');
        Pg.Close();
    end;

    // Value, AsInteger, AsBoolean on the new row of OpenNew, source or property: OpenVariable.
    [Test]
    procedure OpenVariable_OpenNew_Reads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenNew();
        Assert.AreEqual(ExpectedOpenNewReads4('OpenVariable'), OpenVariableReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AsDecimal, AsDate, AsTime on the new row of OpenNew, source or property: OpenVariable.
    [Test]
    procedure OpenVariable_OpenNew_MoreReads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenNew();
        Assert.AreEqual(ExpectedOpenNewMoreReads4('OpenVariable'), OpenVariableMoreReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AssertEquals on the new row of OpenNew, source or property: OpenVariable.
    [Test]
    procedure OpenVariable_OpenNew_AssertEquals()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenNew();
        Assert.AreEqual(ExpectedOpenNewAssertEquals5('OpenVariable'), OpenVariableAssertEquals2(Pg), 'Each read');
        Pg.Close();
    end;

    // Value, AsInteger, AsBoolean on an empty table, source or property: OpenExpression.
    [Test]
    procedure OpenExpression_NoRow_Reads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual(ExpectedNoRowReads('OpenExpression'), OpenExpressionReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AsDecimal, AsDate, AsTime on an empty table, source or property: OpenExpression.
    [Test]
    procedure OpenExpression_NoRow_MoreReads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual(ExpectedNoRowMoreReads('OpenExpression'), OpenExpressionMoreReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AssertEquals on an empty table, source or property: OpenExpression.
    [Test]
    procedure OpenExpression_NoRow_AssertEquals()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenView();
        Assert.AreEqual(ExpectedNoRowAssertEquals('OpenExpression'), OpenExpressionAssertEquals(Pg), 'Each read');
        Pg.Close();
    end;

    // Value, AsInteger, AsBoolean after a filter took the row, source or property: OpenExpression.
    [Test]
    procedure OpenExpression_FilterWithoutMatch_Reads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual(ExpectedFilterWithoutMatchReads('OpenExpression'), OpenExpressionReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AsDecimal, AsDate, AsTime after a filter took the row, source or property: OpenExpression.
    [Test]
    procedure OpenExpression_FilterWithoutMatch_MoreReads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual(ExpectedFilterWithoutMatchMoreReads('OpenExpression'), OpenExpressionMoreReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AssertEquals after a filter took the row, source or property: OpenExpression.
    [Test]
    procedure OpenExpression_FilterWithoutMatch_AssertEquals()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Store(1);
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        Assert.AreEqual(ExpectedFilterWithoutMatchAssertEquals('OpenExpression'), OpenExpressionAssertEquals(Pg), 'Each read');
        Pg.Close();
    end;

    // Value, AsInteger, AsBoolean on the new row of OpenNew, source or property: OpenExpression.
    [Test]
    procedure OpenExpression_OpenNew_Reads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenNew();
        Assert.AreEqual(ExpectedOpenNewReads4('OpenExpression'), OpenExpressionReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AsDecimal, AsDate, AsTime on the new row of OpenNew, source or property: OpenExpression.
    [Test]
    procedure OpenExpression_OpenNew_MoreReads()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenNew();
        Assert.AreEqual(ExpectedOpenNewMoreReads4('OpenExpression'), OpenExpressionMoreReads(Pg), 'Each read');
        Pg.Close();
    end;

    // AssertEquals on the new row of OpenNew, source or property: OpenExpression.
    [Test]
    procedure OpenExpression_OpenNew_AssertEquals()
    var
        Pg: TestPage "TP Cue Read Card";
    begin
        Initialize();
        Pg.OpenNew();
        Assert.AreEqual(ExpectedOpenNewAssertEquals5('OpenExpression'), OpenExpressionAssertEquals2(Pg), 'Each read');
        Pg.Close();
    end;

    local procedure ExpectedNoRowReads(Source: Text): Text
    begin
        exit(StrSubstNo(
            'Text_Value=0; ' +
            'Text_AsInteger=0; ' +
            'Text_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Code_Value=0; ' +
            'Code_AsInteger=0; ' +
            'Code_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Int_Value=0; ' +
            'Int_AsInteger=0; ' +
            'Int_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Opt_Value=0; ' +
            'Opt_AsInteger=0; ' +
            'Opt_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Enum_Value=0; ' +
            'Enum_AsInteger=0; ' +
            'Enum_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Dec_Value=0; ' +
            'Dec_AsInteger=0; ' +
            'Dec_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Bool_Value=0; ' +
            'Bool_AsInteger=0; ' +
            'Bool_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Date_Value=0; ' +
            'Date_AsInteger=0; ' +
            'Date_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Big_Value=0; ' +
            'Big_AsInteger=0; ' +
            'Big_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Time_Value=0; ' +
            'Time_AsInteger=0; ' +
            'Time_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'DateTime_Value=0; ' +
            'DateTime_AsInteger=0; ' +
            'DateTime_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Guid_Value=0; ' +
            'Guid_AsInteger=0; ' +
            'Guid_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Dur_Value=0; ' +
            'Dur_AsInteger=0; ' +
            'Dur_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ',
            Source));
    end;

    local procedure ExpectedNoRowMoreReads(Source: Text): Text
    begin
        exit(StrSubstNo(
            'Text_AsDecimal=0; ' +
            'Text_AsDate=; ' +
            'Text_AsTime=; ' +
            'Code_AsDecimal=0; ' +
            'Code_AsDate=; ' +
            'Code_AsTime=; ' +
            'Int_AsDecimal=0; ' +
            'Int_AsDate=; ' +
            'Int_AsTime=; ' +
            'Opt_AsDecimal=0; ' +
            'Opt_AsDate=; ' +
            'Opt_AsTime=; ' +
            'Enum_AsDecimal=0; ' +
            'Enum_AsDate=; ' +
            'Enum_AsTime=; ' +
            'Dec_AsDecimal=0; ' +
            'Dec_AsDate=; ' +
            'Dec_AsTime=; ' +
            'Bool_AsDecimal=0; ' +
            'Bool_AsDate=; ' +
            'Bool_AsTime=; ' +
            'Date_AsDecimal=0; ' +
            'Date_AsDate=; ' +
            'Date_AsTime=; ' +
            'Big_AsDecimal=0; ' +
            'Big_AsDate=; ' +
            'Big_AsTime=; ' +
            'Time_AsDecimal=0; ' +
            'Time_AsDate=; ' +
            'Time_AsTime=; ' +
            'DateTime_AsDecimal=0; ' +
            'DateTime_AsDate=; ' +
            'DateTime_AsTime=; ' +
            'Guid_AsDecimal=0; ' +
            'Guid_AsDate=; ' +
            'Guid_AsTime=; ' +
            'Dur_AsDecimal=0; ' +
            'Dur_AsDate=; ' +
            'Dur_AsTime=; ',
            Source));
    end;

    local procedure ExpectedNoRowAssertEquals(Source: Text): Text
    begin
        exit(StrSubstNo(
            'Text_0=equal; ' +
            'Text_Empty=error TestAssertEquals: AssertEquals for Field: %1Text Expected = '''', Actual = ''0''; ' +
            'Text_Number=error TestAssertEquals: AssertEquals for Field: %1Text Expected = ''1000'', Actual = ''0''; ' +
            'Code_0=equal; ' +
            'Code_Empty=error TestAssertEquals: AssertEquals for Field: %1Code Expected = '''', Actual = ''0''; ' +
            'Int_0=equal; ' +
            'Int_Empty=error TestAssertEquals: AssertEquals for Field: %1Int Expected = '''', Actual = ''0''; ' +
            'Opt_0=equal; ' +
            'Opt_Empty=error TestAssertEquals: AssertEquals for Field: %1Opt Expected = '''', Actual = ''0''; ' +
            'Enum_0=equal; ' +
            'Enum_Empty=error TestAssertEquals: AssertEquals for Field: %1Enum Expected = '''', Actual = ''0''; ' +
            'Dec_0=equal; ' +
            'Dec_Empty=error TestAssertEquals: AssertEquals for Field: %1Dec Expected = '''', Actual = ''0''; ' +
            'Bool_0=equal; ' +
            'Bool_Empty=error TestAssertEquals: AssertEquals for Field: %1Bool Expected = '''', Actual = ''0''; ' +
            'Date_0=equal; ' +
            'Date_Empty=error TestAssertEquals: AssertEquals for Field: %1Date Expected = '''', Actual = ''0''; ' +
            'Big_0=equal; ' +
            'Big_Empty=error TestAssertEquals: AssertEquals for Field: %1Big Expected = '''', Actual = ''0''; ' +
            'Time_0=equal; ' +
            'Time_Empty=error TestAssertEquals: AssertEquals for Field: %1Time Expected = '''', Actual = ''0''; ' +
            'DateTime_0=equal; ' +
            'DateTime_Empty=error TestAssertEquals: AssertEquals for Field: %1DateTime Expected = '''', Actual = ''0''; ' +
            'Guid_0=equal; ' +
            'Guid_Empty=error TestAssertEquals: AssertEquals for Field: %1Guid Expected = '''', Actual = ''0''; ' +
            'Dur_0=equal; ' +
            'Dur_Empty=error TestAssertEquals: AssertEquals for Field: %1Dur Expected = '''', Actual = ''0''; ',
            Source));
    end;

    local procedure ExpectedFilterWithoutMatchReads(Source: Text): Text
    begin
        exit(StrSubstNo(
            'Text_Value=0; ' +
            'Text_AsInteger=0; ' +
            'Text_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Code_Value=0; ' +
            'Code_AsInteger=0; ' +
            'Code_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Int_Value=; ' +
            'Int_AsInteger=error Argument: Invalid Conversion. Source: String, Destination: NavInteger.; ' +
            'Int_AsBoolean=error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.; ' +
            'Opt_Value=; ' +
            'Opt_AsInteger=error Argument: Invalid Conversion. Source: String, Destination: NavInteger.; ' +
            'Opt_AsBoolean=error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.; ' +
            'Enum_Value=; ' +
            'Enum_AsInteger=error Argument: Invalid Conversion. Source: String, Destination: NavInteger.; ' +
            'Enum_AsBoolean=error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.; ' +
            'Dec_Value=; ' +
            'Dec_AsInteger=error Argument: Invalid Conversion. Source: String, Destination: NavInteger.; ' +
            'Dec_AsBoolean=error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.; ' +
            'Bool_Value=0; ' +
            'Bool_AsInteger=0; ' +
            'Bool_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Date_Value=0; ' +
            'Date_AsInteger=0; ' +
            'Date_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Big_Value=0; ' +
            'Big_AsInteger=0; ' +
            'Big_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Time_Value=0; ' +
            'Time_AsInteger=0; ' +
            'Time_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'DateTime_Value=0; ' +
            'DateTime_AsInteger=0; ' +
            'DateTime_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Guid_Value=0; ' +
            'Guid_AsInteger=0; ' +
            'Guid_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Dur_Value=0; ' +
            'Dur_AsInteger=0; ' +
            'Dur_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ',
            Source));
    end;

    local procedure ExpectedFilterWithoutMatchMoreReads(Source: Text): Text
    begin
        exit(StrSubstNo(
            'Text_AsDecimal=0; ' +
            'Text_AsDate=; ' +
            'Text_AsTime=; ' +
            'Code_AsDecimal=0; ' +
            'Code_AsDate=; ' +
            'Code_AsTime=; ' +
            'Int_AsDecimal=error AL:Format: The input string '''' was not in a correct format.; ' +
            'Int_AsDate=error Argument: Invalid Conversion. Source: String, Destination: NavDate.; ' +
            'Int_AsTime=error AL:Format: The input string '''' was not in a correct format.; ' +
            'Opt_AsDecimal=error AL:Format: The input string '''' was not in a correct format.; ' +
            'Opt_AsDate=error Argument: Invalid Conversion. Source: String, Destination: NavDate.; ' +
            'Opt_AsTime=error AL:Format: The input string '''' was not in a correct format.; ' +
            'Enum_AsDecimal=error AL:Format: The input string '''' was not in a correct format.; ' +
            'Enum_AsDate=error Argument: Invalid Conversion. Source: String, Destination: NavDate.; ' +
            'Enum_AsTime=error AL:Format: The input string '''' was not in a correct format.; ' +
            'Dec_AsDecimal=error AL:Format: The input string '''' was not in a correct format.; ' +
            'Dec_AsDate=error Argument: Invalid Conversion. Source: String, Destination: NavDate.; ' +
            'Dec_AsTime=error AL:Format: The input string '''' was not in a correct format.; ' +
            'Bool_AsDecimal=0; ' +
            'Bool_AsDate=; ' +
            'Bool_AsTime=; ' +
            'Date_AsDecimal=0; ' +
            'Date_AsDate=; ' +
            'Date_AsTime=; ' +
            'Big_AsDecimal=0; ' +
            'Big_AsDate=; ' +
            'Big_AsTime=; ' +
            'Time_AsDecimal=0; ' +
            'Time_AsDate=; ' +
            'Time_AsTime=; ' +
            'DateTime_AsDecimal=0; ' +
            'DateTime_AsDate=; ' +
            'DateTime_AsTime=; ' +
            'Guid_AsDecimal=0; ' +
            'Guid_AsDate=; ' +
            'Guid_AsTime=; ' +
            'Dur_AsDecimal=0; ' +
            'Dur_AsDate=; ' +
            'Dur_AsTime=; ',
            Source));
    end;

    local procedure ExpectedFilterWithoutMatchAssertEquals(Source: Text): Text
    begin
        exit(StrSubstNo(
            'Text_0=equal; ' +
            'Text_Empty=error TestAssertEquals: AssertEquals for Field: %1Text Expected = '''', Actual = ''0''; ' +
            'Text_Number=error TestAssertEquals: AssertEquals for Field: %1Text Expected = ''1000'', Actual = ''0''; ' +
            'Code_0=equal; ' +
            'Code_Empty=error TestAssertEquals: AssertEquals for Field: %1Code Expected = '''', Actual = ''0''; ' +
            'Int_0=error TestAssertEquals: AssertEquals for Field: %1Int Expected = ''0'', Actual = ''''; ' +
            'Int_Empty=equal; ' +
            'Opt_0=error TestAssertEquals: AssertEquals for Field: %1Opt Expected = ''0'', Actual = ''''; ' +
            'Opt_Empty=equal; ' +
            'Enum_0=error TestAssertEquals: AssertEquals for Field: %1Enum Expected = ''0'', Actual = ''''; ' +
            'Enum_Empty=equal; ' +
            'Dec_0=error TestAssertEquals: AssertEquals for Field: %1Dec Expected = ''0'', Actual = ''''; ' +
            'Dec_Empty=equal; ' +
            'Bool_0=equal; ' +
            'Bool_Empty=error TestAssertEquals: AssertEquals for Field: %1Bool Expected = '''', Actual = ''0''; ' +
            'Date_0=equal; ' +
            'Date_Empty=error TestAssertEquals: AssertEquals for Field: %1Date Expected = '''', Actual = ''0''; ' +
            'Big_0=equal; ' +
            'Big_Empty=error TestAssertEquals: AssertEquals for Field: %1Big Expected = '''', Actual = ''0''; ' +
            'Time_0=equal; ' +
            'Time_Empty=error TestAssertEquals: AssertEquals for Field: %1Time Expected = '''', Actual = ''0''; ' +
            'DateTime_0=equal; ' +
            'DateTime_Empty=error TestAssertEquals: AssertEquals for Field: %1DateTime Expected = '''', Actual = ''0''; ' +
            'Guid_0=equal; ' +
            'Guid_Empty=error TestAssertEquals: AssertEquals for Field: %1Guid Expected = '''', Actual = ''0''; ' +
            'Dur_0=equal; ' +
            'Dur_Empty=error TestAssertEquals: AssertEquals for Field: %1Dur Expected = '''', Actual = ''0''; ',
            Source));
    end;

    local procedure ExpectedOpenNewReads(Source: Text): Text
    begin
        exit(StrSubstNo(
            'Text_Value=0; ' +
            'Text_AsInteger=0; ' +
            'Text_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Code_Value=0; ' +
            'Code_AsInteger=0; ' +
            'Code_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Int_Value=0; ' +
            'Int_AsInteger=0; ' +
            'Int_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Opt_Value=0; ' +
            'Opt_AsInteger=0; ' +
            'Opt_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Enum_Value=0; ' +
            'Enum_AsInteger=0; ' +
            'Enum_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Dec_Value=0.00; ' +
            'Dec_AsInteger=0; ' +
            'Dec_AsBoolean=error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.; ' +
            'Bool_Value=0; ' +
            'Bool_AsInteger=0; ' +
            'Bool_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Date_Value=0; ' +
            'Date_AsInteger=0; ' +
            'Date_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Big_Value=0; ' +
            'Big_AsInteger=0; ' +
            'Big_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Time_Value=0; ' +
            'Time_AsInteger=0; ' +
            'Time_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'DateTime_Value=0; ' +
            'DateTime_AsInteger=0; ' +
            'DateTime_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Guid_Value=0; ' +
            'Guid_AsInteger=0; ' +
            'Guid_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Dur_Value=0; ' +
            'Dur_AsInteger=0; ' +
            'Dur_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ',
            Source));
    end;

    local procedure ExpectedOpenNewMoreReads(Source: Text): Text
    begin
        exit(StrSubstNo(
            'Text_AsDecimal=0; ' +
            'Text_AsDate=; ' +
            'Text_AsTime=; ' +
            'Code_AsDecimal=0; ' +
            'Code_AsDate=; ' +
            'Code_AsTime=; ' +
            'Int_AsDecimal=0; ' +
            'Int_AsDate=; ' +
            'Int_AsTime=; ' +
            'Opt_AsDecimal=0; ' +
            'Opt_AsDate=; ' +
            'Opt_AsTime=; ' +
            'Enum_AsDecimal=0; ' +
            'Enum_AsDate=; ' +
            'Enum_AsTime=; ' +
            'Dec_AsDecimal=0; ' +
            'Dec_AsDate=error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.; ' +
            'Dec_AsTime=; ' +
            'Bool_AsDecimal=0; ' +
            'Bool_AsDate=; ' +
            'Bool_AsTime=; ' +
            'Date_AsDecimal=0; ' +
            'Date_AsDate=; ' +
            'Date_AsTime=; ' +
            'Big_AsDecimal=0; ' +
            'Big_AsDate=; ' +
            'Big_AsTime=; ' +
            'Time_AsDecimal=0; ' +
            'Time_AsDate=; ' +
            'Time_AsTime=; ' +
            'DateTime_AsDecimal=0; ' +
            'DateTime_AsDate=; ' +
            'DateTime_AsTime=; ' +
            'Guid_AsDecimal=0; ' +
            'Guid_AsDate=; ' +
            'Guid_AsTime=; ' +
            'Dur_AsDecimal=0; ' +
            'Dur_AsDate=; ' +
            'Dur_AsTime=; ',
            Source));
    end;

    local procedure ExpectedOpenNewAssertEquals(Source: Text): Text
    begin
        exit(StrSubstNo(
            'Text_0=equal; ' +
            'Text_Empty=error TestAssertEquals: AssertEquals for Field: %1Text Expected = '''', Actual = ''0''; ' +
            'Text_Number=error TestAssertEquals: AssertEquals for Field: %1Text Expected = ''1000'', Actual = ''0''; ' +
            'Code_0=equal; ' +
            'Code_Empty=error TestAssertEquals: AssertEquals for Field: %1Code Expected = '''', Actual = ''0''; ' +
            'Int_0=equal; ' +
            'Int_Empty=error TestAssertEquals: AssertEquals for Field: %1Int Expected = '''', Actual = ''0''; ' +
            'Int_Number=error TestAssertEquals: AssertEquals for Field: %1Int Expected = ''1000'', Actual = ''0''; ' +
            'Opt_0=equal; ' +
            'Opt_Empty=error TestAssertEquals: AssertEquals for Field: %1Opt Expected = '''', Actual = ''0''; ' +
            'Opt_Number=error TestAssertEquals: AssertEquals for Field: %1Opt Expected = ''1000'', Actual = ''0''; ' +
            'Enum_0=equal; ' +
            'Enum_Empty=error TestAssertEquals: AssertEquals for Field: %1Enum Expected = '''', Actual = ''0''; ' +
            'Dec_0=error TestAssertEquals: AssertEquals for Field: %1Dec Expected = ''0'', Actual = ''0.00''; ' +
            'Dec_Empty=error TestAssertEquals: AssertEquals for Field: %1Dec Expected = '''', Actual = ''0.00''; ' +
            'Bool_0=equal; ' +
            'Bool_Empty=error TestAssertEquals: AssertEquals for Field: %1Bool Expected = '''', Actual = ''0''; ' +
            'Date_0=equal; ' +
            'Date_Empty=error TestAssertEquals: AssertEquals for Field: %1Date Expected = '''', Actual = ''0''; ' +
            'Big_0=equal; ' +
            'Big_Empty=error TestAssertEquals: AssertEquals for Field: %1Big Expected = '''', Actual = ''0''; ' +
            'Time_0=equal; ' +
            'Time_Empty=error TestAssertEquals: AssertEquals for Field: %1Time Expected = '''', Actual = ''0''; ' +
            'DateTime_0=equal; ' +
            'DateTime_Empty=error TestAssertEquals: AssertEquals for Field: %1DateTime Expected = '''', Actual = ''0''; ' +
            'Guid_0=equal; ' +
            'Guid_Empty=error TestAssertEquals: AssertEquals for Field: %1Guid Expected = '''', Actual = ''0''; ' +
            'Dur_0=equal; ' +
            'Dur_Empty=error TestAssertEquals: AssertEquals for Field: %1Dur Expected = '''', Actual = ''0''; ',
            Source));
    end;

    local procedure ExpectedOpenNewReads2(Source: Text): Text
    begin
        exit(StrSubstNo(
            'Text_Value=0; ' +
            'Text_AsInteger=0; ' +
            'Text_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Code_Value=0; ' +
            'Code_AsInteger=0; ' +
            'Code_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Int_Value=0; ' +
            'Int_AsInteger=0; ' +
            'Int_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Opt_Value=0; ' +
            'Opt_AsInteger=0; ' +
            'Opt_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Enum_Value=0; ' +
            'Enum_AsInteger=0; ' +
            'Enum_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Bool_Value=0; ' +
            'Bool_AsInteger=0; ' +
            'Bool_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Date_Value=0; ' +
            'Date_AsInteger=0; ' +
            'Date_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Big_Value=0; ' +
            'Big_AsInteger=0; ' +
            'Big_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Time_Value=0; ' +
            'Time_AsInteger=0; ' +
            'Time_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'DateTime_Value=0; ' +
            'DateTime_AsInteger=0; ' +
            'DateTime_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Guid_Value=0; ' +
            'Guid_AsInteger=0; ' +
            'Guid_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Dur_Value=0; ' +
            'Dur_AsInteger=0; ' +
            'Dur_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ',
            Source));
    end;

    local procedure ExpectedOpenNewMoreReads2(Source: Text): Text
    begin
        exit(StrSubstNo(
            'Text_AsDecimal=0; ' +
            'Text_AsDate=; ' +
            'Text_AsTime=; ' +
            'Code_AsDecimal=0; ' +
            'Code_AsDate=; ' +
            'Code_AsTime=; ' +
            'Int_AsDecimal=0; ' +
            'Int_AsDate=; ' +
            'Int_AsTime=; ' +
            'Opt_AsDecimal=0; ' +
            'Opt_AsDate=; ' +
            'Opt_AsTime=; ' +
            'Enum_AsDecimal=0; ' +
            'Enum_AsDate=; ' +
            'Enum_AsTime=; ' +
            'Bool_AsDecimal=0; ' +
            'Bool_AsDate=; ' +
            'Bool_AsTime=; ' +
            'Date_AsDecimal=0; ' +
            'Date_AsDate=; ' +
            'Date_AsTime=; ' +
            'Big_AsDecimal=0; ' +
            'Big_AsDate=; ' +
            'Big_AsTime=; ' +
            'Time_AsDecimal=0; ' +
            'Time_AsDate=; ' +
            'Time_AsTime=; ' +
            'DateTime_AsDecimal=0; ' +
            'DateTime_AsDate=; ' +
            'DateTime_AsTime=; ' +
            'Guid_AsDecimal=0; ' +
            'Guid_AsDate=; ' +
            'Guid_AsTime=; ' +
            'Dur_AsDecimal=0; ' +
            'Dur_AsDate=; ' +
            'Dur_AsTime=; ',
            Source));
    end;

    local procedure ExpectedOpenNewAssertEquals2(Source: Text): Text
    begin
        exit(StrSubstNo(
            'Text_0=equal; ' +
            'Text_Empty=error TestAssertEquals: AssertEquals for Field: %1Text Expected = '''', Actual = ''0''; ' +
            'Text_Number=error TestAssertEquals: AssertEquals for Field: %1Text Expected = ''1000'', Actual = ''0''; ' +
            'Code_0=equal; ' +
            'Code_Empty=error TestAssertEquals: AssertEquals for Field: %1Code Expected = '''', Actual = ''0''; ' +
            'Int_0=equal; ' +
            'Int_Empty=error TestAssertEquals: AssertEquals for Field: %1Int Expected = '''', Actual = ''0''; ' +
            'Int_Number=error TestAssertEquals: AssertEquals for Field: %1Int Expected = ''1000'', Actual = ''0''; ' +
            'Opt_0=equal; ' +
            'Opt_Empty=error TestAssertEquals: AssertEquals for Field: %1Opt Expected = '''', Actual = ''0''; ' +
            'Opt_Number=error TestAssertEquals: AssertEquals for Field: %1Opt Expected = ''1000'', Actual = ''0''; ' +
            'Enum_0=equal; ' +
            'Enum_Empty=error TestAssertEquals: AssertEquals for Field: %1Enum Expected = '''', Actual = ''0''; ' +
            'Bool_0=equal; ' +
            'Bool_Empty=error TestAssertEquals: AssertEquals for Field: %1Bool Expected = '''', Actual = ''0''; ' +
            'Date_0=equal; ' +
            'Date_Empty=error TestAssertEquals: AssertEquals for Field: %1Date Expected = '''', Actual = ''0''; ' +
            'Big_0=equal; ' +
            'Big_Empty=error TestAssertEquals: AssertEquals for Field: %1Big Expected = '''', Actual = ''0''; ' +
            'Time_0=equal; ' +
            'Time_Empty=error TestAssertEquals: AssertEquals for Field: %1Time Expected = '''', Actual = ''0''; ' +
            'DateTime_0=equal; ' +
            'DateTime_Empty=error TestAssertEquals: AssertEquals for Field: %1DateTime Expected = '''', Actual = ''0''; ' +
            'Guid_0=equal; ' +
            'Guid_Empty=error TestAssertEquals: AssertEquals for Field: %1Guid Expected = '''', Actual = ''0''; ' +
            'Dur_0=equal; ' +
            'Dur_Empty=error TestAssertEquals: AssertEquals for Field: %1Dur Expected = '''', Actual = ''0''; ',
            Source));
    end;

    local procedure ExpectedNoRowReads2(Source: Text): Text
    begin
        exit(StrSubstNo(
            'Int_Value=0; ' +
            'Int_AsInteger=0; ' +
            'Int_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Opt_Value=0; ' +
            'Opt_AsInteger=0; ' +
            'Opt_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Dec_Value=0; ' +
            'Dec_AsInteger=0; ' +
            'Dec_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Big_Value=0; ' +
            'Big_AsInteger=0; ' +
            'Big_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ',
            Source));
    end;

    local procedure ExpectedNoRowAssertEquals2(Source: Text): Text
    begin
        exit(StrSubstNo(
            'Int_0=equal; ' +
            'Int_Empty=error TestAssertEquals: AssertEquals for Field: %1Int Expected = '''', Actual = ''0''; ' +
            'Opt_0=equal; ' +
            'Opt_Empty=error TestAssertEquals: AssertEquals for Field: %1Opt Expected = '''', Actual = ''0''; ' +
            'Dec_0=equal; ' +
            'Dec_Empty=error TestAssertEquals: AssertEquals for Field: %1Dec Expected = '''', Actual = ''0''; ' +
            'Big_0=equal; ' +
            'Big_Empty=error TestAssertEquals: AssertEquals for Field: %1Big Expected = '''', Actual = ''0''; ',
            Source));
    end;

    local procedure ExpectedFilterWithoutMatchReads2(Source: Text): Text
    begin
        exit(StrSubstNo(
            'Int_Value=; ' +
            'Int_AsInteger=error Argument: Invalid Conversion. Source: String, Destination: NavInteger.; ' +
            'Int_AsBoolean=error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.; ' +
            'Opt_Value=; ' +
            'Opt_AsInteger=error Argument: Invalid Conversion. Source: String, Destination: NavInteger.; ' +
            'Opt_AsBoolean=error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.; ' +
            'Dec_Value=; ' +
            'Dec_AsInteger=error Argument: Invalid Conversion. Source: String, Destination: NavInteger.; ' +
            'Dec_AsBoolean=error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.; ' +
            'Big_Value=0; ' +
            'Big_AsInteger=0; ' +
            'Big_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ',
            Source));
    end;

    local procedure ExpectedFilterWithoutMatchMoreReads2(Source: Text): Text
    begin
        exit(StrSubstNo(
            'Int_AsDecimal=error AL:Format: The input string '''' was not in a correct format.; ' +
            'Int_AsDate=error Argument: Invalid Conversion. Source: String, Destination: NavDate.; ' +
            'Int_AsTime=error AL:Format: The input string '''' was not in a correct format.; ' +
            'Opt_AsDecimal=error AL:Format: The input string '''' was not in a correct format.; ' +
            'Opt_AsDate=error Argument: Invalid Conversion. Source: String, Destination: NavDate.; ' +
            'Opt_AsTime=error AL:Format: The input string '''' was not in a correct format.; ' +
            'Dec_AsDecimal=error AL:Format: The input string '''' was not in a correct format.; ' +
            'Dec_AsDate=error Argument: Invalid Conversion. Source: String, Destination: NavDate.; ' +
            'Dec_AsTime=error AL:Format: The input string '''' was not in a correct format.; ' +
            'Big_AsDecimal=0; ' +
            'Big_AsDate=; ' +
            'Big_AsTime=; ',
            Source));
    end;

    local procedure ExpectedFilterWithoutMatchAssertEquals2(Source: Text): Text
    begin
        exit(StrSubstNo(
            'Int_0=error TestAssertEquals: AssertEquals for Field: %1Int Expected = ''0'', Actual = ''''; ' +
            'Int_Empty=equal; ' +
            'Opt_0=error TestAssertEquals: AssertEquals for Field: %1Opt Expected = ''0'', Actual = ''''; ' +
            'Opt_Empty=equal; ' +
            'Dec_0=error TestAssertEquals: AssertEquals for Field: %1Dec Expected = ''0'', Actual = ''''; ' +
            'Dec_Empty=equal; ' +
            'Big_0=equal; ' +
            'Big_Empty=error TestAssertEquals: AssertEquals for Field: %1Big Expected = '''', Actual = ''0''; ',
            Source));
    end;

    local procedure ExpectedOpenNewReads3(Source: Text): Text
    begin
        exit(StrSubstNo(
            'Int_Value=0; ' +
            'Int_AsInteger=0; ' +
            'Int_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Opt_Value=0; ' +
            'Opt_AsInteger=0; ' +
            'Opt_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Big_Value=0; ' +
            'Big_AsInteger=0; ' +
            'Big_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ',
            Source));
    end;

    local procedure ExpectedOpenNewMoreReads3(Source: Text): Text
    begin
        exit(StrSubstNo(
            'Int_AsDecimal=0; ' +
            'Int_AsDate=; ' +
            'Int_AsTime=; ' +
            'Opt_AsDecimal=0; ' +
            'Opt_AsDate=; ' +
            'Opt_AsTime=; ' +
            'Big_AsDecimal=0; ' +
            'Big_AsDate=; ' +
            'Big_AsTime=; ',
            Source));
    end;

    local procedure ExpectedOpenNewAssertEquals3(Source: Text): Text
    begin
        exit(StrSubstNo(
            'Int_0=equal; ' +
            'Int_Empty=error TestAssertEquals: AssertEquals for Field: %1Int Expected = '''', Actual = ''0''; ' +
            'Int_Number=error TestAssertEquals: AssertEquals for Field: %1Int Expected = ''1000'', Actual = ''0''; ' +
            'Opt_0=equal; ' +
            'Opt_Empty=error TestAssertEquals: AssertEquals for Field: %1Opt Expected = '''', Actual = ''0''; ' +
            'Opt_Number=error TestAssertEquals: AssertEquals for Field: %1Opt Expected = ''1000'', Actual = ''0''; ' +
            'Big_0=equal; ' +
            'Big_Empty=error TestAssertEquals: AssertEquals for Field: %1Big Expected = '''', Actual = ''0''; ',
            Source));
    end;

    local procedure ExpectedNoRowReads3(Source: Text): Text
    begin
        exit(StrSubstNo(
            'IntAuto_Value=0; ' +
            'IntAuto_AsInteger=0; ' +
            'IntAuto_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'IntFld_Value=0; ' +
            'IntFld_AsInteger=0; ' +
            'IntFld_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'DecPlaces_Value=0; ' +
            'DecPlaces_AsInteger=0; ' +
            'DecPlaces_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ',
            Source));
    end;

    local procedure ExpectedNoRowAssertEquals3(Source: Text): Text
    begin
        exit(StrSubstNo(
            'IntAuto_0=equal; ' +
            'IntAuto_Empty=error TestAssertEquals: AssertEquals for Field: %1IntAuto Expected = '''', Actual = ''0''; ' +
            'IntFld_0=equal; ' +
            'IntFld_Empty=error TestAssertEquals: AssertEquals for Field: %1IntFld Expected = '''', Actual = ''0''; ' +
            'DecPlaces_0=equal; ' +
            'DecPlaces_Empty=error TestAssertEquals: AssertEquals for Field: %1DecPlaces Expected = '''', Actual = ''0''; ',
            Source));
    end;

    local procedure ExpectedFilterWithoutMatchReads3(Source: Text): Text
    begin
        exit(StrSubstNo(
            'IntAuto_Value=; ' +
            'IntAuto_AsInteger=error Argument: Invalid Conversion. Source: String, Destination: NavInteger.; ' +
            'IntAuto_AsBoolean=error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.; ' +
            'IntFld_Value=; ' +
            'IntFld_AsInteger=error Argument: Invalid Conversion. Source: String, Destination: NavInteger.; ' +
            'IntFld_AsBoolean=error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.; ' +
            'DecPlaces_Value=; ' +
            'DecPlaces_AsInteger=error Argument: Invalid Conversion. Source: String, Destination: NavInteger.; ' +
            'DecPlaces_AsBoolean=error Argument: Invalid Conversion. Source: String, Destination: NavBoolean.; ',
            Source));
    end;

    local procedure ExpectedFilterWithoutMatchMoreReads3(Source: Text): Text
    begin
        exit(StrSubstNo(
            'IntAuto_AsDecimal=error AL:Format: The input string '''' was not in a correct format.; ' +
            'IntAuto_AsDate=error Argument: Invalid Conversion. Source: String, Destination: NavDate.; ' +
            'IntAuto_AsTime=error AL:Format: The input string '''' was not in a correct format.; ' +
            'IntFld_AsDecimal=error AL:Format: The input string '''' was not in a correct format.; ' +
            'IntFld_AsDate=error Argument: Invalid Conversion. Source: String, Destination: NavDate.; ' +
            'IntFld_AsTime=error AL:Format: The input string '''' was not in a correct format.; ' +
            'DecPlaces_AsDecimal=error AL:Format: The input string '''' was not in a correct format.; ' +
            'DecPlaces_AsDate=error Argument: Invalid Conversion. Source: String, Destination: NavDate.; ' +
            'DecPlaces_AsTime=error AL:Format: The input string '''' was not in a correct format.; ',
            Source));
    end;

    local procedure ExpectedOpenNewAssertEquals4(Source: Text): Text
    begin
        exit(StrSubstNo(
            'IntAuto_0=equal; ' +
            'IntAuto_Empty=error TestAssertEquals: AssertEquals for Field: %1IntAuto Expected = '''', Actual = ''0''; ' +
            'IntAuto_Number=error TestAssertEquals: AssertEquals for Field: %1IntAuto Expected = ''1000'', Actual = ''0''; ' +
            'IntFld_0=equal; ' +
            'IntFld_Empty=error TestAssertEquals: AssertEquals for Field: %1IntFld Expected = '''', Actual = ''0''; ' +
            'IntFld_Number=error TestAssertEquals: AssertEquals for Field: %1IntFld Expected = ''1000'', Actual = ''0''; ',
            Source));
    end;

    local procedure ExpectedOpenNewReads4(Source: Text): Text
    begin
        exit(StrSubstNo(
            'Text_Value=0; ' +
            'Text_AsInteger=0; ' +
            'Text_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Code_Value=0; ' +
            'Code_AsInteger=0; ' +
            'Code_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Int_Value=999+; ' +
            'Int_AsInteger=1000; ' +
            'Int_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Opt_Value=1; ' +
            'Opt_AsInteger=1; ' +
            'Opt_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Enum_Value=1; ' +
            'Enum_AsInteger=1; ' +
            'Enum_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Dec_Value=1.50; ' +
            'Dec_AsInteger=2; ' +
            'Dec_AsBoolean=error Argument: Invalid Conversion. Source: Decimal, Destination: NavBoolean.; ' +
            'Bool_Value=0; ' +
            'Bool_AsInteger=0; ' +
            'Bool_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Date_Value=0; ' +
            'Date_AsInteger=0; ' +
            'Date_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Big_Value=0; ' +
            'Big_AsInteger=0; ' +
            'Big_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Time_Value=0; ' +
            'Time_AsInteger=0; ' +
            'Time_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'DateTime_Value=0; ' +
            'DateTime_AsInteger=0; ' +
            'DateTime_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Guid_Value=0; ' +
            'Guid_AsInteger=0; ' +
            'Guid_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ' +
            'Dur_Value=0; ' +
            'Dur_AsInteger=0; ' +
            'Dur_AsBoolean=error Argument: Invalid Conversion. Source: Int32, Destination: NavBoolean.; ',
            Source));
    end;

    local procedure ExpectedOpenNewMoreReads4(Source: Text): Text
    begin
        exit(StrSubstNo(
            'Text_AsDecimal=0; ' +
            'Text_AsDate=; ' +
            'Text_AsTime=; ' +
            'Code_AsDecimal=0; ' +
            'Code_AsDate=; ' +
            'Code_AsTime=; ' +
            'Int_AsDecimal=1000; ' +
            'Int_AsDate=0001-05-14; ' +
            'Int_AsTime=00:00:00.999; ' +
            'Opt_AsDecimal=1; ' +
            'Opt_AsDate=0001-01-02; ' +
            'Opt_AsTime=00:00:00; ' +
            'Enum_AsDecimal=1; ' +
            'Enum_AsDate=0001-01-02; ' +
            'Enum_AsTime=00:00:00; ' +
            'Dec_AsDecimal=1.5; ' +
            'Dec_AsDate=error Argument: Invalid Conversion. Source: Decimal, Destination: NavDate.; ' +
            'Dec_AsTime=00:00:00.001; ' +
            'Bool_AsDecimal=0; ' +
            'Bool_AsDate=; ' +
            'Bool_AsTime=; ' +
            'Date_AsDecimal=0; ' +
            'Date_AsDate=; ' +
            'Date_AsTime=; ' +
            'Big_AsDecimal=0; ' +
            'Big_AsDate=; ' +
            'Big_AsTime=; ' +
            'Time_AsDecimal=0; ' +
            'Time_AsDate=; ' +
            'Time_AsTime=; ' +
            'DateTime_AsDecimal=0; ' +
            'DateTime_AsDate=; ' +
            'DateTime_AsTime=; ' +
            'Guid_AsDecimal=0; ' +
            'Guid_AsDate=; ' +
            'Guid_AsTime=; ' +
            'Dur_AsDecimal=0; ' +
            'Dur_AsDate=; ' +
            'Dur_AsTime=; ',
            Source));
    end;

    local procedure ExpectedOpenNewAssertEquals5(Source: Text): Text
    begin
        exit(StrSubstNo(
            'Text_0=equal; ' +
            'Text_Empty=error TestAssertEquals: AssertEquals for Field: %1Text Expected = '''', Actual = ''0''; ' +
            'Text_Number=error TestAssertEquals: AssertEquals for Field: %1Text Expected = ''1000'', Actual = ''0''; ' +
            'Code_0=equal; ' +
            'Code_Empty=error TestAssertEquals: AssertEquals for Field: %1Code Expected = '''', Actual = ''0''; ' +
            'Int_0=error TestAssertEquals: AssertEquals for Field: %1Int Expected = ''0'', Actual = ''999+''; ' +
            'Int_Empty=error TestAssertEquals: AssertEquals for Field: %1Int Expected = '''', Actual = ''999+''; ' +
            'Int_Number=error TestAssertEquals: AssertEquals for Field: %1Int Expected = ''1000'', Actual = ''999+''; ' +
            'Opt_0=error TestAssertEquals: AssertEquals for Field: %1Opt Expected = ''0'', Actual = ''1''; ' +
            'Opt_Empty=error TestAssertEquals: AssertEquals for Field: %1Opt Expected = '''', Actual = ''1''; ' +
            'Opt_Number=error TestAssertEquals: AssertEquals for Field: %1Opt Expected = ''1000'', Actual = ''1''; ' +
            'Enum_0=error TestAssertEquals: AssertEquals for Field: %1Enum Expected = ''0'', Actual = ''1''; ' +
            'Enum_Empty=error TestAssertEquals: AssertEquals for Field: %1Enum Expected = '''', Actual = ''1''; ' +
            'Dec_0=error TestAssertEquals: AssertEquals for Field: %1Dec Expected = ''0'', Actual = ''1.50''; ' +
            'Dec_Empty=error TestAssertEquals: AssertEquals for Field: %1Dec Expected = '''', Actual = ''1.50''; ' +
            'Bool_0=equal; ' +
            'Bool_Empty=error TestAssertEquals: AssertEquals for Field: %1Bool Expected = '''', Actual = ''0''; ' +
            'Date_0=equal; ' +
            'Date_Empty=error TestAssertEquals: AssertEquals for Field: %1Date Expected = '''', Actual = ''0''; ' +
            'Big_0=equal; ' +
            'Big_Empty=error TestAssertEquals: AssertEquals for Field: %1Big Expected = '''', Actual = ''0''; ' +
            'Time_0=equal; ' +
            'Time_Empty=error TestAssertEquals: AssertEquals for Field: %1Time Expected = '''', Actual = ''0''; ' +
            'DateTime_0=equal; ' +
            'DateTime_Empty=error TestAssertEquals: AssertEquals for Field: %1DateTime Expected = '''', Actual = ''0''; ' +
            'Guid_0=equal; ' +
            'Guid_Empty=error TestAssertEquals: AssertEquals for Field: %1Guid Expected = '''', Actual = ''0''; ' +
            'Dur_0=equal; ' +
            'Dur_Empty=error TestAssertEquals: AssertEquals for Field: %1Dur Expected = '''', Actual = ''0''; ',
            Source));
    end;

    local procedure ExpressionReads(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Text_Value=' + Read(Pg, 517) + '; ';
        Shown += 'Text_AsInteger=' + Read(Pg, 1) + '; ';
        Shown += 'Text_AsBoolean=' + Read(Pg, 29) + '; ';
        Shown += 'Code_Value=' + Read(Pg, 518) + '; ';
        Shown += 'Code_AsInteger=' + Read(Pg, 2) + '; ';
        Shown += 'Code_AsBoolean=' + Read(Pg, 30) + '; ';
        Shown += 'Int_Value=' + Read(Pg, 107) + '; ';
        Shown += 'Int_AsInteger=' + Read(Pg, 3) + '; ';
        Shown += 'Int_AsBoolean=' + Read(Pg, 31) + '; ';
        Shown += 'Opt_Value=' + Read(Pg, 111) + '; ';
        Shown += 'Opt_AsInteger=' + Read(Pg, 4) + '; ';
        Shown += 'Opt_AsBoolean=' + Read(Pg, 32) + '; ';
        Shown += 'Enum_Value=' + Read(Pg, 115) + '; ';
        Shown += 'Enum_AsInteger=' + Read(Pg, 5) + '; ';
        Shown += 'Enum_AsBoolean=' + Read(Pg, 33) + '; ';
        Shown += 'Dec_Value=' + Read(Pg, 519) + '; ';
        Shown += 'Dec_AsInteger=' + Read(Pg, 6) + '; ';
        Shown += 'Dec_AsBoolean=' + Read(Pg, 34) + '; ';
        Shown += 'Bool_Value=' + Read(Pg, 520) + '; ';
        Shown += 'Bool_AsInteger=' + Read(Pg, 7) + '; ';
        Shown += 'Bool_AsBoolean=' + Read(Pg, 35) + '; ';
        Shown += 'Date_Value=' + Read(Pg, 521) + '; ';
        Shown += 'Date_AsInteger=' + Read(Pg, 8) + '; ';
        Shown += 'Date_AsBoolean=' + Read(Pg, 36) + '; ';
        Shown += 'Big_Value=' + Read(Pg, 522) + '; ';
        Shown += 'Big_AsInteger=' + Read(Pg, 9) + '; ';
        Shown += 'Big_AsBoolean=' + Read(Pg, 37) + '; ';
        Shown += 'Time_Value=' + Read(Pg, 523) + '; ';
        Shown += 'Time_AsInteger=' + Read(Pg, 10) + '; ';
        Shown += 'Time_AsBoolean=' + Read(Pg, 38) + '; ';
        Shown += 'DateTime_Value=' + Read(Pg, 524) + '; ';
        Shown += 'DateTime_AsInteger=' + Read(Pg, 11) + '; ';
        Shown += 'DateTime_AsBoolean=' + Read(Pg, 39) + '; ';
        Shown += 'Guid_Value=' + Read(Pg, 525) + '; ';
        Shown += 'Guid_AsInteger=' + Read(Pg, 12) + '; ';
        Shown += 'Guid_AsBoolean=' + Read(Pg, 40) + '; ';
        Shown += 'Dur_Value=' + Read(Pg, 526) + '; ';
        Shown += 'Dur_AsInteger=' + Read(Pg, 13) + '; ';
        Shown += 'Dur_AsBoolean=' + Read(Pg, 41) + '; ';
    end;

    local procedure ExpressionMoreReads(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Text_AsDecimal=' + Read(Pg, 15) + '; ';
        Shown += 'Text_AsDate=' + Read(Pg, 43) + '; ';
        Shown += 'Text_AsTime=' + Read(Pg, 57) + '; ';
        Shown += 'Code_AsDecimal=' + Read(Pg, 16) + '; ';
        Shown += 'Code_AsDate=' + Read(Pg, 44) + '; ';
        Shown += 'Code_AsTime=' + Read(Pg, 58) + '; ';
        Shown += 'Int_AsDecimal=' + Read(Pg, 17) + '; ';
        Shown += 'Int_AsDate=' + Read(Pg, 45) + '; ';
        Shown += 'Int_AsTime=' + Read(Pg, 59) + '; ';
        Shown += 'Opt_AsDecimal=' + Read(Pg, 18) + '; ';
        Shown += 'Opt_AsDate=' + Read(Pg, 46) + '; ';
        Shown += 'Opt_AsTime=' + Read(Pg, 60) + '; ';
        Shown += 'Enum_AsDecimal=' + Read(Pg, 19) + '; ';
        Shown += 'Enum_AsDate=' + Read(Pg, 47) + '; ';
        Shown += 'Enum_AsTime=' + Read(Pg, 61) + '; ';
        Shown += 'Dec_AsDecimal=' + Read(Pg, 20) + '; ';
        Shown += 'Dec_AsDate=' + Read(Pg, 48) + '; ';
        Shown += 'Dec_AsTime=' + Read(Pg, 62) + '; ';
        Shown += 'Bool_AsDecimal=' + Read(Pg, 21) + '; ';
        Shown += 'Bool_AsDate=' + Read(Pg, 49) + '; ';
        Shown += 'Bool_AsTime=' + Read(Pg, 63) + '; ';
        Shown += 'Date_AsDecimal=' + Read(Pg, 22) + '; ';
        Shown += 'Date_AsDate=' + Read(Pg, 50) + '; ';
        Shown += 'Date_AsTime=' + Read(Pg, 64) + '; ';
        Shown += 'Big_AsDecimal=' + Read(Pg, 23) + '; ';
        Shown += 'Big_AsDate=' + Read(Pg, 51) + '; ';
        Shown += 'Big_AsTime=' + Read(Pg, 65) + '; ';
        Shown += 'Time_AsDecimal=' + Read(Pg, 24) + '; ';
        Shown += 'Time_AsDate=' + Read(Pg, 52) + '; ';
        Shown += 'Time_AsTime=' + Read(Pg, 66) + '; ';
        Shown += 'DateTime_AsDecimal=' + Read(Pg, 25) + '; ';
        Shown += 'DateTime_AsDate=' + Read(Pg, 53) + '; ';
        Shown += 'DateTime_AsTime=' + Read(Pg, 67) + '; ';
        Shown += 'Guid_AsDecimal=' + Read(Pg, 26) + '; ';
        Shown += 'Guid_AsDate=' + Read(Pg, 54) + '; ';
        Shown += 'Guid_AsTime=' + Read(Pg, 68) + '; ';
        Shown += 'Dur_AsDecimal=' + Read(Pg, 27) + '; ';
        Shown += 'Dur_AsDate=' + Read(Pg, 55) + '; ';
        Shown += 'Dur_AsTime=' + Read(Pg, 69) + '; ';
    end;

    local procedure ExpressionAssertEquals(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Text_0=' + Read(Pg, 91) + '; ';
        Shown += 'Text_Empty=' + Read(Pg, 527) + '; ';
        Shown += 'Text_Number=' + Read(Pg, 528) + '; ';
        Shown += 'Code_0=' + Read(Pg, 95) + '; ';
        Shown += 'Code_Empty=' + Read(Pg, 529) + '; ';
        Shown += 'Int_0=' + Read(Pg, 71) + '; ';
        Shown += 'Int_Empty=' + Read(Pg, 74) + '; ';
        Shown += 'Opt_0=' + Read(Pg, 75) + '; ';
        Shown += 'Opt_Empty=' + Read(Pg, 78) + '; ';
        Shown += 'Enum_0=' + Read(Pg, 80) + '; ';
        Shown += 'Enum_Empty=' + Read(Pg, 83) + '; ';
        Shown += 'Dec_0=' + Read(Pg, 85) + '; ';
        Shown += 'Dec_Empty=' + Read(Pg, 530) + '; ';
        Shown += 'Bool_0=' + Read(Pg, 99) + '; ';
        Shown += 'Bool_Empty=' + Read(Pg, 531) + '; ';
        Shown += 'Date_0=' + Read(Pg, 101) + '; ';
        Shown += 'Date_Empty=' + Read(Pg, 532) + '; ';
        Shown += 'Big_0=' + Read(Pg, 102) + '; ';
        Shown += 'Big_Empty=' + Read(Pg, 533) + '; ';
        Shown += 'Time_0=' + Read(Pg, 103) + '; ';
        Shown += 'Time_Empty=' + Read(Pg, 534) + '; ';
        Shown += 'DateTime_0=' + Read(Pg, 104) + '; ';
        Shown += 'DateTime_Empty=' + Read(Pg, 535) + '; ';
        Shown += 'Guid_0=' + Read(Pg, 105) + '; ';
        Shown += 'Guid_Empty=' + Read(Pg, 536) + '; ';
        Shown += 'Dur_0=' + Read(Pg, 106) + '; ';
        Shown += 'Dur_Empty=' + Read(Pg, 537) + '; ';
    end;

    local procedure ExpressionAssertEquals2(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Text_0=' + Read(Pg, 91) + '; ';
        Shown += 'Text_Empty=' + Read(Pg, 527) + '; ';
        Shown += 'Text_Number=' + Read(Pg, 528) + '; ';
        Shown += 'Code_0=' + Read(Pg, 95) + '; ';
        Shown += 'Code_Empty=' + Read(Pg, 529) + '; ';
        Shown += 'Int_0=' + Read(Pg, 71) + '; ';
        Shown += 'Int_Empty=' + Read(Pg, 74) + '; ';
        Shown += 'Int_Number=' + Read(Pg, 110) + '; ';
        Shown += 'Opt_0=' + Read(Pg, 75) + '; ';
        Shown += 'Opt_Empty=' + Read(Pg, 78) + '; ';
        Shown += 'Opt_Number=' + Read(Pg, 114) + '; ';
        Shown += 'Enum_0=' + Read(Pg, 80) + '; ';
        Shown += 'Enum_Empty=' + Read(Pg, 83) + '; ';
        Shown += 'Dec_0=' + Read(Pg, 85) + '; ';
        Shown += 'Dec_Empty=' + Read(Pg, 530) + '; ';
        Shown += 'Bool_0=' + Read(Pg, 99) + '; ';
        Shown += 'Bool_Empty=' + Read(Pg, 531) + '; ';
        Shown += 'Date_0=' + Read(Pg, 101) + '; ';
        Shown += 'Date_Empty=' + Read(Pg, 532) + '; ';
        Shown += 'Big_0=' + Read(Pg, 102) + '; ';
        Shown += 'Big_Empty=' + Read(Pg, 533) + '; ';
        Shown += 'Time_0=' + Read(Pg, 103) + '; ';
        Shown += 'Time_Empty=' + Read(Pg, 534) + '; ';
        Shown += 'DateTime_0=' + Read(Pg, 104) + '; ';
        Shown += 'DateTime_Empty=' + Read(Pg, 535) + '; ';
        Shown += 'Guid_0=' + Read(Pg, 105) + '; ';
        Shown += 'Guid_Empty=' + Read(Pg, 536) + '; ';
        Shown += 'Dur_0=' + Read(Pg, 106) + '; ';
        Shown += 'Dur_Empty=' + Read(Pg, 537) + '; ';
    end;

    local procedure FlowFieldReads(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Text_Value=' + Read(Pg, 538) + '; ';
        Shown += 'Text_AsInteger=' + Read(Pg, 123) + '; ';
        Shown += 'Text_AsBoolean=' + Read(Pg, 149) + '; ';
        Shown += 'Code_Value=' + Read(Pg, 539) + '; ';
        Shown += 'Code_AsInteger=' + Read(Pg, 124) + '; ';
        Shown += 'Code_AsBoolean=' + Read(Pg, 150) + '; ';
        Shown += 'Int_Value=' + Read(Pg, 220) + '; ';
        Shown += 'Int_AsInteger=' + Read(Pg, 125) + '; ';
        Shown += 'Int_AsBoolean=' + Read(Pg, 151) + '; ';
        Shown += 'Opt_Value=' + Read(Pg, 224) + '; ';
        Shown += 'Opt_AsInteger=' + Read(Pg, 126) + '; ';
        Shown += 'Opt_AsBoolean=' + Read(Pg, 152) + '; ';
        Shown += 'Enum_Value=' + Read(Pg, 228) + '; ';
        Shown += 'Enum_AsInteger=' + Read(Pg, 127) + '; ';
        Shown += 'Enum_AsBoolean=' + Read(Pg, 153) + '; ';
        Shown += 'Dec_Value=' + Read(Pg, 540) + '; ';
        Shown += 'Dec_AsInteger=' + Read(Pg, 128) + '; ';
        Shown += 'Dec_AsBoolean=' + Read(Pg, 154) + '; ';
        Shown += 'Bool_Value=' + Read(Pg, 541) + '; ';
        Shown += 'Bool_AsInteger=' + Read(Pg, 129) + '; ';
        Shown += 'Bool_AsBoolean=' + Read(Pg, 155) + '; ';
        Shown += 'Date_Value=' + Read(Pg, 542) + '; ';
        Shown += 'Date_AsInteger=' + Read(Pg, 130) + '; ';
        Shown += 'Date_AsBoolean=' + Read(Pg, 156) + '; ';
        Shown += 'Big_Value=' + Read(Pg, 543) + '; ';
        Shown += 'Big_AsInteger=' + Read(Pg, 131) + '; ';
        Shown += 'Big_AsBoolean=' + Read(Pg, 157) + '; ';
        Shown += 'Time_Value=' + Read(Pg, 544) + '; ';
        Shown += 'Time_AsInteger=' + Read(Pg, 132) + '; ';
        Shown += 'Time_AsBoolean=' + Read(Pg, 158) + '; ';
        Shown += 'DateTime_Value=' + Read(Pg, 545) + '; ';
        Shown += 'DateTime_AsInteger=' + Read(Pg, 133) + '; ';
        Shown += 'DateTime_AsBoolean=' + Read(Pg, 159) + '; ';
        Shown += 'Guid_Value=' + Read(Pg, 546) + '; ';
        Shown += 'Guid_AsInteger=' + Read(Pg, 134) + '; ';
        Shown += 'Guid_AsBoolean=' + Read(Pg, 160) + '; ';
        Shown += 'Dur_Value=' + Read(Pg, 547) + '; ';
        Shown += 'Dur_AsInteger=' + Read(Pg, 135) + '; ';
        Shown += 'Dur_AsBoolean=' + Read(Pg, 161) + '; ';
    end;

    local procedure FlowFieldAssertEquals(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Text_0=' + Read(Pg, 204) + '; ';
        Shown += 'Text_Empty=' + Read(Pg, 548) + '; ';
        Shown += 'Text_Number=' + Read(Pg, 549) + '; ';
        Shown += 'Code_0=' + Read(Pg, 208) + '; ';
        Shown += 'Code_Empty=' + Read(Pg, 550) + '; ';
        Shown += 'Int_0=' + Read(Pg, 188) + '; ';
        Shown += 'Int_Empty=' + Read(Pg, 191) + '; ';
        Shown += 'Opt_0=' + Read(Pg, 192) + '; ';
        Shown += 'Opt_Empty=' + Read(Pg, 195) + '; ';
        Shown += 'Enum_0=' + Read(Pg, 197) + '; ';
        Shown += 'Enum_Empty=' + Read(Pg, 200) + '; ';
        Shown += 'Dec_0=' + Read(Pg, 202) + '; ';
        Shown += 'Dec_Empty=' + Read(Pg, 551) + '; ';
        Shown += 'Bool_0=' + Read(Pg, 212) + '; ';
        Shown += 'Bool_Empty=' + Read(Pg, 552) + '; ';
        Shown += 'Date_0=' + Read(Pg, 214) + '; ';
        Shown += 'Date_Empty=' + Read(Pg, 553) + '; ';
        Shown += 'Big_0=' + Read(Pg, 215) + '; ';
        Shown += 'Big_Empty=' + Read(Pg, 554) + '; ';
        Shown += 'Time_0=' + Read(Pg, 216) + '; ';
        Shown += 'Time_Empty=' + Read(Pg, 555) + '; ';
        Shown += 'DateTime_0=' + Read(Pg, 217) + '; ';
        Shown += 'DateTime_Empty=' + Read(Pg, 556) + '; ';
        Shown += 'Guid_0=' + Read(Pg, 218) + '; ';
        Shown += 'Guid_Empty=' + Read(Pg, 557) + '; ';
        Shown += 'Dur_0=' + Read(Pg, 219) + '; ';
        Shown += 'Dur_Empty=' + Read(Pg, 558) + '; ';
    end;

    local procedure FlowFieldMoreReads(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Text_AsDecimal=' + Read(Pg, 136) + '; ';
        Shown += 'Text_AsDate=' + Read(Pg, 162) + '; ';
        Shown += 'Text_AsTime=' + Read(Pg, 175) + '; ';
        Shown += 'Code_AsDecimal=' + Read(Pg, 137) + '; ';
        Shown += 'Code_AsDate=' + Read(Pg, 163) + '; ';
        Shown += 'Code_AsTime=' + Read(Pg, 176) + '; ';
        Shown += 'Int_AsDecimal=' + Read(Pg, 138) + '; ';
        Shown += 'Int_AsDate=' + Read(Pg, 164) + '; ';
        Shown += 'Int_AsTime=' + Read(Pg, 177) + '; ';
        Shown += 'Opt_AsDecimal=' + Read(Pg, 139) + '; ';
        Shown += 'Opt_AsDate=' + Read(Pg, 165) + '; ';
        Shown += 'Opt_AsTime=' + Read(Pg, 178) + '; ';
        Shown += 'Enum_AsDecimal=' + Read(Pg, 140) + '; ';
        Shown += 'Enum_AsDate=' + Read(Pg, 166) + '; ';
        Shown += 'Enum_AsTime=' + Read(Pg, 179) + '; ';
        Shown += 'Dec_AsDecimal=' + Read(Pg, 141) + '; ';
        Shown += 'Dec_AsDate=' + Read(Pg, 167) + '; ';
        Shown += 'Dec_AsTime=' + Read(Pg, 180) + '; ';
        Shown += 'Bool_AsDecimal=' + Read(Pg, 142) + '; ';
        Shown += 'Bool_AsDate=' + Read(Pg, 168) + '; ';
        Shown += 'Bool_AsTime=' + Read(Pg, 181) + '; ';
        Shown += 'Date_AsDecimal=' + Read(Pg, 143) + '; ';
        Shown += 'Date_AsDate=' + Read(Pg, 169) + '; ';
        Shown += 'Date_AsTime=' + Read(Pg, 182) + '; ';
        Shown += 'Big_AsDecimal=' + Read(Pg, 144) + '; ';
        Shown += 'Big_AsDate=' + Read(Pg, 170) + '; ';
        Shown += 'Big_AsTime=' + Read(Pg, 183) + '; ';
        Shown += 'Time_AsDecimal=' + Read(Pg, 145) + '; ';
        Shown += 'Time_AsDate=' + Read(Pg, 171) + '; ';
        Shown += 'Time_AsTime=' + Read(Pg, 184) + '; ';
        Shown += 'DateTime_AsDecimal=' + Read(Pg, 146) + '; ';
        Shown += 'DateTime_AsDate=' + Read(Pg, 172) + '; ';
        Shown += 'DateTime_AsTime=' + Read(Pg, 185) + '; ';
        Shown += 'Guid_AsDecimal=' + Read(Pg, 147) + '; ';
        Shown += 'Guid_AsDate=' + Read(Pg, 173) + '; ';
        Shown += 'Guid_AsTime=' + Read(Pg, 186) + '; ';
        Shown += 'Dur_AsDecimal=' + Read(Pg, 148) + '; ';
        Shown += 'Dur_AsDate=' + Read(Pg, 174) + '; ';
        Shown += 'Dur_AsTime=' + Read(Pg, 187) + '; ';
    end;

    local procedure FlowFieldAssertEquals2(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Text_0=' + Read(Pg, 204) + '; ';
        Shown += 'Text_Empty=' + Read(Pg, 548) + '; ';
        Shown += 'Text_Number=' + Read(Pg, 549) + '; ';
        Shown += 'Code_0=' + Read(Pg, 208) + '; ';
        Shown += 'Code_Empty=' + Read(Pg, 550) + '; ';
        Shown += 'Int_0=' + Read(Pg, 188) + '; ';
        Shown += 'Int_Empty=' + Read(Pg, 191) + '; ';
        Shown += 'Int_Number=' + Read(Pg, 223) + '; ';
        Shown += 'Opt_0=' + Read(Pg, 192) + '; ';
        Shown += 'Opt_Empty=' + Read(Pg, 195) + '; ';
        Shown += 'Opt_Number=' + Read(Pg, 227) + '; ';
        Shown += 'Enum_0=' + Read(Pg, 197) + '; ';
        Shown += 'Enum_Empty=' + Read(Pg, 200) + '; ';
        Shown += 'Dec_0=' + Read(Pg, 202) + '; ';
        Shown += 'Dec_Empty=' + Read(Pg, 551) + '; ';
        Shown += 'Bool_0=' + Read(Pg, 212) + '; ';
        Shown += 'Bool_Empty=' + Read(Pg, 552) + '; ';
        Shown += 'Date_0=' + Read(Pg, 214) + '; ';
        Shown += 'Date_Empty=' + Read(Pg, 553) + '; ';
        Shown += 'Big_0=' + Read(Pg, 215) + '; ';
        Shown += 'Big_Empty=' + Read(Pg, 554) + '; ';
        Shown += 'Time_0=' + Read(Pg, 216) + '; ';
        Shown += 'Time_Empty=' + Read(Pg, 555) + '; ';
        Shown += 'DateTime_0=' + Read(Pg, 217) + '; ';
        Shown += 'DateTime_Empty=' + Read(Pg, 556) + '; ';
        Shown += 'Guid_0=' + Read(Pg, 218) + '; ';
        Shown += 'Guid_Empty=' + Read(Pg, 557) + '; ';
        Shown += 'Dur_0=' + Read(Pg, 219) + '; ';
        Shown += 'Dur_Empty=' + Read(Pg, 558) + '; ';
    end;

    local procedure HideValueReads(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Text_Value=' + Read(Pg, 559) + '; ';
        Shown += 'Text_AsInteger=' + Read(Pg, 232) + '; ';
        Shown += 'Text_AsBoolean=' + Read(Pg, 258) + '; ';
        Shown += 'Code_Value=' + Read(Pg, 560) + '; ';
        Shown += 'Code_AsInteger=' + Read(Pg, 233) + '; ';
        Shown += 'Code_AsBoolean=' + Read(Pg, 259) + '; ';
        Shown += 'Int_Value=' + Read(Pg, 327) + '; ';
        Shown += 'Int_AsInteger=' + Read(Pg, 234) + '; ';
        Shown += 'Int_AsBoolean=' + Read(Pg, 260) + '; ';
        Shown += 'Opt_Value=' + Read(Pg, 331) + '; ';
        Shown += 'Opt_AsInteger=' + Read(Pg, 235) + '; ';
        Shown += 'Opt_AsBoolean=' + Read(Pg, 261) + '; ';
        Shown += 'Enum_Value=' + Read(Pg, 335) + '; ';
        Shown += 'Enum_AsInteger=' + Read(Pg, 236) + '; ';
        Shown += 'Enum_AsBoolean=' + Read(Pg, 262) + '; ';
        Shown += 'Dec_Value=' + Read(Pg, 561) + '; ';
        Shown += 'Dec_AsInteger=' + Read(Pg, 237) + '; ';
        Shown += 'Dec_AsBoolean=' + Read(Pg, 263) + '; ';
        Shown += 'Bool_Value=' + Read(Pg, 562) + '; ';
        Shown += 'Bool_AsInteger=' + Read(Pg, 238) + '; ';
        Shown += 'Bool_AsBoolean=' + Read(Pg, 264) + '; ';
        Shown += 'Date_Value=' + Read(Pg, 563) + '; ';
        Shown += 'Date_AsInteger=' + Read(Pg, 239) + '; ';
        Shown += 'Date_AsBoolean=' + Read(Pg, 265) + '; ';
        Shown += 'Big_Value=' + Read(Pg, 564) + '; ';
        Shown += 'Big_AsInteger=' + Read(Pg, 240) + '; ';
        Shown += 'Big_AsBoolean=' + Read(Pg, 266) + '; ';
        Shown += 'Time_Value=' + Read(Pg, 565) + '; ';
        Shown += 'Time_AsInteger=' + Read(Pg, 241) + '; ';
        Shown += 'Time_AsBoolean=' + Read(Pg, 267) + '; ';
        Shown += 'DateTime_Value=' + Read(Pg, 566) + '; ';
        Shown += 'DateTime_AsInteger=' + Read(Pg, 242) + '; ';
        Shown += 'DateTime_AsBoolean=' + Read(Pg, 268) + '; ';
        Shown += 'Guid_Value=' + Read(Pg, 567) + '; ';
        Shown += 'Guid_AsInteger=' + Read(Pg, 243) + '; ';
        Shown += 'Guid_AsBoolean=' + Read(Pg, 269) + '; ';
        Shown += 'Dur_Value=' + Read(Pg, 568) + '; ';
        Shown += 'Dur_AsInteger=' + Read(Pg, 244) + '; ';
        Shown += 'Dur_AsBoolean=' + Read(Pg, 270) + '; ';
    end;

    local procedure HideValueAssertEquals(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Text_0=' + Read(Pg, 311) + '; ';
        Shown += 'Text_Empty=' + Read(Pg, 569) + '; ';
        Shown += 'Text_Number=' + Read(Pg, 570) + '; ';
        Shown += 'Code_0=' + Read(Pg, 315) + '; ';
        Shown += 'Code_Empty=' + Read(Pg, 571) + '; ';
        Shown += 'Int_0=' + Read(Pg, 297) + '; ';
        Shown += 'Int_Empty=' + Read(Pg, 300) + '; ';
        Shown += 'Opt_0=' + Read(Pg, 301) + '; ';
        Shown += 'Opt_Empty=' + Read(Pg, 304) + '; ';
        Shown += 'Enum_0=' + Read(Pg, 306) + '; ';
        Shown += 'Enum_Empty=' + Read(Pg, 309) + '; ';
        Shown += 'Dec_0=' + Read(Pg, 572) + '; ';
        Shown += 'Dec_Empty=' + Read(Pg, 573) + '; ';
        Shown += 'Bool_0=' + Read(Pg, 319) + '; ';
        Shown += 'Bool_Empty=' + Read(Pg, 574) + '; ';
        Shown += 'Date_0=' + Read(Pg, 321) + '; ';
        Shown += 'Date_Empty=' + Read(Pg, 575) + '; ';
        Shown += 'Big_0=' + Read(Pg, 322) + '; ';
        Shown += 'Big_Empty=' + Read(Pg, 576) + '; ';
        Shown += 'Time_0=' + Read(Pg, 323) + '; ';
        Shown += 'Time_Empty=' + Read(Pg, 577) + '; ';
        Shown += 'DateTime_0=' + Read(Pg, 324) + '; ';
        Shown += 'DateTime_Empty=' + Read(Pg, 578) + '; ';
        Shown += 'Guid_0=' + Read(Pg, 325) + '; ';
        Shown += 'Guid_Empty=' + Read(Pg, 579) + '; ';
        Shown += 'Dur_0=' + Read(Pg, 326) + '; ';
        Shown += 'Dur_Empty=' + Read(Pg, 580) + '; ';
    end;

    local procedure HideValueMoreReads(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Text_AsDecimal=' + Read(Pg, 245) + '; ';
        Shown += 'Text_AsDate=' + Read(Pg, 271) + '; ';
        Shown += 'Text_AsTime=' + Read(Pg, 284) + '; ';
        Shown += 'Code_AsDecimal=' + Read(Pg, 246) + '; ';
        Shown += 'Code_AsDate=' + Read(Pg, 272) + '; ';
        Shown += 'Code_AsTime=' + Read(Pg, 285) + '; ';
        Shown += 'Int_AsDecimal=' + Read(Pg, 247) + '; ';
        Shown += 'Int_AsDate=' + Read(Pg, 273) + '; ';
        Shown += 'Int_AsTime=' + Read(Pg, 286) + '; ';
        Shown += 'Opt_AsDecimal=' + Read(Pg, 248) + '; ';
        Shown += 'Opt_AsDate=' + Read(Pg, 274) + '; ';
        Shown += 'Opt_AsTime=' + Read(Pg, 287) + '; ';
        Shown += 'Enum_AsDecimal=' + Read(Pg, 249) + '; ';
        Shown += 'Enum_AsDate=' + Read(Pg, 275) + '; ';
        Shown += 'Enum_AsTime=' + Read(Pg, 288) + '; ';
        Shown += 'Dec_AsDecimal=' + Read(Pg, 250) + '; ';
        Shown += 'Dec_AsDate=' + Read(Pg, 276) + '; ';
        Shown += 'Dec_AsTime=' + Read(Pg, 289) + '; ';
        Shown += 'Bool_AsDecimal=' + Read(Pg, 251) + '; ';
        Shown += 'Bool_AsDate=' + Read(Pg, 277) + '; ';
        Shown += 'Bool_AsTime=' + Read(Pg, 290) + '; ';
        Shown += 'Date_AsDecimal=' + Read(Pg, 252) + '; ';
        Shown += 'Date_AsDate=' + Read(Pg, 278) + '; ';
        Shown += 'Date_AsTime=' + Read(Pg, 291) + '; ';
        Shown += 'Big_AsDecimal=' + Read(Pg, 253) + '; ';
        Shown += 'Big_AsDate=' + Read(Pg, 279) + '; ';
        Shown += 'Big_AsTime=' + Read(Pg, 292) + '; ';
        Shown += 'Time_AsDecimal=' + Read(Pg, 254) + '; ';
        Shown += 'Time_AsDate=' + Read(Pg, 280) + '; ';
        Shown += 'Time_AsTime=' + Read(Pg, 293) + '; ';
        Shown += 'DateTime_AsDecimal=' + Read(Pg, 255) + '; ';
        Shown += 'DateTime_AsDate=' + Read(Pg, 281) + '; ';
        Shown += 'DateTime_AsTime=' + Read(Pg, 294) + '; ';
        Shown += 'Guid_AsDecimal=' + Read(Pg, 256) + '; ';
        Shown += 'Guid_AsDate=' + Read(Pg, 282) + '; ';
        Shown += 'Guid_AsTime=' + Read(Pg, 295) + '; ';
        Shown += 'Dur_AsDecimal=' + Read(Pg, 257) + '; ';
        Shown += 'Dur_AsDate=' + Read(Pg, 283) + '; ';
        Shown += 'Dur_AsTime=' + Read(Pg, 296) + '; ';
    end;

    local procedure HideValueReads2(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Text_Value=' + Read(Pg, 559) + '; ';
        Shown += 'Text_AsInteger=' + Read(Pg, 232) + '; ';
        Shown += 'Text_AsBoolean=' + Read(Pg, 258) + '; ';
        Shown += 'Code_Value=' + Read(Pg, 560) + '; ';
        Shown += 'Code_AsInteger=' + Read(Pg, 233) + '; ';
        Shown += 'Code_AsBoolean=' + Read(Pg, 259) + '; ';
        Shown += 'Int_Value=' + Read(Pg, 327) + '; ';
        Shown += 'Int_AsInteger=' + Read(Pg, 234) + '; ';
        Shown += 'Int_AsBoolean=' + Read(Pg, 260) + '; ';
        Shown += 'Opt_Value=' + Read(Pg, 331) + '; ';
        Shown += 'Opt_AsInteger=' + Read(Pg, 235) + '; ';
        Shown += 'Opt_AsBoolean=' + Read(Pg, 261) + '; ';
        Shown += 'Enum_Value=' + Read(Pg, 335) + '; ';
        Shown += 'Enum_AsInteger=' + Read(Pg, 236) + '; ';
        Shown += 'Enum_AsBoolean=' + Read(Pg, 262) + '; ';
        Shown += 'Bool_Value=' + Read(Pg, 562) + '; ';
        Shown += 'Bool_AsInteger=' + Read(Pg, 238) + '; ';
        Shown += 'Bool_AsBoolean=' + Read(Pg, 264) + '; ';
        Shown += 'Date_Value=' + Read(Pg, 563) + '; ';
        Shown += 'Date_AsInteger=' + Read(Pg, 239) + '; ';
        Shown += 'Date_AsBoolean=' + Read(Pg, 265) + '; ';
        Shown += 'Big_Value=' + Read(Pg, 564) + '; ';
        Shown += 'Big_AsInteger=' + Read(Pg, 240) + '; ';
        Shown += 'Big_AsBoolean=' + Read(Pg, 266) + '; ';
        Shown += 'Time_Value=' + Read(Pg, 565) + '; ';
        Shown += 'Time_AsInteger=' + Read(Pg, 241) + '; ';
        Shown += 'Time_AsBoolean=' + Read(Pg, 267) + '; ';
        Shown += 'DateTime_Value=' + Read(Pg, 566) + '; ';
        Shown += 'DateTime_AsInteger=' + Read(Pg, 242) + '; ';
        Shown += 'DateTime_AsBoolean=' + Read(Pg, 268) + '; ';
        Shown += 'Guid_Value=' + Read(Pg, 567) + '; ';
        Shown += 'Guid_AsInteger=' + Read(Pg, 243) + '; ';
        Shown += 'Guid_AsBoolean=' + Read(Pg, 269) + '; ';
        Shown += 'Dur_Value=' + Read(Pg, 568) + '; ';
        Shown += 'Dur_AsInteger=' + Read(Pg, 244) + '; ';
        Shown += 'Dur_AsBoolean=' + Read(Pg, 270) + '; ';
    end;

    local procedure HideValueMoreReads2(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Text_AsDecimal=' + Read(Pg, 245) + '; ';
        Shown += 'Text_AsDate=' + Read(Pg, 271) + '; ';
        Shown += 'Text_AsTime=' + Read(Pg, 284) + '; ';
        Shown += 'Code_AsDecimal=' + Read(Pg, 246) + '; ';
        Shown += 'Code_AsDate=' + Read(Pg, 272) + '; ';
        Shown += 'Code_AsTime=' + Read(Pg, 285) + '; ';
        Shown += 'Int_AsDecimal=' + Read(Pg, 247) + '; ';
        Shown += 'Int_AsDate=' + Read(Pg, 273) + '; ';
        Shown += 'Int_AsTime=' + Read(Pg, 286) + '; ';
        Shown += 'Opt_AsDecimal=' + Read(Pg, 248) + '; ';
        Shown += 'Opt_AsDate=' + Read(Pg, 274) + '; ';
        Shown += 'Opt_AsTime=' + Read(Pg, 287) + '; ';
        Shown += 'Enum_AsDecimal=' + Read(Pg, 249) + '; ';
        Shown += 'Enum_AsDate=' + Read(Pg, 275) + '; ';
        Shown += 'Enum_AsTime=' + Read(Pg, 288) + '; ';
        Shown += 'Bool_AsDecimal=' + Read(Pg, 251) + '; ';
        Shown += 'Bool_AsDate=' + Read(Pg, 277) + '; ';
        Shown += 'Bool_AsTime=' + Read(Pg, 290) + '; ';
        Shown += 'Date_AsDecimal=' + Read(Pg, 252) + '; ';
        Shown += 'Date_AsDate=' + Read(Pg, 278) + '; ';
        Shown += 'Date_AsTime=' + Read(Pg, 291) + '; ';
        Shown += 'Big_AsDecimal=' + Read(Pg, 253) + '; ';
        Shown += 'Big_AsDate=' + Read(Pg, 279) + '; ';
        Shown += 'Big_AsTime=' + Read(Pg, 292) + '; ';
        Shown += 'Time_AsDecimal=' + Read(Pg, 254) + '; ';
        Shown += 'Time_AsDate=' + Read(Pg, 280) + '; ';
        Shown += 'Time_AsTime=' + Read(Pg, 293) + '; ';
        Shown += 'DateTime_AsDecimal=' + Read(Pg, 255) + '; ';
        Shown += 'DateTime_AsDate=' + Read(Pg, 281) + '; ';
        Shown += 'DateTime_AsTime=' + Read(Pg, 294) + '; ';
        Shown += 'Guid_AsDecimal=' + Read(Pg, 256) + '; ';
        Shown += 'Guid_AsDate=' + Read(Pg, 282) + '; ';
        Shown += 'Guid_AsTime=' + Read(Pg, 295) + '; ';
        Shown += 'Dur_AsDecimal=' + Read(Pg, 257) + '; ';
        Shown += 'Dur_AsDate=' + Read(Pg, 283) + '; ';
        Shown += 'Dur_AsTime=' + Read(Pg, 296) + '; ';
    end;

    local procedure HideValueAssertEquals2(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Text_0=' + Read(Pg, 311) + '; ';
        Shown += 'Text_Empty=' + Read(Pg, 569) + '; ';
        Shown += 'Text_Number=' + Read(Pg, 570) + '; ';
        Shown += 'Code_0=' + Read(Pg, 315) + '; ';
        Shown += 'Code_Empty=' + Read(Pg, 571) + '; ';
        Shown += 'Int_0=' + Read(Pg, 297) + '; ';
        Shown += 'Int_Empty=' + Read(Pg, 300) + '; ';
        Shown += 'Int_Number=' + Read(Pg, 330) + '; ';
        Shown += 'Opt_0=' + Read(Pg, 301) + '; ';
        Shown += 'Opt_Empty=' + Read(Pg, 304) + '; ';
        Shown += 'Opt_Number=' + Read(Pg, 334) + '; ';
        Shown += 'Enum_0=' + Read(Pg, 306) + '; ';
        Shown += 'Enum_Empty=' + Read(Pg, 309) + '; ';
        Shown += 'Bool_0=' + Read(Pg, 319) + '; ';
        Shown += 'Bool_Empty=' + Read(Pg, 574) + '; ';
        Shown += 'Date_0=' + Read(Pg, 321) + '; ';
        Shown += 'Date_Empty=' + Read(Pg, 575) + '; ';
        Shown += 'Big_0=' + Read(Pg, 322) + '; ';
        Shown += 'Big_Empty=' + Read(Pg, 576) + '; ';
        Shown += 'Time_0=' + Read(Pg, 323) + '; ';
        Shown += 'Time_Empty=' + Read(Pg, 577) + '; ';
        Shown += 'DateTime_0=' + Read(Pg, 324) + '; ';
        Shown += 'DateTime_Empty=' + Read(Pg, 578) + '; ';
        Shown += 'Guid_0=' + Read(Pg, 325) + '; ';
        Shown += 'Guid_Empty=' + Read(Pg, 579) + '; ';
        Shown += 'Dur_0=' + Read(Pg, 326) + '; ';
        Shown += 'Dur_Empty=' + Read(Pg, 580) + '; ';
    end;

    local procedure FormatReads(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Int_Value=' + Read(Pg, 392) + '; ';
        Shown += 'Int_AsInteger=' + Read(Pg, 339) + '; ';
        Shown += 'Int_AsBoolean=' + Read(Pg, 353) + '; ';
        Shown += 'Opt_Value=' + Read(Pg, 404) + '; ';
        Shown += 'Opt_AsInteger=' + Read(Pg, 342) + '; ';
        Shown += 'Opt_AsBoolean=' + Read(Pg, 356) + '; ';
        Shown += 'Dec_Value=' + Read(Pg, 581) + '; ';
        Shown += 'Dec_AsInteger=' + Read(Pg, 343) + '; ';
        Shown += 'Dec_AsBoolean=' + Read(Pg, 357) + '; ';
        Shown += 'Big_Value=' + Read(Pg, 582) + '; ';
        Shown += 'Big_AsInteger=' + Read(Pg, 345) + '; ';
        Shown += 'Big_AsBoolean=' + Read(Pg, 359) + '; ';
    end;

    local procedure FormatAssertEquals(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Int_0=' + Read(Pg, 374) + '; ';
        Shown += 'Int_Empty=' + Read(Pg, 377) + '; ';
        Shown += 'Opt_0=' + Read(Pg, 386) + '; ';
        Shown += 'Opt_Empty=' + Read(Pg, 389) + '; ';
        Shown += 'Dec_0=' + Read(Pg, 583) + '; ';
        Shown += 'Dec_Empty=' + Read(Pg, 584) + '; ';
        Shown += 'Big_0=' + Read(Pg, 391) + '; ';
        Shown += 'Big_Empty=' + Read(Pg, 585) + '; ';
    end;

    local procedure FormatMoreReads(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Int_AsDecimal=' + Read(Pg, 346) + '; ';
        Shown += 'Int_AsDate=' + Read(Pg, 360) + '; ';
        Shown += 'Int_AsTime=' + Read(Pg, 367) + '; ';
        Shown += 'Opt_AsDecimal=' + Read(Pg, 349) + '; ';
        Shown += 'Opt_AsDate=' + Read(Pg, 363) + '; ';
        Shown += 'Opt_AsTime=' + Read(Pg, 370) + '; ';
        Shown += 'Dec_AsDecimal=' + Read(Pg, 350) + '; ';
        Shown += 'Dec_AsDate=' + Read(Pg, 364) + '; ';
        Shown += 'Dec_AsTime=' + Read(Pg, 371) + '; ';
        Shown += 'Big_AsDecimal=' + Read(Pg, 352) + '; ';
        Shown += 'Big_AsDate=' + Read(Pg, 366) + '; ';
        Shown += 'Big_AsTime=' + Read(Pg, 373) + '; ';
    end;

    local procedure FormatReads2(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Int_Value=' + Read(Pg, 392) + '; ';
        Shown += 'Int_AsInteger=' + Read(Pg, 339) + '; ';
        Shown += 'Int_AsBoolean=' + Read(Pg, 353) + '; ';
        Shown += 'Opt_Value=' + Read(Pg, 404) + '; ';
        Shown += 'Opt_AsInteger=' + Read(Pg, 342) + '; ';
        Shown += 'Opt_AsBoolean=' + Read(Pg, 356) + '; ';
        Shown += 'Big_Value=' + Read(Pg, 582) + '; ';
        Shown += 'Big_AsInteger=' + Read(Pg, 345) + '; ';
        Shown += 'Big_AsBoolean=' + Read(Pg, 359) + '; ';
    end;

    local procedure FormatMoreReads2(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Int_AsDecimal=' + Read(Pg, 346) + '; ';
        Shown += 'Int_AsDate=' + Read(Pg, 360) + '; ';
        Shown += 'Int_AsTime=' + Read(Pg, 367) + '; ';
        Shown += 'Opt_AsDecimal=' + Read(Pg, 349) + '; ';
        Shown += 'Opt_AsDate=' + Read(Pg, 363) + '; ';
        Shown += 'Opt_AsTime=' + Read(Pg, 370) + '; ';
        Shown += 'Big_AsDecimal=' + Read(Pg, 352) + '; ';
        Shown += 'Big_AsDate=' + Read(Pg, 366) + '; ';
        Shown += 'Big_AsTime=' + Read(Pg, 373) + '; ';
    end;

    local procedure FormatAssertEquals2(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Int_0=' + Read(Pg, 374) + '; ';
        Shown += 'Int_Empty=' + Read(Pg, 377) + '; ';
        Shown += 'Int_Number=' + Read(Pg, 395) + '; ';
        Shown += 'Opt_0=' + Read(Pg, 386) + '; ';
        Shown += 'Opt_Empty=' + Read(Pg, 389) + '; ';
        Shown += 'Opt_Number=' + Read(Pg, 407) + '; ';
        Shown += 'Big_0=' + Read(Pg, 391) + '; ';
        Shown += 'Big_Empty=' + Read(Pg, 585) + '; ';
    end;

    local procedure FormatMoreReads3(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'IntAuto_Value=' + Read(Pg, 396) + '; ';
        Shown += 'IntAuto_AsInteger=' + Read(Pg, 340) + '; ';
        Shown += 'IntAuto_AsBoolean=' + Read(Pg, 354) + '; ';
        Shown += 'IntFld_Value=' + Read(Pg, 400) + '; ';
        Shown += 'IntFld_AsInteger=' + Read(Pg, 341) + '; ';
        Shown += 'IntFld_AsBoolean=' + Read(Pg, 355) + '; ';
        Shown += 'DecPlaces_Value=' + Read(Pg, 586) + '; ';
        Shown += 'DecPlaces_AsInteger=' + Read(Pg, 344) + '; ';
        Shown += 'DecPlaces_AsBoolean=' + Read(Pg, 358) + '; ';
    end;

    local procedure FormatMoreAssertEquals(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'IntAuto_0=' + Read(Pg, 378) + '; ';
        Shown += 'IntAuto_Empty=' + Read(Pg, 381) + '; ';
        Shown += 'IntFld_0=' + Read(Pg, 382) + '; ';
        Shown += 'IntFld_Empty=' + Read(Pg, 385) + '; ';
        Shown += 'DecPlaces_0=' + Read(Pg, 587) + '; ';
        Shown += 'DecPlaces_Empty=' + Read(Pg, 588) + '; ';
    end;

    local procedure FormatMoreMoreReads(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'IntAuto_AsDecimal=' + Read(Pg, 347) + '; ';
        Shown += 'IntAuto_AsDate=' + Read(Pg, 361) + '; ';
        Shown += 'IntAuto_AsTime=' + Read(Pg, 368) + '; ';
        Shown += 'IntFld_AsDecimal=' + Read(Pg, 348) + '; ';
        Shown += 'IntFld_AsDate=' + Read(Pg, 362) + '; ';
        Shown += 'IntFld_AsTime=' + Read(Pg, 369) + '; ';
        Shown += 'DecPlaces_AsDecimal=' + Read(Pg, 351) + '; ';
        Shown += 'DecPlaces_AsDate=' + Read(Pg, 365) + '; ';
        Shown += 'DecPlaces_AsTime=' + Read(Pg, 372) + '; ';
    end;

    local procedure FormatMoreAssertEquals2(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'IntAuto_0=' + Read(Pg, 378) + '; ';
        Shown += 'IntAuto_Empty=' + Read(Pg, 381) + '; ';
        Shown += 'IntAuto_Number=' + Read(Pg, 399) + '; ';
        Shown += 'IntFld_0=' + Read(Pg, 382) + '; ';
        Shown += 'IntFld_Empty=' + Read(Pg, 385) + '; ';
        Shown += 'IntFld_Number=' + Read(Pg, 403) + '; ';
    end;

    local procedure ExtVariableReads(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Text_Value=' + Read(Pg, 589) + '; ';
        Shown += 'Text_AsInteger=' + Read(Pg, 408) + '; ';
        Shown += 'Text_AsBoolean=' + Read(Pg, 434) + '; ';
        Shown += 'Code_Value=' + Read(Pg, 590) + '; ';
        Shown += 'Code_AsInteger=' + Read(Pg, 409) + '; ';
        Shown += 'Code_AsBoolean=' + Read(Pg, 435) + '; ';
        Shown += 'Int_Value=' + Read(Pg, 505) + '; ';
        Shown += 'Int_AsInteger=' + Read(Pg, 410) + '; ';
        Shown += 'Int_AsBoolean=' + Read(Pg, 436) + '; ';
        Shown += 'Opt_Value=' + Read(Pg, 509) + '; ';
        Shown += 'Opt_AsInteger=' + Read(Pg, 411) + '; ';
        Shown += 'Opt_AsBoolean=' + Read(Pg, 437) + '; ';
        Shown += 'Enum_Value=' + Read(Pg, 513) + '; ';
        Shown += 'Enum_AsInteger=' + Read(Pg, 412) + '; ';
        Shown += 'Enum_AsBoolean=' + Read(Pg, 438) + '; ';
        Shown += 'Dec_Value=' + Read(Pg, 591) + '; ';
        Shown += 'Dec_AsInteger=' + Read(Pg, 413) + '; ';
        Shown += 'Dec_AsBoolean=' + Read(Pg, 439) + '; ';
        Shown += 'Bool_Value=' + Read(Pg, 592) + '; ';
        Shown += 'Bool_AsInteger=' + Read(Pg, 414) + '; ';
        Shown += 'Bool_AsBoolean=' + Read(Pg, 440) + '; ';
        Shown += 'Date_Value=' + Read(Pg, 593) + '; ';
        Shown += 'Date_AsInteger=' + Read(Pg, 415) + '; ';
        Shown += 'Date_AsBoolean=' + Read(Pg, 441) + '; ';
        Shown += 'Big_Value=' + Read(Pg, 594) + '; ';
        Shown += 'Big_AsInteger=' + Read(Pg, 416) + '; ';
        Shown += 'Big_AsBoolean=' + Read(Pg, 442) + '; ';
        Shown += 'Time_Value=' + Read(Pg, 595) + '; ';
        Shown += 'Time_AsInteger=' + Read(Pg, 417) + '; ';
        Shown += 'Time_AsBoolean=' + Read(Pg, 443) + '; ';
        Shown += 'DateTime_Value=' + Read(Pg, 596) + '; ';
        Shown += 'DateTime_AsInteger=' + Read(Pg, 418) + '; ';
        Shown += 'DateTime_AsBoolean=' + Read(Pg, 444) + '; ';
        Shown += 'Guid_Value=' + Read(Pg, 597) + '; ';
        Shown += 'Guid_AsInteger=' + Read(Pg, 419) + '; ';
        Shown += 'Guid_AsBoolean=' + Read(Pg, 445) + '; ';
        Shown += 'Dur_Value=' + Read(Pg, 598) + '; ';
        Shown += 'Dur_AsInteger=' + Read(Pg, 420) + '; ';
        Shown += 'Dur_AsBoolean=' + Read(Pg, 446) + '; ';
    end;

    local procedure ExtVariableMoreReads(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Text_AsDecimal=' + Read(Pg, 421) + '; ';
        Shown += 'Text_AsDate=' + Read(Pg, 447) + '; ';
        Shown += 'Text_AsTime=' + Read(Pg, 460) + '; ';
        Shown += 'Code_AsDecimal=' + Read(Pg, 422) + '; ';
        Shown += 'Code_AsDate=' + Read(Pg, 448) + '; ';
        Shown += 'Code_AsTime=' + Read(Pg, 461) + '; ';
        Shown += 'Int_AsDecimal=' + Read(Pg, 423) + '; ';
        Shown += 'Int_AsDate=' + Read(Pg, 449) + '; ';
        Shown += 'Int_AsTime=' + Read(Pg, 462) + '; ';
        Shown += 'Opt_AsDecimal=' + Read(Pg, 424) + '; ';
        Shown += 'Opt_AsDate=' + Read(Pg, 450) + '; ';
        Shown += 'Opt_AsTime=' + Read(Pg, 463) + '; ';
        Shown += 'Enum_AsDecimal=' + Read(Pg, 425) + '; ';
        Shown += 'Enum_AsDate=' + Read(Pg, 451) + '; ';
        Shown += 'Enum_AsTime=' + Read(Pg, 464) + '; ';
        Shown += 'Dec_AsDecimal=' + Read(Pg, 426) + '; ';
        Shown += 'Dec_AsDate=' + Read(Pg, 452) + '; ';
        Shown += 'Dec_AsTime=' + Read(Pg, 465) + '; ';
        Shown += 'Bool_AsDecimal=' + Read(Pg, 427) + '; ';
        Shown += 'Bool_AsDate=' + Read(Pg, 453) + '; ';
        Shown += 'Bool_AsTime=' + Read(Pg, 466) + '; ';
        Shown += 'Date_AsDecimal=' + Read(Pg, 428) + '; ';
        Shown += 'Date_AsDate=' + Read(Pg, 454) + '; ';
        Shown += 'Date_AsTime=' + Read(Pg, 467) + '; ';
        Shown += 'Big_AsDecimal=' + Read(Pg, 429) + '; ';
        Shown += 'Big_AsDate=' + Read(Pg, 455) + '; ';
        Shown += 'Big_AsTime=' + Read(Pg, 468) + '; ';
        Shown += 'Time_AsDecimal=' + Read(Pg, 430) + '; ';
        Shown += 'Time_AsDate=' + Read(Pg, 456) + '; ';
        Shown += 'Time_AsTime=' + Read(Pg, 469) + '; ';
        Shown += 'DateTime_AsDecimal=' + Read(Pg, 431) + '; ';
        Shown += 'DateTime_AsDate=' + Read(Pg, 457) + '; ';
        Shown += 'DateTime_AsTime=' + Read(Pg, 470) + '; ';
        Shown += 'Guid_AsDecimal=' + Read(Pg, 432) + '; ';
        Shown += 'Guid_AsDate=' + Read(Pg, 458) + '; ';
        Shown += 'Guid_AsTime=' + Read(Pg, 471) + '; ';
        Shown += 'Dur_AsDecimal=' + Read(Pg, 433) + '; ';
        Shown += 'Dur_AsDate=' + Read(Pg, 459) + '; ';
        Shown += 'Dur_AsTime=' + Read(Pg, 472) + '; ';
    end;

    local procedure ExtVariableAssertEquals(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Text_0=' + Read(Pg, 489) + '; ';
        Shown += 'Text_Empty=' + Read(Pg, 599) + '; ';
        Shown += 'Text_Number=' + Read(Pg, 600) + '; ';
        Shown += 'Code_0=' + Read(Pg, 493) + '; ';
        Shown += 'Code_Empty=' + Read(Pg, 601) + '; ';
        Shown += 'Int_0=' + Read(Pg, 473) + '; ';
        Shown += 'Int_Empty=' + Read(Pg, 476) + '; ';
        Shown += 'Opt_0=' + Read(Pg, 477) + '; ';
        Shown += 'Opt_Empty=' + Read(Pg, 480) + '; ';
        Shown += 'Enum_0=' + Read(Pg, 482) + '; ';
        Shown += 'Enum_Empty=' + Read(Pg, 485) + '; ';
        Shown += 'Dec_0=' + Read(Pg, 487) + '; ';
        Shown += 'Dec_Empty=' + Read(Pg, 602) + '; ';
        Shown += 'Bool_0=' + Read(Pg, 497) + '; ';
        Shown += 'Bool_Empty=' + Read(Pg, 603) + '; ';
        Shown += 'Date_0=' + Read(Pg, 499) + '; ';
        Shown += 'Date_Empty=' + Read(Pg, 604) + '; ';
        Shown += 'Big_0=' + Read(Pg, 500) + '; ';
        Shown += 'Big_Empty=' + Read(Pg, 605) + '; ';
        Shown += 'Time_0=' + Read(Pg, 501) + '; ';
        Shown += 'Time_Empty=' + Read(Pg, 606) + '; ';
        Shown += 'DateTime_0=' + Read(Pg, 502) + '; ';
        Shown += 'DateTime_Empty=' + Read(Pg, 607) + '; ';
        Shown += 'Guid_0=' + Read(Pg, 503) + '; ';
        Shown += 'Guid_Empty=' + Read(Pg, 608) + '; ';
        Shown += 'Dur_0=' + Read(Pg, 504) + '; ';
        Shown += 'Dur_Empty=' + Read(Pg, 609) + '; ';
    end;

    local procedure ExtVariableAssertEquals2(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Text_0=' + Read(Pg, 489) + '; ';
        Shown += 'Text_Empty=' + Read(Pg, 599) + '; ';
        Shown += 'Text_Number=' + Read(Pg, 600) + '; ';
        Shown += 'Code_0=' + Read(Pg, 493) + '; ';
        Shown += 'Code_Empty=' + Read(Pg, 601) + '; ';
        Shown += 'Int_0=' + Read(Pg, 473) + '; ';
        Shown += 'Int_Empty=' + Read(Pg, 476) + '; ';
        Shown += 'Int_Number=' + Read(Pg, 508) + '; ';
        Shown += 'Opt_0=' + Read(Pg, 477) + '; ';
        Shown += 'Opt_Empty=' + Read(Pg, 480) + '; ';
        Shown += 'Opt_Number=' + Read(Pg, 512) + '; ';
        Shown += 'Enum_0=' + Read(Pg, 482) + '; ';
        Shown += 'Enum_Empty=' + Read(Pg, 485) + '; ';
        Shown += 'Dec_0=' + Read(Pg, 487) + '; ';
        Shown += 'Dec_Empty=' + Read(Pg, 602) + '; ';
        Shown += 'Bool_0=' + Read(Pg, 497) + '; ';
        Shown += 'Bool_Empty=' + Read(Pg, 603) + '; ';
        Shown += 'Date_0=' + Read(Pg, 499) + '; ';
        Shown += 'Date_Empty=' + Read(Pg, 604) + '; ';
        Shown += 'Big_0=' + Read(Pg, 500) + '; ';
        Shown += 'Big_Empty=' + Read(Pg, 605) + '; ';
        Shown += 'Time_0=' + Read(Pg, 501) + '; ';
        Shown += 'Time_Empty=' + Read(Pg, 606) + '; ';
        Shown += 'DateTime_0=' + Read(Pg, 502) + '; ';
        Shown += 'DateTime_Empty=' + Read(Pg, 607) + '; ';
        Shown += 'Guid_0=' + Read(Pg, 503) + '; ';
        Shown += 'Guid_Empty=' + Read(Pg, 608) + '; ';
        Shown += 'Dur_0=' + Read(Pg, 504) + '; ';
        Shown += 'Dur_Empty=' + Read(Pg, 609) + '; ';
    end;

    local procedure OpenVariableReads(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Text_Value=' + Read(Pg, 610) + '; ';
        Shown += 'Text_AsInteger=' + Read(Pg, 611) + '; ';
        Shown += 'Text_AsBoolean=' + Read(Pg, 612) + '; ';
        Shown += 'Code_Value=' + Read(Pg, 613) + '; ';
        Shown += 'Code_AsInteger=' + Read(Pg, 614) + '; ';
        Shown += 'Code_AsBoolean=' + Read(Pg, 615) + '; ';
        Shown += 'Int_Value=' + Read(Pg, 616) + '; ';
        Shown += 'Int_AsInteger=' + Read(Pg, 617) + '; ';
        Shown += 'Int_AsBoolean=' + Read(Pg, 618) + '; ';
        Shown += 'Opt_Value=' + Read(Pg, 619) + '; ';
        Shown += 'Opt_AsInteger=' + Read(Pg, 620) + '; ';
        Shown += 'Opt_AsBoolean=' + Read(Pg, 621) + '; ';
        Shown += 'Enum_Value=' + Read(Pg, 622) + '; ';
        Shown += 'Enum_AsInteger=' + Read(Pg, 623) + '; ';
        Shown += 'Enum_AsBoolean=' + Read(Pg, 624) + '; ';
        Shown += 'Dec_Value=' + Read(Pg, 625) + '; ';
        Shown += 'Dec_AsInteger=' + Read(Pg, 626) + '; ';
        Shown += 'Dec_AsBoolean=' + Read(Pg, 627) + '; ';
        Shown += 'Bool_Value=' + Read(Pg, 628) + '; ';
        Shown += 'Bool_AsInteger=' + Read(Pg, 629) + '; ';
        Shown += 'Bool_AsBoolean=' + Read(Pg, 630) + '; ';
        Shown += 'Date_Value=' + Read(Pg, 631) + '; ';
        Shown += 'Date_AsInteger=' + Read(Pg, 632) + '; ';
        Shown += 'Date_AsBoolean=' + Read(Pg, 633) + '; ';
        Shown += 'Big_Value=' + Read(Pg, 634) + '; ';
        Shown += 'Big_AsInteger=' + Read(Pg, 635) + '; ';
        Shown += 'Big_AsBoolean=' + Read(Pg, 636) + '; ';
        Shown += 'Time_Value=' + Read(Pg, 637) + '; ';
        Shown += 'Time_AsInteger=' + Read(Pg, 638) + '; ';
        Shown += 'Time_AsBoolean=' + Read(Pg, 639) + '; ';
        Shown += 'DateTime_Value=' + Read(Pg, 640) + '; ';
        Shown += 'DateTime_AsInteger=' + Read(Pg, 641) + '; ';
        Shown += 'DateTime_AsBoolean=' + Read(Pg, 642) + '; ';
        Shown += 'Guid_Value=' + Read(Pg, 643) + '; ';
        Shown += 'Guid_AsInteger=' + Read(Pg, 644) + '; ';
        Shown += 'Guid_AsBoolean=' + Read(Pg, 645) + '; ';
        Shown += 'Dur_Value=' + Read(Pg, 646) + '; ';
        Shown += 'Dur_AsInteger=' + Read(Pg, 647) + '; ';
        Shown += 'Dur_AsBoolean=' + Read(Pg, 648) + '; ';
    end;

    local procedure OpenVariableMoreReads(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Text_AsDecimal=' + Read(Pg, 649) + '; ';
        Shown += 'Text_AsDate=' + Read(Pg, 650) + '; ';
        Shown += 'Text_AsTime=' + Read(Pg, 651) + '; ';
        Shown += 'Code_AsDecimal=' + Read(Pg, 652) + '; ';
        Shown += 'Code_AsDate=' + Read(Pg, 653) + '; ';
        Shown += 'Code_AsTime=' + Read(Pg, 654) + '; ';
        Shown += 'Int_AsDecimal=' + Read(Pg, 655) + '; ';
        Shown += 'Int_AsDate=' + Read(Pg, 656) + '; ';
        Shown += 'Int_AsTime=' + Read(Pg, 657) + '; ';
        Shown += 'Opt_AsDecimal=' + Read(Pg, 658) + '; ';
        Shown += 'Opt_AsDate=' + Read(Pg, 659) + '; ';
        Shown += 'Opt_AsTime=' + Read(Pg, 660) + '; ';
        Shown += 'Enum_AsDecimal=' + Read(Pg, 661) + '; ';
        Shown += 'Enum_AsDate=' + Read(Pg, 662) + '; ';
        Shown += 'Enum_AsTime=' + Read(Pg, 663) + '; ';
        Shown += 'Dec_AsDecimal=' + Read(Pg, 664) + '; ';
        Shown += 'Dec_AsDate=' + Read(Pg, 665) + '; ';
        Shown += 'Dec_AsTime=' + Read(Pg, 666) + '; ';
        Shown += 'Bool_AsDecimal=' + Read(Pg, 667) + '; ';
        Shown += 'Bool_AsDate=' + Read(Pg, 668) + '; ';
        Shown += 'Bool_AsTime=' + Read(Pg, 669) + '; ';
        Shown += 'Date_AsDecimal=' + Read(Pg, 670) + '; ';
        Shown += 'Date_AsDate=' + Read(Pg, 671) + '; ';
        Shown += 'Date_AsTime=' + Read(Pg, 672) + '; ';
        Shown += 'Big_AsDecimal=' + Read(Pg, 673) + '; ';
        Shown += 'Big_AsDate=' + Read(Pg, 674) + '; ';
        Shown += 'Big_AsTime=' + Read(Pg, 675) + '; ';
        Shown += 'Time_AsDecimal=' + Read(Pg, 676) + '; ';
        Shown += 'Time_AsDate=' + Read(Pg, 677) + '; ';
        Shown += 'Time_AsTime=' + Read(Pg, 678) + '; ';
        Shown += 'DateTime_AsDecimal=' + Read(Pg, 679) + '; ';
        Shown += 'DateTime_AsDate=' + Read(Pg, 680) + '; ';
        Shown += 'DateTime_AsTime=' + Read(Pg, 681) + '; ';
        Shown += 'Guid_AsDecimal=' + Read(Pg, 682) + '; ';
        Shown += 'Guid_AsDate=' + Read(Pg, 683) + '; ';
        Shown += 'Guid_AsTime=' + Read(Pg, 684) + '; ';
        Shown += 'Dur_AsDecimal=' + Read(Pg, 685) + '; ';
        Shown += 'Dur_AsDate=' + Read(Pg, 686) + '; ';
        Shown += 'Dur_AsTime=' + Read(Pg, 687) + '; ';
    end;

    local procedure OpenVariableAssertEquals(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Text_0=' + Read(Pg, 688) + '; ';
        Shown += 'Text_Empty=' + Read(Pg, 689) + '; ';
        Shown += 'Text_Number=' + Read(Pg, 690) + '; ';
        Shown += 'Code_0=' + Read(Pg, 691) + '; ';
        Shown += 'Code_Empty=' + Read(Pg, 692) + '; ';
        Shown += 'Int_0=' + Read(Pg, 693) + '; ';
        Shown += 'Int_Empty=' + Read(Pg, 694) + '; ';
        Shown += 'Opt_0=' + Read(Pg, 695) + '; ';
        Shown += 'Opt_Empty=' + Read(Pg, 696) + '; ';
        Shown += 'Enum_0=' + Read(Pg, 697) + '; ';
        Shown += 'Enum_Empty=' + Read(Pg, 698) + '; ';
        Shown += 'Dec_0=' + Read(Pg, 699) + '; ';
        Shown += 'Dec_Empty=' + Read(Pg, 700) + '; ';
        Shown += 'Bool_0=' + Read(Pg, 701) + '; ';
        Shown += 'Bool_Empty=' + Read(Pg, 702) + '; ';
        Shown += 'Date_0=' + Read(Pg, 703) + '; ';
        Shown += 'Date_Empty=' + Read(Pg, 704) + '; ';
        Shown += 'Big_0=' + Read(Pg, 705) + '; ';
        Shown += 'Big_Empty=' + Read(Pg, 706) + '; ';
        Shown += 'Time_0=' + Read(Pg, 707) + '; ';
        Shown += 'Time_Empty=' + Read(Pg, 708) + '; ';
        Shown += 'DateTime_0=' + Read(Pg, 709) + '; ';
        Shown += 'DateTime_Empty=' + Read(Pg, 710) + '; ';
        Shown += 'Guid_0=' + Read(Pg, 711) + '; ';
        Shown += 'Guid_Empty=' + Read(Pg, 712) + '; ';
        Shown += 'Dur_0=' + Read(Pg, 713) + '; ';
        Shown += 'Dur_Empty=' + Read(Pg, 714) + '; ';
    end;

    local procedure OpenVariableAssertEquals2(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Text_0=' + Read(Pg, 688) + '; ';
        Shown += 'Text_Empty=' + Read(Pg, 689) + '; ';
        Shown += 'Text_Number=' + Read(Pg, 690) + '; ';
        Shown += 'Code_0=' + Read(Pg, 691) + '; ';
        Shown += 'Code_Empty=' + Read(Pg, 692) + '; ';
        Shown += 'Int_0=' + Read(Pg, 693) + '; ';
        Shown += 'Int_Empty=' + Read(Pg, 694) + '; ';
        Shown += 'Int_Number=' + Read(Pg, 715) + '; ';
        Shown += 'Opt_0=' + Read(Pg, 695) + '; ';
        Shown += 'Opt_Empty=' + Read(Pg, 696) + '; ';
        Shown += 'Opt_Number=' + Read(Pg, 716) + '; ';
        Shown += 'Enum_0=' + Read(Pg, 697) + '; ';
        Shown += 'Enum_Empty=' + Read(Pg, 698) + '; ';
        Shown += 'Dec_0=' + Read(Pg, 699) + '; ';
        Shown += 'Dec_Empty=' + Read(Pg, 700) + '; ';
        Shown += 'Bool_0=' + Read(Pg, 701) + '; ';
        Shown += 'Bool_Empty=' + Read(Pg, 702) + '; ';
        Shown += 'Date_0=' + Read(Pg, 703) + '; ';
        Shown += 'Date_Empty=' + Read(Pg, 704) + '; ';
        Shown += 'Big_0=' + Read(Pg, 705) + '; ';
        Shown += 'Big_Empty=' + Read(Pg, 706) + '; ';
        Shown += 'Time_0=' + Read(Pg, 707) + '; ';
        Shown += 'Time_Empty=' + Read(Pg, 708) + '; ';
        Shown += 'DateTime_0=' + Read(Pg, 709) + '; ';
        Shown += 'DateTime_Empty=' + Read(Pg, 710) + '; ';
        Shown += 'Guid_0=' + Read(Pg, 711) + '; ';
        Shown += 'Guid_Empty=' + Read(Pg, 712) + '; ';
        Shown += 'Dur_0=' + Read(Pg, 713) + '; ';
        Shown += 'Dur_Empty=' + Read(Pg, 714) + '; ';
    end;

    local procedure OpenExpressionReads(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Text_Value=' + Read(Pg, 717) + '; ';
        Shown += 'Text_AsInteger=' + Read(Pg, 718) + '; ';
        Shown += 'Text_AsBoolean=' + Read(Pg, 719) + '; ';
        Shown += 'Code_Value=' + Read(Pg, 720) + '; ';
        Shown += 'Code_AsInteger=' + Read(Pg, 721) + '; ';
        Shown += 'Code_AsBoolean=' + Read(Pg, 722) + '; ';
        Shown += 'Int_Value=' + Read(Pg, 723) + '; ';
        Shown += 'Int_AsInteger=' + Read(Pg, 724) + '; ';
        Shown += 'Int_AsBoolean=' + Read(Pg, 725) + '; ';
        Shown += 'Opt_Value=' + Read(Pg, 726) + '; ';
        Shown += 'Opt_AsInteger=' + Read(Pg, 727) + '; ';
        Shown += 'Opt_AsBoolean=' + Read(Pg, 728) + '; ';
        Shown += 'Enum_Value=' + Read(Pg, 729) + '; ';
        Shown += 'Enum_AsInteger=' + Read(Pg, 730) + '; ';
        Shown += 'Enum_AsBoolean=' + Read(Pg, 731) + '; ';
        Shown += 'Dec_Value=' + Read(Pg, 732) + '; ';
        Shown += 'Dec_AsInteger=' + Read(Pg, 733) + '; ';
        Shown += 'Dec_AsBoolean=' + Read(Pg, 734) + '; ';
        Shown += 'Bool_Value=' + Read(Pg, 735) + '; ';
        Shown += 'Bool_AsInteger=' + Read(Pg, 736) + '; ';
        Shown += 'Bool_AsBoolean=' + Read(Pg, 737) + '; ';
        Shown += 'Date_Value=' + Read(Pg, 738) + '; ';
        Shown += 'Date_AsInteger=' + Read(Pg, 739) + '; ';
        Shown += 'Date_AsBoolean=' + Read(Pg, 740) + '; ';
        Shown += 'Big_Value=' + Read(Pg, 741) + '; ';
        Shown += 'Big_AsInteger=' + Read(Pg, 742) + '; ';
        Shown += 'Big_AsBoolean=' + Read(Pg, 743) + '; ';
        Shown += 'Time_Value=' + Read(Pg, 744) + '; ';
        Shown += 'Time_AsInteger=' + Read(Pg, 745) + '; ';
        Shown += 'Time_AsBoolean=' + Read(Pg, 746) + '; ';
        Shown += 'DateTime_Value=' + Read(Pg, 747) + '; ';
        Shown += 'DateTime_AsInteger=' + Read(Pg, 748) + '; ';
        Shown += 'DateTime_AsBoolean=' + Read(Pg, 749) + '; ';
        Shown += 'Guid_Value=' + Read(Pg, 750) + '; ';
        Shown += 'Guid_AsInteger=' + Read(Pg, 751) + '; ';
        Shown += 'Guid_AsBoolean=' + Read(Pg, 752) + '; ';
        Shown += 'Dur_Value=' + Read(Pg, 753) + '; ';
        Shown += 'Dur_AsInteger=' + Read(Pg, 754) + '; ';
        Shown += 'Dur_AsBoolean=' + Read(Pg, 755) + '; ';
    end;

    local procedure OpenExpressionMoreReads(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Text_AsDecimal=' + Read(Pg, 756) + '; ';
        Shown += 'Text_AsDate=' + Read(Pg, 757) + '; ';
        Shown += 'Text_AsTime=' + Read(Pg, 758) + '; ';
        Shown += 'Code_AsDecimal=' + Read(Pg, 759) + '; ';
        Shown += 'Code_AsDate=' + Read(Pg, 760) + '; ';
        Shown += 'Code_AsTime=' + Read(Pg, 761) + '; ';
        Shown += 'Int_AsDecimal=' + Read(Pg, 762) + '; ';
        Shown += 'Int_AsDate=' + Read(Pg, 763) + '; ';
        Shown += 'Int_AsTime=' + Read(Pg, 764) + '; ';
        Shown += 'Opt_AsDecimal=' + Read(Pg, 765) + '; ';
        Shown += 'Opt_AsDate=' + Read(Pg, 766) + '; ';
        Shown += 'Opt_AsTime=' + Read(Pg, 767) + '; ';
        Shown += 'Enum_AsDecimal=' + Read(Pg, 768) + '; ';
        Shown += 'Enum_AsDate=' + Read(Pg, 769) + '; ';
        Shown += 'Enum_AsTime=' + Read(Pg, 770) + '; ';
        Shown += 'Dec_AsDecimal=' + Read(Pg, 771) + '; ';
        Shown += 'Dec_AsDate=' + Read(Pg, 772) + '; ';
        Shown += 'Dec_AsTime=' + Read(Pg, 773) + '; ';
        Shown += 'Bool_AsDecimal=' + Read(Pg, 774) + '; ';
        Shown += 'Bool_AsDate=' + Read(Pg, 775) + '; ';
        Shown += 'Bool_AsTime=' + Read(Pg, 776) + '; ';
        Shown += 'Date_AsDecimal=' + Read(Pg, 777) + '; ';
        Shown += 'Date_AsDate=' + Read(Pg, 778) + '; ';
        Shown += 'Date_AsTime=' + Read(Pg, 779) + '; ';
        Shown += 'Big_AsDecimal=' + Read(Pg, 780) + '; ';
        Shown += 'Big_AsDate=' + Read(Pg, 781) + '; ';
        Shown += 'Big_AsTime=' + Read(Pg, 782) + '; ';
        Shown += 'Time_AsDecimal=' + Read(Pg, 783) + '; ';
        Shown += 'Time_AsDate=' + Read(Pg, 784) + '; ';
        Shown += 'Time_AsTime=' + Read(Pg, 785) + '; ';
        Shown += 'DateTime_AsDecimal=' + Read(Pg, 786) + '; ';
        Shown += 'DateTime_AsDate=' + Read(Pg, 787) + '; ';
        Shown += 'DateTime_AsTime=' + Read(Pg, 788) + '; ';
        Shown += 'Guid_AsDecimal=' + Read(Pg, 789) + '; ';
        Shown += 'Guid_AsDate=' + Read(Pg, 790) + '; ';
        Shown += 'Guid_AsTime=' + Read(Pg, 791) + '; ';
        Shown += 'Dur_AsDecimal=' + Read(Pg, 792) + '; ';
        Shown += 'Dur_AsDate=' + Read(Pg, 793) + '; ';
        Shown += 'Dur_AsTime=' + Read(Pg, 794) + '; ';
    end;

    local procedure OpenExpressionAssertEquals(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Text_0=' + Read(Pg, 795) + '; ';
        Shown += 'Text_Empty=' + Read(Pg, 796) + '; ';
        Shown += 'Text_Number=' + Read(Pg, 797) + '; ';
        Shown += 'Code_0=' + Read(Pg, 798) + '; ';
        Shown += 'Code_Empty=' + Read(Pg, 799) + '; ';
        Shown += 'Int_0=' + Read(Pg, 800) + '; ';
        Shown += 'Int_Empty=' + Read(Pg, 801) + '; ';
        Shown += 'Opt_0=' + Read(Pg, 802) + '; ';
        Shown += 'Opt_Empty=' + Read(Pg, 803) + '; ';
        Shown += 'Enum_0=' + Read(Pg, 804) + '; ';
        Shown += 'Enum_Empty=' + Read(Pg, 805) + '; ';
        Shown += 'Dec_0=' + Read(Pg, 806) + '; ';
        Shown += 'Dec_Empty=' + Read(Pg, 807) + '; ';
        Shown += 'Bool_0=' + Read(Pg, 808) + '; ';
        Shown += 'Bool_Empty=' + Read(Pg, 809) + '; ';
        Shown += 'Date_0=' + Read(Pg, 810) + '; ';
        Shown += 'Date_Empty=' + Read(Pg, 811) + '; ';
        Shown += 'Big_0=' + Read(Pg, 812) + '; ';
        Shown += 'Big_Empty=' + Read(Pg, 813) + '; ';
        Shown += 'Time_0=' + Read(Pg, 814) + '; ';
        Shown += 'Time_Empty=' + Read(Pg, 815) + '; ';
        Shown += 'DateTime_0=' + Read(Pg, 816) + '; ';
        Shown += 'DateTime_Empty=' + Read(Pg, 817) + '; ';
        Shown += 'Guid_0=' + Read(Pg, 818) + '; ';
        Shown += 'Guid_Empty=' + Read(Pg, 819) + '; ';
        Shown += 'Dur_0=' + Read(Pg, 820) + '; ';
        Shown += 'Dur_Empty=' + Read(Pg, 821) + '; ';
    end;

    local procedure OpenExpressionAssertEquals2(var Pg: TestPage "TP Cue Read Card") Shown: Text
    begin
        Shown += 'Text_0=' + Read(Pg, 795) + '; ';
        Shown += 'Text_Empty=' + Read(Pg, 796) + '; ';
        Shown += 'Text_Number=' + Read(Pg, 797) + '; ';
        Shown += 'Code_0=' + Read(Pg, 798) + '; ';
        Shown += 'Code_Empty=' + Read(Pg, 799) + '; ';
        Shown += 'Int_0=' + Read(Pg, 800) + '; ';
        Shown += 'Int_Empty=' + Read(Pg, 801) + '; ';
        Shown += 'Int_Number=' + Read(Pg, 822) + '; ';
        Shown += 'Opt_0=' + Read(Pg, 802) + '; ';
        Shown += 'Opt_Empty=' + Read(Pg, 803) + '; ';
        Shown += 'Opt_Number=' + Read(Pg, 823) + '; ';
        Shown += 'Enum_0=' + Read(Pg, 804) + '; ';
        Shown += 'Enum_Empty=' + Read(Pg, 805) + '; ';
        Shown += 'Dec_0=' + Read(Pg, 806) + '; ';
        Shown += 'Dec_Empty=' + Read(Pg, 807) + '; ';
        Shown += 'Bool_0=' + Read(Pg, 808) + '; ';
        Shown += 'Bool_Empty=' + Read(Pg, 809) + '; ';
        Shown += 'Date_0=' + Read(Pg, 810) + '; ';
        Shown += 'Date_Empty=' + Read(Pg, 811) + '; ';
        Shown += 'Big_0=' + Read(Pg, 812) + '; ';
        Shown += 'Big_Empty=' + Read(Pg, 813) + '; ';
        Shown += 'Time_0=' + Read(Pg, 814) + '; ';
        Shown += 'Time_Empty=' + Read(Pg, 815) + '; ';
        Shown += 'DateTime_0=' + Read(Pg, 816) + '; ';
        Shown += 'DateTime_Empty=' + Read(Pg, 817) + '; ';
        Shown += 'Guid_0=' + Read(Pg, 818) + '; ';
        Shown += 'Guid_Empty=' + Read(Pg, 819) + '; ';
        Shown += 'Dur_0=' + Read(Pg, 820) + '; ';
        Shown += 'Dur_Empty=' + Read(Pg, 821) + '; ';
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
            14:
                Done := Try15(Pg, Cell, Shown);
            15:
                Done := Try16(Pg, Cell, Shown);
            16:
                Done := Try17(Pg, Cell, Shown);
            17:
                Done := Try18(Pg, Cell, Shown);
            18:
                Done := Try19(Pg, Cell, Shown);
            19:
                Done := Try20(Pg, Cell, Shown);
            20:
                Done := Try21(Pg, Cell, Shown);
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
                Pg.ExpressionInt.AssertEquals('999+');
            109:
                Pg.ExpressionInt.AssertEquals('1000');
            110:
                Pg.ExpressionInt.AssertEquals(1000);
            111:
                Shown := Pg.ExpressionOpt.Value();
            112:
                Pg.ExpressionOpt.AssertEquals('999+');
            113:
                Pg.ExpressionOpt.AssertEquals('1000');
            114:
                Pg.ExpressionOpt.AssertEquals(1000);
            115:
                Shown := Pg.ExpressionEnum.Value();
            116:
                Pg.ExpressionEnum.AssertEquals('999+');
            117:
                Pg.ExpressionEnum.AssertEquals('1000');
            118:
                Pg.ExpressionEnum.AssertEquals(1000);
            119:
                Shown := Pg.ExpressionSum.Value();
            120:
                Pg.ExpressionSum.AssertEquals('999+');
        end;
    end;

    [TryFunction]
    local procedure Try4(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            121:
                Pg.ExpressionSum.AssertEquals('1000');
            122:
                Pg.ExpressionSum.AssertEquals(1000);
            123:
                Shown := Format(Pg.FlowFieldText.AsInteger(), 0, 9);
            124:
                Shown := Format(Pg.FlowFieldCode.AsInteger(), 0, 9);
            125:
                Shown := Format(Pg.FlowFieldInt.AsInteger(), 0, 9);
            126:
                Shown := Format(Pg.FlowFieldOpt.AsInteger(), 0, 9);
            127:
                Shown := Format(Pg.FlowFieldEnum.AsInteger(), 0, 9);
            128:
                Shown := Format(Pg.FlowFieldDec.AsInteger(), 0, 9);
            129:
                Shown := Format(Pg.FlowFieldBool.AsInteger(), 0, 9);
            130:
                Shown := Format(Pg.FlowFieldDate.AsInteger(), 0, 9);
            131:
                Shown := Format(Pg.FlowFieldBig.AsInteger(), 0, 9);
            132:
                Shown := Format(Pg.FlowFieldTime.AsInteger(), 0, 9);
            133:
                Shown := Format(Pg.FlowFieldDateTime.AsInteger(), 0, 9);
            134:
                Shown := Format(Pg.FlowFieldGuid.AsInteger(), 0, 9);
            135:
                Shown := Format(Pg.FlowFieldDur.AsInteger(), 0, 9);
            136:
                Shown := Format(Pg.FlowFieldText.AsDecimal(), 0, 9);
            137:
                Shown := Format(Pg.FlowFieldCode.AsDecimal(), 0, 9);
            138:
                Shown := Format(Pg.FlowFieldInt.AsDecimal(), 0, 9);
            139:
                Shown := Format(Pg.FlowFieldOpt.AsDecimal(), 0, 9);
            140:
                Shown := Format(Pg.FlowFieldEnum.AsDecimal(), 0, 9);
            141:
                Shown := Format(Pg.FlowFieldDec.AsDecimal(), 0, 9);
            142:
                Shown := Format(Pg.FlowFieldBool.AsDecimal(), 0, 9);
            143:
                Shown := Format(Pg.FlowFieldDate.AsDecimal(), 0, 9);
            144:
                Shown := Format(Pg.FlowFieldBig.AsDecimal(), 0, 9);
            145:
                Shown := Format(Pg.FlowFieldTime.AsDecimal(), 0, 9);
            146:
                Shown := Format(Pg.FlowFieldDateTime.AsDecimal(), 0, 9);
            147:
                Shown := Format(Pg.FlowFieldGuid.AsDecimal(), 0, 9);
            148:
                Shown := Format(Pg.FlowFieldDur.AsDecimal(), 0, 9);
            149:
                Shown := Format(Pg.FlowFieldText.AsBoolean(), 0, 9);
            150:
                Shown := Format(Pg.FlowFieldCode.AsBoolean(), 0, 9);
            151:
                Shown := Format(Pg.FlowFieldInt.AsBoolean(), 0, 9);
            152:
                Shown := Format(Pg.FlowFieldOpt.AsBoolean(), 0, 9);
            153:
                Shown := Format(Pg.FlowFieldEnum.AsBoolean(), 0, 9);
            154:
                Shown := Format(Pg.FlowFieldDec.AsBoolean(), 0, 9);
            155:
                Shown := Format(Pg.FlowFieldBool.AsBoolean(), 0, 9);
            156:
                Shown := Format(Pg.FlowFieldDate.AsBoolean(), 0, 9);
            157:
                Shown := Format(Pg.FlowFieldBig.AsBoolean(), 0, 9);
            158:
                Shown := Format(Pg.FlowFieldTime.AsBoolean(), 0, 9);
            159:
                Shown := Format(Pg.FlowFieldDateTime.AsBoolean(), 0, 9);
            160:
                Shown := Format(Pg.FlowFieldGuid.AsBoolean(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure Try5(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            161:
                Shown := Format(Pg.FlowFieldDur.AsBoolean(), 0, 9);
            162:
                Shown := Format(Pg.FlowFieldText.AsDate(), 0, 9);
            163:
                Shown := Format(Pg.FlowFieldCode.AsDate(), 0, 9);
            164:
                Shown := Format(Pg.FlowFieldInt.AsDate(), 0, 9);
            165:
                Shown := Format(Pg.FlowFieldOpt.AsDate(), 0, 9);
            166:
                Shown := Format(Pg.FlowFieldEnum.AsDate(), 0, 9);
            167:
                Shown := Format(Pg.FlowFieldDec.AsDate(), 0, 9);
            168:
                Shown := Format(Pg.FlowFieldBool.AsDate(), 0, 9);
            169:
                Shown := Format(Pg.FlowFieldDate.AsDate(), 0, 9);
            170:
                Shown := Format(Pg.FlowFieldBig.AsDate(), 0, 9);
            171:
                Shown := Format(Pg.FlowFieldTime.AsDate(), 0, 9);
            172:
                Shown := Format(Pg.FlowFieldDateTime.AsDate(), 0, 9);
            173:
                Shown := Format(Pg.FlowFieldGuid.AsDate(), 0, 9);
            174:
                Shown := Format(Pg.FlowFieldDur.AsDate(), 0, 9);
            175:
                Shown := Format(Pg.FlowFieldText.AsTime(), 0, 9);
            176:
                Shown := Format(Pg.FlowFieldCode.AsTime(), 0, 9);
            177:
                Shown := Format(Pg.FlowFieldInt.AsTime(), 0, 9);
            178:
                Shown := Format(Pg.FlowFieldOpt.AsTime(), 0, 9);
            179:
                Shown := Format(Pg.FlowFieldEnum.AsTime(), 0, 9);
            180:
                Shown := Format(Pg.FlowFieldDec.AsTime(), 0, 9);
            181:
                Shown := Format(Pg.FlowFieldBool.AsTime(), 0, 9);
            182:
                Shown := Format(Pg.FlowFieldDate.AsTime(), 0, 9);
            183:
                Shown := Format(Pg.FlowFieldBig.AsTime(), 0, 9);
            184:
                Shown := Format(Pg.FlowFieldTime.AsTime(), 0, 9);
            185:
                Shown := Format(Pg.FlowFieldDateTime.AsTime(), 0, 9);
            186:
                Shown := Format(Pg.FlowFieldGuid.AsTime(), 0, 9);
            187:
                Shown := Format(Pg.FlowFieldDur.AsTime(), 0, 9);
            188:
                Pg.FlowFieldInt.AssertEquals('0');
            189:
                Pg.FlowFieldInt.AssertEquals('1');
            190:
                Pg.FlowFieldInt.AssertEquals(1);
            191:
                Pg.FlowFieldInt.AssertEquals('');
            192:
                Pg.FlowFieldOpt.AssertEquals('0');
            193:
                Pg.FlowFieldOpt.AssertEquals('1');
            194:
                Pg.FlowFieldOpt.AssertEquals(1);
            195:
                Pg.FlowFieldOpt.AssertEquals('');
            196:
                Pg.FlowFieldOpt.AssertEquals('One');
            197:
                Pg.FlowFieldEnum.AssertEquals('0');
            198:
                Pg.FlowFieldEnum.AssertEquals('1');
            199:
                Pg.FlowFieldEnum.AssertEquals(1);
            200:
                Pg.FlowFieldEnum.AssertEquals('');
        end;
    end;

    [TryFunction]
    local procedure Try6(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            201:
                Pg.FlowFieldEnum.AssertEquals('One');
            202:
                Pg.FlowFieldDec.AssertEquals('0');
            203:
                Pg.FlowFieldDec.AssertEquals(1.5);
            204:
                Pg.FlowFieldText.AssertEquals('0');
            205:
                Pg.FlowFieldText.AssertEquals('Alpha');
            206:
                Pg.FlowFieldText.AssertEquals(0);
            207:
                Pg.FlowFieldText.AssertEquals(false);
            208:
                Pg.FlowFieldCode.AssertEquals('0');
            209:
                Pg.FlowFieldCode.AssertEquals('BETA');
            210:
                Pg.FlowFieldCode.AssertEquals(0);
            211:
                Pg.FlowFieldCode.AssertEquals(false);
            212:
                Pg.FlowFieldBool.AssertEquals('0');
            213:
                Pg.FlowFieldBool.AssertEquals('Yes');
            214:
                Pg.FlowFieldDate.AssertEquals('0');
            215:
                Pg.FlowFieldBig.AssertEquals('0');
            216:
                Pg.FlowFieldTime.AssertEquals('0');
            217:
                Pg.FlowFieldDateTime.AssertEquals('0');
            218:
                Pg.FlowFieldGuid.AssertEquals('0');
            219:
                Pg.FlowFieldDur.AssertEquals('0');
            220:
                Shown := Pg.FlowFieldInt.Value();
            221:
                Pg.FlowFieldInt.AssertEquals('999+');
            222:
                Pg.FlowFieldInt.AssertEquals('1000');
            223:
                Pg.FlowFieldInt.AssertEquals(1000);
            224:
                Shown := Pg.FlowFieldOpt.Value();
            225:
                Pg.FlowFieldOpt.AssertEquals('999+');
            226:
                Pg.FlowFieldOpt.AssertEquals('1000');
            227:
                Pg.FlowFieldOpt.AssertEquals(1000);
            228:
                Shown := Pg.FlowFieldEnum.Value();
            229:
                Pg.FlowFieldEnum.AssertEquals('999+');
            230:
                Pg.FlowFieldEnum.AssertEquals('1000');
            231:
                Pg.FlowFieldEnum.AssertEquals(1000);
            232:
                Shown := Format(Pg.HideValueText.AsInteger(), 0, 9);
            233:
                Shown := Format(Pg.HideValueCode.AsInteger(), 0, 9);
            234:
                Shown := Format(Pg.HideValueInt.AsInteger(), 0, 9);
            235:
                Shown := Format(Pg.HideValueOpt.AsInteger(), 0, 9);
            236:
                Shown := Format(Pg.HideValueEnum.AsInteger(), 0, 9);
            237:
                Shown := Format(Pg.HideValueDec.AsInteger(), 0, 9);
            238:
                Shown := Format(Pg.HideValueBool.AsInteger(), 0, 9);
            239:
                Shown := Format(Pg.HideValueDate.AsInteger(), 0, 9);
            240:
                Shown := Format(Pg.HideValueBig.AsInteger(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure Try7(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            241:
                Shown := Format(Pg.HideValueTime.AsInteger(), 0, 9);
            242:
                Shown := Format(Pg.HideValueDateTime.AsInteger(), 0, 9);
            243:
                Shown := Format(Pg.HideValueGuid.AsInteger(), 0, 9);
            244:
                Shown := Format(Pg.HideValueDur.AsInteger(), 0, 9);
            245:
                Shown := Format(Pg.HideValueText.AsDecimal(), 0, 9);
            246:
                Shown := Format(Pg.HideValueCode.AsDecimal(), 0, 9);
            247:
                Shown := Format(Pg.HideValueInt.AsDecimal(), 0, 9);
            248:
                Shown := Format(Pg.HideValueOpt.AsDecimal(), 0, 9);
            249:
                Shown := Format(Pg.HideValueEnum.AsDecimal(), 0, 9);
            250:
                Shown := Format(Pg.HideValueDec.AsDecimal(), 0, 9);
            251:
                Shown := Format(Pg.HideValueBool.AsDecimal(), 0, 9);
            252:
                Shown := Format(Pg.HideValueDate.AsDecimal(), 0, 9);
            253:
                Shown := Format(Pg.HideValueBig.AsDecimal(), 0, 9);
            254:
                Shown := Format(Pg.HideValueTime.AsDecimal(), 0, 9);
            255:
                Shown := Format(Pg.HideValueDateTime.AsDecimal(), 0, 9);
            256:
                Shown := Format(Pg.HideValueGuid.AsDecimal(), 0, 9);
            257:
                Shown := Format(Pg.HideValueDur.AsDecimal(), 0, 9);
            258:
                Shown := Format(Pg.HideValueText.AsBoolean(), 0, 9);
            259:
                Shown := Format(Pg.HideValueCode.AsBoolean(), 0, 9);
            260:
                Shown := Format(Pg.HideValueInt.AsBoolean(), 0, 9);
            261:
                Shown := Format(Pg.HideValueOpt.AsBoolean(), 0, 9);
            262:
                Shown := Format(Pg.HideValueEnum.AsBoolean(), 0, 9);
            263:
                Shown := Format(Pg.HideValueDec.AsBoolean(), 0, 9);
            264:
                Shown := Format(Pg.HideValueBool.AsBoolean(), 0, 9);
            265:
                Shown := Format(Pg.HideValueDate.AsBoolean(), 0, 9);
            266:
                Shown := Format(Pg.HideValueBig.AsBoolean(), 0, 9);
            267:
                Shown := Format(Pg.HideValueTime.AsBoolean(), 0, 9);
            268:
                Shown := Format(Pg.HideValueDateTime.AsBoolean(), 0, 9);
            269:
                Shown := Format(Pg.HideValueGuid.AsBoolean(), 0, 9);
            270:
                Shown := Format(Pg.HideValueDur.AsBoolean(), 0, 9);
            271:
                Shown := Format(Pg.HideValueText.AsDate(), 0, 9);
            272:
                Shown := Format(Pg.HideValueCode.AsDate(), 0, 9);
            273:
                Shown := Format(Pg.HideValueInt.AsDate(), 0, 9);
            274:
                Shown := Format(Pg.HideValueOpt.AsDate(), 0, 9);
            275:
                Shown := Format(Pg.HideValueEnum.AsDate(), 0, 9);
            276:
                Shown := Format(Pg.HideValueDec.AsDate(), 0, 9);
            277:
                Shown := Format(Pg.HideValueBool.AsDate(), 0, 9);
            278:
                Shown := Format(Pg.HideValueDate.AsDate(), 0, 9);
            279:
                Shown := Format(Pg.HideValueBig.AsDate(), 0, 9);
            280:
                Shown := Format(Pg.HideValueTime.AsDate(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure Try8(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            281:
                Shown := Format(Pg.HideValueDateTime.AsDate(), 0, 9);
            282:
                Shown := Format(Pg.HideValueGuid.AsDate(), 0, 9);
            283:
                Shown := Format(Pg.HideValueDur.AsDate(), 0, 9);
            284:
                Shown := Format(Pg.HideValueText.AsTime(), 0, 9);
            285:
                Shown := Format(Pg.HideValueCode.AsTime(), 0, 9);
            286:
                Shown := Format(Pg.HideValueInt.AsTime(), 0, 9);
            287:
                Shown := Format(Pg.HideValueOpt.AsTime(), 0, 9);
            288:
                Shown := Format(Pg.HideValueEnum.AsTime(), 0, 9);
            289:
                Shown := Format(Pg.HideValueDec.AsTime(), 0, 9);
            290:
                Shown := Format(Pg.HideValueBool.AsTime(), 0, 9);
            291:
                Shown := Format(Pg.HideValueDate.AsTime(), 0, 9);
            292:
                Shown := Format(Pg.HideValueBig.AsTime(), 0, 9);
            293:
                Shown := Format(Pg.HideValueTime.AsTime(), 0, 9);
            294:
                Shown := Format(Pg.HideValueDateTime.AsTime(), 0, 9);
            295:
                Shown := Format(Pg.HideValueGuid.AsTime(), 0, 9);
            296:
                Shown := Format(Pg.HideValueDur.AsTime(), 0, 9);
            297:
                Pg.HideValueInt.AssertEquals('0');
            298:
                Pg.HideValueInt.AssertEquals('1');
            299:
                Pg.HideValueInt.AssertEquals(1);
            300:
                Pg.HideValueInt.AssertEquals('');
            301:
                Pg.HideValueOpt.AssertEquals('0');
            302:
                Pg.HideValueOpt.AssertEquals('1');
            303:
                Pg.HideValueOpt.AssertEquals(1);
            304:
                Pg.HideValueOpt.AssertEquals('');
            305:
                Pg.HideValueOpt.AssertEquals('One');
            306:
                Pg.HideValueEnum.AssertEquals('0');
            307:
                Pg.HideValueEnum.AssertEquals('1');
            308:
                Pg.HideValueEnum.AssertEquals(1);
            309:
                Pg.HideValueEnum.AssertEquals('');
            310:
                Pg.HideValueEnum.AssertEquals('One');
            311:
                Pg.HideValueText.AssertEquals('0');
            312:
                Pg.HideValueText.AssertEquals('Alpha');
            313:
                Pg.HideValueText.AssertEquals(0);
            314:
                Pg.HideValueText.AssertEquals(false);
            315:
                Pg.HideValueCode.AssertEquals('0');
            316:
                Pg.HideValueCode.AssertEquals('BETA');
            317:
                Pg.HideValueCode.AssertEquals(0);
            318:
                Pg.HideValueCode.AssertEquals(false);
            319:
                Pg.HideValueBool.AssertEquals('0');
            320:
                Pg.HideValueBool.AssertEquals('Yes');
        end;
    end;

    [TryFunction]
    local procedure Try9(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            321:
                Pg.HideValueDate.AssertEquals('0');
            322:
                Pg.HideValueBig.AssertEquals('0');
            323:
                Pg.HideValueTime.AssertEquals('0');
            324:
                Pg.HideValueDateTime.AssertEquals('0');
            325:
                Pg.HideValueGuid.AssertEquals('0');
            326:
                Pg.HideValueDur.AssertEquals('0');
            327:
                Shown := Pg.HideValueInt.Value();
            328:
                Pg.HideValueInt.AssertEquals('999+');
            329:
                Pg.HideValueInt.AssertEquals('1000');
            330:
                Pg.HideValueInt.AssertEquals(1000);
            331:
                Shown := Pg.HideValueOpt.Value();
            332:
                Pg.HideValueOpt.AssertEquals('999+');
            333:
                Pg.HideValueOpt.AssertEquals('1000');
            334:
                Pg.HideValueOpt.AssertEquals(1000);
            335:
                Shown := Pg.HideValueEnum.Value();
            336:
                Pg.HideValueEnum.AssertEquals('999+');
            337:
                Pg.HideValueEnum.AssertEquals('1000');
            338:
                Pg.HideValueEnum.AssertEquals(1000);
            339:
                Shown := Format(Pg.FormatInt.AsInteger(), 0, 9);
            340:
                Shown := Format(Pg.FormatIntAuto.AsInteger(), 0, 9);
            341:
                Shown := Format(Pg.FormatIntFld.AsInteger(), 0, 9);
            342:
                Shown := Format(Pg.FormatOpt.AsInteger(), 0, 9);
            343:
                Shown := Format(Pg.FormatDec.AsInteger(), 0, 9);
            344:
                Shown := Format(Pg.FormatDecPlaces.AsInteger(), 0, 9);
            345:
                Shown := Format(Pg.FormatBig.AsInteger(), 0, 9);
            346:
                Shown := Format(Pg.FormatInt.AsDecimal(), 0, 9);
            347:
                Shown := Format(Pg.FormatIntAuto.AsDecimal(), 0, 9);
            348:
                Shown := Format(Pg.FormatIntFld.AsDecimal(), 0, 9);
            349:
                Shown := Format(Pg.FormatOpt.AsDecimal(), 0, 9);
            350:
                Shown := Format(Pg.FormatDec.AsDecimal(), 0, 9);
            351:
                Shown := Format(Pg.FormatDecPlaces.AsDecimal(), 0, 9);
            352:
                Shown := Format(Pg.FormatBig.AsDecimal(), 0, 9);
            353:
                Shown := Format(Pg.FormatInt.AsBoolean(), 0, 9);
            354:
                Shown := Format(Pg.FormatIntAuto.AsBoolean(), 0, 9);
            355:
                Shown := Format(Pg.FormatIntFld.AsBoolean(), 0, 9);
            356:
                Shown := Format(Pg.FormatOpt.AsBoolean(), 0, 9);
            357:
                Shown := Format(Pg.FormatDec.AsBoolean(), 0, 9);
            358:
                Shown := Format(Pg.FormatDecPlaces.AsBoolean(), 0, 9);
            359:
                Shown := Format(Pg.FormatBig.AsBoolean(), 0, 9);
            360:
                Shown := Format(Pg.FormatInt.AsDate(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure Try10(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            361:
                Shown := Format(Pg.FormatIntAuto.AsDate(), 0, 9);
            362:
                Shown := Format(Pg.FormatIntFld.AsDate(), 0, 9);
            363:
                Shown := Format(Pg.FormatOpt.AsDate(), 0, 9);
            364:
                Shown := Format(Pg.FormatDec.AsDate(), 0, 9);
            365:
                Shown := Format(Pg.FormatDecPlaces.AsDate(), 0, 9);
            366:
                Shown := Format(Pg.FormatBig.AsDate(), 0, 9);
            367:
                Shown := Format(Pg.FormatInt.AsTime(), 0, 9);
            368:
                Shown := Format(Pg.FormatIntAuto.AsTime(), 0, 9);
            369:
                Shown := Format(Pg.FormatIntFld.AsTime(), 0, 9);
            370:
                Shown := Format(Pg.FormatOpt.AsTime(), 0, 9);
            371:
                Shown := Format(Pg.FormatDec.AsTime(), 0, 9);
            372:
                Shown := Format(Pg.FormatDecPlaces.AsTime(), 0, 9);
            373:
                Shown := Format(Pg.FormatBig.AsTime(), 0, 9);
            374:
                Pg.FormatInt.AssertEquals('0');
            375:
                Pg.FormatInt.AssertEquals('1');
            376:
                Pg.FormatInt.AssertEquals(1);
            377:
                Pg.FormatInt.AssertEquals('');
            378:
                Pg.FormatIntAuto.AssertEquals('0');
            379:
                Pg.FormatIntAuto.AssertEquals('1');
            380:
                Pg.FormatIntAuto.AssertEquals(1);
            381:
                Pg.FormatIntAuto.AssertEquals('');
            382:
                Pg.FormatIntFld.AssertEquals('0');
            383:
                Pg.FormatIntFld.AssertEquals('1');
            384:
                Pg.FormatIntFld.AssertEquals(1);
            385:
                Pg.FormatIntFld.AssertEquals('');
            386:
                Pg.FormatOpt.AssertEquals('0');
            387:
                Pg.FormatOpt.AssertEquals('1');
            388:
                Pg.FormatOpt.AssertEquals(1);
            389:
                Pg.FormatOpt.AssertEquals('');
            390:
                Pg.FormatOpt.AssertEquals('One');
            391:
                Pg.FormatBig.AssertEquals('0');
            392:
                Shown := Pg.FormatInt.Value();
            393:
                Pg.FormatInt.AssertEquals('999+');
            394:
                Pg.FormatInt.AssertEquals('1000');
            395:
                Pg.FormatInt.AssertEquals(1000);
            396:
                Shown := Pg.FormatIntAuto.Value();
            397:
                Pg.FormatIntAuto.AssertEquals('999+');
            398:
                Pg.FormatIntAuto.AssertEquals('1000');
            399:
                Pg.FormatIntAuto.AssertEquals(1000);
            400:
                Shown := Pg.FormatIntFld.Value();
        end;
    end;

    [TryFunction]
    local procedure Try11(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            401:
                Pg.FormatIntFld.AssertEquals('999+');
            402:
                Pg.FormatIntFld.AssertEquals('1000');
            403:
                Pg.FormatIntFld.AssertEquals(1000);
            404:
                Shown := Pg.FormatOpt.Value();
            405:
                Pg.FormatOpt.AssertEquals('999+');
            406:
                Pg.FormatOpt.AssertEquals('1000');
            407:
                Pg.FormatOpt.AssertEquals(1000);
            408:
                Shown := Format(Pg.ExtVariableText.AsInteger(), 0, 9);
            409:
                Shown := Format(Pg.ExtVariableCode.AsInteger(), 0, 9);
            410:
                Shown := Format(Pg.ExtVariableInt.AsInteger(), 0, 9);
            411:
                Shown := Format(Pg.ExtVariableOpt.AsInteger(), 0, 9);
            412:
                Shown := Format(Pg.ExtVariableEnum.AsInteger(), 0, 9);
            413:
                Shown := Format(Pg.ExtVariableDec.AsInteger(), 0, 9);
            414:
                Shown := Format(Pg.ExtVariableBool.AsInteger(), 0, 9);
            415:
                Shown := Format(Pg.ExtVariableDate.AsInteger(), 0, 9);
            416:
                Shown := Format(Pg.ExtVariableBig.AsInteger(), 0, 9);
            417:
                Shown := Format(Pg.ExtVariableTime.AsInteger(), 0, 9);
            418:
                Shown := Format(Pg.ExtVariableDateTime.AsInteger(), 0, 9);
            419:
                Shown := Format(Pg.ExtVariableGuid.AsInteger(), 0, 9);
            420:
                Shown := Format(Pg.ExtVariableDur.AsInteger(), 0, 9);
            421:
                Shown := Format(Pg.ExtVariableText.AsDecimal(), 0, 9);
            422:
                Shown := Format(Pg.ExtVariableCode.AsDecimal(), 0, 9);
            423:
                Shown := Format(Pg.ExtVariableInt.AsDecimal(), 0, 9);
            424:
                Shown := Format(Pg.ExtVariableOpt.AsDecimal(), 0, 9);
            425:
                Shown := Format(Pg.ExtVariableEnum.AsDecimal(), 0, 9);
            426:
                Shown := Format(Pg.ExtVariableDec.AsDecimal(), 0, 9);
            427:
                Shown := Format(Pg.ExtVariableBool.AsDecimal(), 0, 9);
            428:
                Shown := Format(Pg.ExtVariableDate.AsDecimal(), 0, 9);
            429:
                Shown := Format(Pg.ExtVariableBig.AsDecimal(), 0, 9);
            430:
                Shown := Format(Pg.ExtVariableTime.AsDecimal(), 0, 9);
            431:
                Shown := Format(Pg.ExtVariableDateTime.AsDecimal(), 0, 9);
            432:
                Shown := Format(Pg.ExtVariableGuid.AsDecimal(), 0, 9);
            433:
                Shown := Format(Pg.ExtVariableDur.AsDecimal(), 0, 9);
            434:
                Shown := Format(Pg.ExtVariableText.AsBoolean(), 0, 9);
            435:
                Shown := Format(Pg.ExtVariableCode.AsBoolean(), 0, 9);
            436:
                Shown := Format(Pg.ExtVariableInt.AsBoolean(), 0, 9);
            437:
                Shown := Format(Pg.ExtVariableOpt.AsBoolean(), 0, 9);
            438:
                Shown := Format(Pg.ExtVariableEnum.AsBoolean(), 0, 9);
            439:
                Shown := Format(Pg.ExtVariableDec.AsBoolean(), 0, 9);
            440:
                Shown := Format(Pg.ExtVariableBool.AsBoolean(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure Try12(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            441:
                Shown := Format(Pg.ExtVariableDate.AsBoolean(), 0, 9);
            442:
                Shown := Format(Pg.ExtVariableBig.AsBoolean(), 0, 9);
            443:
                Shown := Format(Pg.ExtVariableTime.AsBoolean(), 0, 9);
            444:
                Shown := Format(Pg.ExtVariableDateTime.AsBoolean(), 0, 9);
            445:
                Shown := Format(Pg.ExtVariableGuid.AsBoolean(), 0, 9);
            446:
                Shown := Format(Pg.ExtVariableDur.AsBoolean(), 0, 9);
            447:
                Shown := Format(Pg.ExtVariableText.AsDate(), 0, 9);
            448:
                Shown := Format(Pg.ExtVariableCode.AsDate(), 0, 9);
            449:
                Shown := Format(Pg.ExtVariableInt.AsDate(), 0, 9);
            450:
                Shown := Format(Pg.ExtVariableOpt.AsDate(), 0, 9);
            451:
                Shown := Format(Pg.ExtVariableEnum.AsDate(), 0, 9);
            452:
                Shown := Format(Pg.ExtVariableDec.AsDate(), 0, 9);
            453:
                Shown := Format(Pg.ExtVariableBool.AsDate(), 0, 9);
            454:
                Shown := Format(Pg.ExtVariableDate.AsDate(), 0, 9);
            455:
                Shown := Format(Pg.ExtVariableBig.AsDate(), 0, 9);
            456:
                Shown := Format(Pg.ExtVariableTime.AsDate(), 0, 9);
            457:
                Shown := Format(Pg.ExtVariableDateTime.AsDate(), 0, 9);
            458:
                Shown := Format(Pg.ExtVariableGuid.AsDate(), 0, 9);
            459:
                Shown := Format(Pg.ExtVariableDur.AsDate(), 0, 9);
            460:
                Shown := Format(Pg.ExtVariableText.AsTime(), 0, 9);
            461:
                Shown := Format(Pg.ExtVariableCode.AsTime(), 0, 9);
            462:
                Shown := Format(Pg.ExtVariableInt.AsTime(), 0, 9);
            463:
                Shown := Format(Pg.ExtVariableOpt.AsTime(), 0, 9);
            464:
                Shown := Format(Pg.ExtVariableEnum.AsTime(), 0, 9);
            465:
                Shown := Format(Pg.ExtVariableDec.AsTime(), 0, 9);
            466:
                Shown := Format(Pg.ExtVariableBool.AsTime(), 0, 9);
            467:
                Shown := Format(Pg.ExtVariableDate.AsTime(), 0, 9);
            468:
                Shown := Format(Pg.ExtVariableBig.AsTime(), 0, 9);
            469:
                Shown := Format(Pg.ExtVariableTime.AsTime(), 0, 9);
            470:
                Shown := Format(Pg.ExtVariableDateTime.AsTime(), 0, 9);
            471:
                Shown := Format(Pg.ExtVariableGuid.AsTime(), 0, 9);
            472:
                Shown := Format(Pg.ExtVariableDur.AsTime(), 0, 9);
            473:
                Pg.ExtVariableInt.AssertEquals('0');
            474:
                Pg.ExtVariableInt.AssertEquals('1');
            475:
                Pg.ExtVariableInt.AssertEquals(1);
            476:
                Pg.ExtVariableInt.AssertEquals('');
            477:
                Pg.ExtVariableOpt.AssertEquals('0');
            478:
                Pg.ExtVariableOpt.AssertEquals('1');
            479:
                Pg.ExtVariableOpt.AssertEquals(1);
            480:
                Pg.ExtVariableOpt.AssertEquals('');
        end;
    end;

    [TryFunction]
    local procedure Try13(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            481:
                Pg.ExtVariableOpt.AssertEquals('One');
            482:
                Pg.ExtVariableEnum.AssertEquals('0');
            483:
                Pg.ExtVariableEnum.AssertEquals('1');
            484:
                Pg.ExtVariableEnum.AssertEquals(1);
            485:
                Pg.ExtVariableEnum.AssertEquals('');
            486:
                Pg.ExtVariableEnum.AssertEquals('One');
            487:
                Pg.ExtVariableDec.AssertEquals('0');
            488:
                Pg.ExtVariableDec.AssertEquals(1.5);
            489:
                Pg.ExtVariableText.AssertEquals('0');
            490:
                Pg.ExtVariableText.AssertEquals('Alpha');
            491:
                Pg.ExtVariableText.AssertEquals(0);
            492:
                Pg.ExtVariableText.AssertEquals(false);
            493:
                Pg.ExtVariableCode.AssertEquals('0');
            494:
                Pg.ExtVariableCode.AssertEquals('BETA');
            495:
                Pg.ExtVariableCode.AssertEquals(0);
            496:
                Pg.ExtVariableCode.AssertEquals(false);
            497:
                Pg.ExtVariableBool.AssertEquals('0');
            498:
                Pg.ExtVariableBool.AssertEquals('Yes');
            499:
                Pg.ExtVariableDate.AssertEquals('0');
            500:
                Pg.ExtVariableBig.AssertEquals('0');
            501:
                Pg.ExtVariableTime.AssertEquals('0');
            502:
                Pg.ExtVariableDateTime.AssertEquals('0');
            503:
                Pg.ExtVariableGuid.AssertEquals('0');
            504:
                Pg.ExtVariableDur.AssertEquals('0');
            505:
                Shown := Pg.ExtVariableInt.Value();
            506:
                Pg.ExtVariableInt.AssertEquals('999+');
            507:
                Pg.ExtVariableInt.AssertEquals('1000');
            508:
                Pg.ExtVariableInt.AssertEquals(1000);
            509:
                Shown := Pg.ExtVariableOpt.Value();
            510:
                Pg.ExtVariableOpt.AssertEquals('999+');
            511:
                Pg.ExtVariableOpt.AssertEquals('1000');
            512:
                Pg.ExtVariableOpt.AssertEquals(1000);
            513:
                Shown := Pg.ExtVariableEnum.Value();
            514:
                Pg.ExtVariableEnum.AssertEquals('999+');
            515:
                Pg.ExtVariableEnum.AssertEquals('1000');
            516:
                Pg.ExtVariableEnum.AssertEquals(1000);
            517:
                Shown := Pg.ExpressionText.Value();
            518:
                Shown := Pg.ExpressionCode.Value();
            519:
                Shown := Pg.ExpressionDec.Value();
            520:
                Shown := Pg.ExpressionBool.Value();
        end;
    end;

    [TryFunction]
    local procedure Try14(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            521:
                Shown := Pg.ExpressionDate.Value();
            522:
                Shown := Pg.ExpressionBig.Value();
            523:
                Shown := Pg.ExpressionTime.Value();
            524:
                Shown := Pg.ExpressionDateTime.Value();
            525:
                Shown := Pg.ExpressionGuid.Value();
            526:
                Shown := Pg.ExpressionDur.Value();
            527:
                Pg.ExpressionText.AssertEquals('');
            528:
                Pg.ExpressionText.AssertEquals(1000);
            529:
                Pg.ExpressionCode.AssertEquals('');
            530:
                Pg.ExpressionDec.AssertEquals('');
            531:
                Pg.ExpressionBool.AssertEquals('');
            532:
                Pg.ExpressionDate.AssertEquals('');
            533:
                Pg.ExpressionBig.AssertEquals('');
            534:
                Pg.ExpressionTime.AssertEquals('');
            535:
                Pg.ExpressionDateTime.AssertEquals('');
            536:
                Pg.ExpressionGuid.AssertEquals('');
            537:
                Pg.ExpressionDur.AssertEquals('');
            538:
                Shown := Pg.FlowFieldText.Value();
            539:
                Shown := Pg.FlowFieldCode.Value();
            540:
                Shown := Pg.FlowFieldDec.Value();
            541:
                Shown := Pg.FlowFieldBool.Value();
            542:
                Shown := Pg.FlowFieldDate.Value();
            543:
                Shown := Pg.FlowFieldBig.Value();
            544:
                Shown := Pg.FlowFieldTime.Value();
            545:
                Shown := Pg.FlowFieldDateTime.Value();
            546:
                Shown := Pg.FlowFieldGuid.Value();
            547:
                Shown := Pg.FlowFieldDur.Value();
            548:
                Pg.FlowFieldText.AssertEquals('');
            549:
                Pg.FlowFieldText.AssertEquals(1000);
            550:
                Pg.FlowFieldCode.AssertEquals('');
            551:
                Pg.FlowFieldDec.AssertEquals('');
            552:
                Pg.FlowFieldBool.AssertEquals('');
            553:
                Pg.FlowFieldDate.AssertEquals('');
            554:
                Pg.FlowFieldBig.AssertEquals('');
            555:
                Pg.FlowFieldTime.AssertEquals('');
            556:
                Pg.FlowFieldDateTime.AssertEquals('');
            557:
                Pg.FlowFieldGuid.AssertEquals('');
            558:
                Pg.FlowFieldDur.AssertEquals('');
            559:
                Shown := Pg.HideValueText.Value();
            560:
                Shown := Pg.HideValueCode.Value();
        end;
    end;

    [TryFunction]
    local procedure Try15(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            561:
                Shown := Pg.HideValueDec.Value();
            562:
                Shown := Pg.HideValueBool.Value();
            563:
                Shown := Pg.HideValueDate.Value();
            564:
                Shown := Pg.HideValueBig.Value();
            565:
                Shown := Pg.HideValueTime.Value();
            566:
                Shown := Pg.HideValueDateTime.Value();
            567:
                Shown := Pg.HideValueGuid.Value();
            568:
                Shown := Pg.HideValueDur.Value();
            569:
                Pg.HideValueText.AssertEquals('');
            570:
                Pg.HideValueText.AssertEquals(1000);
            571:
                Pg.HideValueCode.AssertEquals('');
            572:
                Pg.HideValueDec.AssertEquals('0');
            573:
                Pg.HideValueDec.AssertEquals('');
            574:
                Pg.HideValueBool.AssertEquals('');
            575:
                Pg.HideValueDate.AssertEquals('');
            576:
                Pg.HideValueBig.AssertEquals('');
            577:
                Pg.HideValueTime.AssertEquals('');
            578:
                Pg.HideValueDateTime.AssertEquals('');
            579:
                Pg.HideValueGuid.AssertEquals('');
            580:
                Pg.HideValueDur.AssertEquals('');
            581:
                Shown := Pg.FormatDec.Value();
            582:
                Shown := Pg.FormatBig.Value();
            583:
                Pg.FormatDec.AssertEquals('0');
            584:
                Pg.FormatDec.AssertEquals('');
            585:
                Pg.FormatBig.AssertEquals('');
            586:
                Shown := Pg.FormatDecPlaces.Value();
            587:
                Pg.FormatDecPlaces.AssertEquals('0');
            588:
                Pg.FormatDecPlaces.AssertEquals('');
            589:
                Shown := Pg.ExtVariableText.Value();
            590:
                Shown := Pg.ExtVariableCode.Value();
            591:
                Shown := Pg.ExtVariableDec.Value();
            592:
                Shown := Pg.ExtVariableBool.Value();
            593:
                Shown := Pg.ExtVariableDate.Value();
            594:
                Shown := Pg.ExtVariableBig.Value();
            595:
                Shown := Pg.ExtVariableTime.Value();
            596:
                Shown := Pg.ExtVariableDateTime.Value();
            597:
                Shown := Pg.ExtVariableGuid.Value();
            598:
                Shown := Pg.ExtVariableDur.Value();
            599:
                Pg.ExtVariableText.AssertEquals('');
            600:
                Pg.ExtVariableText.AssertEquals(1000);
        end;
    end;

    [TryFunction]
    local procedure Try16(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            601:
                Pg.ExtVariableCode.AssertEquals('');
            602:
                Pg.ExtVariableDec.AssertEquals('');
            603:
                Pg.ExtVariableBool.AssertEquals('');
            604:
                Pg.ExtVariableDate.AssertEquals('');
            605:
                Pg.ExtVariableBig.AssertEquals('');
            606:
                Pg.ExtVariableTime.AssertEquals('');
            607:
                Pg.ExtVariableDateTime.AssertEquals('');
            608:
                Pg.ExtVariableGuid.AssertEquals('');
            609:
                Pg.ExtVariableDur.AssertEquals('');
            610:
                Shown := Pg.OpenVariableText.Value();
            611:
                Shown := Format(Pg.OpenVariableText.AsInteger(), 0, 9);
            612:
                Shown := Format(Pg.OpenVariableText.AsBoolean(), 0, 9);
            613:
                Shown := Pg.OpenVariableCode.Value();
            614:
                Shown := Format(Pg.OpenVariableCode.AsInteger(), 0, 9);
            615:
                Shown := Format(Pg.OpenVariableCode.AsBoolean(), 0, 9);
            616:
                Shown := Pg.OpenVariableInt.Value();
            617:
                Shown := Format(Pg.OpenVariableInt.AsInteger(), 0, 9);
            618:
                Shown := Format(Pg.OpenVariableInt.AsBoolean(), 0, 9);
            619:
                Shown := Pg.OpenVariableOpt.Value();
            620:
                Shown := Format(Pg.OpenVariableOpt.AsInteger(), 0, 9);
            621:
                Shown := Format(Pg.OpenVariableOpt.AsBoolean(), 0, 9);
            622:
                Shown := Pg.OpenVariableEnum.Value();
            623:
                Shown := Format(Pg.OpenVariableEnum.AsInteger(), 0, 9);
            624:
                Shown := Format(Pg.OpenVariableEnum.AsBoolean(), 0, 9);
            625:
                Shown := Pg.OpenVariableDec.Value();
            626:
                Shown := Format(Pg.OpenVariableDec.AsInteger(), 0, 9);
            627:
                Shown := Format(Pg.OpenVariableDec.AsBoolean(), 0, 9);
            628:
                Shown := Pg.OpenVariableBool.Value();
            629:
                Shown := Format(Pg.OpenVariableBool.AsInteger(), 0, 9);
            630:
                Shown := Format(Pg.OpenVariableBool.AsBoolean(), 0, 9);
            631:
                Shown := Pg.OpenVariableDate.Value();
            632:
                Shown := Format(Pg.OpenVariableDate.AsInteger(), 0, 9);
            633:
                Shown := Format(Pg.OpenVariableDate.AsBoolean(), 0, 9);
            634:
                Shown := Pg.OpenVariableBig.Value();
            635:
                Shown := Format(Pg.OpenVariableBig.AsInteger(), 0, 9);
            636:
                Shown := Format(Pg.OpenVariableBig.AsBoolean(), 0, 9);
            637:
                Shown := Pg.OpenVariableTime.Value();
            638:
                Shown := Format(Pg.OpenVariableTime.AsInteger(), 0, 9);
            639:
                Shown := Format(Pg.OpenVariableTime.AsBoolean(), 0, 9);
            640:
                Shown := Pg.OpenVariableDateTime.Value();
        end;
    end;

    [TryFunction]
    local procedure Try17(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            641:
                Shown := Format(Pg.OpenVariableDateTime.AsInteger(), 0, 9);
            642:
                Shown := Format(Pg.OpenVariableDateTime.AsBoolean(), 0, 9);
            643:
                Shown := Pg.OpenVariableGuid.Value();
            644:
                Shown := Format(Pg.OpenVariableGuid.AsInteger(), 0, 9);
            645:
                Shown := Format(Pg.OpenVariableGuid.AsBoolean(), 0, 9);
            646:
                Shown := Pg.OpenVariableDur.Value();
            647:
                Shown := Format(Pg.OpenVariableDur.AsInteger(), 0, 9);
            648:
                Shown := Format(Pg.OpenVariableDur.AsBoolean(), 0, 9);
            649:
                Shown := Format(Pg.OpenVariableText.AsDecimal(), 0, 9);
            650:
                Shown := Format(Pg.OpenVariableText.AsDate(), 0, 9);
            651:
                Shown := Format(Pg.OpenVariableText.AsTime(), 0, 9);
            652:
                Shown := Format(Pg.OpenVariableCode.AsDecimal(), 0, 9);
            653:
                Shown := Format(Pg.OpenVariableCode.AsDate(), 0, 9);
            654:
                Shown := Format(Pg.OpenVariableCode.AsTime(), 0, 9);
            655:
                Shown := Format(Pg.OpenVariableInt.AsDecimal(), 0, 9);
            656:
                Shown := Format(Pg.OpenVariableInt.AsDate(), 0, 9);
            657:
                Shown := Format(Pg.OpenVariableInt.AsTime(), 0, 9);
            658:
                Shown := Format(Pg.OpenVariableOpt.AsDecimal(), 0, 9);
            659:
                Shown := Format(Pg.OpenVariableOpt.AsDate(), 0, 9);
            660:
                Shown := Format(Pg.OpenVariableOpt.AsTime(), 0, 9);
            661:
                Shown := Format(Pg.OpenVariableEnum.AsDecimal(), 0, 9);
            662:
                Shown := Format(Pg.OpenVariableEnum.AsDate(), 0, 9);
            663:
                Shown := Format(Pg.OpenVariableEnum.AsTime(), 0, 9);
            664:
                Shown := Format(Pg.OpenVariableDec.AsDecimal(), 0, 9);
            665:
                Shown := Format(Pg.OpenVariableDec.AsDate(), 0, 9);
            666:
                Shown := Format(Pg.OpenVariableDec.AsTime(), 0, 9);
            667:
                Shown := Format(Pg.OpenVariableBool.AsDecimal(), 0, 9);
            668:
                Shown := Format(Pg.OpenVariableBool.AsDate(), 0, 9);
            669:
                Shown := Format(Pg.OpenVariableBool.AsTime(), 0, 9);
            670:
                Shown := Format(Pg.OpenVariableDate.AsDecimal(), 0, 9);
            671:
                Shown := Format(Pg.OpenVariableDate.AsDate(), 0, 9);
            672:
                Shown := Format(Pg.OpenVariableDate.AsTime(), 0, 9);
            673:
                Shown := Format(Pg.OpenVariableBig.AsDecimal(), 0, 9);
            674:
                Shown := Format(Pg.OpenVariableBig.AsDate(), 0, 9);
            675:
                Shown := Format(Pg.OpenVariableBig.AsTime(), 0, 9);
            676:
                Shown := Format(Pg.OpenVariableTime.AsDecimal(), 0, 9);
            677:
                Shown := Format(Pg.OpenVariableTime.AsDate(), 0, 9);
            678:
                Shown := Format(Pg.OpenVariableTime.AsTime(), 0, 9);
            679:
                Shown := Format(Pg.OpenVariableDateTime.AsDecimal(), 0, 9);
            680:
                Shown := Format(Pg.OpenVariableDateTime.AsDate(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure Try18(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            681:
                Shown := Format(Pg.OpenVariableDateTime.AsTime(), 0, 9);
            682:
                Shown := Format(Pg.OpenVariableGuid.AsDecimal(), 0, 9);
            683:
                Shown := Format(Pg.OpenVariableGuid.AsDate(), 0, 9);
            684:
                Shown := Format(Pg.OpenVariableGuid.AsTime(), 0, 9);
            685:
                Shown := Format(Pg.OpenVariableDur.AsDecimal(), 0, 9);
            686:
                Shown := Format(Pg.OpenVariableDur.AsDate(), 0, 9);
            687:
                Shown := Format(Pg.OpenVariableDur.AsTime(), 0, 9);
            688:
                Pg.OpenVariableText.AssertEquals('0');
            689:
                Pg.OpenVariableText.AssertEquals('');
            690:
                Pg.OpenVariableText.AssertEquals(1000);
            691:
                Pg.OpenVariableCode.AssertEquals('0');
            692:
                Pg.OpenVariableCode.AssertEquals('');
            693:
                Pg.OpenVariableInt.AssertEquals('0');
            694:
                Pg.OpenVariableInt.AssertEquals('');
            695:
                Pg.OpenVariableOpt.AssertEquals('0');
            696:
                Pg.OpenVariableOpt.AssertEquals('');
            697:
                Pg.OpenVariableEnum.AssertEquals('0');
            698:
                Pg.OpenVariableEnum.AssertEquals('');
            699:
                Pg.OpenVariableDec.AssertEquals('0');
            700:
                Pg.OpenVariableDec.AssertEquals('');
            701:
                Pg.OpenVariableBool.AssertEquals('0');
            702:
                Pg.OpenVariableBool.AssertEquals('');
            703:
                Pg.OpenVariableDate.AssertEquals('0');
            704:
                Pg.OpenVariableDate.AssertEquals('');
            705:
                Pg.OpenVariableBig.AssertEquals('0');
            706:
                Pg.OpenVariableBig.AssertEquals('');
            707:
                Pg.OpenVariableTime.AssertEquals('0');
            708:
                Pg.OpenVariableTime.AssertEquals('');
            709:
                Pg.OpenVariableDateTime.AssertEquals('0');
            710:
                Pg.OpenVariableDateTime.AssertEquals('');
            711:
                Pg.OpenVariableGuid.AssertEquals('0');
            712:
                Pg.OpenVariableGuid.AssertEquals('');
            713:
                Pg.OpenVariableDur.AssertEquals('0');
            714:
                Pg.OpenVariableDur.AssertEquals('');
            715:
                Pg.OpenVariableInt.AssertEquals(1000);
            716:
                Pg.OpenVariableOpt.AssertEquals(1000);
            717:
                Shown := Pg.OpenExpressionText.Value();
            718:
                Shown := Format(Pg.OpenExpressionText.AsInteger(), 0, 9);
            719:
                Shown := Format(Pg.OpenExpressionText.AsBoolean(), 0, 9);
            720:
                Shown := Pg.OpenExpressionCode.Value();
        end;
    end;

    [TryFunction]
    local procedure Try19(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            721:
                Shown := Format(Pg.OpenExpressionCode.AsInteger(), 0, 9);
            722:
                Shown := Format(Pg.OpenExpressionCode.AsBoolean(), 0, 9);
            723:
                Shown := Pg.OpenExpressionInt.Value();
            724:
                Shown := Format(Pg.OpenExpressionInt.AsInteger(), 0, 9);
            725:
                Shown := Format(Pg.OpenExpressionInt.AsBoolean(), 0, 9);
            726:
                Shown := Pg.OpenExpressionOpt.Value();
            727:
                Shown := Format(Pg.OpenExpressionOpt.AsInteger(), 0, 9);
            728:
                Shown := Format(Pg.OpenExpressionOpt.AsBoolean(), 0, 9);
            729:
                Shown := Pg.OpenExpressionEnum.Value();
            730:
                Shown := Format(Pg.OpenExpressionEnum.AsInteger(), 0, 9);
            731:
                Shown := Format(Pg.OpenExpressionEnum.AsBoolean(), 0, 9);
            732:
                Shown := Pg.OpenExpressionDec.Value();
            733:
                Shown := Format(Pg.OpenExpressionDec.AsInteger(), 0, 9);
            734:
                Shown := Format(Pg.OpenExpressionDec.AsBoolean(), 0, 9);
            735:
                Shown := Pg.OpenExpressionBool.Value();
            736:
                Shown := Format(Pg.OpenExpressionBool.AsInteger(), 0, 9);
            737:
                Shown := Format(Pg.OpenExpressionBool.AsBoolean(), 0, 9);
            738:
                Shown := Pg.OpenExpressionDate.Value();
            739:
                Shown := Format(Pg.OpenExpressionDate.AsInteger(), 0, 9);
            740:
                Shown := Format(Pg.OpenExpressionDate.AsBoolean(), 0, 9);
            741:
                Shown := Pg.OpenExpressionBig.Value();
            742:
                Shown := Format(Pg.OpenExpressionBig.AsInteger(), 0, 9);
            743:
                Shown := Format(Pg.OpenExpressionBig.AsBoolean(), 0, 9);
            744:
                Shown := Pg.OpenExpressionTime.Value();
            745:
                Shown := Format(Pg.OpenExpressionTime.AsInteger(), 0, 9);
            746:
                Shown := Format(Pg.OpenExpressionTime.AsBoolean(), 0, 9);
            747:
                Shown := Pg.OpenExpressionDateTime.Value();
            748:
                Shown := Format(Pg.OpenExpressionDateTime.AsInteger(), 0, 9);
            749:
                Shown := Format(Pg.OpenExpressionDateTime.AsBoolean(), 0, 9);
            750:
                Shown := Pg.OpenExpressionGuid.Value();
            751:
                Shown := Format(Pg.OpenExpressionGuid.AsInteger(), 0, 9);
            752:
                Shown := Format(Pg.OpenExpressionGuid.AsBoolean(), 0, 9);
            753:
                Shown := Pg.OpenExpressionDur.Value();
            754:
                Shown := Format(Pg.OpenExpressionDur.AsInteger(), 0, 9);
            755:
                Shown := Format(Pg.OpenExpressionDur.AsBoolean(), 0, 9);
            756:
                Shown := Format(Pg.OpenExpressionText.AsDecimal(), 0, 9);
            757:
                Shown := Format(Pg.OpenExpressionText.AsDate(), 0, 9);
            758:
                Shown := Format(Pg.OpenExpressionText.AsTime(), 0, 9);
            759:
                Shown := Format(Pg.OpenExpressionCode.AsDecimal(), 0, 9);
            760:
                Shown := Format(Pg.OpenExpressionCode.AsDate(), 0, 9);
        end;
    end;

    [TryFunction]
    local procedure Try20(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            761:
                Shown := Format(Pg.OpenExpressionCode.AsTime(), 0, 9);
            762:
                Shown := Format(Pg.OpenExpressionInt.AsDecimal(), 0, 9);
            763:
                Shown := Format(Pg.OpenExpressionInt.AsDate(), 0, 9);
            764:
                Shown := Format(Pg.OpenExpressionInt.AsTime(), 0, 9);
            765:
                Shown := Format(Pg.OpenExpressionOpt.AsDecimal(), 0, 9);
            766:
                Shown := Format(Pg.OpenExpressionOpt.AsDate(), 0, 9);
            767:
                Shown := Format(Pg.OpenExpressionOpt.AsTime(), 0, 9);
            768:
                Shown := Format(Pg.OpenExpressionEnum.AsDecimal(), 0, 9);
            769:
                Shown := Format(Pg.OpenExpressionEnum.AsDate(), 0, 9);
            770:
                Shown := Format(Pg.OpenExpressionEnum.AsTime(), 0, 9);
            771:
                Shown := Format(Pg.OpenExpressionDec.AsDecimal(), 0, 9);
            772:
                Shown := Format(Pg.OpenExpressionDec.AsDate(), 0, 9);
            773:
                Shown := Format(Pg.OpenExpressionDec.AsTime(), 0, 9);
            774:
                Shown := Format(Pg.OpenExpressionBool.AsDecimal(), 0, 9);
            775:
                Shown := Format(Pg.OpenExpressionBool.AsDate(), 0, 9);
            776:
                Shown := Format(Pg.OpenExpressionBool.AsTime(), 0, 9);
            777:
                Shown := Format(Pg.OpenExpressionDate.AsDecimal(), 0, 9);
            778:
                Shown := Format(Pg.OpenExpressionDate.AsDate(), 0, 9);
            779:
                Shown := Format(Pg.OpenExpressionDate.AsTime(), 0, 9);
            780:
                Shown := Format(Pg.OpenExpressionBig.AsDecimal(), 0, 9);
            781:
                Shown := Format(Pg.OpenExpressionBig.AsDate(), 0, 9);
            782:
                Shown := Format(Pg.OpenExpressionBig.AsTime(), 0, 9);
            783:
                Shown := Format(Pg.OpenExpressionTime.AsDecimal(), 0, 9);
            784:
                Shown := Format(Pg.OpenExpressionTime.AsDate(), 0, 9);
            785:
                Shown := Format(Pg.OpenExpressionTime.AsTime(), 0, 9);
            786:
                Shown := Format(Pg.OpenExpressionDateTime.AsDecimal(), 0, 9);
            787:
                Shown := Format(Pg.OpenExpressionDateTime.AsDate(), 0, 9);
            788:
                Shown := Format(Pg.OpenExpressionDateTime.AsTime(), 0, 9);
            789:
                Shown := Format(Pg.OpenExpressionGuid.AsDecimal(), 0, 9);
            790:
                Shown := Format(Pg.OpenExpressionGuid.AsDate(), 0, 9);
            791:
                Shown := Format(Pg.OpenExpressionGuid.AsTime(), 0, 9);
            792:
                Shown := Format(Pg.OpenExpressionDur.AsDecimal(), 0, 9);
            793:
                Shown := Format(Pg.OpenExpressionDur.AsDate(), 0, 9);
            794:
                Shown := Format(Pg.OpenExpressionDur.AsTime(), 0, 9);
            795:
                Pg.OpenExpressionText.AssertEquals('0');
            796:
                Pg.OpenExpressionText.AssertEquals('');
            797:
                Pg.OpenExpressionText.AssertEquals(1000);
            798:
                Pg.OpenExpressionCode.AssertEquals('0');
            799:
                Pg.OpenExpressionCode.AssertEquals('');
            800:
                Pg.OpenExpressionInt.AssertEquals('0');
        end;
    end;

    [TryFunction]
    local procedure Try21(var Pg: TestPage "TP Cue Read Card"; Cell: Integer; var Shown: Text)
    begin
        Shown := 'equal';
        case Cell of
            801:
                Pg.OpenExpressionInt.AssertEquals('');
            802:
                Pg.OpenExpressionOpt.AssertEquals('0');
            803:
                Pg.OpenExpressionOpt.AssertEquals('');
            804:
                Pg.OpenExpressionEnum.AssertEquals('0');
            805:
                Pg.OpenExpressionEnum.AssertEquals('');
            806:
                Pg.OpenExpressionDec.AssertEquals('0');
            807:
                Pg.OpenExpressionDec.AssertEquals('');
            808:
                Pg.OpenExpressionBool.AssertEquals('0');
            809:
                Pg.OpenExpressionBool.AssertEquals('');
            810:
                Pg.OpenExpressionDate.AssertEquals('0');
            811:
                Pg.OpenExpressionDate.AssertEquals('');
            812:
                Pg.OpenExpressionBig.AssertEquals('0');
            813:
                Pg.OpenExpressionBig.AssertEquals('');
            814:
                Pg.OpenExpressionTime.AssertEquals('0');
            815:
                Pg.OpenExpressionTime.AssertEquals('');
            816:
                Pg.OpenExpressionDateTime.AssertEquals('0');
            817:
                Pg.OpenExpressionDateTime.AssertEquals('');
            818:
                Pg.OpenExpressionGuid.AssertEquals('0');
            819:
                Pg.OpenExpressionGuid.AssertEquals('');
            820:
                Pg.OpenExpressionDur.AssertEquals('0');
            821:
                Pg.OpenExpressionDur.AssertEquals('');
            822:
                Pg.OpenExpressionInt.AssertEquals(1000);
            823:
                Pg.OpenExpressionOpt.AssertEquals(1000);
        end;
    end;
}
