// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/
//   dev-itpro/developer/methods-auto/testfield/testfield-value-method (and AsInteger, AsDecimal, AsBoolean, AsDate, AsTime, AssertEquals)
// Scope: in-scope (Cloud-compatible); a cut of corpus PR 3315, TestCuePlaces.al and TestCuePlacesInParts.al: six types, fewer sources
// Fixtures used: Assert; BC versions: 27.5+
//
// Area: Value, AsInteger, AsDecimal, AsBoolean, AsDate, AsTime and AssertEquals of a control in a plain and a wide cuegroup of each page kind
// opened as a TestPage of its own, for thirteen types, by what the control shows (a field, a variable, an expression, a FlowField, on a
// Card and a List also a field and a variable of a page extension), with HideValue and with number formats, and by the row the page shows.
// Result: the value and its type alone decide, on every page kind and for every source: an Integer and an ordinal show themselves or `999+`, a
// Decimal its decimal places, every other type 0. Without a row each holds 0; after a filter took the row a number holds the empty text.
// OpenNew shows no row on a NavigatePage, a StandardDialog and a ConfirmationDialog; a Worksheet has no OpenNew.
// local object: the page kinds, the sources and properties of the controls are what is under test
enum 70150 "TP Cue Place Kind"
{
    Extensible = false;

    value(0; Zero) { }
    value(1; One) { }
    value(1000; Long) { }
}

table 70150 "TP Cue Place Row"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; "Part No."; Code[20]) { }
        field(10; TextValue; Text[30]) { }
        field(11; IntValue; Integer) { }
        field(12; OptValue; Option) { OptionMembers = Zero,One; }
        field(13; EnumValue; Enum "TP Cue Place Kind") { }
        field(14; DecValue; Decimal) { }
        field(15; DateValue; Date) { }
        field(30; IntBlank; Integer) { BlankNumbers = BlankPos; }
        field(40; TextFlow; Text[30]) { FieldClass = FlowField; CalcFormula = lookup("TP Cue Place Row".TextValue where("No." = field("No."))); }
        field(41; IntFlow; Integer) { FieldClass = FlowField; CalcFormula = lookup("TP Cue Place Row".IntValue where("No." = field("No."))); }
        field(42; OptFlow; Option) { OptionMembers = Zero,One; FieldClass = FlowField; CalcFormula = lookup("TP Cue Place Row".OptValue where("No." = field("No."))); }
        field(43; EnumFlow; Enum "TP Cue Place Kind") { FieldClass = FlowField; CalcFormula = lookup("TP Cue Place Row".EnumValue where("No." = field("No."))); }
        field(44; DecFlow; Decimal) { FieldClass = FlowField; CalcFormula = lookup("TP Cue Place Row".DecValue where("No." = field("No."))); }
        field(45; DateFlow; Date) { FieldClass = FlowField; CalcFormula = lookup("TP Cue Place Row".DateValue where("No." = field("No."))); }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 70102 "TP Cue In Card"
{
    PageType = Card;
    SourceTable = "TP Cue Place Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            cuegroup(PlainCues)
            {
                field(PFieldText; Rec.TextValue) { }
                field(PFieldInt; Rec.IntValue) { }
                field(PFieldOpt; Rec.OptValue) { }
                field(PFieldEnum; Rec.EnumValue) { }
                field(PFieldDec; Rec.DecValue) { }
                field(PFieldDate; Rec.DateValue) { }
                field(PVariableText; VarText) { }
                field(PVariableInt; VarInt) { }
                field(PVariableOpt; VarOpt) { }
                field(PVariableEnum; VarEnum) { }
                field(PVariableDec; VarDec) { }
                field(PVariableDate; VarDate) { }
                field(PFlowFieldText; Rec.TextFlow) { }
                field(PFlowFieldInt; Rec.IntFlow) { }
                field(PFlowFieldOpt; Rec.OptFlow) { }
                field(PFlowFieldEnum; Rec.EnumFlow) { }
                field(PFlowFieldDec; Rec.DecFlow) { }
                field(PFlowFieldDate; Rec.DateFlow) { }
                field(PHideValueText; Rec.TextValue) { HideValue = true; }
                field(PHideValueInt; Rec.IntValue) { HideValue = true; }
                field(PHideValueOpt; Rec.OptValue) { HideValue = true; }
                field(PHideValueEnum; Rec.EnumValue) { HideValue = true; }
                field(PHideValueDec; Rec.DecValue) { HideValue = true; }
                field(PHideValueDate; Rec.DateValue) { HideValue = true; }
                field(PFormatInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(PFormatIntAuto; Rec.IntValue) { AutoFormatType = 11; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(PFormatDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;
                field(WFieldText; Rec.TextValue) { }
                field(WFieldInt; Rec.IntValue) { }
                field(WFieldOpt; Rec.OptValue) { }
                field(WFieldEnum; Rec.EnumValue) { }
                field(WFieldDec; Rec.DecValue) { }
                field(WFieldDate; Rec.DateValue) { }
                field(WVariableText; VarText) { }
                field(WVariableInt; VarInt) { }
                field(WVariableOpt; VarOpt) { }
                field(WVariableEnum; VarEnum) { }
                field(WVariableDec; VarDec) { }
                field(WVariableDate; VarDate) { }
                field(WFlowFieldText; Rec.TextFlow) { }
                field(WFlowFieldInt; Rec.IntFlow) { }
                field(WFlowFieldOpt; Rec.OptFlow) { }
                field(WFlowFieldEnum; Rec.EnumFlow) { }
                field(WFlowFieldDec; Rec.DecFlow) { }
                field(WFlowFieldDate; Rec.DateFlow) { }
                field(WHideValueText; Rec.TextValue) { HideValue = true; }
                field(WHideValueInt; Rec.IntValue) { HideValue = true; }
                field(WHideValueOpt; Rec.OptValue) { HideValue = true; }
                field(WHideValueEnum; Rec.EnumValue) { HideValue = true; }
                field(WHideValueDec; Rec.DecValue) { HideValue = true; }
                field(WHideValueDate; Rec.DateValue) { HideValue = true; }
                field(WFormatInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(WFormatIntAuto; Rec.IntValue) { AutoFormatType = 11; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(WFormatDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        OpenedText := 'Alpha';
        OpenedInt := 1000;
        OpenedOpt := OpenedOpt::One;
        OpenedEnum := OpenedEnum::One;
        OpenedDec := 1.5;
        OpenedDate := 20260131D;
    end;

    trigger OnAfterGetRecord()
    begin
        VarText := Rec.TextValue;
        VarInt := Rec.IntValue;
        VarOpt := Rec.OptValue;
        VarEnum := Rec.EnumValue;
        VarDec := Rec.DecValue;
        VarDate := Rec.DateValue;
    end;

    var
        VarText, OpenedText: Text[30];
        VarInt, OpenedInt: Integer;
        VarOpt, OpenedOpt: Option Zero,One;
        VarEnum, OpenedEnum: Enum "TP Cue Place Kind";
        VarDec, OpenedDec: Decimal;
        VarDate, OpenedDate: Date;

    local procedure TextOf(): Text[30]
    begin
        exit(Rec.TextValue);
    end;

    local procedure IntOf(): Integer
    begin
        exit(Rec.IntValue);
    end;

    local procedure OptOf(): Option
    begin
        exit(Rec.OptValue);
    end;

    local procedure EnumOf(): Enum "TP Cue Place Kind"
    begin
        exit(Rec.EnumValue);
    end;

    local procedure DecOf(): Decimal
    begin
        exit(Rec.DecValue);
    end;

    local procedure DateOf(): Date
    begin
        exit(Rec.DateValue);
    end;
}

page 70103 "TP Cue In List"
{
    PageType = List;
    SourceTable = "TP Cue Place Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            cuegroup(PlainCues)
            {
                field(PFieldText; Rec.TextValue) { }
                field(PFieldInt; Rec.IntValue) { }
                field(PFieldOpt; Rec.OptValue) { }
                field(PFieldEnum; Rec.EnumValue) { }
                field(PFieldDec; Rec.DecValue) { }
                field(PFieldDate; Rec.DateValue) { }
                field(PVariableText; VarText) { }
                field(PVariableInt; VarInt) { }
                field(PVariableOpt; VarOpt) { }
                field(PVariableEnum; VarEnum) { }
                field(PVariableDec; VarDec) { }
                field(PVariableDate; VarDate) { }
                field(PFlowFieldText; Rec.TextFlow) { }
                field(PFlowFieldInt; Rec.IntFlow) { }
                field(PFlowFieldOpt; Rec.OptFlow) { }
                field(PFlowFieldEnum; Rec.EnumFlow) { }
                field(PFlowFieldDec; Rec.DecFlow) { }
                field(PFlowFieldDate; Rec.DateFlow) { }
                field(PHideValueText; Rec.TextValue) { HideValue = true; }
                field(PHideValueInt; Rec.IntValue) { HideValue = true; }
                field(PHideValueOpt; Rec.OptValue) { HideValue = true; }
                field(PHideValueEnum; Rec.EnumValue) { HideValue = true; }
                field(PHideValueDec; Rec.DecValue) { HideValue = true; }
                field(PHideValueDate; Rec.DateValue) { HideValue = true; }
                field(PFormatInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(PFormatIntAuto; Rec.IntValue) { AutoFormatType = 11; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(PFormatDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;
                field(WFieldText; Rec.TextValue) { }
                field(WFieldInt; Rec.IntValue) { }
                field(WFieldOpt; Rec.OptValue) { }
                field(WFieldEnum; Rec.EnumValue) { }
                field(WFieldDec; Rec.DecValue) { }
                field(WFieldDate; Rec.DateValue) { }
                field(WVariableText; VarText) { }
                field(WVariableInt; VarInt) { }
                field(WVariableOpt; VarOpt) { }
                field(WVariableEnum; VarEnum) { }
                field(WVariableDec; VarDec) { }
                field(WVariableDate; VarDate) { }
                field(WFlowFieldText; Rec.TextFlow) { }
                field(WFlowFieldInt; Rec.IntFlow) { }
                field(WFlowFieldOpt; Rec.OptFlow) { }
                field(WFlowFieldEnum; Rec.EnumFlow) { }
                field(WFlowFieldDec; Rec.DecFlow) { }
                field(WFlowFieldDate; Rec.DateFlow) { }
                field(WHideValueText; Rec.TextValue) { HideValue = true; }
                field(WHideValueInt; Rec.IntValue) { HideValue = true; }
                field(WHideValueOpt; Rec.OptValue) { HideValue = true; }
                field(WHideValueEnum; Rec.EnumValue) { HideValue = true; }
                field(WHideValueDec; Rec.DecValue) { HideValue = true; }
                field(WHideValueDate; Rec.DateValue) { HideValue = true; }
                field(WFormatInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(WFormatIntAuto; Rec.IntValue) { AutoFormatType = 11; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(WFormatDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        OpenedText := 'Alpha';
        OpenedInt := 1000;
        OpenedOpt := OpenedOpt::One;
        OpenedEnum := OpenedEnum::One;
        OpenedDec := 1.5;
        OpenedDate := 20260131D;
    end;

    trigger OnAfterGetRecord()
    begin
        VarText := Rec.TextValue;
        VarInt := Rec.IntValue;
        VarOpt := Rec.OptValue;
        VarEnum := Rec.EnumValue;
        VarDec := Rec.DecValue;
        VarDate := Rec.DateValue;
    end;

    var
        VarText, OpenedText: Text[30];
        VarInt, OpenedInt: Integer;
        VarOpt, OpenedOpt: Option Zero,One;
        VarEnum, OpenedEnum: Enum "TP Cue Place Kind";
        VarDec, OpenedDec: Decimal;
        VarDate, OpenedDate: Date;

    local procedure TextOf(): Text[30]
    begin
        exit(Rec.TextValue);
    end;

    local procedure IntOf(): Integer
    begin
        exit(Rec.IntValue);
    end;

    local procedure OptOf(): Option
    begin
        exit(Rec.OptValue);
    end;

    local procedure EnumOf(): Enum "TP Cue Place Kind"
    begin
        exit(Rec.EnumValue);
    end;

    local procedure DecOf(): Decimal
    begin
        exit(Rec.DecValue);
    end;

    local procedure DateOf(): Date
    begin
        exit(Rec.DateValue);
    end;
}

page 70104 "TP Cue In Document"
{
    PageType = Document;
    SourceTable = "TP Cue Place Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            cuegroup(PlainCues)
            {
                field(PFieldText; Rec.TextValue) { }
                field(PFieldInt; Rec.IntValue) { }
                field(PFieldOpt; Rec.OptValue) { }
                field(PFieldEnum; Rec.EnumValue) { }
                field(PFieldDec; Rec.DecValue) { }
                field(PFieldDate; Rec.DateValue) { }
                field(PVariableText; VarText) { }
                field(PVariableInt; VarInt) { }
                field(PVariableOpt; VarOpt) { }
                field(PVariableEnum; VarEnum) { }
                field(PVariableDec; VarDec) { }
                field(PVariableDate; VarDate) { }
                field(PFlowFieldText; Rec.TextFlow) { }
                field(PFlowFieldInt; Rec.IntFlow) { }
                field(PFlowFieldOpt; Rec.OptFlow) { }
                field(PFlowFieldEnum; Rec.EnumFlow) { }
                field(PFlowFieldDec; Rec.DecFlow) { }
                field(PFlowFieldDate; Rec.DateFlow) { }
                field(PHideValueText; Rec.TextValue) { HideValue = true; }
                field(PHideValueInt; Rec.IntValue) { HideValue = true; }
                field(PHideValueOpt; Rec.OptValue) { HideValue = true; }
                field(PHideValueEnum; Rec.EnumValue) { HideValue = true; }
                field(PHideValueDec; Rec.DecValue) { HideValue = true; }
                field(PHideValueDate; Rec.DateValue) { HideValue = true; }
                field(PFormatInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(PFormatIntAuto; Rec.IntValue) { AutoFormatType = 11; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(PFormatDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;
                field(WFieldText; Rec.TextValue) { }
                field(WFieldInt; Rec.IntValue) { }
                field(WFieldOpt; Rec.OptValue) { }
                field(WFieldEnum; Rec.EnumValue) { }
                field(WFieldDec; Rec.DecValue) { }
                field(WFieldDate; Rec.DateValue) { }
                field(WVariableText; VarText) { }
                field(WVariableInt; VarInt) { }
                field(WVariableOpt; VarOpt) { }
                field(WVariableEnum; VarEnum) { }
                field(WVariableDec; VarDec) { }
                field(WVariableDate; VarDate) { }
                field(WFlowFieldText; Rec.TextFlow) { }
                field(WFlowFieldInt; Rec.IntFlow) { }
                field(WFlowFieldOpt; Rec.OptFlow) { }
                field(WFlowFieldEnum; Rec.EnumFlow) { }
                field(WFlowFieldDec; Rec.DecFlow) { }
                field(WFlowFieldDate; Rec.DateFlow) { }
                field(WHideValueText; Rec.TextValue) { HideValue = true; }
                field(WHideValueInt; Rec.IntValue) { HideValue = true; }
                field(WHideValueOpt; Rec.OptValue) { HideValue = true; }
                field(WHideValueEnum; Rec.EnumValue) { HideValue = true; }
                field(WHideValueDec; Rec.DecValue) { HideValue = true; }
                field(WHideValueDate; Rec.DateValue) { HideValue = true; }
                field(WFormatInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(WFormatIntAuto; Rec.IntValue) { AutoFormatType = 11; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(WFormatDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        OpenedText := 'Alpha';
        OpenedInt := 1000;
        OpenedOpt := OpenedOpt::One;
        OpenedEnum := OpenedEnum::One;
        OpenedDec := 1.5;
        OpenedDate := 20260131D;
    end;

    trigger OnAfterGetRecord()
    begin
        VarText := Rec.TextValue;
        VarInt := Rec.IntValue;
        VarOpt := Rec.OptValue;
        VarEnum := Rec.EnumValue;
        VarDec := Rec.DecValue;
        VarDate := Rec.DateValue;
    end;

    var
        VarText, OpenedText: Text[30];
        VarInt, OpenedInt: Integer;
        VarOpt, OpenedOpt: Option Zero,One;
        VarEnum, OpenedEnum: Enum "TP Cue Place Kind";
        VarDec, OpenedDec: Decimal;
        VarDate, OpenedDate: Date;

    local procedure TextOf(): Text[30]
    begin
        exit(Rec.TextValue);
    end;

    local procedure IntOf(): Integer
    begin
        exit(Rec.IntValue);
    end;

    local procedure OptOf(): Option
    begin
        exit(Rec.OptValue);
    end;

    local procedure EnumOf(): Enum "TP Cue Place Kind"
    begin
        exit(Rec.EnumValue);
    end;

    local procedure DecOf(): Decimal
    begin
        exit(Rec.DecValue);
    end;

    local procedure DateOf(): Date
    begin
        exit(Rec.DateValue);
    end;
}

page 70105 "TP Cue In Worksheet"
{
    PageType = Worksheet;
    SourceTable = "TP Cue Place Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            cuegroup(PlainCues)
            {
                field(PFieldText; Rec.TextValue) { }
                field(PFieldInt; Rec.IntValue) { }
                field(PFieldOpt; Rec.OptValue) { }
                field(PFieldEnum; Rec.EnumValue) { }
                field(PFieldDec; Rec.DecValue) { }
                field(PFieldDate; Rec.DateValue) { }
                field(PVariableText; VarText) { }
                field(PVariableInt; VarInt) { }
                field(PVariableOpt; VarOpt) { }
                field(PVariableEnum; VarEnum) { }
                field(PVariableDec; VarDec) { }
                field(PVariableDate; VarDate) { }
                field(PFlowFieldText; Rec.TextFlow) { }
                field(PFlowFieldInt; Rec.IntFlow) { }
                field(PFlowFieldOpt; Rec.OptFlow) { }
                field(PFlowFieldEnum; Rec.EnumFlow) { }
                field(PFlowFieldDec; Rec.DecFlow) { }
                field(PFlowFieldDate; Rec.DateFlow) { }
                field(PHideValueText; Rec.TextValue) { HideValue = true; }
                field(PHideValueInt; Rec.IntValue) { HideValue = true; }
                field(PHideValueOpt; Rec.OptValue) { HideValue = true; }
                field(PHideValueEnum; Rec.EnumValue) { HideValue = true; }
                field(PHideValueDec; Rec.DecValue) { HideValue = true; }
                field(PHideValueDate; Rec.DateValue) { HideValue = true; }
                field(PFormatInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(PFormatIntAuto; Rec.IntValue) { AutoFormatType = 11; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(PFormatDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;
                field(WFieldText; Rec.TextValue) { }
                field(WFieldInt; Rec.IntValue) { }
                field(WFieldOpt; Rec.OptValue) { }
                field(WFieldEnum; Rec.EnumValue) { }
                field(WFieldDec; Rec.DecValue) { }
                field(WFieldDate; Rec.DateValue) { }
                field(WVariableText; VarText) { }
                field(WVariableInt; VarInt) { }
                field(WVariableOpt; VarOpt) { }
                field(WVariableEnum; VarEnum) { }
                field(WVariableDec; VarDec) { }
                field(WVariableDate; VarDate) { }
                field(WFlowFieldText; Rec.TextFlow) { }
                field(WFlowFieldInt; Rec.IntFlow) { }
                field(WFlowFieldOpt; Rec.OptFlow) { }
                field(WFlowFieldEnum; Rec.EnumFlow) { }
                field(WFlowFieldDec; Rec.DecFlow) { }
                field(WFlowFieldDate; Rec.DateFlow) { }
                field(WHideValueText; Rec.TextValue) { HideValue = true; }
                field(WHideValueInt; Rec.IntValue) { HideValue = true; }
                field(WHideValueOpt; Rec.OptValue) { HideValue = true; }
                field(WHideValueEnum; Rec.EnumValue) { HideValue = true; }
                field(WHideValueDec; Rec.DecValue) { HideValue = true; }
                field(WHideValueDate; Rec.DateValue) { HideValue = true; }
                field(WFormatInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(WFormatIntAuto; Rec.IntValue) { AutoFormatType = 11; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(WFormatDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        OpenedText := 'Alpha';
        OpenedInt := 1000;
        OpenedOpt := OpenedOpt::One;
        OpenedEnum := OpenedEnum::One;
        OpenedDec := 1.5;
        OpenedDate := 20260131D;
    end;

    trigger OnAfterGetRecord()
    begin
        VarText := Rec.TextValue;
        VarInt := Rec.IntValue;
        VarOpt := Rec.OptValue;
        VarEnum := Rec.EnumValue;
        VarDec := Rec.DecValue;
        VarDate := Rec.DateValue;
    end;

    var
        VarText, OpenedText: Text[30];
        VarInt, OpenedInt: Integer;
        VarOpt, OpenedOpt: Option Zero,One;
        VarEnum, OpenedEnum: Enum "TP Cue Place Kind";
        VarDec, OpenedDec: Decimal;
        VarDate, OpenedDate: Date;

    local procedure TextOf(): Text[30]
    begin
        exit(Rec.TextValue);
    end;

    local procedure IntOf(): Integer
    begin
        exit(Rec.IntValue);
    end;

    local procedure OptOf(): Option
    begin
        exit(Rec.OptValue);
    end;

    local procedure EnumOf(): Enum "TP Cue Place Kind"
    begin
        exit(Rec.EnumValue);
    end;

    local procedure DecOf(): Decimal
    begin
        exit(Rec.DecValue);
    end;

    local procedure DateOf(): Date
    begin
        exit(Rec.DateValue);
    end;
}

page 70106 "TP Cue In ListPlus"
{
    PageType = ListPlus;
    SourceTable = "TP Cue Place Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            cuegroup(PlainCues)
            {
                field(PFieldText; Rec.TextValue) { }
                field(PFieldInt; Rec.IntValue) { }
                field(PFieldOpt; Rec.OptValue) { }
                field(PFieldEnum; Rec.EnumValue) { }
                field(PFieldDec; Rec.DecValue) { }
                field(PFieldDate; Rec.DateValue) { }
                field(PVariableText; VarText) { }
                field(PVariableInt; VarInt) { }
                field(PVariableOpt; VarOpt) { }
                field(PVariableEnum; VarEnum) { }
                field(PVariableDec; VarDec) { }
                field(PVariableDate; VarDate) { }
                field(PFlowFieldText; Rec.TextFlow) { }
                field(PFlowFieldInt; Rec.IntFlow) { }
                field(PFlowFieldOpt; Rec.OptFlow) { }
                field(PFlowFieldEnum; Rec.EnumFlow) { }
                field(PFlowFieldDec; Rec.DecFlow) { }
                field(PFlowFieldDate; Rec.DateFlow) { }
                field(PHideValueText; Rec.TextValue) { HideValue = true; }
                field(PHideValueInt; Rec.IntValue) { HideValue = true; }
                field(PHideValueOpt; Rec.OptValue) { HideValue = true; }
                field(PHideValueEnum; Rec.EnumValue) { HideValue = true; }
                field(PHideValueDec; Rec.DecValue) { HideValue = true; }
                field(PHideValueDate; Rec.DateValue) { HideValue = true; }
                field(PFormatInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(PFormatIntAuto; Rec.IntValue) { AutoFormatType = 11; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(PFormatDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;
                field(WFieldText; Rec.TextValue) { }
                field(WFieldInt; Rec.IntValue) { }
                field(WFieldOpt; Rec.OptValue) { }
                field(WFieldEnum; Rec.EnumValue) { }
                field(WFieldDec; Rec.DecValue) { }
                field(WFieldDate; Rec.DateValue) { }
                field(WVariableText; VarText) { }
                field(WVariableInt; VarInt) { }
                field(WVariableOpt; VarOpt) { }
                field(WVariableEnum; VarEnum) { }
                field(WVariableDec; VarDec) { }
                field(WVariableDate; VarDate) { }
                field(WFlowFieldText; Rec.TextFlow) { }
                field(WFlowFieldInt; Rec.IntFlow) { }
                field(WFlowFieldOpt; Rec.OptFlow) { }
                field(WFlowFieldEnum; Rec.EnumFlow) { }
                field(WFlowFieldDec; Rec.DecFlow) { }
                field(WFlowFieldDate; Rec.DateFlow) { }
                field(WHideValueText; Rec.TextValue) { HideValue = true; }
                field(WHideValueInt; Rec.IntValue) { HideValue = true; }
                field(WHideValueOpt; Rec.OptValue) { HideValue = true; }
                field(WHideValueEnum; Rec.EnumValue) { HideValue = true; }
                field(WHideValueDec; Rec.DecValue) { HideValue = true; }
                field(WHideValueDate; Rec.DateValue) { HideValue = true; }
                field(WFormatInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(WFormatIntAuto; Rec.IntValue) { AutoFormatType = 11; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(WFormatDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        OpenedText := 'Alpha';
        OpenedInt := 1000;
        OpenedOpt := OpenedOpt::One;
        OpenedEnum := OpenedEnum::One;
        OpenedDec := 1.5;
        OpenedDate := 20260131D;
    end;

    trigger OnAfterGetRecord()
    begin
        VarText := Rec.TextValue;
        VarInt := Rec.IntValue;
        VarOpt := Rec.OptValue;
        VarEnum := Rec.EnumValue;
        VarDec := Rec.DecValue;
        VarDate := Rec.DateValue;
    end;

    var
        VarText, OpenedText: Text[30];
        VarInt, OpenedInt: Integer;
        VarOpt, OpenedOpt: Option Zero,One;
        VarEnum, OpenedEnum: Enum "TP Cue Place Kind";
        VarDec, OpenedDec: Decimal;
        VarDate, OpenedDate: Date;

    local procedure TextOf(): Text[30]
    begin
        exit(Rec.TextValue);
    end;

    local procedure IntOf(): Integer
    begin
        exit(Rec.IntValue);
    end;

    local procedure OptOf(): Option
    begin
        exit(Rec.OptValue);
    end;

    local procedure EnumOf(): Enum "TP Cue Place Kind"
    begin
        exit(Rec.EnumValue);
    end;

    local procedure DecOf(): Decimal
    begin
        exit(Rec.DecValue);
    end;

    local procedure DateOf(): Date
    begin
        exit(Rec.DateValue);
    end;
}

page 70107 "TP Cue In NavigatePage"
{
    PageType = NavigatePage;
    SourceTable = "TP Cue Place Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            cuegroup(PlainCues)
            {
                field(PFieldText; Rec.TextValue) { }
                field(PFieldInt; Rec.IntValue) { }
                field(PFieldOpt; Rec.OptValue) { }
                field(PFieldEnum; Rec.EnumValue) { }
                field(PFieldDec; Rec.DecValue) { }
                field(PFieldDate; Rec.DateValue) { }
                field(PVariableText; VarText) { }
                field(PVariableInt; VarInt) { }
                field(PVariableOpt; VarOpt) { }
                field(PVariableEnum; VarEnum) { }
                field(PVariableDec; VarDec) { }
                field(PVariableDate; VarDate) { }
                field(PFlowFieldText; Rec.TextFlow) { }
                field(PFlowFieldInt; Rec.IntFlow) { }
                field(PFlowFieldOpt; Rec.OptFlow) { }
                field(PFlowFieldEnum; Rec.EnumFlow) { }
                field(PFlowFieldDec; Rec.DecFlow) { }
                field(PFlowFieldDate; Rec.DateFlow) { }
                field(PHideValueText; Rec.TextValue) { HideValue = true; }
                field(PHideValueInt; Rec.IntValue) { HideValue = true; }
                field(PHideValueOpt; Rec.OptValue) { HideValue = true; }
                field(PHideValueEnum; Rec.EnumValue) { HideValue = true; }
                field(PHideValueDec; Rec.DecValue) { HideValue = true; }
                field(PHideValueDate; Rec.DateValue) { HideValue = true; }
                field(PFormatInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(PFormatIntAuto; Rec.IntValue) { AutoFormatType = 11; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(PFormatDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;
                field(WFieldText; Rec.TextValue) { }
                field(WFieldInt; Rec.IntValue) { }
                field(WFieldOpt; Rec.OptValue) { }
                field(WFieldEnum; Rec.EnumValue) { }
                field(WFieldDec; Rec.DecValue) { }
                field(WFieldDate; Rec.DateValue) { }
                field(WVariableText; VarText) { }
                field(WVariableInt; VarInt) { }
                field(WVariableOpt; VarOpt) { }
                field(WVariableEnum; VarEnum) { }
                field(WVariableDec; VarDec) { }
                field(WVariableDate; VarDate) { }
                field(WFlowFieldText; Rec.TextFlow) { }
                field(WFlowFieldInt; Rec.IntFlow) { }
                field(WFlowFieldOpt; Rec.OptFlow) { }
                field(WFlowFieldEnum; Rec.EnumFlow) { }
                field(WFlowFieldDec; Rec.DecFlow) { }
                field(WFlowFieldDate; Rec.DateFlow) { }
                field(WHideValueText; Rec.TextValue) { HideValue = true; }
                field(WHideValueInt; Rec.IntValue) { HideValue = true; }
                field(WHideValueOpt; Rec.OptValue) { HideValue = true; }
                field(WHideValueEnum; Rec.EnumValue) { HideValue = true; }
                field(WHideValueDec; Rec.DecValue) { HideValue = true; }
                field(WHideValueDate; Rec.DateValue) { HideValue = true; }
                field(WFormatInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(WFormatIntAuto; Rec.IntValue) { AutoFormatType = 11; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(WFormatDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        OpenedText := 'Alpha';
        OpenedInt := 1000;
        OpenedOpt := OpenedOpt::One;
        OpenedEnum := OpenedEnum::One;
        OpenedDec := 1.5;
        OpenedDate := 20260131D;
    end;

    trigger OnAfterGetRecord()
    begin
        VarText := Rec.TextValue;
        VarInt := Rec.IntValue;
        VarOpt := Rec.OptValue;
        VarEnum := Rec.EnumValue;
        VarDec := Rec.DecValue;
        VarDate := Rec.DateValue;
    end;

    var
        VarText, OpenedText: Text[30];
        VarInt, OpenedInt: Integer;
        VarOpt, OpenedOpt: Option Zero,One;
        VarEnum, OpenedEnum: Enum "TP Cue Place Kind";
        VarDec, OpenedDec: Decimal;
        VarDate, OpenedDate: Date;

    local procedure TextOf(): Text[30]
    begin
        exit(Rec.TextValue);
    end;

    local procedure IntOf(): Integer
    begin
        exit(Rec.IntValue);
    end;

    local procedure OptOf(): Option
    begin
        exit(Rec.OptValue);
    end;

    local procedure EnumOf(): Enum "TP Cue Place Kind"
    begin
        exit(Rec.EnumValue);
    end;

    local procedure DecOf(): Decimal
    begin
        exit(Rec.DecValue);
    end;

    local procedure DateOf(): Date
    begin
        exit(Rec.DateValue);
    end;
}

page 70108 "TP Cue In StandardDialog"
{
    PageType = StandardDialog;
    SourceTable = "TP Cue Place Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            cuegroup(PlainCues)
            {
                field(PFieldText; Rec.TextValue) { }
                field(PFieldInt; Rec.IntValue) { }
                field(PFieldOpt; Rec.OptValue) { }
                field(PFieldEnum; Rec.EnumValue) { }
                field(PFieldDec; Rec.DecValue) { }
                field(PFieldDate; Rec.DateValue) { }
                field(PVariableText; VarText) { }
                field(PVariableInt; VarInt) { }
                field(PVariableOpt; VarOpt) { }
                field(PVariableEnum; VarEnum) { }
                field(PVariableDec; VarDec) { }
                field(PVariableDate; VarDate) { }
                field(PFlowFieldText; Rec.TextFlow) { }
                field(PFlowFieldInt; Rec.IntFlow) { }
                field(PFlowFieldOpt; Rec.OptFlow) { }
                field(PFlowFieldEnum; Rec.EnumFlow) { }
                field(PFlowFieldDec; Rec.DecFlow) { }
                field(PFlowFieldDate; Rec.DateFlow) { }
                field(PHideValueText; Rec.TextValue) { HideValue = true; }
                field(PHideValueInt; Rec.IntValue) { HideValue = true; }
                field(PHideValueOpt; Rec.OptValue) { HideValue = true; }
                field(PHideValueEnum; Rec.EnumValue) { HideValue = true; }
                field(PHideValueDec; Rec.DecValue) { HideValue = true; }
                field(PHideValueDate; Rec.DateValue) { HideValue = true; }
                field(PFormatInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(PFormatIntAuto; Rec.IntValue) { AutoFormatType = 11; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(PFormatDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;
                field(WFieldText; Rec.TextValue) { }
                field(WFieldInt; Rec.IntValue) { }
                field(WFieldOpt; Rec.OptValue) { }
                field(WFieldEnum; Rec.EnumValue) { }
                field(WFieldDec; Rec.DecValue) { }
                field(WFieldDate; Rec.DateValue) { }
                field(WVariableText; VarText) { }
                field(WVariableInt; VarInt) { }
                field(WVariableOpt; VarOpt) { }
                field(WVariableEnum; VarEnum) { }
                field(WVariableDec; VarDec) { }
                field(WVariableDate; VarDate) { }
                field(WFlowFieldText; Rec.TextFlow) { }
                field(WFlowFieldInt; Rec.IntFlow) { }
                field(WFlowFieldOpt; Rec.OptFlow) { }
                field(WFlowFieldEnum; Rec.EnumFlow) { }
                field(WFlowFieldDec; Rec.DecFlow) { }
                field(WFlowFieldDate; Rec.DateFlow) { }
                field(WHideValueText; Rec.TextValue) { HideValue = true; }
                field(WHideValueInt; Rec.IntValue) { HideValue = true; }
                field(WHideValueOpt; Rec.OptValue) { HideValue = true; }
                field(WHideValueEnum; Rec.EnumValue) { HideValue = true; }
                field(WHideValueDec; Rec.DecValue) { HideValue = true; }
                field(WHideValueDate; Rec.DateValue) { HideValue = true; }
                field(WFormatInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(WFormatIntAuto; Rec.IntValue) { AutoFormatType = 11; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(WFormatDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        OpenedText := 'Alpha';
        OpenedInt := 1000;
        OpenedOpt := OpenedOpt::One;
        OpenedEnum := OpenedEnum::One;
        OpenedDec := 1.5;
        OpenedDate := 20260131D;
    end;

    trigger OnAfterGetRecord()
    begin
        VarText := Rec.TextValue;
        VarInt := Rec.IntValue;
        VarOpt := Rec.OptValue;
        VarEnum := Rec.EnumValue;
        VarDec := Rec.DecValue;
        VarDate := Rec.DateValue;
    end;

    var
        VarText, OpenedText: Text[30];
        VarInt, OpenedInt: Integer;
        VarOpt, OpenedOpt: Option Zero,One;
        VarEnum, OpenedEnum: Enum "TP Cue Place Kind";
        VarDec, OpenedDec: Decimal;
        VarDate, OpenedDate: Date;

    local procedure TextOf(): Text[30]
    begin
        exit(Rec.TextValue);
    end;

    local procedure IntOf(): Integer
    begin
        exit(Rec.IntValue);
    end;

    local procedure OptOf(): Option
    begin
        exit(Rec.OptValue);
    end;

    local procedure EnumOf(): Enum "TP Cue Place Kind"
    begin
        exit(Rec.EnumValue);
    end;

    local procedure DecOf(): Decimal
    begin
        exit(Rec.DecValue);
    end;

    local procedure DateOf(): Date
    begin
        exit(Rec.DateValue);
    end;
}

page 70109 "TP Cue In ConfirmationDialog"
{
    PageType = ConfirmationDialog;
    SourceTable = "TP Cue Place Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            cuegroup(PlainCues)
            {
                field(PFieldText; Rec.TextValue) { }
                field(PFieldInt; Rec.IntValue) { }
                field(PFieldOpt; Rec.OptValue) { }
                field(PFieldEnum; Rec.EnumValue) { }
                field(PFieldDec; Rec.DecValue) { }
                field(PFieldDate; Rec.DateValue) { }
                field(PVariableText; VarText) { }
                field(PVariableInt; VarInt) { }
                field(PVariableOpt; VarOpt) { }
                field(PVariableEnum; VarEnum) { }
                field(PVariableDec; VarDec) { }
                field(PVariableDate; VarDate) { }
                field(PFlowFieldText; Rec.TextFlow) { }
                field(PFlowFieldInt; Rec.IntFlow) { }
                field(PFlowFieldOpt; Rec.OptFlow) { }
                field(PFlowFieldEnum; Rec.EnumFlow) { }
                field(PFlowFieldDec; Rec.DecFlow) { }
                field(PFlowFieldDate; Rec.DateFlow) { }
                field(PHideValueText; Rec.TextValue) { HideValue = true; }
                field(PHideValueInt; Rec.IntValue) { HideValue = true; }
                field(PHideValueOpt; Rec.OptValue) { HideValue = true; }
                field(PHideValueEnum; Rec.EnumValue) { HideValue = true; }
                field(PHideValueDec; Rec.DecValue) { HideValue = true; }
                field(PHideValueDate; Rec.DateValue) { HideValue = true; }
                field(PFormatInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(PFormatIntAuto; Rec.IntValue) { AutoFormatType = 11; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(PFormatDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;
                field(WFieldText; Rec.TextValue) { }
                field(WFieldInt; Rec.IntValue) { }
                field(WFieldOpt; Rec.OptValue) { }
                field(WFieldEnum; Rec.EnumValue) { }
                field(WFieldDec; Rec.DecValue) { }
                field(WFieldDate; Rec.DateValue) { }
                field(WVariableText; VarText) { }
                field(WVariableInt; VarInt) { }
                field(WVariableOpt; VarOpt) { }
                field(WVariableEnum; VarEnum) { }
                field(WVariableDec; VarDec) { }
                field(WVariableDate; VarDate) { }
                field(WFlowFieldText; Rec.TextFlow) { }
                field(WFlowFieldInt; Rec.IntFlow) { }
                field(WFlowFieldOpt; Rec.OptFlow) { }
                field(WFlowFieldEnum; Rec.EnumFlow) { }
                field(WFlowFieldDec; Rec.DecFlow) { }
                field(WFlowFieldDate; Rec.DateFlow) { }
                field(WHideValueText; Rec.TextValue) { HideValue = true; }
                field(WHideValueInt; Rec.IntValue) { HideValue = true; }
                field(WHideValueOpt; Rec.OptValue) { HideValue = true; }
                field(WHideValueEnum; Rec.EnumValue) { HideValue = true; }
                field(WHideValueDec; Rec.DecValue) { HideValue = true; }
                field(WHideValueDate; Rec.DateValue) { HideValue = true; }
                field(WFormatInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(WFormatIntAuto; Rec.IntValue) { AutoFormatType = 11; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(WFormatDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        OpenedText := 'Alpha';
        OpenedInt := 1000;
        OpenedOpt := OpenedOpt::One;
        OpenedEnum := OpenedEnum::One;
        OpenedDec := 1.5;
        OpenedDate := 20260131D;
    end;

    trigger OnAfterGetRecord()
    begin
        VarText := Rec.TextValue;
        VarInt := Rec.IntValue;
        VarOpt := Rec.OptValue;
        VarEnum := Rec.EnumValue;
        VarDec := Rec.DecValue;
        VarDate := Rec.DateValue;
    end;

    var
        VarText, OpenedText: Text[30];
        VarInt, OpenedInt: Integer;
        VarOpt, OpenedOpt: Option Zero,One;
        VarEnum, OpenedEnum: Enum "TP Cue Place Kind";
        VarDec, OpenedDec: Decimal;
        VarDate, OpenedDate: Date;

    local procedure TextOf(): Text[30]
    begin
        exit(Rec.TextValue);
    end;

    local procedure IntOf(): Integer
    begin
        exit(Rec.IntValue);
    end;

    local procedure OptOf(): Option
    begin
        exit(Rec.OptValue);
    end;

    local procedure EnumOf(): Enum "TP Cue Place Kind"
    begin
        exit(Rec.EnumValue);
    end;

    local procedure DecOf(): Decimal
    begin
        exit(Rec.DecValue);
    end;

    local procedure DateOf(): Date
    begin
        exit(Rec.DateValue);
    end;
}

page 70110 "TP Cue In NoPageType"
{
    SourceTable = "TP Cue Place Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            cuegroup(PlainCues)
            {
                field(PFieldText; Rec.TextValue) { }
                field(PFieldInt; Rec.IntValue) { }
                field(PFieldOpt; Rec.OptValue) { }
                field(PFieldEnum; Rec.EnumValue) { }
                field(PFieldDec; Rec.DecValue) { }
                field(PFieldDate; Rec.DateValue) { }
                field(PVariableText; VarText) { }
                field(PVariableInt; VarInt) { }
                field(PVariableOpt; VarOpt) { }
                field(PVariableEnum; VarEnum) { }
                field(PVariableDec; VarDec) { }
                field(PVariableDate; VarDate) { }
                field(PFlowFieldText; Rec.TextFlow) { }
                field(PFlowFieldInt; Rec.IntFlow) { }
                field(PFlowFieldOpt; Rec.OptFlow) { }
                field(PFlowFieldEnum; Rec.EnumFlow) { }
                field(PFlowFieldDec; Rec.DecFlow) { }
                field(PFlowFieldDate; Rec.DateFlow) { }
                field(PHideValueText; Rec.TextValue) { HideValue = true; }
                field(PHideValueInt; Rec.IntValue) { HideValue = true; }
                field(PHideValueOpt; Rec.OptValue) { HideValue = true; }
                field(PHideValueEnum; Rec.EnumValue) { HideValue = true; }
                field(PHideValueDec; Rec.DecValue) { HideValue = true; }
                field(PHideValueDate; Rec.DateValue) { HideValue = true; }
                field(PFormatInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(PFormatIntAuto; Rec.IntValue) { AutoFormatType = 11; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(PFormatDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;
                field(WFieldText; Rec.TextValue) { }
                field(WFieldInt; Rec.IntValue) { }
                field(WFieldOpt; Rec.OptValue) { }
                field(WFieldEnum; Rec.EnumValue) { }
                field(WFieldDec; Rec.DecValue) { }
                field(WFieldDate; Rec.DateValue) { }
                field(WVariableText; VarText) { }
                field(WVariableInt; VarInt) { }
                field(WVariableOpt; VarOpt) { }
                field(WVariableEnum; VarEnum) { }
                field(WVariableDec; VarDec) { }
                field(WVariableDate; VarDate) { }
                field(WFlowFieldText; Rec.TextFlow) { }
                field(WFlowFieldInt; Rec.IntFlow) { }
                field(WFlowFieldOpt; Rec.OptFlow) { }
                field(WFlowFieldEnum; Rec.EnumFlow) { }
                field(WFlowFieldDec; Rec.DecFlow) { }
                field(WFlowFieldDate; Rec.DateFlow) { }
                field(WHideValueText; Rec.TextValue) { HideValue = true; }
                field(WHideValueInt; Rec.IntValue) { HideValue = true; }
                field(WHideValueOpt; Rec.OptValue) { HideValue = true; }
                field(WHideValueEnum; Rec.EnumValue) { HideValue = true; }
                field(WHideValueDec; Rec.DecValue) { HideValue = true; }
                field(WHideValueDate; Rec.DateValue) { HideValue = true; }
                field(WFormatInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(WFormatIntAuto; Rec.IntValue) { AutoFormatType = 11; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(WFormatDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        OpenedText := 'Alpha';
        OpenedInt := 1000;
        OpenedOpt := OpenedOpt::One;
        OpenedEnum := OpenedEnum::One;
        OpenedDec := 1.5;
        OpenedDate := 20260131D;
    end;

    trigger OnAfterGetRecord()
    begin
        VarText := Rec.TextValue;
        VarInt := Rec.IntValue;
        VarOpt := Rec.OptValue;
        VarEnum := Rec.EnumValue;
        VarDec := Rec.DecValue;
        VarDate := Rec.DateValue;
    end;

    var
        VarText, OpenedText: Text[30];
        VarInt, OpenedInt: Integer;
        VarOpt, OpenedOpt: Option Zero,One;
        VarEnum, OpenedEnum: Enum "TP Cue Place Kind";
        VarDec, OpenedDec: Decimal;
        VarDate, OpenedDate: Date;

    local procedure TextOf(): Text[30]
    begin
        exit(Rec.TextValue);
    end;

    local procedure IntOf(): Integer
    begin
        exit(Rec.IntValue);
    end;

    local procedure OptOf(): Option
    begin
        exit(Rec.OptValue);
    end;

    local procedure EnumOf(): Enum "TP Cue Place Kind"
    begin
        exit(Rec.EnumValue);
    end;

    local procedure DecOf(): Decimal
    begin
        exit(Rec.DecValue);
    end;

    local procedure DateOf(): Date
    begin
        exit(Rec.DateValue);
    end;
}

page 70111 "TP Cue In CardPart"
{
    PageType = CardPart;
    SourceTable = "TP Cue Place Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            cuegroup(PlainCues)
            {
                field(PFieldText; Rec.TextValue) { }
                field(PFieldInt; Rec.IntValue) { }
                field(PFieldOpt; Rec.OptValue) { }
                field(PFieldEnum; Rec.EnumValue) { }
                field(PFieldDec; Rec.DecValue) { }
                field(PFieldDate; Rec.DateValue) { }
                field(PVariableText; VarText) { }
                field(PVariableInt; VarInt) { }
                field(PVariableOpt; VarOpt) { }
                field(PVariableEnum; VarEnum) { }
                field(PVariableDec; VarDec) { }
                field(PVariableDate; VarDate) { }
                field(PFlowFieldText; Rec.TextFlow) { }
                field(PFlowFieldInt; Rec.IntFlow) { }
                field(PFlowFieldOpt; Rec.OptFlow) { }
                field(PFlowFieldEnum; Rec.EnumFlow) { }
                field(PFlowFieldDec; Rec.DecFlow) { }
                field(PFlowFieldDate; Rec.DateFlow) { }
                field(PHideValueText; Rec.TextValue) { HideValue = true; }
                field(PHideValueInt; Rec.IntValue) { HideValue = true; }
                field(PHideValueOpt; Rec.OptValue) { HideValue = true; }
                field(PHideValueEnum; Rec.EnumValue) { HideValue = true; }
                field(PHideValueDec; Rec.DecValue) { HideValue = true; }
                field(PHideValueDate; Rec.DateValue) { HideValue = true; }
                field(PFormatInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(PFormatIntAuto; Rec.IntValue) { AutoFormatType = 11; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(PFormatDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;
                field(WFieldText; Rec.TextValue) { }
                field(WFieldInt; Rec.IntValue) { }
                field(WFieldOpt; Rec.OptValue) { }
                field(WFieldEnum; Rec.EnumValue) { }
                field(WFieldDec; Rec.DecValue) { }
                field(WFieldDate; Rec.DateValue) { }
                field(WVariableText; VarText) { }
                field(WVariableInt; VarInt) { }
                field(WVariableOpt; VarOpt) { }
                field(WVariableEnum; VarEnum) { }
                field(WVariableDec; VarDec) { }
                field(WVariableDate; VarDate) { }
                field(WFlowFieldText; Rec.TextFlow) { }
                field(WFlowFieldInt; Rec.IntFlow) { }
                field(WFlowFieldOpt; Rec.OptFlow) { }
                field(WFlowFieldEnum; Rec.EnumFlow) { }
                field(WFlowFieldDec; Rec.DecFlow) { }
                field(WFlowFieldDate; Rec.DateFlow) { }
                field(WHideValueText; Rec.TextValue) { HideValue = true; }
                field(WHideValueInt; Rec.IntValue) { HideValue = true; }
                field(WHideValueOpt; Rec.OptValue) { HideValue = true; }
                field(WHideValueEnum; Rec.EnumValue) { HideValue = true; }
                field(WHideValueDec; Rec.DecValue) { HideValue = true; }
                field(WHideValueDate; Rec.DateValue) { HideValue = true; }
                field(WFormatInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(WFormatIntAuto; Rec.IntValue) { AutoFormatType = 11; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(WFormatDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        OpenedText := 'Alpha';
        OpenedInt := 1000;
        OpenedOpt := OpenedOpt::One;
        OpenedEnum := OpenedEnum::One;
        OpenedDec := 1.5;
        OpenedDate := 20260131D;
    end;

    trigger OnAfterGetRecord()
    begin
        VarText := Rec.TextValue;
        VarInt := Rec.IntValue;
        VarOpt := Rec.OptValue;
        VarEnum := Rec.EnumValue;
        VarDec := Rec.DecValue;
        VarDate := Rec.DateValue;
    end;

    var
        VarText, OpenedText: Text[30];
        VarInt, OpenedInt: Integer;
        VarOpt, OpenedOpt: Option Zero,One;
        VarEnum, OpenedEnum: Enum "TP Cue Place Kind";
        VarDec, OpenedDec: Decimal;
        VarDate, OpenedDate: Date;

    local procedure TextOf(): Text[30]
    begin
        exit(Rec.TextValue);
    end;

    local procedure IntOf(): Integer
    begin
        exit(Rec.IntValue);
    end;

    local procedure OptOf(): Option
    begin
        exit(Rec.OptValue);
    end;

    local procedure EnumOf(): Enum "TP Cue Place Kind"
    begin
        exit(Rec.EnumValue);
    end;

    local procedure DecOf(): Decimal
    begin
        exit(Rec.DecValue);
    end;

    local procedure DateOf(): Date
    begin
        exit(Rec.DateValue);
    end;
}

page 70112 "TP Cue In ListPart"
{
    PageType = ListPart;
    SourceTable = "TP Cue Place Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            cuegroup(PlainCues)
            {
                field(PFieldText; Rec.TextValue) { }
                field(PFieldInt; Rec.IntValue) { }
                field(PFieldOpt; Rec.OptValue) { }
                field(PFieldEnum; Rec.EnumValue) { }
                field(PFieldDec; Rec.DecValue) { }
                field(PFieldDate; Rec.DateValue) { }
                field(PVariableText; VarText) { }
                field(PVariableInt; VarInt) { }
                field(PVariableOpt; VarOpt) { }
                field(PVariableEnum; VarEnum) { }
                field(PVariableDec; VarDec) { }
                field(PVariableDate; VarDate) { }
                field(PFlowFieldText; Rec.TextFlow) { }
                field(PFlowFieldInt; Rec.IntFlow) { }
                field(PFlowFieldOpt; Rec.OptFlow) { }
                field(PFlowFieldEnum; Rec.EnumFlow) { }
                field(PFlowFieldDec; Rec.DecFlow) { }
                field(PFlowFieldDate; Rec.DateFlow) { }
                field(PHideValueText; Rec.TextValue) { HideValue = true; }
                field(PHideValueInt; Rec.IntValue) { HideValue = true; }
                field(PHideValueOpt; Rec.OptValue) { HideValue = true; }
                field(PHideValueEnum; Rec.EnumValue) { HideValue = true; }
                field(PHideValueDec; Rec.DecValue) { HideValue = true; }
                field(PHideValueDate; Rec.DateValue) { HideValue = true; }
                field(PFormatInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(PFormatIntAuto; Rec.IntValue) { AutoFormatType = 11; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(PFormatDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;
                field(WFieldText; Rec.TextValue) { }
                field(WFieldInt; Rec.IntValue) { }
                field(WFieldOpt; Rec.OptValue) { }
                field(WFieldEnum; Rec.EnumValue) { }
                field(WFieldDec; Rec.DecValue) { }
                field(WFieldDate; Rec.DateValue) { }
                field(WVariableText; VarText) { }
                field(WVariableInt; VarInt) { }
                field(WVariableOpt; VarOpt) { }
                field(WVariableEnum; VarEnum) { }
                field(WVariableDec; VarDec) { }
                field(WVariableDate; VarDate) { }
                field(WFlowFieldText; Rec.TextFlow) { }
                field(WFlowFieldInt; Rec.IntFlow) { }
                field(WFlowFieldOpt; Rec.OptFlow) { }
                field(WFlowFieldEnum; Rec.EnumFlow) { }
                field(WFlowFieldDec; Rec.DecFlow) { }
                field(WFlowFieldDate; Rec.DateFlow) { }
                field(WHideValueText; Rec.TextValue) { HideValue = true; }
                field(WHideValueInt; Rec.IntValue) { HideValue = true; }
                field(WHideValueOpt; Rec.OptValue) { HideValue = true; }
                field(WHideValueEnum; Rec.EnumValue) { HideValue = true; }
                field(WHideValueDec; Rec.DecValue) { HideValue = true; }
                field(WHideValueDate; Rec.DateValue) { HideValue = true; }
                field(WFormatInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(WFormatIntAuto; Rec.IntValue) { AutoFormatType = 11; AutoFormatExpression = '<Precision,1:1><Standard Format,0>'; }
                field(WFormatDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        OpenedText := 'Alpha';
        OpenedInt := 1000;
        OpenedOpt := OpenedOpt::One;
        OpenedEnum := OpenedEnum::One;
        OpenedDec := 1.5;
        OpenedDate := 20260131D;
    end;

    trigger OnAfterGetRecord()
    begin
        VarText := Rec.TextValue;
        VarInt := Rec.IntValue;
        VarOpt := Rec.OptValue;
        VarEnum := Rec.EnumValue;
        VarDec := Rec.DecValue;
        VarDate := Rec.DateValue;
    end;

    var
        VarText, OpenedText: Text[30];
        VarInt, OpenedInt: Integer;
        VarOpt, OpenedOpt: Option Zero,One;
        VarEnum, OpenedEnum: Enum "TP Cue Place Kind";
        VarDec, OpenedDec: Decimal;
        VarDate, OpenedDate: Date;

    local procedure TextOf(): Text[30]
    begin
        exit(Rec.TextValue);
    end;

    local procedure IntOf(): Integer
    begin
        exit(Rec.IntValue);
    end;

    local procedure OptOf(): Option
    begin
        exit(Rec.OptValue);
    end;

    local procedure EnumOf(): Enum "TP Cue Place Kind"
    begin
        exit(Rec.EnumValue);
    end;

    local procedure DecOf(): Decimal
    begin
        exit(Rec.DecValue);
    end;

    local procedure DateOf(): Date
    begin
        exit(Rec.DateValue);
    end;
}

pageextension 70102 "TP Cue In Card Ext" extends "TP Cue In Card"
{
    layout
    {
        addlast(PlainCues)
        {
                field(PExtFieldText; Rec.TextValue) { ApplicationArea = All; }
                field(PExtFieldInt; Rec.IntValue) { ApplicationArea = All; }
                field(PExtFieldOpt; Rec.OptValue) { ApplicationArea = All; }
                field(PExtFieldEnum; Rec.EnumValue) { ApplicationArea = All; }
                field(PExtFieldDec; Rec.DecValue) { ApplicationArea = All; }
                field(PExtFieldDate; Rec.DateValue) { ApplicationArea = All; }
                field(PExtVariableText; ExtVarText) { ApplicationArea = All; }
                field(PExtVariableInt; ExtVarInt) { ApplicationArea = All; }
                field(PExtVariableOpt; ExtVarOpt) { ApplicationArea = All; }
                field(PExtVariableEnum; ExtVarEnum) { ApplicationArea = All; }
                field(PExtVariableDec; ExtVarDec) { ApplicationArea = All; }
                field(PExtVariableDate; ExtVarDate) { ApplicationArea = All; }
        }
        addlast(WideCues)
        {
                field(WExtFieldText; Rec.TextValue) { ApplicationArea = All; }
                field(WExtFieldInt; Rec.IntValue) { ApplicationArea = All; }
                field(WExtFieldOpt; Rec.OptValue) { ApplicationArea = All; }
                field(WExtFieldEnum; Rec.EnumValue) { ApplicationArea = All; }
                field(WExtFieldDec; Rec.DecValue) { ApplicationArea = All; }
                field(WExtFieldDate; Rec.DateValue) { ApplicationArea = All; }
                field(WExtVariableText; ExtVarText) { ApplicationArea = All; }
                field(WExtVariableInt; ExtVarInt) { ApplicationArea = All; }
                field(WExtVariableOpt; ExtVarOpt) { ApplicationArea = All; }
                field(WExtVariableEnum; ExtVarEnum) { ApplicationArea = All; }
                field(WExtVariableDec; ExtVarDec) { ApplicationArea = All; }
                field(WExtVariableDate; ExtVarDate) { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        ExtVarText := Rec.TextValue;
        ExtVarInt := Rec.IntValue;
        ExtVarOpt := Rec.OptValue;
        ExtVarEnum := Rec.EnumValue;
        ExtVarDec := Rec.DecValue;
        ExtVarDate := Rec.DateValue;
    end;

    var
        ExtVarText: Text[30];
        ExtVarInt: Integer;
        ExtVarOpt: Option Zero,One;
        ExtVarEnum: Enum "TP Cue Place Kind";
        ExtVarDec: Decimal;
        ExtVarDate: Date;
}

pageextension 70103 "TP Cue In List Ext" extends "TP Cue In List"
{
    layout
    {
        addlast(PlainCues)
        {
                field(PExtFieldText; Rec.TextValue) { ApplicationArea = All; }
                field(PExtFieldInt; Rec.IntValue) { ApplicationArea = All; }
                field(PExtFieldOpt; Rec.OptValue) { ApplicationArea = All; }
                field(PExtFieldEnum; Rec.EnumValue) { ApplicationArea = All; }
                field(PExtFieldDec; Rec.DecValue) { ApplicationArea = All; }
                field(PExtFieldDate; Rec.DateValue) { ApplicationArea = All; }
                field(PExtVariableText; ExtVarText) { ApplicationArea = All; }
                field(PExtVariableInt; ExtVarInt) { ApplicationArea = All; }
                field(PExtVariableOpt; ExtVarOpt) { ApplicationArea = All; }
                field(PExtVariableEnum; ExtVarEnum) { ApplicationArea = All; }
                field(PExtVariableDec; ExtVarDec) { ApplicationArea = All; }
                field(PExtVariableDate; ExtVarDate) { ApplicationArea = All; }
        }
        addlast(WideCues)
        {
                field(WExtFieldText; Rec.TextValue) { ApplicationArea = All; }
                field(WExtFieldInt; Rec.IntValue) { ApplicationArea = All; }
                field(WExtFieldOpt; Rec.OptValue) { ApplicationArea = All; }
                field(WExtFieldEnum; Rec.EnumValue) { ApplicationArea = All; }
                field(WExtFieldDec; Rec.DecValue) { ApplicationArea = All; }
                field(WExtFieldDate; Rec.DateValue) { ApplicationArea = All; }
                field(WExtVariableText; ExtVarText) { ApplicationArea = All; }
                field(WExtVariableInt; ExtVarInt) { ApplicationArea = All; }
                field(WExtVariableOpt; ExtVarOpt) { ApplicationArea = All; }
                field(WExtVariableEnum; ExtVarEnum) { ApplicationArea = All; }
                field(WExtVariableDec; ExtVarDec) { ApplicationArea = All; }
                field(WExtVariableDate; ExtVarDate) { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        ExtVarText := Rec.TextValue;
        ExtVarInt := Rec.IntValue;
        ExtVarOpt := Rec.OptValue;
        ExtVarEnum := Rec.EnumValue;
        ExtVarDec := Rec.DecValue;
        ExtVarDate := Rec.DateValue;
    end;

    var
        ExtVarText: Text[30];
        ExtVarInt: Integer;
        ExtVarOpt: Option Zero,One;
        ExtVarEnum: Enum "TP Cue Place Kind";
        ExtVarDec: Decimal;
        ExtVarDate: Date;
}

codeunit 70150 "TP Cue Place Values"
{
    // The names of the controls of a cuegroup, in the order of the lists of expected values, without the P or the W in front.
    procedure Names(WithExtension: Boolean) Result: List of [Text]
    var
        Kind, Source: Text;
    begin
        foreach Source in 'Field,Variable,FlowField,HideValue'.Split(',') do
            foreach Kind in Kinds().Split(',') do
                Result.Add(Source + Kind);
        foreach Kind in 'Int,IntAuto,Dec'.Split(',') do
            Result.Add('Format' + Kind);
        if WithExtension then
            foreach Source in 'ExtField,ExtVariable'.Split(',') do
                foreach Kind in Kinds().Split(',') do
                    Result.Add(Source + Kind);
    end;

    local procedure Kinds(): Text
    begin
        exit('Text,Int,Opt,Enum,Dec,Date');
    end;

    // What a cue that holds Held answers: Value, AsInteger, AsDecimal, AsBoolean, AsDate, AsTime, AssertEquals('0') and AssertEquals('').
    procedure Answer(Held: Text; Call: Integer; Control: Text): Text
    begin
        case Call of
            1:
                exit(Held);
            7:
                exit(Compared('0', Held, Control));
            8:
                exit(Compared('', Held, Control));
        end;
        case Held of
            '':
                exit(SelectStr(Call - 1, Raised('String', 'Integer') + ',' + NoNumber() + ',' + Raised('String', 'Boolean') + ',' + Raised('String', 'Date') + ',' + NoNumber()));
            '0':
                exit(SelectStr(Call - 1, '0,0,' + Raised('Int32', 'Boolean') + ',,'));
            '1':
                exit(SelectStr(Call - 1, '1,1,' + Raised('Int32', 'Boolean') + ',0001-01-02,00:00:00'));
            '999+':
                exit(SelectStr(Call - 1, '1000,1000,' + Raised('Int32', 'Boolean') + ',0001-05-14,00:00:00.999'));
            '0.00', '0.000':
                exit(SelectStr(Call - 1, '0,0,' + Raised('Decimal', 'Boolean') + ',' + Raised('Decimal', 'Date') + ','));
            '1.50', '1.500':
                exit(SelectStr(Call - 1, '2,1.5,' + Raised('Decimal', 'Boolean') + ',' + Raised('Decimal', 'Date') + ',00:00:00.001'));
        end;
    end;

    local procedure Compared(Expected: Text; Held: Text; Control: Text): Text
    begin
        if Expected = Held then
            exit('equal');
        exit(StrSubstNo('AssertEquals for Field: %1 Expected = ''%2'', Actual = ''%3''', Control, Expected, Held));
    end;

    // SelectStr cuts at a comma, so a text of BC stands here with a semicolon in its place.
    local procedure Raised(Source: Text; Destination: Text): Text
    begin
        exit(StrSubstNo('Invalid Conversion. Source: %1; Destination: Nav%2.', Source, Destination));
    end;

    local procedure NoNumber(): Text
    begin
        exit('The input string '''' was not in a correct format.');
    end;
}

codeunit 70152 "TP Cue Place Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit Assert;
        CuePlaceValues: Codeunit "TP Cue Place Values";

    local procedure Initialize()
    var
        Row: Record "TP Cue Place Row";
    begin
        Row.DeleteAll();
    end;

    local procedure Store(Number: Integer; PartNo: Code[20])
    var
        Row: Record "TP Cue Place Row";
    begin
        Row."No." := 'R1';
        Row."Part No." := PartNo;
        Row.TextValue := 'Alpha';
        Row.IntValue := Number;
        Row.OptValue := Number;
        Row.EnumValue := Enum::"TP Cue Place Kind".FromInteger(Number);
        Row.DecValue := 1.5;
        Row.DateValue := 20260131D;
        Row.IntBlank := Number;
        Row.Insert();
    end;

    // A Card, a plain cuegroup, a stored row.
    [Test]
    procedure Card_Plain_StoredRow()
    var
        Pg: TestPage "TP Cue In Card";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckCard(Pg, 'P', HeldStoredRowWithExtension());
        Pg.Close();
    end;

    // A Card, a wide cuegroup, a stored row.
    [Test]
    procedure Card_Wide_StoredRow()
    var
        Pg: TestPage "TP Cue In Card";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckCard(Pg, 'W', HeldStoredRowWithExtension());
        Pg.Close();
    end;

    // A Card, a plain cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure Card_Plain_LongNumber()
    var
        Pg: TestPage "TP Cue In Card";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckCard(Pg, 'P', HeldLongNumberWithExtension());
        Pg.Close();
    end;

    // A Card, a wide cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure Card_Wide_LongNumber()
    var
        Pg: TestPage "TP Cue In Card";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckCard(Pg, 'W', HeldLongNumberWithExtension());
        Pg.Close();
    end;

    // A Card, a plain cuegroup, an empty table.
    [Test]
    procedure Card_Plain_NoRow()
    var
        Pg: TestPage "TP Cue In Card";
    begin
        Initialize();
        Pg.OpenView();
        CheckCard(Pg, 'P', HeldNoRowWithExtension());
        Pg.Close();
    end;

    // A Card, a wide cuegroup, an empty table.
    [Test]
    procedure Card_Wide_NoRow()
    var
        Pg: TestPage "TP Cue In Card";
    begin
        Initialize();
        Pg.OpenView();
        CheckCard(Pg, 'W', HeldNoRowWithExtension());
        Pg.Close();
    end;

    // A Card, a plain cuegroup, an empty table and a filter.
    [Test]
    procedure Card_Plain_FilterOnNoRow()
    var
        Pg: TestPage "TP Cue In Card";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckCard(Pg, 'P', HeldNoRowWithExtension());
        Pg.Close();
    end;

    // A Card, a wide cuegroup, an empty table and a filter.
    [Test]
    procedure Card_Wide_FilterOnNoRow()
    var
        Pg: TestPage "TP Cue In Card";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckCard(Pg, 'W', HeldNoRowWithExtension());
        Pg.Close();
    end;

    // A Card, a plain cuegroup, a filter that took the row.
    [Test]
    procedure Card_Plain_FilterWithoutMatch()
    var
        Pg: TestPage "TP Cue In Card";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckCard(Pg, 'P', HeldFilterWithoutMatchWithExtension());
        Pg.Close();
    end;

    // A Card, a wide cuegroup, a filter that took the row.
    [Test]
    procedure Card_Wide_FilterWithoutMatch()
    var
        Pg: TestPage "TP Cue In Card";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckCard(Pg, 'W', HeldFilterWithoutMatchWithExtension());
        Pg.Close();
    end;

    // A Card, a plain cuegroup, the new row of OpenNew.
    [Test]
    procedure Card_Plain_OpenNew()
    var
        Pg: TestPage "TP Cue In Card";
    begin
        Initialize();
        Pg.OpenNew();
        CheckCard(Pg, 'P', HeldOpenNewWithExtension());
        Pg.Close();
    end;

    // A Card, a wide cuegroup, the new row of OpenNew.
    [Test]
    procedure Card_Wide_OpenNew()
    var
        Pg: TestPage "TP Cue In Card";
    begin
        Initialize();
        Pg.OpenNew();
        CheckCard(Pg, 'W', HeldOpenNewWithExtension());
        Pg.Close();
    end;

    // A Card, a plain cuegroup, an empty table opened with OpenEdit.
    [Test]
    procedure Card_Plain_NoRowOpenEdit()
    var
        Pg: TestPage "TP Cue In Card";
    begin
        Initialize();
        Pg.OpenEdit();
        CheckCard(Pg, 'P', HeldNoRowWithExtension());
        Pg.Close();
    end;

    // A Card, a wide cuegroup, an empty table opened with OpenEdit.
    [Test]
    procedure Card_Wide_NoRowOpenEdit()
    var
        Pg: TestPage "TP Cue In Card";
    begin
        Initialize();
        Pg.OpenEdit();
        CheckCard(Pg, 'W', HeldNoRowWithExtension());
        Pg.Close();
    end;

    // A Card, a plain cuegroup, OpenEdit and a filter that took the row.
    [Test]
    procedure Card_Plain_FilterWithoutMatchOpenEdit()
    var
        Pg: TestPage "TP Cue In Card";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenEdit();
        Pg.Filter.SetFilter("No.", 'X');
        CheckCard(Pg, 'P', HeldFilterWithoutMatchWithExtension());
        Pg.Close();
    end;

    // A Card, a wide cuegroup, OpenEdit and a filter that took the row.
    [Test]
    procedure Card_Wide_FilterWithoutMatchOpenEdit()
    var
        Pg: TestPage "TP Cue In Card";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenEdit();
        Pg.Filter.SetFilter("No.", 'X');
        CheckCard(Pg, 'W', HeldFilterWithoutMatchWithExtension());
        Pg.Close();
    end;

    // A List, a plain cuegroup, a stored row.
    [Test]
    procedure List_Plain_StoredRow()
    var
        Pg: TestPage "TP Cue In List";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckList(Pg, 'P', HeldStoredRowWithExtension());
        Pg.Close();
    end;

    // A List, a wide cuegroup, a stored row.
    [Test]
    procedure List_Wide_StoredRow()
    var
        Pg: TestPage "TP Cue In List";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckList(Pg, 'W', HeldStoredRowWithExtension());
        Pg.Close();
    end;

    // A List, a plain cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure List_Plain_LongNumber()
    var
        Pg: TestPage "TP Cue In List";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckList(Pg, 'P', HeldLongNumberWithExtension());
        Pg.Close();
    end;

    // A List, a wide cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure List_Wide_LongNumber()
    var
        Pg: TestPage "TP Cue In List";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckList(Pg, 'W', HeldLongNumberWithExtension());
        Pg.Close();
    end;

    // A List, a plain cuegroup, an empty table.
    [Test]
    procedure List_Plain_NoRow()
    var
        Pg: TestPage "TP Cue In List";
    begin
        Initialize();
        Pg.OpenView();
        CheckList(Pg, 'P', HeldNoRowWithExtension());
        Pg.Close();
    end;

    // A List, a wide cuegroup, an empty table.
    [Test]
    procedure List_Wide_NoRow()
    var
        Pg: TestPage "TP Cue In List";
    begin
        Initialize();
        Pg.OpenView();
        CheckList(Pg, 'W', HeldNoRowWithExtension());
        Pg.Close();
    end;

    // A List, a plain cuegroup, an empty table and a filter.
    [Test]
    procedure List_Plain_FilterOnNoRow()
    var
        Pg: TestPage "TP Cue In List";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckList(Pg, 'P', HeldNoRowWithExtension());
        Pg.Close();
    end;

    // A List, a wide cuegroup, an empty table and a filter.
    [Test]
    procedure List_Wide_FilterOnNoRow()
    var
        Pg: TestPage "TP Cue In List";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckList(Pg, 'W', HeldNoRowWithExtension());
        Pg.Close();
    end;

    // A List, a plain cuegroup, a filter that took the row.
    [Test]
    procedure List_Plain_FilterWithoutMatch()
    var
        Pg: TestPage "TP Cue In List";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckList(Pg, 'P', HeldFilterWithoutMatchWithExtension());
        Pg.Close();
    end;

    // A List, a wide cuegroup, a filter that took the row.
    [Test]
    procedure List_Wide_FilterWithoutMatch()
    var
        Pg: TestPage "TP Cue In List";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckList(Pg, 'W', HeldFilterWithoutMatchWithExtension());
        Pg.Close();
    end;

    // A List, a plain cuegroup, the new row of OpenNew.
    [Test]
    procedure List_Plain_OpenNew()
    var
        Pg: TestPage "TP Cue In List";
    begin
        Initialize();
        Pg.OpenNew();
        CheckList(Pg, 'P', HeldOpenNewWithExtension());
        Pg.Close();
    end;

    // A List, a wide cuegroup, the new row of OpenNew.
    [Test]
    procedure List_Wide_OpenNew()
    var
        Pg: TestPage "TP Cue In List";
    begin
        Initialize();
        Pg.OpenNew();
        CheckList(Pg, 'W', HeldOpenNewWithExtension());
        Pg.Close();
    end;

    // A List, a plain cuegroup, an empty table opened with OpenEdit.
    [Test]
    procedure List_Plain_NoRowOpenEdit()
    var
        Pg: TestPage "TP Cue In List";
    begin
        Initialize();
        Pg.OpenEdit();
        CheckList(Pg, 'P', HeldNoRowWithExtension());
        Pg.Close();
    end;

    // A List, a wide cuegroup, an empty table opened with OpenEdit.
    [Test]
    procedure List_Wide_NoRowOpenEdit()
    var
        Pg: TestPage "TP Cue In List";
    begin
        Initialize();
        Pg.OpenEdit();
        CheckList(Pg, 'W', HeldNoRowWithExtension());
        Pg.Close();
    end;

    // A List, a plain cuegroup, OpenEdit and a filter that took the row.
    [Test]
    procedure List_Plain_FilterWithoutMatchOpenEdit()
    var
        Pg: TestPage "TP Cue In List";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenEdit();
        Pg.Filter.SetFilter("No.", 'X');
        CheckList(Pg, 'P', HeldFilterWithoutMatchWithExtension());
        Pg.Close();
    end;

    // A List, a wide cuegroup, OpenEdit and a filter that took the row.
    [Test]
    procedure List_Wide_FilterWithoutMatchOpenEdit()
    var
        Pg: TestPage "TP Cue In List";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenEdit();
        Pg.Filter.SetFilter("No.", 'X');
        CheckList(Pg, 'W', HeldFilterWithoutMatchWithExtension());
        Pg.Close();
    end;

    // A Document, a plain cuegroup, a stored row.
    [Test]
    procedure Document_Plain_StoredRow()
    var
        Pg: TestPage "TP Cue In Document";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckDocument(Pg, 'P', HeldStoredRow());
        Pg.Close();
    end;

    // A Document, a wide cuegroup, a stored row.
    [Test]
    procedure Document_Wide_StoredRow()
    var
        Pg: TestPage "TP Cue In Document";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckDocument(Pg, 'W', HeldStoredRow());
        Pg.Close();
    end;

    // A Document, a plain cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure Document_Plain_LongNumber()
    var
        Pg: TestPage "TP Cue In Document";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckDocument(Pg, 'P', HeldLongNumber());
        Pg.Close();
    end;

    // A Document, a wide cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure Document_Wide_LongNumber()
    var
        Pg: TestPage "TP Cue In Document";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckDocument(Pg, 'W', HeldLongNumber());
        Pg.Close();
    end;

    // A Document, a plain cuegroup, an empty table.
    [Test]
    procedure Document_Plain_NoRow()
    var
        Pg: TestPage "TP Cue In Document";
    begin
        Initialize();
        Pg.OpenView();
        CheckDocument(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A Document, a wide cuegroup, an empty table.
    [Test]
    procedure Document_Wide_NoRow()
    var
        Pg: TestPage "TP Cue In Document";
    begin
        Initialize();
        Pg.OpenView();
        CheckDocument(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A Document, a plain cuegroup, an empty table and a filter.
    [Test]
    procedure Document_Plain_FilterOnNoRow()
    var
        Pg: TestPage "TP Cue In Document";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckDocument(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A Document, a wide cuegroup, an empty table and a filter.
    [Test]
    procedure Document_Wide_FilterOnNoRow()
    var
        Pg: TestPage "TP Cue In Document";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckDocument(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A Document, a plain cuegroup, a filter that took the row.
    [Test]
    procedure Document_Plain_FilterWithoutMatch()
    var
        Pg: TestPage "TP Cue In Document";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckDocument(Pg, 'P', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A Document, a wide cuegroup, a filter that took the row.
    [Test]
    procedure Document_Wide_FilterWithoutMatch()
    var
        Pg: TestPage "TP Cue In Document";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckDocument(Pg, 'W', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A Document, a plain cuegroup, the new row of OpenNew.
    [Test]
    procedure Document_Plain_OpenNew()
    var
        Pg: TestPage "TP Cue In Document";
    begin
        Initialize();
        Pg.OpenNew();
        CheckDocument(Pg, 'P', HeldOpenNew());
        Pg.Close();
    end;

    // A Document, a wide cuegroup, the new row of OpenNew.
    [Test]
    procedure Document_Wide_OpenNew()
    var
        Pg: TestPage "TP Cue In Document";
    begin
        Initialize();
        Pg.OpenNew();
        CheckDocument(Pg, 'W', HeldOpenNew());
        Pg.Close();
    end;

    // A Document, a plain cuegroup, an empty table opened with OpenEdit.
    [Test]
    procedure Document_Plain_NoRowOpenEdit()
    var
        Pg: TestPage "TP Cue In Document";
    begin
        Initialize();
        Pg.OpenEdit();
        CheckDocument(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A Document, a wide cuegroup, an empty table opened with OpenEdit.
    [Test]
    procedure Document_Wide_NoRowOpenEdit()
    var
        Pg: TestPage "TP Cue In Document";
    begin
        Initialize();
        Pg.OpenEdit();
        CheckDocument(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A Document, a plain cuegroup, OpenEdit and a filter that took the row.
    [Test]
    procedure Document_Plain_FilterWithoutMatchOpenEdit()
    var
        Pg: TestPage "TP Cue In Document";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenEdit();
        Pg.Filter.SetFilter("No.", 'X');
        CheckDocument(Pg, 'P', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A Document, a wide cuegroup, OpenEdit and a filter that took the row.
    [Test]
    procedure Document_Wide_FilterWithoutMatchOpenEdit()
    var
        Pg: TestPage "TP Cue In Document";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenEdit();
        Pg.Filter.SetFilter("No.", 'X');
        CheckDocument(Pg, 'W', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A Worksheet, a plain cuegroup, a stored row.
    [Test]
    procedure Worksheet_Plain_StoredRow()
    var
        Pg: TestPage "TP Cue In Worksheet";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckWorksheet(Pg, 'P', HeldStoredRow());
        Pg.Close();
    end;

    // A Worksheet, a wide cuegroup, a stored row.
    [Test]
    procedure Worksheet_Wide_StoredRow()
    var
        Pg: TestPage "TP Cue In Worksheet";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckWorksheet(Pg, 'W', HeldStoredRow());
        Pg.Close();
    end;

    // A Worksheet, a plain cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure Worksheet_Plain_LongNumber()
    var
        Pg: TestPage "TP Cue In Worksheet";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckWorksheet(Pg, 'P', HeldLongNumber());
        Pg.Close();
    end;

    // A Worksheet, a wide cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure Worksheet_Wide_LongNumber()
    var
        Pg: TestPage "TP Cue In Worksheet";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckWorksheet(Pg, 'W', HeldLongNumber());
        Pg.Close();
    end;

    // A Worksheet, a plain cuegroup, an empty table.
    [Test]
    procedure Worksheet_Plain_NoRow()
    var
        Pg: TestPage "TP Cue In Worksheet";
    begin
        Initialize();
        Pg.OpenView();
        CheckWorksheet(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A Worksheet, a wide cuegroup, an empty table.
    [Test]
    procedure Worksheet_Wide_NoRow()
    var
        Pg: TestPage "TP Cue In Worksheet";
    begin
        Initialize();
        Pg.OpenView();
        CheckWorksheet(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A Worksheet, a plain cuegroup, an empty table and a filter.
    [Test]
    procedure Worksheet_Plain_FilterOnNoRow()
    var
        Pg: TestPage "TP Cue In Worksheet";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckWorksheet(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A Worksheet, a wide cuegroup, an empty table and a filter.
    [Test]
    procedure Worksheet_Wide_FilterOnNoRow()
    var
        Pg: TestPage "TP Cue In Worksheet";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckWorksheet(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A Worksheet, a plain cuegroup, a filter that took the row.
    [Test]
    procedure Worksheet_Plain_FilterWithoutMatch()
    var
        Pg: TestPage "TP Cue In Worksheet";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckWorksheet(Pg, 'P', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A Worksheet, a wide cuegroup, a filter that took the row.
    [Test]
    procedure Worksheet_Wide_FilterWithoutMatch()
    var
        Pg: TestPage "TP Cue In Worksheet";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckWorksheet(Pg, 'W', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A Worksheet, a plain cuegroup, an empty table opened with OpenEdit.
    [Test]
    procedure Worksheet_Plain_NoRowOpenEdit()
    var
        Pg: TestPage "TP Cue In Worksheet";
    begin
        Initialize();
        Pg.OpenEdit();
        CheckWorksheet(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A Worksheet, a wide cuegroup, an empty table opened with OpenEdit.
    [Test]
    procedure Worksheet_Wide_NoRowOpenEdit()
    var
        Pg: TestPage "TP Cue In Worksheet";
    begin
        Initialize();
        Pg.OpenEdit();
        CheckWorksheet(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A Worksheet, a plain cuegroup, OpenEdit and a filter that took the row.
    [Test]
    procedure Worksheet_Plain_FilterWithoutMatchOpenEdit()
    var
        Pg: TestPage "TP Cue In Worksheet";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenEdit();
        Pg.Filter.SetFilter("No.", 'X');
        CheckWorksheet(Pg, 'P', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A Worksheet, a wide cuegroup, OpenEdit and a filter that took the row.
    [Test]
    procedure Worksheet_Wide_FilterWithoutMatchOpenEdit()
    var
        Pg: TestPage "TP Cue In Worksheet";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenEdit();
        Pg.Filter.SetFilter("No.", 'X');
        CheckWorksheet(Pg, 'W', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A ListPlus, a plain cuegroup, a stored row.
    [Test]
    procedure ListPlus_Plain_StoredRow()
    var
        Pg: TestPage "TP Cue In ListPlus";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckListPlus(Pg, 'P', HeldStoredRow());
        Pg.Close();
    end;

    // A ListPlus, a wide cuegroup, a stored row.
    [Test]
    procedure ListPlus_Wide_StoredRow()
    var
        Pg: TestPage "TP Cue In ListPlus";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckListPlus(Pg, 'W', HeldStoredRow());
        Pg.Close();
    end;

    // A ListPlus, a plain cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure ListPlus_Plain_LongNumber()
    var
        Pg: TestPage "TP Cue In ListPlus";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckListPlus(Pg, 'P', HeldLongNumber());
        Pg.Close();
    end;

    // A ListPlus, a wide cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure ListPlus_Wide_LongNumber()
    var
        Pg: TestPage "TP Cue In ListPlus";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckListPlus(Pg, 'W', HeldLongNumber());
        Pg.Close();
    end;

    // A ListPlus, a plain cuegroup, an empty table.
    [Test]
    procedure ListPlus_Plain_NoRow()
    var
        Pg: TestPage "TP Cue In ListPlus";
    begin
        Initialize();
        Pg.OpenView();
        CheckListPlus(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A ListPlus, a wide cuegroup, an empty table.
    [Test]
    procedure ListPlus_Wide_NoRow()
    var
        Pg: TestPage "TP Cue In ListPlus";
    begin
        Initialize();
        Pg.OpenView();
        CheckListPlus(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A ListPlus, a plain cuegroup, an empty table and a filter.
    [Test]
    procedure ListPlus_Plain_FilterOnNoRow()
    var
        Pg: TestPage "TP Cue In ListPlus";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckListPlus(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A ListPlus, a wide cuegroup, an empty table and a filter.
    [Test]
    procedure ListPlus_Wide_FilterOnNoRow()
    var
        Pg: TestPage "TP Cue In ListPlus";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckListPlus(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A ListPlus, a plain cuegroup, a filter that took the row.
    [Test]
    procedure ListPlus_Plain_FilterWithoutMatch()
    var
        Pg: TestPage "TP Cue In ListPlus";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckListPlus(Pg, 'P', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A ListPlus, a wide cuegroup, a filter that took the row.
    [Test]
    procedure ListPlus_Wide_FilterWithoutMatch()
    var
        Pg: TestPage "TP Cue In ListPlus";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckListPlus(Pg, 'W', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A ListPlus, a plain cuegroup, the new row of OpenNew.
    [Test]
    procedure ListPlus_Plain_OpenNew()
    var
        Pg: TestPage "TP Cue In ListPlus";
    begin
        Initialize();
        Pg.OpenNew();
        CheckListPlus(Pg, 'P', HeldOpenNew());
        Pg.Close();
    end;

    // A ListPlus, a wide cuegroup, the new row of OpenNew.
    [Test]
    procedure ListPlus_Wide_OpenNew()
    var
        Pg: TestPage "TP Cue In ListPlus";
    begin
        Initialize();
        Pg.OpenNew();
        CheckListPlus(Pg, 'W', HeldOpenNew());
        Pg.Close();
    end;

    // A ListPlus, a plain cuegroup, an empty table opened with OpenEdit.
    [Test]
    procedure ListPlus_Plain_NoRowOpenEdit()
    var
        Pg: TestPage "TP Cue In ListPlus";
    begin
        Initialize();
        Pg.OpenEdit();
        CheckListPlus(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A ListPlus, a wide cuegroup, an empty table opened with OpenEdit.
    [Test]
    procedure ListPlus_Wide_NoRowOpenEdit()
    var
        Pg: TestPage "TP Cue In ListPlus";
    begin
        Initialize();
        Pg.OpenEdit();
        CheckListPlus(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A ListPlus, a plain cuegroup, OpenEdit and a filter that took the row.
    [Test]
    procedure ListPlus_Plain_FilterWithoutMatchOpenEdit()
    var
        Pg: TestPage "TP Cue In ListPlus";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenEdit();
        Pg.Filter.SetFilter("No.", 'X');
        CheckListPlus(Pg, 'P', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A ListPlus, a wide cuegroup, OpenEdit and a filter that took the row.
    [Test]
    procedure ListPlus_Wide_FilterWithoutMatchOpenEdit()
    var
        Pg: TestPage "TP Cue In ListPlus";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenEdit();
        Pg.Filter.SetFilter("No.", 'X');
        CheckListPlus(Pg, 'W', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A NavigatePage, a plain cuegroup, a stored row.
    [Test]
    procedure NavigatePage_Plain_StoredRow()
    var
        Pg: TestPage "TP Cue In NavigatePage";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckNavigatePage(Pg, 'P', HeldStoredRow());
        Pg.Close();
    end;

    // A NavigatePage, a wide cuegroup, a stored row.
    [Test]
    procedure NavigatePage_Wide_StoredRow()
    var
        Pg: TestPage "TP Cue In NavigatePage";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckNavigatePage(Pg, 'W', HeldStoredRow());
        Pg.Close();
    end;

    // A NavigatePage, a plain cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure NavigatePage_Plain_LongNumber()
    var
        Pg: TestPage "TP Cue In NavigatePage";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckNavigatePage(Pg, 'P', HeldLongNumber());
        Pg.Close();
    end;

    // A NavigatePage, a wide cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure NavigatePage_Wide_LongNumber()
    var
        Pg: TestPage "TP Cue In NavigatePage";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckNavigatePage(Pg, 'W', HeldLongNumber());
        Pg.Close();
    end;

    // A NavigatePage, a plain cuegroup, an empty table.
    [Test]
    procedure NavigatePage_Plain_NoRow()
    var
        Pg: TestPage "TP Cue In NavigatePage";
    begin
        Initialize();
        Pg.OpenView();
        CheckNavigatePage(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A NavigatePage, a wide cuegroup, an empty table.
    [Test]
    procedure NavigatePage_Wide_NoRow()
    var
        Pg: TestPage "TP Cue In NavigatePage";
    begin
        Initialize();
        Pg.OpenView();
        CheckNavigatePage(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A NavigatePage, a plain cuegroup, an empty table and a filter.
    [Test]
    procedure NavigatePage_Plain_FilterOnNoRow()
    var
        Pg: TestPage "TP Cue In NavigatePage";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckNavigatePage(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A NavigatePage, a wide cuegroup, an empty table and a filter.
    [Test]
    procedure NavigatePage_Wide_FilterOnNoRow()
    var
        Pg: TestPage "TP Cue In NavigatePage";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckNavigatePage(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A NavigatePage, a plain cuegroup, a filter that took the row.
    [Test]
    procedure NavigatePage_Plain_FilterWithoutMatch()
    var
        Pg: TestPage "TP Cue In NavigatePage";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckNavigatePage(Pg, 'P', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A NavigatePage, a wide cuegroup, a filter that took the row.
    [Test]
    procedure NavigatePage_Wide_FilterWithoutMatch()
    var
        Pg: TestPage "TP Cue In NavigatePage";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckNavigatePage(Pg, 'W', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A NavigatePage, a plain cuegroup, the new row of OpenNew.
    [Test]
    procedure NavigatePage_Plain_OpenNew()
    var
        Pg: TestPage "TP Cue In NavigatePage";
    begin
        Initialize();
        Pg.OpenNew();
        CheckNavigatePage(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A NavigatePage, a wide cuegroup, the new row of OpenNew.
    [Test]
    procedure NavigatePage_Wide_OpenNew()
    var
        Pg: TestPage "TP Cue In NavigatePage";
    begin
        Initialize();
        Pg.OpenNew();
        CheckNavigatePage(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A NavigatePage, a plain cuegroup, an empty table opened with OpenEdit.
    [Test]
    procedure NavigatePage_Plain_NoRowOpenEdit()
    var
        Pg: TestPage "TP Cue In NavigatePage";
    begin
        Initialize();
        Pg.OpenEdit();
        CheckNavigatePage(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A NavigatePage, a wide cuegroup, an empty table opened with OpenEdit.
    [Test]
    procedure NavigatePage_Wide_NoRowOpenEdit()
    var
        Pg: TestPage "TP Cue In NavigatePage";
    begin
        Initialize();
        Pg.OpenEdit();
        CheckNavigatePage(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A NavigatePage, a plain cuegroup, OpenEdit and a filter that took the row.
    [Test]
    procedure NavigatePage_Plain_FilterWithoutMatchOpenEdit()
    var
        Pg: TestPage "TP Cue In NavigatePage";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenEdit();
        Pg.Filter.SetFilter("No.", 'X');
        CheckNavigatePage(Pg, 'P', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A NavigatePage, a wide cuegroup, OpenEdit and a filter that took the row.
    [Test]
    procedure NavigatePage_Wide_FilterWithoutMatchOpenEdit()
    var
        Pg: TestPage "TP Cue In NavigatePage";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenEdit();
        Pg.Filter.SetFilter("No.", 'X');
        CheckNavigatePage(Pg, 'W', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A StandardDialog, a plain cuegroup, a stored row.
    [Test]
    procedure StandardDialog_Plain_StoredRow()
    var
        Pg: TestPage "TP Cue In StandardDialog";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckStandardDialog(Pg, 'P', HeldStoredRow());
        Pg.Close();
    end;

    // A StandardDialog, a wide cuegroup, a stored row.
    [Test]
    procedure StandardDialog_Wide_StoredRow()
    var
        Pg: TestPage "TP Cue In StandardDialog";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckStandardDialog(Pg, 'W', HeldStoredRow());
        Pg.Close();
    end;

    // A StandardDialog, a plain cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure StandardDialog_Plain_LongNumber()
    var
        Pg: TestPage "TP Cue In StandardDialog";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckStandardDialog(Pg, 'P', HeldLongNumber());
        Pg.Close();
    end;

    // A StandardDialog, a wide cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure StandardDialog_Wide_LongNumber()
    var
        Pg: TestPage "TP Cue In StandardDialog";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckStandardDialog(Pg, 'W', HeldLongNumber());
        Pg.Close();
    end;

    // A StandardDialog, a plain cuegroup, an empty table.
    [Test]
    procedure StandardDialog_Plain_NoRow()
    var
        Pg: TestPage "TP Cue In StandardDialog";
    begin
        Initialize();
        Pg.OpenView();
        CheckStandardDialog(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A StandardDialog, a wide cuegroup, an empty table.
    [Test]
    procedure StandardDialog_Wide_NoRow()
    var
        Pg: TestPage "TP Cue In StandardDialog";
    begin
        Initialize();
        Pg.OpenView();
        CheckStandardDialog(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A StandardDialog, a plain cuegroup, an empty table and a filter.
    [Test]
    procedure StandardDialog_Plain_FilterOnNoRow()
    var
        Pg: TestPage "TP Cue In StandardDialog";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckStandardDialog(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A StandardDialog, a wide cuegroup, an empty table and a filter.
    [Test]
    procedure StandardDialog_Wide_FilterOnNoRow()
    var
        Pg: TestPage "TP Cue In StandardDialog";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckStandardDialog(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A StandardDialog, a plain cuegroup, a filter that took the row.
    [Test]
    procedure StandardDialog_Plain_FilterWithoutMatch()
    var
        Pg: TestPage "TP Cue In StandardDialog";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckStandardDialog(Pg, 'P', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A StandardDialog, a wide cuegroup, a filter that took the row.
    [Test]
    procedure StandardDialog_Wide_FilterWithoutMatch()
    var
        Pg: TestPage "TP Cue In StandardDialog";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckStandardDialog(Pg, 'W', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A StandardDialog, a plain cuegroup, the new row of OpenNew.
    [Test]
    procedure StandardDialog_Plain_OpenNew()
    var
        Pg: TestPage "TP Cue In StandardDialog";
    begin
        Initialize();
        Pg.OpenNew();
        CheckStandardDialog(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A StandardDialog, a wide cuegroup, the new row of OpenNew.
    [Test]
    procedure StandardDialog_Wide_OpenNew()
    var
        Pg: TestPage "TP Cue In StandardDialog";
    begin
        Initialize();
        Pg.OpenNew();
        CheckStandardDialog(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A StandardDialog, a plain cuegroup, an empty table opened with OpenEdit.
    [Test]
    procedure StandardDialog_Plain_NoRowOpenEdit()
    var
        Pg: TestPage "TP Cue In StandardDialog";
    begin
        Initialize();
        Pg.OpenEdit();
        CheckStandardDialog(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A StandardDialog, a wide cuegroup, an empty table opened with OpenEdit.
    [Test]
    procedure StandardDialog_Wide_NoRowOpenEdit()
    var
        Pg: TestPage "TP Cue In StandardDialog";
    begin
        Initialize();
        Pg.OpenEdit();
        CheckStandardDialog(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A StandardDialog, a plain cuegroup, OpenEdit and a filter that took the row.
    [Test]
    procedure StandardDialog_Plain_FilterWithoutMatchOpenEdit()
    var
        Pg: TestPage "TP Cue In StandardDialog";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenEdit();
        Pg.Filter.SetFilter("No.", 'X');
        CheckStandardDialog(Pg, 'P', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A StandardDialog, a wide cuegroup, OpenEdit and a filter that took the row.
    [Test]
    procedure StandardDialog_Wide_FilterWithoutMatchOpenEdit()
    var
        Pg: TestPage "TP Cue In StandardDialog";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenEdit();
        Pg.Filter.SetFilter("No.", 'X');
        CheckStandardDialog(Pg, 'W', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A ConfirmationDialog, a plain cuegroup, a stored row.
    [Test]
    procedure ConfirmationDialog_Plain_StoredRow()
    var
        Pg: TestPage "TP Cue In ConfirmationDialog";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckConfirmationDialog(Pg, 'P', HeldStoredRow());
        Pg.Close();
    end;

    // A ConfirmationDialog, a wide cuegroup, a stored row.
    [Test]
    procedure ConfirmationDialog_Wide_StoredRow()
    var
        Pg: TestPage "TP Cue In ConfirmationDialog";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckConfirmationDialog(Pg, 'W', HeldStoredRow());
        Pg.Close();
    end;

    // A ConfirmationDialog, a plain cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure ConfirmationDialog_Plain_LongNumber()
    var
        Pg: TestPage "TP Cue In ConfirmationDialog";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckConfirmationDialog(Pg, 'P', HeldLongNumber());
        Pg.Close();
    end;

    // A ConfirmationDialog, a wide cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure ConfirmationDialog_Wide_LongNumber()
    var
        Pg: TestPage "TP Cue In ConfirmationDialog";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckConfirmationDialog(Pg, 'W', HeldLongNumber());
        Pg.Close();
    end;

    // A ConfirmationDialog, a plain cuegroup, an empty table.
    [Test]
    procedure ConfirmationDialog_Plain_NoRow()
    var
        Pg: TestPage "TP Cue In ConfirmationDialog";
    begin
        Initialize();
        Pg.OpenView();
        CheckConfirmationDialog(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A ConfirmationDialog, a wide cuegroup, an empty table.
    [Test]
    procedure ConfirmationDialog_Wide_NoRow()
    var
        Pg: TestPage "TP Cue In ConfirmationDialog";
    begin
        Initialize();
        Pg.OpenView();
        CheckConfirmationDialog(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A ConfirmationDialog, a plain cuegroup, an empty table and a filter.
    [Test]
    procedure ConfirmationDialog_Plain_FilterOnNoRow()
    var
        Pg: TestPage "TP Cue In ConfirmationDialog";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckConfirmationDialog(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A ConfirmationDialog, a wide cuegroup, an empty table and a filter.
    [Test]
    procedure ConfirmationDialog_Wide_FilterOnNoRow()
    var
        Pg: TestPage "TP Cue In ConfirmationDialog";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckConfirmationDialog(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A ConfirmationDialog, a plain cuegroup, a filter that took the row.
    [Test]
    procedure ConfirmationDialog_Plain_FilterWithoutMatch()
    var
        Pg: TestPage "TP Cue In ConfirmationDialog";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckConfirmationDialog(Pg, 'P', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A ConfirmationDialog, a wide cuegroup, a filter that took the row.
    [Test]
    procedure ConfirmationDialog_Wide_FilterWithoutMatch()
    var
        Pg: TestPage "TP Cue In ConfirmationDialog";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckConfirmationDialog(Pg, 'W', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A ConfirmationDialog, a plain cuegroup, the new row of OpenNew.
    [Test]
    procedure ConfirmationDialog_Plain_OpenNew()
    var
        Pg: TestPage "TP Cue In ConfirmationDialog";
    begin
        Initialize();
        Pg.OpenNew();
        CheckConfirmationDialog(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A ConfirmationDialog, a wide cuegroup, the new row of OpenNew.
    [Test]
    procedure ConfirmationDialog_Wide_OpenNew()
    var
        Pg: TestPage "TP Cue In ConfirmationDialog";
    begin
        Initialize();
        Pg.OpenNew();
        CheckConfirmationDialog(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A ConfirmationDialog, a plain cuegroup, an empty table opened with OpenEdit.
    [Test]
    procedure ConfirmationDialog_Plain_NoRowOpenEdit()
    var
        Pg: TestPage "TP Cue In ConfirmationDialog";
    begin
        Initialize();
        Pg.OpenEdit();
        CheckConfirmationDialog(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A ConfirmationDialog, a wide cuegroup, an empty table opened with OpenEdit.
    [Test]
    procedure ConfirmationDialog_Wide_NoRowOpenEdit()
    var
        Pg: TestPage "TP Cue In ConfirmationDialog";
    begin
        Initialize();
        Pg.OpenEdit();
        CheckConfirmationDialog(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A ConfirmationDialog, a plain cuegroup, OpenEdit and a filter that took the row.
    [Test]
    procedure ConfirmationDialog_Plain_FilterWithoutMatchOpenEdit()
    var
        Pg: TestPage "TP Cue In ConfirmationDialog";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenEdit();
        Pg.Filter.SetFilter("No.", 'X');
        CheckConfirmationDialog(Pg, 'P', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A ConfirmationDialog, a wide cuegroup, OpenEdit and a filter that took the row.
    [Test]
    procedure ConfirmationDialog_Wide_FilterWithoutMatchOpenEdit()
    var
        Pg: TestPage "TP Cue In ConfirmationDialog";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenEdit();
        Pg.Filter.SetFilter("No.", 'X');
        CheckConfirmationDialog(Pg, 'W', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A page without PageType, a plain cuegroup, a stored row.
    [Test]
    procedure NoPageType_Plain_StoredRow()
    var
        Pg: TestPage "TP Cue In NoPageType";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckNoPageType(Pg, 'P', HeldStoredRow());
        Pg.Close();
    end;

    // A page without PageType, a wide cuegroup, a stored row.
    [Test]
    procedure NoPageType_Wide_StoredRow()
    var
        Pg: TestPage "TP Cue In NoPageType";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckNoPageType(Pg, 'W', HeldStoredRow());
        Pg.Close();
    end;

    // A page without PageType, a plain cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure NoPageType_Plain_LongNumber()
    var
        Pg: TestPage "TP Cue In NoPageType";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckNoPageType(Pg, 'P', HeldLongNumber());
        Pg.Close();
    end;

    // A page without PageType, a wide cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure NoPageType_Wide_LongNumber()
    var
        Pg: TestPage "TP Cue In NoPageType";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckNoPageType(Pg, 'W', HeldLongNumber());
        Pg.Close();
    end;

    // A page without PageType, a plain cuegroup, an empty table.
    [Test]
    procedure NoPageType_Plain_NoRow()
    var
        Pg: TestPage "TP Cue In NoPageType";
    begin
        Initialize();
        Pg.OpenView();
        CheckNoPageType(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A page without PageType, a wide cuegroup, an empty table.
    [Test]
    procedure NoPageType_Wide_NoRow()
    var
        Pg: TestPage "TP Cue In NoPageType";
    begin
        Initialize();
        Pg.OpenView();
        CheckNoPageType(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A page without PageType, a plain cuegroup, an empty table and a filter.
    [Test]
    procedure NoPageType_Plain_FilterOnNoRow()
    var
        Pg: TestPage "TP Cue In NoPageType";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckNoPageType(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A page without PageType, a wide cuegroup, an empty table and a filter.
    [Test]
    procedure NoPageType_Wide_FilterOnNoRow()
    var
        Pg: TestPage "TP Cue In NoPageType";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckNoPageType(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A page without PageType, a plain cuegroup, a filter that took the row.
    [Test]
    procedure NoPageType_Plain_FilterWithoutMatch()
    var
        Pg: TestPage "TP Cue In NoPageType";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckNoPageType(Pg, 'P', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A page without PageType, a wide cuegroup, a filter that took the row.
    [Test]
    procedure NoPageType_Wide_FilterWithoutMatch()
    var
        Pg: TestPage "TP Cue In NoPageType";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckNoPageType(Pg, 'W', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A page without PageType, a plain cuegroup, the new row of OpenNew.
    [Test]
    procedure NoPageType_Plain_OpenNew()
    var
        Pg: TestPage "TP Cue In NoPageType";
    begin
        Initialize();
        Pg.OpenNew();
        CheckNoPageType(Pg, 'P', HeldOpenNew());
        Pg.Close();
    end;

    // A page without PageType, a wide cuegroup, the new row of OpenNew.
    [Test]
    procedure NoPageType_Wide_OpenNew()
    var
        Pg: TestPage "TP Cue In NoPageType";
    begin
        Initialize();
        Pg.OpenNew();
        CheckNoPageType(Pg, 'W', HeldOpenNew());
        Pg.Close();
    end;

    // A page without PageType, a plain cuegroup, an empty table opened with OpenEdit.
    [Test]
    procedure NoPageType_Plain_NoRowOpenEdit()
    var
        Pg: TestPage "TP Cue In NoPageType";
    begin
        Initialize();
        Pg.OpenEdit();
        CheckNoPageType(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A page without PageType, a wide cuegroup, an empty table opened with OpenEdit.
    [Test]
    procedure NoPageType_Wide_NoRowOpenEdit()
    var
        Pg: TestPage "TP Cue In NoPageType";
    begin
        Initialize();
        Pg.OpenEdit();
        CheckNoPageType(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A page without PageType, a plain cuegroup, OpenEdit and a filter that took the row.
    [Test]
    procedure NoPageType_Plain_FilterWithoutMatchOpenEdit()
    var
        Pg: TestPage "TP Cue In NoPageType";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenEdit();
        Pg.Filter.SetFilter("No.", 'X');
        CheckNoPageType(Pg, 'P', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A page without PageType, a wide cuegroup, OpenEdit and a filter that took the row.
    [Test]
    procedure NoPageType_Wide_FilterWithoutMatchOpenEdit()
    var
        Pg: TestPage "TP Cue In NoPageType";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenEdit();
        Pg.Filter.SetFilter("No.", 'X');
        CheckNoPageType(Pg, 'W', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A CardPart, a plain cuegroup, a stored row.
    [Test]
    procedure CardPart_Plain_StoredRow()
    var
        Pg: TestPage "TP Cue In CardPart";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckCardPart(Pg, 'P', HeldStoredRow());
        Pg.Close();
    end;

    // A CardPart, a wide cuegroup, a stored row.
    [Test]
    procedure CardPart_Wide_StoredRow()
    var
        Pg: TestPage "TP Cue In CardPart";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckCardPart(Pg, 'W', HeldStoredRow());
        Pg.Close();
    end;

    // A CardPart, a plain cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure CardPart_Plain_LongNumber()
    var
        Pg: TestPage "TP Cue In CardPart";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckCardPart(Pg, 'P', HeldLongNumber());
        Pg.Close();
    end;

    // A CardPart, a wide cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure CardPart_Wide_LongNumber()
    var
        Pg: TestPage "TP Cue In CardPart";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckCardPart(Pg, 'W', HeldLongNumber());
        Pg.Close();
    end;

    // A CardPart, a plain cuegroup, an empty table.
    [Test]
    procedure CardPart_Plain_NoRow()
    var
        Pg: TestPage "TP Cue In CardPart";
    begin
        Initialize();
        Pg.OpenView();
        CheckCardPart(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A CardPart, a wide cuegroup, an empty table.
    [Test]
    procedure CardPart_Wide_NoRow()
    var
        Pg: TestPage "TP Cue In CardPart";
    begin
        Initialize();
        Pg.OpenView();
        CheckCardPart(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A CardPart, a plain cuegroup, an empty table and a filter.
    [Test]
    procedure CardPart_Plain_FilterOnNoRow()
    var
        Pg: TestPage "TP Cue In CardPart";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckCardPart(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A CardPart, a wide cuegroup, an empty table and a filter.
    [Test]
    procedure CardPart_Wide_FilterOnNoRow()
    var
        Pg: TestPage "TP Cue In CardPart";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckCardPart(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A CardPart, a plain cuegroup, a filter that took the row.
    [Test]
    procedure CardPart_Plain_FilterWithoutMatch()
    var
        Pg: TestPage "TP Cue In CardPart";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckCardPart(Pg, 'P', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A CardPart, a wide cuegroup, a filter that took the row.
    [Test]
    procedure CardPart_Wide_FilterWithoutMatch()
    var
        Pg: TestPage "TP Cue In CardPart";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckCardPart(Pg, 'W', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A CardPart, a plain cuegroup, the new row of OpenNew.
    [Test]
    procedure CardPart_Plain_OpenNew()
    var
        Pg: TestPage "TP Cue In CardPart";
    begin
        Initialize();
        Pg.OpenNew();
        CheckCardPart(Pg, 'P', HeldOpenNew());
        Pg.Close();
    end;

    // A CardPart, a wide cuegroup, the new row of OpenNew.
    [Test]
    procedure CardPart_Wide_OpenNew()
    var
        Pg: TestPage "TP Cue In CardPart";
    begin
        Initialize();
        Pg.OpenNew();
        CheckCardPart(Pg, 'W', HeldOpenNew());
        Pg.Close();
    end;

    // A CardPart, a plain cuegroup, an empty table opened with OpenEdit.
    [Test]
    procedure CardPart_Plain_NoRowOpenEdit()
    var
        Pg: TestPage "TP Cue In CardPart";
    begin
        Initialize();
        Pg.OpenEdit();
        CheckCardPart(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A CardPart, a wide cuegroup, an empty table opened with OpenEdit.
    [Test]
    procedure CardPart_Wide_NoRowOpenEdit()
    var
        Pg: TestPage "TP Cue In CardPart";
    begin
        Initialize();
        Pg.OpenEdit();
        CheckCardPart(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A CardPart, a plain cuegroup, OpenEdit and a filter that took the row.
    [Test]
    procedure CardPart_Plain_FilterWithoutMatchOpenEdit()
    var
        Pg: TestPage "TP Cue In CardPart";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenEdit();
        Pg.Filter.SetFilter("No.", 'X');
        CheckCardPart(Pg, 'P', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A CardPart, a wide cuegroup, OpenEdit and a filter that took the row.
    [Test]
    procedure CardPart_Wide_FilterWithoutMatchOpenEdit()
    var
        Pg: TestPage "TP Cue In CardPart";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenEdit();
        Pg.Filter.SetFilter("No.", 'X');
        CheckCardPart(Pg, 'W', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A ListPart, a plain cuegroup, a stored row.
    [Test]
    procedure ListPart_Plain_StoredRow()
    var
        Pg: TestPage "TP Cue In ListPart";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckListPart(Pg, 'P', HeldStoredRow());
        Pg.Close();
    end;

    // A ListPart, a wide cuegroup, a stored row.
    [Test]
    procedure ListPart_Wide_StoredRow()
    var
        Pg: TestPage "TP Cue In ListPart";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        CheckListPart(Pg, 'W', HeldStoredRow());
        Pg.Close();
    end;

    // A ListPart, a plain cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure ListPart_Plain_LongNumber()
    var
        Pg: TestPage "TP Cue In ListPart";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckListPart(Pg, 'P', HeldLongNumber());
        Pg.Close();
    end;

    // A ListPart, a wide cuegroup, a stored row whose Integer and ordinals are 1000.
    [Test]
    procedure ListPart_Wide_LongNumber()
    var
        Pg: TestPage "TP Cue In ListPart";
    begin
        Initialize();
        Store(1000, 'R1');
        Pg.OpenView();
        CheckListPart(Pg, 'W', HeldLongNumber());
        Pg.Close();
    end;

    // A ListPart, a plain cuegroup, an empty table.
    [Test]
    procedure ListPart_Plain_NoRow()
    var
        Pg: TestPage "TP Cue In ListPart";
    begin
        Initialize();
        Pg.OpenView();
        CheckListPart(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A ListPart, a wide cuegroup, an empty table.
    [Test]
    procedure ListPart_Wide_NoRow()
    var
        Pg: TestPage "TP Cue In ListPart";
    begin
        Initialize();
        Pg.OpenView();
        CheckListPart(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A ListPart, a plain cuegroup, an empty table and a filter.
    [Test]
    procedure ListPart_Plain_FilterOnNoRow()
    var
        Pg: TestPage "TP Cue In ListPart";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckListPart(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A ListPart, a wide cuegroup, an empty table and a filter.
    [Test]
    procedure ListPart_Wide_FilterOnNoRow()
    var
        Pg: TestPage "TP Cue In ListPart";
    begin
        Initialize();
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckListPart(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A ListPart, a plain cuegroup, a filter that took the row.
    [Test]
    procedure ListPart_Plain_FilterWithoutMatch()
    var
        Pg: TestPage "TP Cue In ListPart";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckListPart(Pg, 'P', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A ListPart, a wide cuegroup, a filter that took the row.
    [Test]
    procedure ListPart_Wide_FilterWithoutMatch()
    var
        Pg: TestPage "TP Cue In ListPart";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenView();
        Pg.Filter.SetFilter("No.", 'X');
        CheckListPart(Pg, 'W', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A ListPart, a plain cuegroup, the new row of OpenNew.
    [Test]
    procedure ListPart_Plain_OpenNew()
    var
        Pg: TestPage "TP Cue In ListPart";
    begin
        Initialize();
        Pg.OpenNew();
        CheckListPart(Pg, 'P', HeldOpenNew());
        Pg.Close();
    end;

    // A ListPart, a wide cuegroup, the new row of OpenNew.
    [Test]
    procedure ListPart_Wide_OpenNew()
    var
        Pg: TestPage "TP Cue In ListPart";
    begin
        Initialize();
        Pg.OpenNew();
        CheckListPart(Pg, 'W', HeldOpenNew());
        Pg.Close();
    end;

    // A ListPart, a plain cuegroup, an empty table opened with OpenEdit.
    [Test]
    procedure ListPart_Plain_NoRowOpenEdit()
    var
        Pg: TestPage "TP Cue In ListPart";
    begin
        Initialize();
        Pg.OpenEdit();
        CheckListPart(Pg, 'P', HeldNoRow());
        Pg.Close();
    end;

    // A ListPart, a wide cuegroup, an empty table opened with OpenEdit.
    [Test]
    procedure ListPart_Wide_NoRowOpenEdit()
    var
        Pg: TestPage "TP Cue In ListPart";
    begin
        Initialize();
        Pg.OpenEdit();
        CheckListPart(Pg, 'W', HeldNoRow());
        Pg.Close();
    end;

    // A ListPart, a plain cuegroup, OpenEdit and a filter that took the row.
    [Test]
    procedure ListPart_Plain_FilterWithoutMatchOpenEdit()
    var
        Pg: TestPage "TP Cue In ListPart";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenEdit();
        Pg.Filter.SetFilter("No.", 'X');
        CheckListPart(Pg, 'P', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    // A ListPart, a wide cuegroup, OpenEdit and a filter that took the row.
    [Test]
    procedure ListPart_Wide_FilterWithoutMatchOpenEdit()
    var
        Pg: TestPage "TP Cue In ListPart";
    begin
        Initialize();
        Store(1, 'R1');
        Pg.OpenEdit();
        Pg.Filter.SetFilter("No.", 'X');
        CheckListPart(Pg, 'W', HeldFilterWithoutMatch());
        Pg.Close();
    end;

    local procedure HeldStoredRowWithExtension(): Text
    begin
        exit('0|1|1|1|1.50|0|0|1|1|1|1.50|0|0|1|1|1|1.50|0|0|1|1|1|1.50|0|1|1|1.50|0|1|1|1|1.50|0|0|1|1|1|1.50|0');
    end;

    local procedure HeldLongNumberWithExtension(): Text
    begin
        exit('0|999+|999+|999+|1.50|0|0|999+|999+|999+|1.50|0|0|999+|999+|999+|1.50|0|0|999+|999+|999+|1.50|0|999+|999+|1.50|0|999+|999+|999+|1.50|0|0|999+|999+|999+|1.50|0');
    end;

    local procedure HeldNoRowWithExtension(): Text
    begin
        exit('0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0');
    end;

    local procedure HeldFilterWithoutMatchWithExtension(): Text
    begin
        exit('0|||||0|0|||||0|0|||||0|0|||||0||||0|||||0|0|||||0');
    end;

    local procedure HeldOpenNewWithExtension(): Text
    begin
        exit('0|0|0|0|0.00|0|0|0|0|0|0.00|0|0|0|0|0|0.00|0|0|0|0|0|0.00|0|0|0|0.00|0|0|0|0|0.00|0|0|0|0|0|0.00|0');
    end;

    local procedure HeldStoredRow(): Text
    begin
        exit('0|1|1|1|1.50|0|0|1|1|1|1.50|0|0|1|1|1|1.50|0|0|1|1|1|1.50|0|1|1|1.50');
    end;

    local procedure HeldLongNumber(): Text
    begin
        exit('0|999+|999+|999+|1.50|0|0|999+|999+|999+|1.50|0|0|999+|999+|999+|1.50|0|0|999+|999+|999+|1.50|0|999+|999+|1.50');
    end;

    local procedure HeldNoRow(): Text
    begin
        exit('0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0|0');
    end;

    local procedure HeldFilterWithoutMatch(): Text
    begin
        exit('0|||||0|0|||||0|0|||||0|0|||||0|||');
    end;

    local procedure HeldOpenNew(): Text
    begin
        exit('0|0|0|0|0.00|0|0|0|0|0|0.00|0|0|0|0|0|0.00|0|0|0|0|0|0.00|0|0|0|0.00');
    end;

    local procedure CheckCard(var Pg: TestPage "TP Cue In Card"; Prefix: Text; Held: Text)
    var
        Ids, Names, Values: List of [Text];
        Differences, Shown, Wanted: Text;
        Call, Id, Place: Integer;
    begin
        Names := CuePlaceValues.Names(true);
        Values := Held.Split('|');
        if Prefix = 'P' then
            Ids := '83765706,860758368,1824285000,487854120,1229640017,688556825,30488998,1068422500,879632404,1185851220,516658323,1366525541,1679983324,33937686,2028388254,1885423058,462942181,505733949,178825521,316116767,307555191,448416703,2067376544,1666499166,190012791,819129498,89842120,1428534153,1388815449,1979732305,752216903,393754616,1899521750,1332960957,714078771,123854693,1411823539,331469940,200288286'.Split(',')
        else
            Ids := '75351873,1435286657,2108788439,772178481,1663520798,1565613696,1233055419,1743449445,511477453,2009502795,1953358010,2054896700,134017099,1627611717,354063021,1373009851,181108348,1438792090,227627368,1638874894,1596109242,883445014,2054954943,1942426439,1903504274,797609777,2065212447,26938968,718630306,1828903030,1240079002,1948631313,1960236023,953952228,1882612990,505876106,1394679798,1041047475,904844917'.Split(',');
        for Place := 1 to Names.Count() do begin
            Evaluate(Id, Ids.Get(Place));
            for Call := 1 to 8 do begin
                Shown := 'equal';
                ClearLastError();
                if not TryCard(Pg, Id, Call, Shown) then
                    Shown := GetLastErrorText().Replace(', Destination', '; Destination');
                Wanted := CuePlaceValues.Answer(Values.Get(Place), Call, Prefix + Names.Get(Place));
                if Shown <> Wanted then
                    Differences += StrSubstNo('%1 %2: %3 | ', Prefix + Names.Get(Place), Call, Shown);
            end;
        end;
        Assert.AreEqual('', Differences, 'Answers other than the expected ones');
    end;

    [TryFunction]
    local procedure TryCard(var Pg: TestPage "TP Cue In Card"; Id: Integer; Call: Integer; var Shown: Text)
    begin
        case Call of
            1:
                Shown := Pg.GetField(Id).Value();
            2:
                Shown := Format(Pg.GetField(Id).AsInteger(), 0, 9);
            3:
                Shown := Format(Pg.GetField(Id).AsDecimal(), 0, 9);
            4:
                Shown := Format(Pg.GetField(Id).AsBoolean(), 0, 9);
            5:
                Shown := Format(Pg.GetField(Id).AsDate(), 0, 9);
            6:
                Shown := Format(Pg.GetField(Id).AsTime(), 0, 9);
            7:
                Pg.GetField(Id).AssertEquals('0');
            8:
                Pg.GetField(Id).AssertEquals('');
        end;
    end;

    local procedure CheckList(var Pg: TestPage "TP Cue In List"; Prefix: Text; Held: Text)
    var
        Ids, Names, Values: List of [Text];
        Differences, Shown, Wanted: Text;
        Call, Id, Place: Integer;
    begin
        Names := CuePlaceValues.Names(true);
        Values := Held.Split('|');
        if Prefix = 'P' then
            Ids := '813977071,436483009,445044585,156368031,1474990976,151774338,2059223227,1731494923,898380419,1065057205,1056123052,1049987466,2133936939,1128894805,1590627363,68024613,921831594,1620437140,1558073462,1944187168,603346168,1937892376,1197991151,1695612967,1901367968,105160161,1240810351,782905130,1498308160,249125800,1186993544,387095887,645365625,304811450,1855943876,50534324,663493452,1345756403,1031225093'.Split(',')
        else
            Ids := '1264315384,485303726,802956262,933073270,117476447,1892798183,179312948,564864686,241462086,443662362,83719453,1462647867,486445090,1179884852,1120631876,1651374388,624552389,1181958317,490235167,1779972641,1764102455,637011601,1318834814,1742357280,1294793959,1220859048,2040852710,1105729671,1213007065,1803923921,1395798839,1209278938,1056622360,644833859,1754504189,362556853,1860014093,1111199358,644807020'.Split(',');
        for Place := 1 to Names.Count() do begin
            Evaluate(Id, Ids.Get(Place));
            for Call := 1 to 8 do begin
                Shown := 'equal';
                ClearLastError();
                if not TryList(Pg, Id, Call, Shown) then
                    Shown := GetLastErrorText().Replace(', Destination', '; Destination');
                Wanted := CuePlaceValues.Answer(Values.Get(Place), Call, Prefix + Names.Get(Place));
                if Shown <> Wanted then
                    Differences += StrSubstNo('%1 %2: %3 | ', Prefix + Names.Get(Place), Call, Shown);
            end;
        end;
        Assert.AreEqual('', Differences, 'Answers other than the expected ones');
    end;

    [TryFunction]
    local procedure TryList(var Pg: TestPage "TP Cue In List"; Id: Integer; Call: Integer; var Shown: Text)
    begin
        case Call of
            1:
                Shown := Pg.GetField(Id).Value();
            2:
                Shown := Format(Pg.GetField(Id).AsInteger(), 0, 9);
            3:
                Shown := Format(Pg.GetField(Id).AsDecimal(), 0, 9);
            4:
                Shown := Format(Pg.GetField(Id).AsBoolean(), 0, 9);
            5:
                Shown := Format(Pg.GetField(Id).AsDate(), 0, 9);
            6:
                Shown := Format(Pg.GetField(Id).AsTime(), 0, 9);
            7:
                Pg.GetField(Id).AssertEquals('0');
            8:
                Pg.GetField(Id).AssertEquals('');
        end;
    end;

    local procedure CheckDocument(var Pg: TestPage "TP Cue In Document"; Prefix: Text; Held: Text)
    var
        Ids, Names, Values: List of [Text];
        Differences, Shown, Wanted: Text;
        Call, Id, Place: Integer;
    begin
        Names := CuePlaceValues.Names(false);
        Values := Held.Split('|');
        if Prefix = 'P' then
            Ids := '553344448,624236538,482142286,1921421166,1892789449,736296431,1447281692,1349671510,992421922,1858338542,1036345381,314609021,964615178,618977460,942380060,509171204,1342129027,1505208395,676667641,775960743,185043887,1116771145,779688870,725774952,1098112479,1575449712,98047362'.Split(',')
        else
            Ids := '1035976105,1312002183,679508623,382671769,2029480984,1260556874,295117539,490604077,1370114245,216254957,130882284,14524286,2000249469,773253699,1422870411,698821965,1416558530,1005076948,422778546,1429098536,1206407168,299963968,1345523673,2111135025,723324232,1695834233,426439945'.Split(',');
        for Place := 1 to Names.Count() do begin
            Evaluate(Id, Ids.Get(Place));
            for Call := 1 to 8 do begin
                Shown := 'equal';
                ClearLastError();
                if not TryDocument(Pg, Id, Call, Shown) then
                    Shown := GetLastErrorText().Replace(', Destination', '; Destination');
                Wanted := CuePlaceValues.Answer(Values.Get(Place), Call, Prefix + Names.Get(Place));
                if Shown <> Wanted then
                    Differences += StrSubstNo('%1 %2: %3 | ', Prefix + Names.Get(Place), Call, Shown);
            end;
        end;
        Assert.AreEqual('', Differences, 'Answers other than the expected ones');
    end;

    [TryFunction]
    local procedure TryDocument(var Pg: TestPage "TP Cue In Document"; Id: Integer; Call: Integer; var Shown: Text)
    begin
        case Call of
            1:
                Shown := Pg.GetField(Id).Value();
            2:
                Shown := Format(Pg.GetField(Id).AsInteger(), 0, 9);
            3:
                Shown := Format(Pg.GetField(Id).AsDecimal(), 0, 9);
            4:
                Shown := Format(Pg.GetField(Id).AsBoolean(), 0, 9);
            5:
                Shown := Format(Pg.GetField(Id).AsDate(), 0, 9);
            6:
                Shown := Format(Pg.GetField(Id).AsTime(), 0, 9);
            7:
                Pg.GetField(Id).AssertEquals('0');
            8:
                Pg.GetField(Id).AssertEquals('');
        end;
    end;

    local procedure CheckWorksheet(var Pg: TestPage "TP Cue In Worksheet"; Prefix: Text; Held: Text)
    var
        Ids, Names, Values: List of [Text];
        Differences, Shown, Wanted: Text;
        Call, Id, Place: Integer;
    begin
        Names := CuePlaceValues.Names(false);
        Values := Held.Split('|');
        if Prefix = 'P' then
            Ids := '698892153,1665504039,1074587183,1094546633,1669232166,747999464,169986627,1638546435,1264473525,1385166861,2013116030,1119654252,1419597699,751512691,127997477,1511917683,1069657780,1701120222,39657312,1995360218,1631312018,113895090,1031054167,1329298191,1611410422,1890854359,1452978951'.Split(',')
        else
            Ids := '587005938,958633624,74048,236562560,1784539111,1978028175,1270470638,462432868,185425932,2083726396,934068437,1137595267,791426348,1981353294,1699527398,527076934,1541784765,1820003429,512828695,1848533945,1855516495,1189145945,853473112,246671222,158489777,408323454,1473438352'.Split(',');
        for Place := 1 to Names.Count() do begin
            Evaluate(Id, Ids.Get(Place));
            for Call := 1 to 8 do begin
                Shown := 'equal';
                ClearLastError();
                if not TryWorksheet(Pg, Id, Call, Shown) then
                    Shown := GetLastErrorText().Replace(', Destination', '; Destination');
                Wanted := CuePlaceValues.Answer(Values.Get(Place), Call, Prefix + Names.Get(Place));
                if Shown <> Wanted then
                    Differences += StrSubstNo('%1 %2: %3 | ', Prefix + Names.Get(Place), Call, Shown);
            end;
        end;
        Assert.AreEqual('', Differences, 'Answers other than the expected ones');
    end;

    [TryFunction]
    local procedure TryWorksheet(var Pg: TestPage "TP Cue In Worksheet"; Id: Integer; Call: Integer; var Shown: Text)
    begin
        case Call of
            1:
                Shown := Pg.GetField(Id).Value();
            2:
                Shown := Format(Pg.GetField(Id).AsInteger(), 0, 9);
            3:
                Shown := Format(Pg.GetField(Id).AsDecimal(), 0, 9);
            4:
                Shown := Format(Pg.GetField(Id).AsBoolean(), 0, 9);
            5:
                Shown := Format(Pg.GetField(Id).AsDate(), 0, 9);
            6:
                Shown := Format(Pg.GetField(Id).AsTime(), 0, 9);
            7:
                Pg.GetField(Id).AssertEquals('0');
            8:
                Pg.GetField(Id).AssertEquals('');
        end;
    end;

    local procedure CheckListPlus(var Pg: TestPage "TP Cue In ListPlus"; Prefix: Text; Held: Text)
    var
        Ids, Names, Values: List of [Text];
        Differences, Shown, Wanted: Text;
        Call, Id, Place: Integer;
    begin
        Names := CuePlaceValues.Names(false);
        Values := Held.Split('|');
        if Prefix = 'P' then
            Ids := '1716652178,765724956,1042731892,775881916,294089387,170249213,322562910,2029532344,1665484144,67483440,1115670775,227059935,471736,1901994514,842011354,411560246,2066722207,1880656089,2027629973,1509076773,235528077,1461064293,1041973916,1422838854,1716027117,390923006,1356305324'.Split(',')
        else
            Ids := '2128115803,640082235,1913630931,1696633685,83499098,1345010212,1494359935,934463,7627113,1641136369,494471458,738232512,1474237231,1104740735,353848535,1246222753,1278752576,975405378,458303164,48205814,2042656382,2147333198,223543611,726368285,1110842678,621401941,797516549'.Split(',');
        for Place := 1 to Names.Count() do begin
            Evaluate(Id, Ids.Get(Place));
            for Call := 1 to 8 do begin
                Shown := 'equal';
                ClearLastError();
                if not TryListPlus(Pg, Id, Call, Shown) then
                    Shown := GetLastErrorText().Replace(', Destination', '; Destination');
                Wanted := CuePlaceValues.Answer(Values.Get(Place), Call, Prefix + Names.Get(Place));
                if Shown <> Wanted then
                    Differences += StrSubstNo('%1 %2: %3 | ', Prefix + Names.Get(Place), Call, Shown);
            end;
        end;
        Assert.AreEqual('', Differences, 'Answers other than the expected ones');
    end;

    [TryFunction]
    local procedure TryListPlus(var Pg: TestPage "TP Cue In ListPlus"; Id: Integer; Call: Integer; var Shown: Text)
    begin
        case Call of
            1:
                Shown := Pg.GetField(Id).Value();
            2:
                Shown := Format(Pg.GetField(Id).AsInteger(), 0, 9);
            3:
                Shown := Format(Pg.GetField(Id).AsDecimal(), 0, 9);
            4:
                Shown := Format(Pg.GetField(Id).AsBoolean(), 0, 9);
            5:
                Shown := Format(Pg.GetField(Id).AsDate(), 0, 9);
            6:
                Shown := Format(Pg.GetField(Id).AsTime(), 0, 9);
            7:
                Pg.GetField(Id).AssertEquals('0');
            8:
                Pg.GetField(Id).AssertEquals('');
        end;
    end;

    local procedure CheckNavigatePage(var Pg: TestPage "TP Cue In NavigatePage"; Prefix: Text; Held: Text)
    var
        Ids, Names, Values: List of [Text];
        Differences, Shown, Wanted: Text;
        Call, Id, Place: Integer;
    begin
        Names := CuePlaceValues.Names(false);
        Values := Held.Split('|');
        if Prefix = 'P' then
            Ids := '1838645045,140205765,1133342931,949295301,1668514300,533870054,1814819903,215099281,1263889319,615775153,1530047856,1304557134,171460401,1918092497,439103897,1700690879,276964526,1159062960,203454958,1610164124,1887171060,1144225220,1138528555,2090356349,245661572,863540293,717297141'.Split(',')
        else
            Ids := '676643876,296482794,1697967774,471204142,132521701,1850893251,598006032,209677450,1869139042,911915170,368108921,11017151,600168186,1697950064,637966904,692923688,998286977,1686445193,303874437,2102374309,828825613,6974069,1636009850,476390140,736131779,2066678604,1379436610'.Split(',');
        for Place := 1 to Names.Count() do begin
            Evaluate(Id, Ids.Get(Place));
            for Call := 1 to 8 do begin
                Shown := 'equal';
                ClearLastError();
                if not TryNavigatePage(Pg, Id, Call, Shown) then
                    Shown := GetLastErrorText().Replace(', Destination', '; Destination');
                Wanted := CuePlaceValues.Answer(Values.Get(Place), Call, Prefix + Names.Get(Place));
                if Shown <> Wanted then
                    Differences += StrSubstNo('%1 %2: %3 | ', Prefix + Names.Get(Place), Call, Shown);
            end;
        end;
        Assert.AreEqual('', Differences, 'Answers other than the expected ones');
    end;

    [TryFunction]
    local procedure TryNavigatePage(var Pg: TestPage "TP Cue In NavigatePage"; Id: Integer; Call: Integer; var Shown: Text)
    begin
        case Call of
            1:
                Shown := Pg.GetField(Id).Value();
            2:
                Shown := Format(Pg.GetField(Id).AsInteger(), 0, 9);
            3:
                Shown := Format(Pg.GetField(Id).AsDecimal(), 0, 9);
            4:
                Shown := Format(Pg.GetField(Id).AsBoolean(), 0, 9);
            5:
                Shown := Format(Pg.GetField(Id).AsDate(), 0, 9);
            6:
                Shown := Format(Pg.GetField(Id).AsTime(), 0, 9);
            7:
                Pg.GetField(Id).AssertEquals('0');
            8:
                Pg.GetField(Id).AssertEquals('');
        end;
    end;

    local procedure CheckStandardDialog(var Pg: TestPage "TP Cue In StandardDialog"; Prefix: Text; Held: Text)
    var
        Ids, Names, Values: List of [Text];
        Differences, Shown, Wanted: Text;
        Call, Id, Place: Integer;
    begin
        Names := CuePlaceValues.Names(false);
        Values := Held.Split('|');
        if Prefix = 'P' then
            Ids := '624023684,2061419082,108545218,365323378,1920222085,1756696355,448322224,929072106,1887779778,1422413758,1129080281,922573985,1869926938,1285144976,225161816,823902728,627058593,1297186647,1832311323,1577299707,1485695597,1400829205,979139866,1870245276,291240605,1114140076,310487522'.Split(',')
        else
            Ids := '1617000811,1502659035,1518759565,810727781,241257572,2073175366,1758681759,866023217,1355296007,2043528209,2113995504,1562657106,971522031,175413169,2045906055,926182753,1574569522,716834448,950863630,442726524,22597164,1891633892,28909045,56464483,746825436,1395289627,233613163'.Split(',');
        for Place := 1 to Names.Count() do begin
            Evaluate(Id, Ids.Get(Place));
            for Call := 1 to 8 do begin
                Shown := 'equal';
                ClearLastError();
                if not TryStandardDialog(Pg, Id, Call, Shown) then
                    Shown := GetLastErrorText().Replace(', Destination', '; Destination');
                Wanted := CuePlaceValues.Answer(Values.Get(Place), Call, Prefix + Names.Get(Place));
                if Shown <> Wanted then
                    Differences += StrSubstNo('%1 %2: %3 | ', Prefix + Names.Get(Place), Call, Shown);
            end;
        end;
        Assert.AreEqual('', Differences, 'Answers other than the expected ones');
    end;

    [TryFunction]
    local procedure TryStandardDialog(var Pg: TestPage "TP Cue In StandardDialog"; Id: Integer; Call: Integer; var Shown: Text)
    begin
        case Call of
            1:
                Shown := Pg.GetField(Id).Value();
            2:
                Shown := Format(Pg.GetField(Id).AsInteger(), 0, 9);
            3:
                Shown := Format(Pg.GetField(Id).AsDecimal(), 0, 9);
            4:
                Shown := Format(Pg.GetField(Id).AsBoolean(), 0, 9);
            5:
                Shown := Format(Pg.GetField(Id).AsDate(), 0, 9);
            6:
                Shown := Format(Pg.GetField(Id).AsTime(), 0, 9);
            7:
                Pg.GetField(Id).AssertEquals('0');
            8:
                Pg.GetField(Id).AssertEquals('');
        end;
    end;

    local procedure CheckConfirmationDialog(var Pg: TestPage "TP Cue In ConfirmationDialog"; Prefix: Text; Held: Text)
    var
        Ids, Names, Values: List of [Text];
        Differences, Shown, Wanted: Text;
        Call, Id, Place: Integer;
    begin
        Names := CuePlaceValues.Names(false);
        Values := Held.Split('|');
        if Prefix = 'P' then
            Ids := '267914165,1623984181,1879445315,849935291,1210649546,1056586380,220516945,499894543,1978883143,1708170719,1600015730,1950450128,951434209,1484907697,736411527,666587759,1495111024,22194222,1755338868,101829274,378836210,1904746946,1189348949,1188457773,706598682,38848091,584579541'.Split(',')
        else
            Ids := '95702754,1082065548,870808316,68205452,1678974715,1279952147,1052214226,1190410680,510627616,970976352,1273985543,1512819887,630721432,739600738,1744704074,1708775206,1969601745,330211017,1403595653,2060725963,1269188163,1697007755,643023468,1840559178,970388675,1040337938,1821118884'.Split(',');
        for Place := 1 to Names.Count() do begin
            Evaluate(Id, Ids.Get(Place));
            for Call := 1 to 8 do begin
                Shown := 'equal';
                ClearLastError();
                if not TryConfirmationDialog(Pg, Id, Call, Shown) then
                    Shown := GetLastErrorText().Replace(', Destination', '; Destination');
                Wanted := CuePlaceValues.Answer(Values.Get(Place), Call, Prefix + Names.Get(Place));
                if Shown <> Wanted then
                    Differences += StrSubstNo('%1 %2: %3 | ', Prefix + Names.Get(Place), Call, Shown);
            end;
        end;
        Assert.AreEqual('', Differences, 'Answers other than the expected ones');
    end;

    [TryFunction]
    local procedure TryConfirmationDialog(var Pg: TestPage "TP Cue In ConfirmationDialog"; Id: Integer; Call: Integer; var Shown: Text)
    begin
        case Call of
            1:
                Shown := Pg.GetField(Id).Value();
            2:
                Shown := Format(Pg.GetField(Id).AsInteger(), 0, 9);
            3:
                Shown := Format(Pg.GetField(Id).AsDecimal(), 0, 9);
            4:
                Shown := Format(Pg.GetField(Id).AsBoolean(), 0, 9);
            5:
                Shown := Format(Pg.GetField(Id).AsDate(), 0, 9);
            6:
                Shown := Format(Pg.GetField(Id).AsTime(), 0, 9);
            7:
                Pg.GetField(Id).AssertEquals('0');
            8:
                Pg.GetField(Id).AssertEquals('');
        end;
    end;

    local procedure CheckNoPageType(var Pg: TestPage "TP Cue In NoPageType"; Prefix: Text; Held: Text)
    var
        Ids, Names, Values: List of [Text];
        Differences, Shown, Wanted: Text;
        Call, Id, Place: Integer;
    begin
        Names := CuePlaceValues.Names(false);
        Values := Held.Split('|');
        if Prefix = 'P' then
            Ids := '1671842139,1156298811,1865119789,1240360021,599715674,1801283876,555128705,1005871423,997309847,408352271,510465502,1507246144,1204298287,944747905,1695640105,976283809,966726080,1245344322,188364220,2001282826,6832258,1877695154,2021935045,456429341,654569014,351462997,341242885'.Split(',')
        else
            Ids := '2122041454,249508380,526515316,1232155580,222127189,286024451,1922915746,1260497992,1624546192,1982005200,110733815,2018418721,269467208,147494126,1207477286,141621302,178756449,1610717145,1997398379,736401883,2009950579,1191125349,1007514724,1692777798,2122666515,660861950,1812578988'.Split(',');
        for Place := 1 to Names.Count() do begin
            Evaluate(Id, Ids.Get(Place));
            for Call := 1 to 8 do begin
                Shown := 'equal';
                ClearLastError();
                if not TryNoPageType(Pg, Id, Call, Shown) then
                    Shown := GetLastErrorText().Replace(', Destination', '; Destination');
                Wanted := CuePlaceValues.Answer(Values.Get(Place), Call, Prefix + Names.Get(Place));
                if Shown <> Wanted then
                    Differences += StrSubstNo('%1 %2: %3 | ', Prefix + Names.Get(Place), Call, Shown);
            end;
        end;
        Assert.AreEqual('', Differences, 'Answers other than the expected ones');
    end;

    [TryFunction]
    local procedure TryNoPageType(var Pg: TestPage "TP Cue In NoPageType"; Id: Integer; Call: Integer; var Shown: Text)
    begin
        case Call of
            1:
                Shown := Pg.GetField(Id).Value();
            2:
                Shown := Format(Pg.GetField(Id).AsInteger(), 0, 9);
            3:
                Shown := Format(Pg.GetField(Id).AsDecimal(), 0, 9);
            4:
                Shown := Format(Pg.GetField(Id).AsBoolean(), 0, 9);
            5:
                Shown := Format(Pg.GetField(Id).AsDate(), 0, 9);
            6:
                Shown := Format(Pg.GetField(Id).AsTime(), 0, 9);
            7:
                Pg.GetField(Id).AssertEquals('0');
            8:
                Pg.GetField(Id).AssertEquals('');
        end;
    end;

    local procedure CheckCardPart(var Pg: TestPage "TP Cue In CardPart"; Prefix: Text; Held: Text)
    var
        Ids, Names, Values: List of [Text];
        Differences, Shown, Wanted: Text;
        Call, Id, Place: Integer;
    begin
        Names := CuePlaceValues.Names(false);
        Values := Held.Split('|');
        if Prefix = 'P' then
            Ids := '919299156,833514106,326613714,1956879330,499240821,1570485939,1229332608,379863738,15815538,454340910,1648416649,60308271,1064028598,45676320,917850312,659940184,323205329,459237479,1854972821,122809109,914346909,374082149,1583142678,530472276,1317380307,227426724,1265737422'.Split(',')
        else
            Ids := '1648929435,1045727509,1837265309,829127787,1721099380,844197526,91215439,1058145377,1066706953,178375743,853328608,1936540126,130999585,1387246177,1395807753,1458091345,1882652098,1931375264,1258210782,650622772,1649893956,898937036,95290309,1368353107,1022169900,1860813045,1619079067'.Split(',');
        for Place := 1 to Names.Count() do begin
            Evaluate(Id, Ids.Get(Place));
            for Call := 1 to 8 do begin
                Shown := 'equal';
                ClearLastError();
                if not TryCardPart(Pg, Id, Call, Shown) then
                    Shown := GetLastErrorText().Replace(', Destination', '; Destination');
                Wanted := CuePlaceValues.Answer(Values.Get(Place), Call, Prefix + Names.Get(Place));
                if Shown <> Wanted then
                    Differences += StrSubstNo('%1 %2: %3 | ', Prefix + Names.Get(Place), Call, Shown);
            end;
        end;
        Assert.AreEqual('', Differences, 'Answers other than the expected ones');
    end;

    [TryFunction]
    local procedure TryCardPart(var Pg: TestPage "TP Cue In CardPart"; Id: Integer; Call: Integer; var Shown: Text)
    begin
        case Call of
            1:
                Shown := Pg.GetField(Id).Value();
            2:
                Shown := Format(Pg.GetField(Id).AsInteger(), 0, 9);
            3:
                Shown := Format(Pg.GetField(Id).AsDecimal(), 0, 9);
            4:
                Shown := Format(Pg.GetField(Id).AsBoolean(), 0, 9);
            5:
                Shown := Format(Pg.GetField(Id).AsDate(), 0, 9);
            6:
                Shown := Format(Pg.GetField(Id).AsTime(), 0, 9);
            7:
                Pg.GetField(Id).AssertEquals('0');
            8:
                Pg.GetField(Id).AssertEquals('');
        end;
    end;

    local procedure CheckListPart(var Pg: TestPage "TP Cue In ListPart"; Prefix: Text; Held: Text)
    var
        Ids, Names, Values: List of [Text];
        Differences, Shown, Wanted: Text;
        Call, Id, Place: Integer;
    begin
        Names := CuePlaceValues.Names(false);
        Values := Held.Split('|');
        if Prefix = 'P' then
            Ids := '1276952311,1743834407,1152917551,1953269561,1556072056,310040918,1423474749,1828249523,990316059,1502337331,1445640692,290802078,1286781277,1763569251,1139450709,712306285,1929669918,1718545140,1297054930,315837112,1385201184,1215817056,399411975,1267979183,1206108888,73011481,1897517527'.Split(',')
        else
            Ids := '235321248,2066344294,1122244178,1051889650,797791383,1986097841,1679320836,1974433738,21559874,689973774,2007207429,1482973789,121649686,691905172,973731068,577093660,1415056739,460520235,817644583,1518522055,927605199,241569431,2030386490,810113976,1973688065,738520912,1125119390'.Split(',');
        for Place := 1 to Names.Count() do begin
            Evaluate(Id, Ids.Get(Place));
            for Call := 1 to 8 do begin
                Shown := 'equal';
                ClearLastError();
                if not TryListPart(Pg, Id, Call, Shown) then
                    Shown := GetLastErrorText().Replace(', Destination', '; Destination');
                Wanted := CuePlaceValues.Answer(Values.Get(Place), Call, Prefix + Names.Get(Place));
                if Shown <> Wanted then
                    Differences += StrSubstNo('%1 %2: %3 | ', Prefix + Names.Get(Place), Call, Shown);
            end;
        end;
        Assert.AreEqual('', Differences, 'Answers other than the expected ones');
    end;

    [TryFunction]
    local procedure TryListPart(var Pg: TestPage "TP Cue In ListPart"; Id: Integer; Call: Integer; var Shown: Text)
    begin
        case Call of
            1:
                Shown := Pg.GetField(Id).Value();
            2:
                Shown := Format(Pg.GetField(Id).AsInteger(), 0, 9);
            3:
                Shown := Format(Pg.GetField(Id).AsDecimal(), 0, 9);
            4:
                Shown := Format(Pg.GetField(Id).AsBoolean(), 0, 9);
            5:
                Shown := Format(Pg.GetField(Id).AsDate(), 0, 9);
            6:
                Shown := Format(Pg.GetField(Id).AsTime(), 0, 9);
            7:
                Pg.GetField(Id).AssertEquals('0');
            8:
                Pg.GetField(Id).AssertEquals('');
        end;
    end;
}
