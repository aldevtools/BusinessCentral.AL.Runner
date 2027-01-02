// The Value of a control in a plain and a wide cuegroup on each page kind and in each part, by what the control shows and with HideValue and
// BlankNumbers: a cut of corpus PR 3315, TestCuePlaces.al and TestCuePlacesInParts.al, read by name.
table 60150 "LT CPN Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(10; TextValue; Text[30]) { }
        field(20; TextFlow; Text[30]) { FieldClass = FlowField; CalcFormula = lookup("LT CPN Row".TextValue where("No." = field("No."))); }
        field(11; IntValue; Integer) { }
        field(21; IntFlow; Integer) { FieldClass = FlowField; CalcFormula = lookup("LT CPN Row".IntValue where("No." = field("No."))); }
        field(12; OptValue; Option) { OptionMembers = Zero,One; }
        field(22; OptFlow; Option) { OptionMembers = Zero,One; FieldClass = FlowField; CalcFormula = lookup("LT CPN Row".OptValue where("No." = field("No."))); }
        field(13; DecValue; Decimal) { }
        field(23; DecFlow; Decimal) { FieldClass = FlowField; CalcFormula = lookup("LT CPN Row".DecValue where("No." = field("No."))); }
    }
    keys
    {
        key(PK; "No.") { }
    }
}

page 60150 "LT CPN Card"
{
    PageType = Card;
    SourceTable = "LT CPN Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            cuegroup(Plain)
            {
                field(PFieldText; Rec.TextValue) { }
                field(PFieldInt; Rec.IntValue) { }
                field(PFieldOpt; Rec.OptValue) { }
                field(PFieldDec; Rec.DecValue) { }
                field(PVariableText; VarText) { }
                field(PVariableInt; VarInt) { }
                field(PVariableOpt; VarOpt) { }
                field(PVariableDec; VarDec) { }
                field(PFlowText; Rec.TextFlow) { }
                field(PFlowInt; Rec.IntFlow) { }
                field(PFlowOpt; Rec.OptFlow) { }
                field(PFlowDec; Rec.DecFlow) { }
                field(PHiddenText; Rec.TextValue) { HideValue = true; }
                field(PHiddenInt; Rec.IntValue) { HideValue = true; }
                field(PHiddenOpt; Rec.OptValue) { HideValue = true; }
                field(PHiddenDec; Rec.DecValue) { HideValue = true; }
                field(PBlankInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(PBlankDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
            cuegroup(Wide)
            {
                CuegroupLayout = Wide;
                field(WFieldText; Rec.TextValue) { }
                field(WFieldInt; Rec.IntValue) { }
                field(WFieldOpt; Rec.OptValue) { }
                field(WFieldDec; Rec.DecValue) { }
                field(WVariableText; VarText) { }
                field(WVariableInt; VarInt) { }
                field(WVariableOpt; VarOpt) { }
                field(WVariableDec; VarDec) { }
                field(WFlowText; Rec.TextFlow) { }
                field(WFlowInt; Rec.IntFlow) { }
                field(WFlowOpt; Rec.OptFlow) { }
                field(WFlowDec; Rec.DecFlow) { }
                field(WHiddenText; Rec.TextValue) { HideValue = true; }
                field(WHiddenInt; Rec.IntValue) { HideValue = true; }
                field(WHiddenOpt; Rec.OptValue) { HideValue = true; }
                field(WHiddenDec; Rec.DecValue) { HideValue = true; }
                field(WBlankInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(WBlankDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        VarText := Rec.TextValue;
        VarInt := Rec.IntValue;
        VarOpt := Rec.OptValue;
        VarDec := Rec.DecValue;
    end;

    var
        VarText: Text[30];
        VarInt: Integer;
        VarOpt: Option Zero,One;
        VarDec: Decimal;
}

page 60151 "LT CPN List"
{
    PageType = List;
    SourceTable = "LT CPN Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            cuegroup(Plain)
            {
                field(PFieldText; Rec.TextValue) { }
                field(PFieldInt; Rec.IntValue) { }
                field(PFieldOpt; Rec.OptValue) { }
                field(PFieldDec; Rec.DecValue) { }
                field(PVariableText; VarText) { }
                field(PVariableInt; VarInt) { }
                field(PVariableOpt; VarOpt) { }
                field(PVariableDec; VarDec) { }
                field(PFlowText; Rec.TextFlow) { }
                field(PFlowInt; Rec.IntFlow) { }
                field(PFlowOpt; Rec.OptFlow) { }
                field(PFlowDec; Rec.DecFlow) { }
                field(PHiddenText; Rec.TextValue) { HideValue = true; }
                field(PHiddenInt; Rec.IntValue) { HideValue = true; }
                field(PHiddenOpt; Rec.OptValue) { HideValue = true; }
                field(PHiddenDec; Rec.DecValue) { HideValue = true; }
                field(PBlankInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(PBlankDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
            cuegroup(Wide)
            {
                CuegroupLayout = Wide;
                field(WFieldText; Rec.TextValue) { }
                field(WFieldInt; Rec.IntValue) { }
                field(WFieldOpt; Rec.OptValue) { }
                field(WFieldDec; Rec.DecValue) { }
                field(WVariableText; VarText) { }
                field(WVariableInt; VarInt) { }
                field(WVariableOpt; VarOpt) { }
                field(WVariableDec; VarDec) { }
                field(WFlowText; Rec.TextFlow) { }
                field(WFlowInt; Rec.IntFlow) { }
                field(WFlowOpt; Rec.OptFlow) { }
                field(WFlowDec; Rec.DecFlow) { }
                field(WHiddenText; Rec.TextValue) { HideValue = true; }
                field(WHiddenInt; Rec.IntValue) { HideValue = true; }
                field(WHiddenOpt; Rec.OptValue) { HideValue = true; }
                field(WHiddenDec; Rec.DecValue) { HideValue = true; }
                field(WBlankInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(WBlankDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        VarText := Rec.TextValue;
        VarInt := Rec.IntValue;
        VarOpt := Rec.OptValue;
        VarDec := Rec.DecValue;
    end;

    var
        VarText: Text[30];
        VarInt: Integer;
        VarOpt: Option Zero,One;
        VarDec: Decimal;
}

page 60152 "LT CPN Document"
{
    PageType = Document;
    SourceTable = "LT CPN Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            cuegroup(Plain)
            {
                field(PFieldText; Rec.TextValue) { }
                field(PFieldInt; Rec.IntValue) { }
                field(PFieldOpt; Rec.OptValue) { }
                field(PFieldDec; Rec.DecValue) { }
                field(PVariableText; VarText) { }
                field(PVariableInt; VarInt) { }
                field(PVariableOpt; VarOpt) { }
                field(PVariableDec; VarDec) { }
                field(PFlowText; Rec.TextFlow) { }
                field(PFlowInt; Rec.IntFlow) { }
                field(PFlowOpt; Rec.OptFlow) { }
                field(PFlowDec; Rec.DecFlow) { }
                field(PHiddenText; Rec.TextValue) { HideValue = true; }
                field(PHiddenInt; Rec.IntValue) { HideValue = true; }
                field(PHiddenOpt; Rec.OptValue) { HideValue = true; }
                field(PHiddenDec; Rec.DecValue) { HideValue = true; }
                field(PBlankInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(PBlankDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
            cuegroup(Wide)
            {
                CuegroupLayout = Wide;
                field(WFieldText; Rec.TextValue) { }
                field(WFieldInt; Rec.IntValue) { }
                field(WFieldOpt; Rec.OptValue) { }
                field(WFieldDec; Rec.DecValue) { }
                field(WVariableText; VarText) { }
                field(WVariableInt; VarInt) { }
                field(WVariableOpt; VarOpt) { }
                field(WVariableDec; VarDec) { }
                field(WFlowText; Rec.TextFlow) { }
                field(WFlowInt; Rec.IntFlow) { }
                field(WFlowOpt; Rec.OptFlow) { }
                field(WFlowDec; Rec.DecFlow) { }
                field(WHiddenText; Rec.TextValue) { HideValue = true; }
                field(WHiddenInt; Rec.IntValue) { HideValue = true; }
                field(WHiddenOpt; Rec.OptValue) { HideValue = true; }
                field(WHiddenDec; Rec.DecValue) { HideValue = true; }
                field(WBlankInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(WBlankDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        VarText := Rec.TextValue;
        VarInt := Rec.IntValue;
        VarOpt := Rec.OptValue;
        VarDec := Rec.DecValue;
    end;

    var
        VarText: Text[30];
        VarInt: Integer;
        VarOpt: Option Zero,One;
        VarDec: Decimal;
}

page 60153 "LT CPN Worksheet"
{
    PageType = Worksheet;
    SourceTable = "LT CPN Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            cuegroup(Plain)
            {
                field(PFieldText; Rec.TextValue) { }
                field(PFieldInt; Rec.IntValue) { }
                field(PFieldOpt; Rec.OptValue) { }
                field(PFieldDec; Rec.DecValue) { }
                field(PVariableText; VarText) { }
                field(PVariableInt; VarInt) { }
                field(PVariableOpt; VarOpt) { }
                field(PVariableDec; VarDec) { }
                field(PFlowText; Rec.TextFlow) { }
                field(PFlowInt; Rec.IntFlow) { }
                field(PFlowOpt; Rec.OptFlow) { }
                field(PFlowDec; Rec.DecFlow) { }
                field(PHiddenText; Rec.TextValue) { HideValue = true; }
                field(PHiddenInt; Rec.IntValue) { HideValue = true; }
                field(PHiddenOpt; Rec.OptValue) { HideValue = true; }
                field(PHiddenDec; Rec.DecValue) { HideValue = true; }
                field(PBlankInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(PBlankDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
            cuegroup(Wide)
            {
                CuegroupLayout = Wide;
                field(WFieldText; Rec.TextValue) { }
                field(WFieldInt; Rec.IntValue) { }
                field(WFieldOpt; Rec.OptValue) { }
                field(WFieldDec; Rec.DecValue) { }
                field(WVariableText; VarText) { }
                field(WVariableInt; VarInt) { }
                field(WVariableOpt; VarOpt) { }
                field(WVariableDec; VarDec) { }
                field(WFlowText; Rec.TextFlow) { }
                field(WFlowInt; Rec.IntFlow) { }
                field(WFlowOpt; Rec.OptFlow) { }
                field(WFlowDec; Rec.DecFlow) { }
                field(WHiddenText; Rec.TextValue) { HideValue = true; }
                field(WHiddenInt; Rec.IntValue) { HideValue = true; }
                field(WHiddenOpt; Rec.OptValue) { HideValue = true; }
                field(WHiddenDec; Rec.DecValue) { HideValue = true; }
                field(WBlankInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(WBlankDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        VarText := Rec.TextValue;
        VarInt := Rec.IntValue;
        VarOpt := Rec.OptValue;
        VarDec := Rec.DecValue;
    end;

    var
        VarText: Text[30];
        VarInt: Integer;
        VarOpt: Option Zero,One;
        VarDec: Decimal;
}

page 60154 "LT CPN ListPlus"
{
    PageType = ListPlus;
    SourceTable = "LT CPN Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            cuegroup(Plain)
            {
                field(PFieldText; Rec.TextValue) { }
                field(PFieldInt; Rec.IntValue) { }
                field(PFieldOpt; Rec.OptValue) { }
                field(PFieldDec; Rec.DecValue) { }
                field(PVariableText; VarText) { }
                field(PVariableInt; VarInt) { }
                field(PVariableOpt; VarOpt) { }
                field(PVariableDec; VarDec) { }
                field(PFlowText; Rec.TextFlow) { }
                field(PFlowInt; Rec.IntFlow) { }
                field(PFlowOpt; Rec.OptFlow) { }
                field(PFlowDec; Rec.DecFlow) { }
                field(PHiddenText; Rec.TextValue) { HideValue = true; }
                field(PHiddenInt; Rec.IntValue) { HideValue = true; }
                field(PHiddenOpt; Rec.OptValue) { HideValue = true; }
                field(PHiddenDec; Rec.DecValue) { HideValue = true; }
                field(PBlankInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(PBlankDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
            cuegroup(Wide)
            {
                CuegroupLayout = Wide;
                field(WFieldText; Rec.TextValue) { }
                field(WFieldInt; Rec.IntValue) { }
                field(WFieldOpt; Rec.OptValue) { }
                field(WFieldDec; Rec.DecValue) { }
                field(WVariableText; VarText) { }
                field(WVariableInt; VarInt) { }
                field(WVariableOpt; VarOpt) { }
                field(WVariableDec; VarDec) { }
                field(WFlowText; Rec.TextFlow) { }
                field(WFlowInt; Rec.IntFlow) { }
                field(WFlowOpt; Rec.OptFlow) { }
                field(WFlowDec; Rec.DecFlow) { }
                field(WHiddenText; Rec.TextValue) { HideValue = true; }
                field(WHiddenInt; Rec.IntValue) { HideValue = true; }
                field(WHiddenOpt; Rec.OptValue) { HideValue = true; }
                field(WHiddenDec; Rec.DecValue) { HideValue = true; }
                field(WBlankInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(WBlankDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        VarText := Rec.TextValue;
        VarInt := Rec.IntValue;
        VarOpt := Rec.OptValue;
        VarDec := Rec.DecValue;
    end;

    var
        VarText: Text[30];
        VarInt: Integer;
        VarOpt: Option Zero,One;
        VarDec: Decimal;
}

page 60155 "LT CPN NavigatePage"
{
    PageType = NavigatePage;
    SourceTable = "LT CPN Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            cuegroup(Plain)
            {
                field(PFieldText; Rec.TextValue) { }
                field(PFieldInt; Rec.IntValue) { }
                field(PFieldOpt; Rec.OptValue) { }
                field(PFieldDec; Rec.DecValue) { }
                field(PVariableText; VarText) { }
                field(PVariableInt; VarInt) { }
                field(PVariableOpt; VarOpt) { }
                field(PVariableDec; VarDec) { }
                field(PFlowText; Rec.TextFlow) { }
                field(PFlowInt; Rec.IntFlow) { }
                field(PFlowOpt; Rec.OptFlow) { }
                field(PFlowDec; Rec.DecFlow) { }
                field(PHiddenText; Rec.TextValue) { HideValue = true; }
                field(PHiddenInt; Rec.IntValue) { HideValue = true; }
                field(PHiddenOpt; Rec.OptValue) { HideValue = true; }
                field(PHiddenDec; Rec.DecValue) { HideValue = true; }
                field(PBlankInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(PBlankDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
            cuegroup(Wide)
            {
                CuegroupLayout = Wide;
                field(WFieldText; Rec.TextValue) { }
                field(WFieldInt; Rec.IntValue) { }
                field(WFieldOpt; Rec.OptValue) { }
                field(WFieldDec; Rec.DecValue) { }
                field(WVariableText; VarText) { }
                field(WVariableInt; VarInt) { }
                field(WVariableOpt; VarOpt) { }
                field(WVariableDec; VarDec) { }
                field(WFlowText; Rec.TextFlow) { }
                field(WFlowInt; Rec.IntFlow) { }
                field(WFlowOpt; Rec.OptFlow) { }
                field(WFlowDec; Rec.DecFlow) { }
                field(WHiddenText; Rec.TextValue) { HideValue = true; }
                field(WHiddenInt; Rec.IntValue) { HideValue = true; }
                field(WHiddenOpt; Rec.OptValue) { HideValue = true; }
                field(WHiddenDec; Rec.DecValue) { HideValue = true; }
                field(WBlankInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(WBlankDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        VarText := Rec.TextValue;
        VarInt := Rec.IntValue;
        VarOpt := Rec.OptValue;
        VarDec := Rec.DecValue;
    end;

    var
        VarText: Text[30];
        VarInt: Integer;
        VarOpt: Option Zero,One;
        VarDec: Decimal;
}

page 60156 "LT CPN StandardDialog"
{
    PageType = StandardDialog;
    SourceTable = "LT CPN Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            cuegroup(Plain)
            {
                field(PFieldText; Rec.TextValue) { }
                field(PFieldInt; Rec.IntValue) { }
                field(PFieldOpt; Rec.OptValue) { }
                field(PFieldDec; Rec.DecValue) { }
                field(PVariableText; VarText) { }
                field(PVariableInt; VarInt) { }
                field(PVariableOpt; VarOpt) { }
                field(PVariableDec; VarDec) { }
                field(PFlowText; Rec.TextFlow) { }
                field(PFlowInt; Rec.IntFlow) { }
                field(PFlowOpt; Rec.OptFlow) { }
                field(PFlowDec; Rec.DecFlow) { }
                field(PHiddenText; Rec.TextValue) { HideValue = true; }
                field(PHiddenInt; Rec.IntValue) { HideValue = true; }
                field(PHiddenOpt; Rec.OptValue) { HideValue = true; }
                field(PHiddenDec; Rec.DecValue) { HideValue = true; }
                field(PBlankInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(PBlankDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
            cuegroup(Wide)
            {
                CuegroupLayout = Wide;
                field(WFieldText; Rec.TextValue) { }
                field(WFieldInt; Rec.IntValue) { }
                field(WFieldOpt; Rec.OptValue) { }
                field(WFieldDec; Rec.DecValue) { }
                field(WVariableText; VarText) { }
                field(WVariableInt; VarInt) { }
                field(WVariableOpt; VarOpt) { }
                field(WVariableDec; VarDec) { }
                field(WFlowText; Rec.TextFlow) { }
                field(WFlowInt; Rec.IntFlow) { }
                field(WFlowOpt; Rec.OptFlow) { }
                field(WFlowDec; Rec.DecFlow) { }
                field(WHiddenText; Rec.TextValue) { HideValue = true; }
                field(WHiddenInt; Rec.IntValue) { HideValue = true; }
                field(WHiddenOpt; Rec.OptValue) { HideValue = true; }
                field(WHiddenDec; Rec.DecValue) { HideValue = true; }
                field(WBlankInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(WBlankDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        VarText := Rec.TextValue;
        VarInt := Rec.IntValue;
        VarOpt := Rec.OptValue;
        VarDec := Rec.DecValue;
    end;

    var
        VarText: Text[30];
        VarInt: Integer;
        VarOpt: Option Zero,One;
        VarDec: Decimal;
}

page 60157 "LT CPN ConfirmationDialog"
{
    PageType = ConfirmationDialog;
    SourceTable = "LT CPN Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            cuegroup(Plain)
            {
                field(PFieldText; Rec.TextValue) { }
                field(PFieldInt; Rec.IntValue) { }
                field(PFieldOpt; Rec.OptValue) { }
                field(PFieldDec; Rec.DecValue) { }
                field(PVariableText; VarText) { }
                field(PVariableInt; VarInt) { }
                field(PVariableOpt; VarOpt) { }
                field(PVariableDec; VarDec) { }
                field(PFlowText; Rec.TextFlow) { }
                field(PFlowInt; Rec.IntFlow) { }
                field(PFlowOpt; Rec.OptFlow) { }
                field(PFlowDec; Rec.DecFlow) { }
                field(PHiddenText; Rec.TextValue) { HideValue = true; }
                field(PHiddenInt; Rec.IntValue) { HideValue = true; }
                field(PHiddenOpt; Rec.OptValue) { HideValue = true; }
                field(PHiddenDec; Rec.DecValue) { HideValue = true; }
                field(PBlankInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(PBlankDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
            cuegroup(Wide)
            {
                CuegroupLayout = Wide;
                field(WFieldText; Rec.TextValue) { }
                field(WFieldInt; Rec.IntValue) { }
                field(WFieldOpt; Rec.OptValue) { }
                field(WFieldDec; Rec.DecValue) { }
                field(WVariableText; VarText) { }
                field(WVariableInt; VarInt) { }
                field(WVariableOpt; VarOpt) { }
                field(WVariableDec; VarDec) { }
                field(WFlowText; Rec.TextFlow) { }
                field(WFlowInt; Rec.IntFlow) { }
                field(WFlowOpt; Rec.OptFlow) { }
                field(WFlowDec; Rec.DecFlow) { }
                field(WHiddenText; Rec.TextValue) { HideValue = true; }
                field(WHiddenInt; Rec.IntValue) { HideValue = true; }
                field(WHiddenOpt; Rec.OptValue) { HideValue = true; }
                field(WHiddenDec; Rec.DecValue) { HideValue = true; }
                field(WBlankInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(WBlankDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        VarText := Rec.TextValue;
        VarInt := Rec.IntValue;
        VarOpt := Rec.OptValue;
        VarDec := Rec.DecValue;
    end;

    var
        VarText: Text[30];
        VarInt: Integer;
        VarOpt: Option Zero,One;
        VarDec: Decimal;
}

page 60158 "LT CPN NoPageType"
{
    SourceTable = "LT CPN Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            cuegroup(Plain)
            {
                field(PFieldText; Rec.TextValue) { }
                field(PFieldInt; Rec.IntValue) { }
                field(PFieldOpt; Rec.OptValue) { }
                field(PFieldDec; Rec.DecValue) { }
                field(PVariableText; VarText) { }
                field(PVariableInt; VarInt) { }
                field(PVariableOpt; VarOpt) { }
                field(PVariableDec; VarDec) { }
                field(PFlowText; Rec.TextFlow) { }
                field(PFlowInt; Rec.IntFlow) { }
                field(PFlowOpt; Rec.OptFlow) { }
                field(PFlowDec; Rec.DecFlow) { }
                field(PHiddenText; Rec.TextValue) { HideValue = true; }
                field(PHiddenInt; Rec.IntValue) { HideValue = true; }
                field(PHiddenOpt; Rec.OptValue) { HideValue = true; }
                field(PHiddenDec; Rec.DecValue) { HideValue = true; }
                field(PBlankInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(PBlankDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
            cuegroup(Wide)
            {
                CuegroupLayout = Wide;
                field(WFieldText; Rec.TextValue) { }
                field(WFieldInt; Rec.IntValue) { }
                field(WFieldOpt; Rec.OptValue) { }
                field(WFieldDec; Rec.DecValue) { }
                field(WVariableText; VarText) { }
                field(WVariableInt; VarInt) { }
                field(WVariableOpt; VarOpt) { }
                field(WVariableDec; VarDec) { }
                field(WFlowText; Rec.TextFlow) { }
                field(WFlowInt; Rec.IntFlow) { }
                field(WFlowOpt; Rec.OptFlow) { }
                field(WFlowDec; Rec.DecFlow) { }
                field(WHiddenText; Rec.TextValue) { HideValue = true; }
                field(WHiddenInt; Rec.IntValue) { HideValue = true; }
                field(WHiddenOpt; Rec.OptValue) { HideValue = true; }
                field(WHiddenDec; Rec.DecValue) { HideValue = true; }
                field(WBlankInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(WBlankDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        VarText := Rec.TextValue;
        VarInt := Rec.IntValue;
        VarOpt := Rec.OptValue;
        VarDec := Rec.DecValue;
    end;

    var
        VarText: Text[30];
        VarInt: Integer;
        VarOpt: Option Zero,One;
        VarDec: Decimal;
}

page 60159 "LT CPN CardPart"
{
    PageType = CardPart;
    SourceTable = "LT CPN Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            cuegroup(Plain)
            {
                field(PFieldText; Rec.TextValue) { }
                field(PFieldInt; Rec.IntValue) { }
                field(PFieldOpt; Rec.OptValue) { }
                field(PFieldDec; Rec.DecValue) { }
                field(PVariableText; VarText) { }
                field(PVariableInt; VarInt) { }
                field(PVariableOpt; VarOpt) { }
                field(PVariableDec; VarDec) { }
                field(PFlowText; Rec.TextFlow) { }
                field(PFlowInt; Rec.IntFlow) { }
                field(PFlowOpt; Rec.OptFlow) { }
                field(PFlowDec; Rec.DecFlow) { }
                field(PHiddenText; Rec.TextValue) { HideValue = true; }
                field(PHiddenInt; Rec.IntValue) { HideValue = true; }
                field(PHiddenOpt; Rec.OptValue) { HideValue = true; }
                field(PHiddenDec; Rec.DecValue) { HideValue = true; }
                field(PBlankInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(PBlankDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
            cuegroup(Wide)
            {
                CuegroupLayout = Wide;
                field(WFieldText; Rec.TextValue) { }
                field(WFieldInt; Rec.IntValue) { }
                field(WFieldOpt; Rec.OptValue) { }
                field(WFieldDec; Rec.DecValue) { }
                field(WVariableText; VarText) { }
                field(WVariableInt; VarInt) { }
                field(WVariableOpt; VarOpt) { }
                field(WVariableDec; VarDec) { }
                field(WFlowText; Rec.TextFlow) { }
                field(WFlowInt; Rec.IntFlow) { }
                field(WFlowOpt; Rec.OptFlow) { }
                field(WFlowDec; Rec.DecFlow) { }
                field(WHiddenText; Rec.TextValue) { HideValue = true; }
                field(WHiddenInt; Rec.IntValue) { HideValue = true; }
                field(WHiddenOpt; Rec.OptValue) { HideValue = true; }
                field(WHiddenDec; Rec.DecValue) { HideValue = true; }
                field(WBlankInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(WBlankDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        VarText := Rec.TextValue;
        VarInt := Rec.IntValue;
        VarOpt := Rec.OptValue;
        VarDec := Rec.DecValue;
    end;

    var
        VarText: Text[30];
        VarInt: Integer;
        VarOpt: Option Zero,One;
        VarDec: Decimal;
}

page 60160 "LT CPN ListPart"
{
    PageType = ListPart;
    SourceTable = "LT CPN Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            cuegroup(Plain)
            {
                field(PFieldText; Rec.TextValue) { }
                field(PFieldInt; Rec.IntValue) { }
                field(PFieldOpt; Rec.OptValue) { }
                field(PFieldDec; Rec.DecValue) { }
                field(PVariableText; VarText) { }
                field(PVariableInt; VarInt) { }
                field(PVariableOpt; VarOpt) { }
                field(PVariableDec; VarDec) { }
                field(PFlowText; Rec.TextFlow) { }
                field(PFlowInt; Rec.IntFlow) { }
                field(PFlowOpt; Rec.OptFlow) { }
                field(PFlowDec; Rec.DecFlow) { }
                field(PHiddenText; Rec.TextValue) { HideValue = true; }
                field(PHiddenInt; Rec.IntValue) { HideValue = true; }
                field(PHiddenOpt; Rec.OptValue) { HideValue = true; }
                field(PHiddenDec; Rec.DecValue) { HideValue = true; }
                field(PBlankInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(PBlankDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
            cuegroup(Wide)
            {
                CuegroupLayout = Wide;
                field(WFieldText; Rec.TextValue) { }
                field(WFieldInt; Rec.IntValue) { }
                field(WFieldOpt; Rec.OptValue) { }
                field(WFieldDec; Rec.DecValue) { }
                field(WVariableText; VarText) { }
                field(WVariableInt; VarInt) { }
                field(WVariableOpt; VarOpt) { }
                field(WVariableDec; VarDec) { }
                field(WFlowText; Rec.TextFlow) { }
                field(WFlowInt; Rec.IntFlow) { }
                field(WFlowOpt; Rec.OptFlow) { }
                field(WFlowDec; Rec.DecFlow) { }
                field(WHiddenText; Rec.TextValue) { HideValue = true; }
                field(WHiddenInt; Rec.IntValue) { HideValue = true; }
                field(WHiddenOpt; Rec.OptValue) { HideValue = true; }
                field(WHiddenDec; Rec.DecValue) { HideValue = true; }
                field(WBlankInt; Rec.IntValue) { BlankNumbers = BlankPos; }
                field(WBlankDec; Rec.DecValue) { BlankNumbers = BlankPos; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        VarText := Rec.TextValue;
        VarInt := Rec.IntValue;
        VarOpt := Rec.OptValue;
        VarDec := Rec.DecValue;
    end;

    var
        VarText: Text[30];
        VarInt: Integer;
        VarOpt: Option Zero,One;
        VarDec: Decimal;
}

page 60170 "LT CPN Card Host"
{
    PageType = Card;
    SourceTable = "LT CPN Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            part(Cards; "LT CPN CardPart") { SubPageLink = "No." = field("No."); }
            part(Lines; "LT CPN ListPart") { SubPageLink = "No." = field("No."); }
        }
    }
}

page 60171 "LT CPN Document Host"
{
    PageType = Document;
    SourceTable = "LT CPN Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            part(Cards; "LT CPN CardPart") { SubPageLink = "No." = field("No."); }
            part(Lines; "LT CPN ListPart") { SubPageLink = "No." = field("No."); }
        }
    }
}

page 60172 "LT CPN List Host"
{
    PageType = List;
    SourceTable = "LT CPN Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            part(Cards; "LT CPN CardPart") { SubPageLink = "No." = field("No."); }
            part(Lines; "LT CPN ListPart") { SubPageLink = "No." = field("No."); }
        }
    }
}

page 60173 "LT CPN ListPlus Host"
{
    PageType = ListPlus;
    SourceTable = "LT CPN Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            part(Cards; "LT CPN CardPart") { SubPageLink = "No." = field("No."); }
            part(Lines; "LT CPN ListPart") { SubPageLink = "No." = field("No."); }
        }
    }
}

page 60174 "LT CPN Worksheet Host"
{
    PageType = Worksheet;
    SourceTable = "LT CPN Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            part(Cards; "LT CPN CardPart") { SubPageLink = "No." = field("No."); }
            part(Lines; "LT CPN ListPart") { SubPageLink = "No." = field("No."); }
        }
    }
}

page 60175 "LT CPN NavigatePage Host"
{
    PageType = NavigatePage;
    SourceTable = "LT CPN Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            part(Cards; "LT CPN CardPart") { SubPageLink = "No." = field("No."); }
            part(Lines; "LT CPN ListPart") { SubPageLink = "No." = field("No."); }
        }
    }
}

codeunit 60150 "LT CPN Tests"
{
    Subtype = Test;

    var
        Assert: Codeunit Assert;

    local procedure Store(Number: Integer)
    var
        Row: Record "LT CPN Row";
    begin
        Row.DeleteAll();
        Row."No." := 'R1';
        Row.TextValue := 'Alpha';
        Row.IntValue := Number;
        Row.OptValue := Number;
        Row.DecValue := 1.5;
        Row.Insert();
    end;

    [Test]
    procedure Card_Plain_1()
    var
        Pg: TestPage "LT CPN Card";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), CardPlain(Pg), 'values');
    end;

    [Test]
    procedure Card_Plain_1000()
    var
        Pg: TestPage "LT CPN Card";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), CardPlain(Pg), 'values');
    end;

    [Test]
    procedure Card_Wide_1()
    var
        Pg: TestPage "LT CPN Card";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), CardWide(Pg), 'values');
    end;

    [Test]
    procedure Card_Wide_1000()
    var
        Pg: TestPage "LT CPN Card";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), CardWide(Pg), 'values');
    end;

    [Test]
    procedure List_Plain_1()
    var
        Pg: TestPage "LT CPN List";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), ListPlain(Pg), 'values');
    end;

    [Test]
    procedure List_Plain_1000()
    var
        Pg: TestPage "LT CPN List";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), ListPlain(Pg), 'values');
    end;

    [Test]
    procedure List_Wide_1()
    var
        Pg: TestPage "LT CPN List";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), ListWide(Pg), 'values');
    end;

    [Test]
    procedure List_Wide_1000()
    var
        Pg: TestPage "LT CPN List";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), ListWide(Pg), 'values');
    end;

    [Test]
    procedure Document_Plain_1()
    var
        Pg: TestPage "LT CPN Document";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), DocumentPlain(Pg), 'values');
    end;

    [Test]
    procedure Document_Plain_1000()
    var
        Pg: TestPage "LT CPN Document";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), DocumentPlain(Pg), 'values');
    end;

    [Test]
    procedure Document_Wide_1()
    var
        Pg: TestPage "LT CPN Document";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), DocumentWide(Pg), 'values');
    end;

    [Test]
    procedure Document_Wide_1000()
    var
        Pg: TestPage "LT CPN Document";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), DocumentWide(Pg), 'values');
    end;

    [Test]
    procedure Worksheet_Plain_1()
    var
        Pg: TestPage "LT CPN Worksheet";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), WorksheetPlain(Pg), 'values');
    end;

    [Test]
    procedure Worksheet_Plain_1000()
    var
        Pg: TestPage "LT CPN Worksheet";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), WorksheetPlain(Pg), 'values');
    end;

    [Test]
    procedure Worksheet_Wide_1()
    var
        Pg: TestPage "LT CPN Worksheet";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), WorksheetWide(Pg), 'values');
    end;

    [Test]
    procedure Worksheet_Wide_1000()
    var
        Pg: TestPage "LT CPN Worksheet";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), WorksheetWide(Pg), 'values');
    end;

    [Test]
    procedure ListPlus_Plain_1()
    var
        Pg: TestPage "LT CPN ListPlus";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), ListPlusPlain(Pg), 'values');
    end;

    [Test]
    procedure ListPlus_Plain_1000()
    var
        Pg: TestPage "LT CPN ListPlus";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), ListPlusPlain(Pg), 'values');
    end;

    [Test]
    procedure ListPlus_Wide_1()
    var
        Pg: TestPage "LT CPN ListPlus";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), ListPlusWide(Pg), 'values');
    end;

    [Test]
    procedure ListPlus_Wide_1000()
    var
        Pg: TestPage "LT CPN ListPlus";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), ListPlusWide(Pg), 'values');
    end;

    [Test]
    procedure NavigatePage_Plain_1()
    var
        Pg: TestPage "LT CPN NavigatePage";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), NavigatePagePlain(Pg), 'values');
    end;

    [Test]
    procedure NavigatePage_Plain_1000()
    var
        Pg: TestPage "LT CPN NavigatePage";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), NavigatePagePlain(Pg), 'values');
    end;

    [Test]
    procedure NavigatePage_Wide_1()
    var
        Pg: TestPage "LT CPN NavigatePage";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), NavigatePageWide(Pg), 'values');
    end;

    [Test]
    procedure NavigatePage_Wide_1000()
    var
        Pg: TestPage "LT CPN NavigatePage";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), NavigatePageWide(Pg), 'values');
    end;

    [Test]
    procedure StandardDialog_Plain_1()
    var
        Pg: TestPage "LT CPN StandardDialog";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), StandardDialogPlain(Pg), 'values');
    end;

    [Test]
    procedure StandardDialog_Plain_1000()
    var
        Pg: TestPage "LT CPN StandardDialog";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), StandardDialogPlain(Pg), 'values');
    end;

    [Test]
    procedure StandardDialog_Wide_1()
    var
        Pg: TestPage "LT CPN StandardDialog";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), StandardDialogWide(Pg), 'values');
    end;

    [Test]
    procedure StandardDialog_Wide_1000()
    var
        Pg: TestPage "LT CPN StandardDialog";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), StandardDialogWide(Pg), 'values');
    end;

    [Test]
    procedure ConfirmationDialog_Plain_1()
    var
        Pg: TestPage "LT CPN ConfirmationDialog";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), ConfirmationDialogPlain(Pg), 'values');
    end;

    [Test]
    procedure ConfirmationDialog_Plain_1000()
    var
        Pg: TestPage "LT CPN ConfirmationDialog";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), ConfirmationDialogPlain(Pg), 'values');
    end;

    [Test]
    procedure ConfirmationDialog_Wide_1()
    var
        Pg: TestPage "LT CPN ConfirmationDialog";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), ConfirmationDialogWide(Pg), 'values');
    end;

    [Test]
    procedure ConfirmationDialog_Wide_1000()
    var
        Pg: TestPage "LT CPN ConfirmationDialog";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), ConfirmationDialogWide(Pg), 'values');
    end;

    [Test]
    procedure NoPageType_Plain_1()
    var
        Pg: TestPage "LT CPN NoPageType";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), NoPageTypePlain(Pg), 'values');
    end;

    [Test]
    procedure NoPageType_Plain_1000()
    var
        Pg: TestPage "LT CPN NoPageType";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), NoPageTypePlain(Pg), 'values');
    end;

    [Test]
    procedure NoPageType_Wide_1()
    var
        Pg: TestPage "LT CPN NoPageType";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), NoPageTypeWide(Pg), 'values');
    end;

    [Test]
    procedure NoPageType_Wide_1000()
    var
        Pg: TestPage "LT CPN NoPageType";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), NoPageTypeWide(Pg), 'values');
    end;

    [Test]
    procedure CardPart_Plain_1()
    var
        Pg: TestPage "LT CPN CardPart";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), CardPartPlain(Pg), 'values');
    end;

    [Test]
    procedure CardPart_Plain_1000()
    var
        Pg: TestPage "LT CPN CardPart";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), CardPartPlain(Pg), 'values');
    end;

    [Test]
    procedure CardPart_Wide_1()
    var
        Pg: TestPage "LT CPN CardPart";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), CardPartWide(Pg), 'values');
    end;

    [Test]
    procedure CardPart_Wide_1000()
    var
        Pg: TestPage "LT CPN CardPart";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), CardPartWide(Pg), 'values');
    end;

    [Test]
    procedure ListPart_Plain_1()
    var
        Pg: TestPage "LT CPN ListPart";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), ListPartPlain(Pg), 'values');
    end;

    [Test]
    procedure ListPart_Plain_1000()
    var
        Pg: TestPage "LT CPN ListPart";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), ListPartPlain(Pg), 'values');
    end;

    [Test]
    procedure ListPart_Wide_1()
    var
        Pg: TestPage "LT CPN ListPart";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), ListPartWide(Pg), 'values');
    end;

    [Test]
    procedure ListPart_Wide_1000()
    var
        Pg: TestPage "LT CPN ListPart";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), ListPartWide(Pg), 'values');
    end;

    [Test]
    procedure CardPartOfCard_Plain_1()
    var
        Pg: TestPage "LT CPN Card Host";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), CardPartOfCardPlain(Pg), 'values');
    end;

    [Test]
    procedure CardPartOfCard_Plain_1000()
    var
        Pg: TestPage "LT CPN Card Host";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), CardPartOfCardPlain(Pg), 'values');
    end;

    [Test]
    procedure CardPartOfCard_Wide_1()
    var
        Pg: TestPage "LT CPN Card Host";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), CardPartOfCardWide(Pg), 'values');
    end;

    [Test]
    procedure CardPartOfCard_Wide_1000()
    var
        Pg: TestPage "LT CPN Card Host";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), CardPartOfCardWide(Pg), 'values');
    end;

    [Test]
    procedure ListPartOfCard_Plain_1()
    var
        Pg: TestPage "LT CPN Card Host";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), ListPartOfCardPlain(Pg), 'values');
    end;

    [Test]
    procedure ListPartOfCard_Plain_1000()
    var
        Pg: TestPage "LT CPN Card Host";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), ListPartOfCardPlain(Pg), 'values');
    end;

    [Test]
    procedure ListPartOfCard_Wide_1()
    var
        Pg: TestPage "LT CPN Card Host";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), ListPartOfCardWide(Pg), 'values');
    end;

    [Test]
    procedure ListPartOfCard_Wide_1000()
    var
        Pg: TestPage "LT CPN Card Host";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), ListPartOfCardWide(Pg), 'values');
    end;

    [Test]
    procedure CardPartOfDocument_Plain_1()
    var
        Pg: TestPage "LT CPN Document Host";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), CardPartOfDocumentPlain(Pg), 'values');
    end;

    [Test]
    procedure CardPartOfDocument_Plain_1000()
    var
        Pg: TestPage "LT CPN Document Host";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), CardPartOfDocumentPlain(Pg), 'values');
    end;

    [Test]
    procedure CardPartOfDocument_Wide_1()
    var
        Pg: TestPage "LT CPN Document Host";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), CardPartOfDocumentWide(Pg), 'values');
    end;

    [Test]
    procedure CardPartOfDocument_Wide_1000()
    var
        Pg: TestPage "LT CPN Document Host";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), CardPartOfDocumentWide(Pg), 'values');
    end;

    [Test]
    procedure ListPartOfDocument_Plain_1()
    var
        Pg: TestPage "LT CPN Document Host";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), ListPartOfDocumentPlain(Pg), 'values');
    end;

    [Test]
    procedure ListPartOfDocument_Plain_1000()
    var
        Pg: TestPage "LT CPN Document Host";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), ListPartOfDocumentPlain(Pg), 'values');
    end;

    [Test]
    procedure ListPartOfDocument_Wide_1()
    var
        Pg: TestPage "LT CPN Document Host";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), ListPartOfDocumentWide(Pg), 'values');
    end;

    [Test]
    procedure ListPartOfDocument_Wide_1000()
    var
        Pg: TestPage "LT CPN Document Host";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), ListPartOfDocumentWide(Pg), 'values');
    end;

    [Test]
    procedure CardPartOfList_Plain_1()
    var
        Pg: TestPage "LT CPN List Host";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), CardPartOfListPlain(Pg), 'values');
    end;

    [Test]
    procedure CardPartOfList_Plain_1000()
    var
        Pg: TestPage "LT CPN List Host";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), CardPartOfListPlain(Pg), 'values');
    end;

    [Test]
    procedure CardPartOfList_Wide_1()
    var
        Pg: TestPage "LT CPN List Host";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), CardPartOfListWide(Pg), 'values');
    end;

    [Test]
    procedure CardPartOfList_Wide_1000()
    var
        Pg: TestPage "LT CPN List Host";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), CardPartOfListWide(Pg), 'values');
    end;

    [Test]
    procedure ListPartOfList_Plain_1()
    var
        Pg: TestPage "LT CPN List Host";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), ListPartOfListPlain(Pg), 'values');
    end;

    [Test]
    procedure ListPartOfList_Plain_1000()
    var
        Pg: TestPage "LT CPN List Host";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), ListPartOfListPlain(Pg), 'values');
    end;

    [Test]
    procedure ListPartOfList_Wide_1()
    var
        Pg: TestPage "LT CPN List Host";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), ListPartOfListWide(Pg), 'values');
    end;

    [Test]
    procedure ListPartOfList_Wide_1000()
    var
        Pg: TestPage "LT CPN List Host";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), ListPartOfListWide(Pg), 'values');
    end;

    [Test]
    procedure CardPartOfListPlus_Plain_1()
    var
        Pg: TestPage "LT CPN ListPlus Host";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), CardPartOfListPlusPlain(Pg), 'values');
    end;

    [Test]
    procedure CardPartOfListPlus_Plain_1000()
    var
        Pg: TestPage "LT CPN ListPlus Host";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), CardPartOfListPlusPlain(Pg), 'values');
    end;

    [Test]
    procedure CardPartOfListPlus_Wide_1()
    var
        Pg: TestPage "LT CPN ListPlus Host";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), CardPartOfListPlusWide(Pg), 'values');
    end;

    [Test]
    procedure CardPartOfListPlus_Wide_1000()
    var
        Pg: TestPage "LT CPN ListPlus Host";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), CardPartOfListPlusWide(Pg), 'values');
    end;

    [Test]
    procedure ListPartOfListPlus_Plain_1()
    var
        Pg: TestPage "LT CPN ListPlus Host";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), ListPartOfListPlusPlain(Pg), 'values');
    end;

    [Test]
    procedure ListPartOfListPlus_Plain_1000()
    var
        Pg: TestPage "LT CPN ListPlus Host";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), ListPartOfListPlusPlain(Pg), 'values');
    end;

    [Test]
    procedure ListPartOfListPlus_Wide_1()
    var
        Pg: TestPage "LT CPN ListPlus Host";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), ListPartOfListPlusWide(Pg), 'values');
    end;

    [Test]
    procedure ListPartOfListPlus_Wide_1000()
    var
        Pg: TestPage "LT CPN ListPlus Host";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), ListPartOfListPlusWide(Pg), 'values');
    end;

    [Test]
    procedure CardPartOfWorksheet_Plain_1()
    var
        Pg: TestPage "LT CPN Worksheet Host";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), CardPartOfWorksheetPlain(Pg), 'values');
    end;

    [Test]
    procedure CardPartOfWorksheet_Plain_1000()
    var
        Pg: TestPage "LT CPN Worksheet Host";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), CardPartOfWorksheetPlain(Pg), 'values');
    end;

    [Test]
    procedure CardPartOfWorksheet_Wide_1()
    var
        Pg: TestPage "LT CPN Worksheet Host";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), CardPartOfWorksheetWide(Pg), 'values');
    end;

    [Test]
    procedure CardPartOfWorksheet_Wide_1000()
    var
        Pg: TestPage "LT CPN Worksheet Host";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), CardPartOfWorksheetWide(Pg), 'values');
    end;

    [Test]
    procedure ListPartOfWorksheet_Plain_1()
    var
        Pg: TestPage "LT CPN Worksheet Host";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), ListPartOfWorksheetPlain(Pg), 'values');
    end;

    [Test]
    procedure ListPartOfWorksheet_Plain_1000()
    var
        Pg: TestPage "LT CPN Worksheet Host";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), ListPartOfWorksheetPlain(Pg), 'values');
    end;

    [Test]
    procedure ListPartOfWorksheet_Wide_1()
    var
        Pg: TestPage "LT CPN Worksheet Host";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), ListPartOfWorksheetWide(Pg), 'values');
    end;

    [Test]
    procedure ListPartOfWorksheet_Wide_1000()
    var
        Pg: TestPage "LT CPN Worksheet Host";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), ListPartOfWorksheetWide(Pg), 'values');
    end;

    [Test]
    procedure CardPartOfNavigatePage_Plain_1()
    var
        Pg: TestPage "LT CPN NavigatePage Host";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), CardPartOfNavigatePagePlain(Pg), 'values');
    end;

    [Test]
    procedure CardPartOfNavigatePage_Plain_1000()
    var
        Pg: TestPage "LT CPN NavigatePage Host";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), CardPartOfNavigatePagePlain(Pg), 'values');
    end;

    [Test]
    procedure CardPartOfNavigatePage_Wide_1()
    var
        Pg: TestPage "LT CPN NavigatePage Host";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), CardPartOfNavigatePageWide(Pg), 'values');
    end;

    [Test]
    procedure CardPartOfNavigatePage_Wide_1000()
    var
        Pg: TestPage "LT CPN NavigatePage Host";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), CardPartOfNavigatePageWide(Pg), 'values');
    end;

    [Test]
    procedure ListPartOfNavigatePage_Plain_1()
    var
        Pg: TestPage "LT CPN NavigatePage Host";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), ListPartOfNavigatePagePlain(Pg), 'values');
    end;

    [Test]
    procedure ListPartOfNavigatePage_Plain_1000()
    var
        Pg: TestPage "LT CPN NavigatePage Host";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), ListPartOfNavigatePagePlain(Pg), 'values');
    end;

    [Test]
    procedure ListPartOfNavigatePage_Wide_1()
    var
        Pg: TestPage "LT CPN NavigatePage Host";
    begin
        Store(1);
        Pg.OpenView();
        Assert.AreEqual(Held(1), ListPartOfNavigatePageWide(Pg), 'values');
    end;

    [Test]
    procedure ListPartOfNavigatePage_Wide_1000()
    var
        Pg: TestPage "LT CPN NavigatePage Host";
    begin
        Store(1000);
        Pg.OpenView();
        Assert.AreEqual(Held(1000), ListPartOfNavigatePageWide(Pg), 'values');
    end;

    local procedure Held(Number: Integer): Text
    begin
        if Number = 1 then
            exit('0|1|1|1.50|0|1|1|1.50|0|1|1|1.50|0|1|1|1.50|1|1.50');
        exit('0|999+|999+|1.50|0|999+|999+|1.50|0|999+|999+|1.50|0|999+|999+|1.50|999+|1.50');
    end;

    local procedure CardPlain(var Pg: TestPage "LT CPN Card"): Text
    begin
        exit(Pg.PFieldText.Value() + '|' + Pg.PFieldInt.Value() + '|' + Pg.PFieldOpt.Value() + '|' + Pg.PFieldDec.Value() + '|' +
            Pg.PVariableText.Value() + '|' + Pg.PVariableInt.Value() + '|' + Pg.PVariableOpt.Value() + '|' + Pg.PVariableDec.Value() + '|' +
            Pg.PFlowText.Value() + '|' + Pg.PFlowInt.Value() + '|' + Pg.PFlowOpt.Value() + '|' + Pg.PFlowDec.Value() + '|' +
            Pg.PHiddenText.Value() + '|' + Pg.PHiddenInt.Value() + '|' + Pg.PHiddenOpt.Value() + '|' + Pg.PHiddenDec.Value() + '|' +
            Pg.PBlankInt.Value() + '|' + Pg.PBlankDec.Value());
    end;

    local procedure CardWide(var Pg: TestPage "LT CPN Card"): Text
    begin
        exit(Pg.WFieldText.Value() + '|' + Pg.WFieldInt.Value() + '|' + Pg.WFieldOpt.Value() + '|' + Pg.WFieldDec.Value() + '|' +
            Pg.WVariableText.Value() + '|' + Pg.WVariableInt.Value() + '|' + Pg.WVariableOpt.Value() + '|' + Pg.WVariableDec.Value() + '|' +
            Pg.WFlowText.Value() + '|' + Pg.WFlowInt.Value() + '|' + Pg.WFlowOpt.Value() + '|' + Pg.WFlowDec.Value() + '|' +
            Pg.WHiddenText.Value() + '|' + Pg.WHiddenInt.Value() + '|' + Pg.WHiddenOpt.Value() + '|' + Pg.WHiddenDec.Value() + '|' +
            Pg.WBlankInt.Value() + '|' + Pg.WBlankDec.Value());
    end;

    local procedure ListPlain(var Pg: TestPage "LT CPN List"): Text
    begin
        exit(Pg.PFieldText.Value() + '|' + Pg.PFieldInt.Value() + '|' + Pg.PFieldOpt.Value() + '|' + Pg.PFieldDec.Value() + '|' +
            Pg.PVariableText.Value() + '|' + Pg.PVariableInt.Value() + '|' + Pg.PVariableOpt.Value() + '|' + Pg.PVariableDec.Value() + '|' +
            Pg.PFlowText.Value() + '|' + Pg.PFlowInt.Value() + '|' + Pg.PFlowOpt.Value() + '|' + Pg.PFlowDec.Value() + '|' +
            Pg.PHiddenText.Value() + '|' + Pg.PHiddenInt.Value() + '|' + Pg.PHiddenOpt.Value() + '|' + Pg.PHiddenDec.Value() + '|' +
            Pg.PBlankInt.Value() + '|' + Pg.PBlankDec.Value());
    end;

    local procedure ListWide(var Pg: TestPage "LT CPN List"): Text
    begin
        exit(Pg.WFieldText.Value() + '|' + Pg.WFieldInt.Value() + '|' + Pg.WFieldOpt.Value() + '|' + Pg.WFieldDec.Value() + '|' +
            Pg.WVariableText.Value() + '|' + Pg.WVariableInt.Value() + '|' + Pg.WVariableOpt.Value() + '|' + Pg.WVariableDec.Value() + '|' +
            Pg.WFlowText.Value() + '|' + Pg.WFlowInt.Value() + '|' + Pg.WFlowOpt.Value() + '|' + Pg.WFlowDec.Value() + '|' +
            Pg.WHiddenText.Value() + '|' + Pg.WHiddenInt.Value() + '|' + Pg.WHiddenOpt.Value() + '|' + Pg.WHiddenDec.Value() + '|' +
            Pg.WBlankInt.Value() + '|' + Pg.WBlankDec.Value());
    end;

    local procedure DocumentPlain(var Pg: TestPage "LT CPN Document"): Text
    begin
        exit(Pg.PFieldText.Value() + '|' + Pg.PFieldInt.Value() + '|' + Pg.PFieldOpt.Value() + '|' + Pg.PFieldDec.Value() + '|' +
            Pg.PVariableText.Value() + '|' + Pg.PVariableInt.Value() + '|' + Pg.PVariableOpt.Value() + '|' + Pg.PVariableDec.Value() + '|' +
            Pg.PFlowText.Value() + '|' + Pg.PFlowInt.Value() + '|' + Pg.PFlowOpt.Value() + '|' + Pg.PFlowDec.Value() + '|' +
            Pg.PHiddenText.Value() + '|' + Pg.PHiddenInt.Value() + '|' + Pg.PHiddenOpt.Value() + '|' + Pg.PHiddenDec.Value() + '|' +
            Pg.PBlankInt.Value() + '|' + Pg.PBlankDec.Value());
    end;

    local procedure DocumentWide(var Pg: TestPage "LT CPN Document"): Text
    begin
        exit(Pg.WFieldText.Value() + '|' + Pg.WFieldInt.Value() + '|' + Pg.WFieldOpt.Value() + '|' + Pg.WFieldDec.Value() + '|' +
            Pg.WVariableText.Value() + '|' + Pg.WVariableInt.Value() + '|' + Pg.WVariableOpt.Value() + '|' + Pg.WVariableDec.Value() + '|' +
            Pg.WFlowText.Value() + '|' + Pg.WFlowInt.Value() + '|' + Pg.WFlowOpt.Value() + '|' + Pg.WFlowDec.Value() + '|' +
            Pg.WHiddenText.Value() + '|' + Pg.WHiddenInt.Value() + '|' + Pg.WHiddenOpt.Value() + '|' + Pg.WHiddenDec.Value() + '|' +
            Pg.WBlankInt.Value() + '|' + Pg.WBlankDec.Value());
    end;

    local procedure WorksheetPlain(var Pg: TestPage "LT CPN Worksheet"): Text
    begin
        exit(Pg.PFieldText.Value() + '|' + Pg.PFieldInt.Value() + '|' + Pg.PFieldOpt.Value() + '|' + Pg.PFieldDec.Value() + '|' +
            Pg.PVariableText.Value() + '|' + Pg.PVariableInt.Value() + '|' + Pg.PVariableOpt.Value() + '|' + Pg.PVariableDec.Value() + '|' +
            Pg.PFlowText.Value() + '|' + Pg.PFlowInt.Value() + '|' + Pg.PFlowOpt.Value() + '|' + Pg.PFlowDec.Value() + '|' +
            Pg.PHiddenText.Value() + '|' + Pg.PHiddenInt.Value() + '|' + Pg.PHiddenOpt.Value() + '|' + Pg.PHiddenDec.Value() + '|' +
            Pg.PBlankInt.Value() + '|' + Pg.PBlankDec.Value());
    end;

    local procedure WorksheetWide(var Pg: TestPage "LT CPN Worksheet"): Text
    begin
        exit(Pg.WFieldText.Value() + '|' + Pg.WFieldInt.Value() + '|' + Pg.WFieldOpt.Value() + '|' + Pg.WFieldDec.Value() + '|' +
            Pg.WVariableText.Value() + '|' + Pg.WVariableInt.Value() + '|' + Pg.WVariableOpt.Value() + '|' + Pg.WVariableDec.Value() + '|' +
            Pg.WFlowText.Value() + '|' + Pg.WFlowInt.Value() + '|' + Pg.WFlowOpt.Value() + '|' + Pg.WFlowDec.Value() + '|' +
            Pg.WHiddenText.Value() + '|' + Pg.WHiddenInt.Value() + '|' + Pg.WHiddenOpt.Value() + '|' + Pg.WHiddenDec.Value() + '|' +
            Pg.WBlankInt.Value() + '|' + Pg.WBlankDec.Value());
    end;

    local procedure ListPlusPlain(var Pg: TestPage "LT CPN ListPlus"): Text
    begin
        exit(Pg.PFieldText.Value() + '|' + Pg.PFieldInt.Value() + '|' + Pg.PFieldOpt.Value() + '|' + Pg.PFieldDec.Value() + '|' +
            Pg.PVariableText.Value() + '|' + Pg.PVariableInt.Value() + '|' + Pg.PVariableOpt.Value() + '|' + Pg.PVariableDec.Value() + '|' +
            Pg.PFlowText.Value() + '|' + Pg.PFlowInt.Value() + '|' + Pg.PFlowOpt.Value() + '|' + Pg.PFlowDec.Value() + '|' +
            Pg.PHiddenText.Value() + '|' + Pg.PHiddenInt.Value() + '|' + Pg.PHiddenOpt.Value() + '|' + Pg.PHiddenDec.Value() + '|' +
            Pg.PBlankInt.Value() + '|' + Pg.PBlankDec.Value());
    end;

    local procedure ListPlusWide(var Pg: TestPage "LT CPN ListPlus"): Text
    begin
        exit(Pg.WFieldText.Value() + '|' + Pg.WFieldInt.Value() + '|' + Pg.WFieldOpt.Value() + '|' + Pg.WFieldDec.Value() + '|' +
            Pg.WVariableText.Value() + '|' + Pg.WVariableInt.Value() + '|' + Pg.WVariableOpt.Value() + '|' + Pg.WVariableDec.Value() + '|' +
            Pg.WFlowText.Value() + '|' + Pg.WFlowInt.Value() + '|' + Pg.WFlowOpt.Value() + '|' + Pg.WFlowDec.Value() + '|' +
            Pg.WHiddenText.Value() + '|' + Pg.WHiddenInt.Value() + '|' + Pg.WHiddenOpt.Value() + '|' + Pg.WHiddenDec.Value() + '|' +
            Pg.WBlankInt.Value() + '|' + Pg.WBlankDec.Value());
    end;

    local procedure NavigatePagePlain(var Pg: TestPage "LT CPN NavigatePage"): Text
    begin
        exit(Pg.PFieldText.Value() + '|' + Pg.PFieldInt.Value() + '|' + Pg.PFieldOpt.Value() + '|' + Pg.PFieldDec.Value() + '|' +
            Pg.PVariableText.Value() + '|' + Pg.PVariableInt.Value() + '|' + Pg.PVariableOpt.Value() + '|' + Pg.PVariableDec.Value() + '|' +
            Pg.PFlowText.Value() + '|' + Pg.PFlowInt.Value() + '|' + Pg.PFlowOpt.Value() + '|' + Pg.PFlowDec.Value() + '|' +
            Pg.PHiddenText.Value() + '|' + Pg.PHiddenInt.Value() + '|' + Pg.PHiddenOpt.Value() + '|' + Pg.PHiddenDec.Value() + '|' +
            Pg.PBlankInt.Value() + '|' + Pg.PBlankDec.Value());
    end;

    local procedure NavigatePageWide(var Pg: TestPage "LT CPN NavigatePage"): Text
    begin
        exit(Pg.WFieldText.Value() + '|' + Pg.WFieldInt.Value() + '|' + Pg.WFieldOpt.Value() + '|' + Pg.WFieldDec.Value() + '|' +
            Pg.WVariableText.Value() + '|' + Pg.WVariableInt.Value() + '|' + Pg.WVariableOpt.Value() + '|' + Pg.WVariableDec.Value() + '|' +
            Pg.WFlowText.Value() + '|' + Pg.WFlowInt.Value() + '|' + Pg.WFlowOpt.Value() + '|' + Pg.WFlowDec.Value() + '|' +
            Pg.WHiddenText.Value() + '|' + Pg.WHiddenInt.Value() + '|' + Pg.WHiddenOpt.Value() + '|' + Pg.WHiddenDec.Value() + '|' +
            Pg.WBlankInt.Value() + '|' + Pg.WBlankDec.Value());
    end;

    local procedure StandardDialogPlain(var Pg: TestPage "LT CPN StandardDialog"): Text
    begin
        exit(Pg.PFieldText.Value() + '|' + Pg.PFieldInt.Value() + '|' + Pg.PFieldOpt.Value() + '|' + Pg.PFieldDec.Value() + '|' +
            Pg.PVariableText.Value() + '|' + Pg.PVariableInt.Value() + '|' + Pg.PVariableOpt.Value() + '|' + Pg.PVariableDec.Value() + '|' +
            Pg.PFlowText.Value() + '|' + Pg.PFlowInt.Value() + '|' + Pg.PFlowOpt.Value() + '|' + Pg.PFlowDec.Value() + '|' +
            Pg.PHiddenText.Value() + '|' + Pg.PHiddenInt.Value() + '|' + Pg.PHiddenOpt.Value() + '|' + Pg.PHiddenDec.Value() + '|' +
            Pg.PBlankInt.Value() + '|' + Pg.PBlankDec.Value());
    end;

    local procedure StandardDialogWide(var Pg: TestPage "LT CPN StandardDialog"): Text
    begin
        exit(Pg.WFieldText.Value() + '|' + Pg.WFieldInt.Value() + '|' + Pg.WFieldOpt.Value() + '|' + Pg.WFieldDec.Value() + '|' +
            Pg.WVariableText.Value() + '|' + Pg.WVariableInt.Value() + '|' + Pg.WVariableOpt.Value() + '|' + Pg.WVariableDec.Value() + '|' +
            Pg.WFlowText.Value() + '|' + Pg.WFlowInt.Value() + '|' + Pg.WFlowOpt.Value() + '|' + Pg.WFlowDec.Value() + '|' +
            Pg.WHiddenText.Value() + '|' + Pg.WHiddenInt.Value() + '|' + Pg.WHiddenOpt.Value() + '|' + Pg.WHiddenDec.Value() + '|' +
            Pg.WBlankInt.Value() + '|' + Pg.WBlankDec.Value());
    end;

    local procedure ConfirmationDialogPlain(var Pg: TestPage "LT CPN ConfirmationDialog"): Text
    begin
        exit(Pg.PFieldText.Value() + '|' + Pg.PFieldInt.Value() + '|' + Pg.PFieldOpt.Value() + '|' + Pg.PFieldDec.Value() + '|' +
            Pg.PVariableText.Value() + '|' + Pg.PVariableInt.Value() + '|' + Pg.PVariableOpt.Value() + '|' + Pg.PVariableDec.Value() + '|' +
            Pg.PFlowText.Value() + '|' + Pg.PFlowInt.Value() + '|' + Pg.PFlowOpt.Value() + '|' + Pg.PFlowDec.Value() + '|' +
            Pg.PHiddenText.Value() + '|' + Pg.PHiddenInt.Value() + '|' + Pg.PHiddenOpt.Value() + '|' + Pg.PHiddenDec.Value() + '|' +
            Pg.PBlankInt.Value() + '|' + Pg.PBlankDec.Value());
    end;

    local procedure ConfirmationDialogWide(var Pg: TestPage "LT CPN ConfirmationDialog"): Text
    begin
        exit(Pg.WFieldText.Value() + '|' + Pg.WFieldInt.Value() + '|' + Pg.WFieldOpt.Value() + '|' + Pg.WFieldDec.Value() + '|' +
            Pg.WVariableText.Value() + '|' + Pg.WVariableInt.Value() + '|' + Pg.WVariableOpt.Value() + '|' + Pg.WVariableDec.Value() + '|' +
            Pg.WFlowText.Value() + '|' + Pg.WFlowInt.Value() + '|' + Pg.WFlowOpt.Value() + '|' + Pg.WFlowDec.Value() + '|' +
            Pg.WHiddenText.Value() + '|' + Pg.WHiddenInt.Value() + '|' + Pg.WHiddenOpt.Value() + '|' + Pg.WHiddenDec.Value() + '|' +
            Pg.WBlankInt.Value() + '|' + Pg.WBlankDec.Value());
    end;

    local procedure NoPageTypePlain(var Pg: TestPage "LT CPN NoPageType"): Text
    begin
        exit(Pg.PFieldText.Value() + '|' + Pg.PFieldInt.Value() + '|' + Pg.PFieldOpt.Value() + '|' + Pg.PFieldDec.Value() + '|' +
            Pg.PVariableText.Value() + '|' + Pg.PVariableInt.Value() + '|' + Pg.PVariableOpt.Value() + '|' + Pg.PVariableDec.Value() + '|' +
            Pg.PFlowText.Value() + '|' + Pg.PFlowInt.Value() + '|' + Pg.PFlowOpt.Value() + '|' + Pg.PFlowDec.Value() + '|' +
            Pg.PHiddenText.Value() + '|' + Pg.PHiddenInt.Value() + '|' + Pg.PHiddenOpt.Value() + '|' + Pg.PHiddenDec.Value() + '|' +
            Pg.PBlankInt.Value() + '|' + Pg.PBlankDec.Value());
    end;

    local procedure NoPageTypeWide(var Pg: TestPage "LT CPN NoPageType"): Text
    begin
        exit(Pg.WFieldText.Value() + '|' + Pg.WFieldInt.Value() + '|' + Pg.WFieldOpt.Value() + '|' + Pg.WFieldDec.Value() + '|' +
            Pg.WVariableText.Value() + '|' + Pg.WVariableInt.Value() + '|' + Pg.WVariableOpt.Value() + '|' + Pg.WVariableDec.Value() + '|' +
            Pg.WFlowText.Value() + '|' + Pg.WFlowInt.Value() + '|' + Pg.WFlowOpt.Value() + '|' + Pg.WFlowDec.Value() + '|' +
            Pg.WHiddenText.Value() + '|' + Pg.WHiddenInt.Value() + '|' + Pg.WHiddenOpt.Value() + '|' + Pg.WHiddenDec.Value() + '|' +
            Pg.WBlankInt.Value() + '|' + Pg.WBlankDec.Value());
    end;

    local procedure CardPartPlain(var Pg: TestPage "LT CPN CardPart"): Text
    begin
        exit(Pg.PFieldText.Value() + '|' + Pg.PFieldInt.Value() + '|' + Pg.PFieldOpt.Value() + '|' + Pg.PFieldDec.Value() + '|' +
            Pg.PVariableText.Value() + '|' + Pg.PVariableInt.Value() + '|' + Pg.PVariableOpt.Value() + '|' + Pg.PVariableDec.Value() + '|' +
            Pg.PFlowText.Value() + '|' + Pg.PFlowInt.Value() + '|' + Pg.PFlowOpt.Value() + '|' + Pg.PFlowDec.Value() + '|' +
            Pg.PHiddenText.Value() + '|' + Pg.PHiddenInt.Value() + '|' + Pg.PHiddenOpt.Value() + '|' + Pg.PHiddenDec.Value() + '|' +
            Pg.PBlankInt.Value() + '|' + Pg.PBlankDec.Value());
    end;

    local procedure CardPartWide(var Pg: TestPage "LT CPN CardPart"): Text
    begin
        exit(Pg.WFieldText.Value() + '|' + Pg.WFieldInt.Value() + '|' + Pg.WFieldOpt.Value() + '|' + Pg.WFieldDec.Value() + '|' +
            Pg.WVariableText.Value() + '|' + Pg.WVariableInt.Value() + '|' + Pg.WVariableOpt.Value() + '|' + Pg.WVariableDec.Value() + '|' +
            Pg.WFlowText.Value() + '|' + Pg.WFlowInt.Value() + '|' + Pg.WFlowOpt.Value() + '|' + Pg.WFlowDec.Value() + '|' +
            Pg.WHiddenText.Value() + '|' + Pg.WHiddenInt.Value() + '|' + Pg.WHiddenOpt.Value() + '|' + Pg.WHiddenDec.Value() + '|' +
            Pg.WBlankInt.Value() + '|' + Pg.WBlankDec.Value());
    end;

    local procedure ListPartPlain(var Pg: TestPage "LT CPN ListPart"): Text
    begin
        exit(Pg.PFieldText.Value() + '|' + Pg.PFieldInt.Value() + '|' + Pg.PFieldOpt.Value() + '|' + Pg.PFieldDec.Value() + '|' +
            Pg.PVariableText.Value() + '|' + Pg.PVariableInt.Value() + '|' + Pg.PVariableOpt.Value() + '|' + Pg.PVariableDec.Value() + '|' +
            Pg.PFlowText.Value() + '|' + Pg.PFlowInt.Value() + '|' + Pg.PFlowOpt.Value() + '|' + Pg.PFlowDec.Value() + '|' +
            Pg.PHiddenText.Value() + '|' + Pg.PHiddenInt.Value() + '|' + Pg.PHiddenOpt.Value() + '|' + Pg.PHiddenDec.Value() + '|' +
            Pg.PBlankInt.Value() + '|' + Pg.PBlankDec.Value());
    end;

    local procedure ListPartWide(var Pg: TestPage "LT CPN ListPart"): Text
    begin
        exit(Pg.WFieldText.Value() + '|' + Pg.WFieldInt.Value() + '|' + Pg.WFieldOpt.Value() + '|' + Pg.WFieldDec.Value() + '|' +
            Pg.WVariableText.Value() + '|' + Pg.WVariableInt.Value() + '|' + Pg.WVariableOpt.Value() + '|' + Pg.WVariableDec.Value() + '|' +
            Pg.WFlowText.Value() + '|' + Pg.WFlowInt.Value() + '|' + Pg.WFlowOpt.Value() + '|' + Pg.WFlowDec.Value() + '|' +
            Pg.WHiddenText.Value() + '|' + Pg.WHiddenInt.Value() + '|' + Pg.WHiddenOpt.Value() + '|' + Pg.WHiddenDec.Value() + '|' +
            Pg.WBlankInt.Value() + '|' + Pg.WBlankDec.Value());
    end;

    local procedure CardPartOfCardPlain(var Pg: TestPage "LT CPN Card Host"): Text
    begin
        exit(Pg.Cards.PFieldText.Value() + '|' + Pg.Cards.PFieldInt.Value() + '|' + Pg.Cards.PFieldOpt.Value() + '|' + Pg.Cards.PFieldDec.Value() + '|' +
            Pg.Cards.PVariableText.Value() + '|' + Pg.Cards.PVariableInt.Value() + '|' + Pg.Cards.PVariableOpt.Value() + '|' + Pg.Cards.PVariableDec.Value() + '|' +
            Pg.Cards.PFlowText.Value() + '|' + Pg.Cards.PFlowInt.Value() + '|' + Pg.Cards.PFlowOpt.Value() + '|' + Pg.Cards.PFlowDec.Value() + '|' +
            Pg.Cards.PHiddenText.Value() + '|' + Pg.Cards.PHiddenInt.Value() + '|' + Pg.Cards.PHiddenOpt.Value() + '|' + Pg.Cards.PHiddenDec.Value() + '|' +
            Pg.Cards.PBlankInt.Value() + '|' + Pg.Cards.PBlankDec.Value());
    end;

    local procedure CardPartOfCardWide(var Pg: TestPage "LT CPN Card Host"): Text
    begin
        exit(Pg.Cards.WFieldText.Value() + '|' + Pg.Cards.WFieldInt.Value() + '|' + Pg.Cards.WFieldOpt.Value() + '|' + Pg.Cards.WFieldDec.Value() + '|' +
            Pg.Cards.WVariableText.Value() + '|' + Pg.Cards.WVariableInt.Value() + '|' + Pg.Cards.WVariableOpt.Value() + '|' + Pg.Cards.WVariableDec.Value() + '|' +
            Pg.Cards.WFlowText.Value() + '|' + Pg.Cards.WFlowInt.Value() + '|' + Pg.Cards.WFlowOpt.Value() + '|' + Pg.Cards.WFlowDec.Value() + '|' +
            Pg.Cards.WHiddenText.Value() + '|' + Pg.Cards.WHiddenInt.Value() + '|' + Pg.Cards.WHiddenOpt.Value() + '|' + Pg.Cards.WHiddenDec.Value() + '|' +
            Pg.Cards.WBlankInt.Value() + '|' + Pg.Cards.WBlankDec.Value());
    end;

    local procedure ListPartOfCardPlain(var Pg: TestPage "LT CPN Card Host"): Text
    begin
        exit(Pg.Lines.PFieldText.Value() + '|' + Pg.Lines.PFieldInt.Value() + '|' + Pg.Lines.PFieldOpt.Value() + '|' + Pg.Lines.PFieldDec.Value() + '|' +
            Pg.Lines.PVariableText.Value() + '|' + Pg.Lines.PVariableInt.Value() + '|' + Pg.Lines.PVariableOpt.Value() + '|' + Pg.Lines.PVariableDec.Value() + '|' +
            Pg.Lines.PFlowText.Value() + '|' + Pg.Lines.PFlowInt.Value() + '|' + Pg.Lines.PFlowOpt.Value() + '|' + Pg.Lines.PFlowDec.Value() + '|' +
            Pg.Lines.PHiddenText.Value() + '|' + Pg.Lines.PHiddenInt.Value() + '|' + Pg.Lines.PHiddenOpt.Value() + '|' + Pg.Lines.PHiddenDec.Value() + '|' +
            Pg.Lines.PBlankInt.Value() + '|' + Pg.Lines.PBlankDec.Value());
    end;

    local procedure ListPartOfCardWide(var Pg: TestPage "LT CPN Card Host"): Text
    begin
        exit(Pg.Lines.WFieldText.Value() + '|' + Pg.Lines.WFieldInt.Value() + '|' + Pg.Lines.WFieldOpt.Value() + '|' + Pg.Lines.WFieldDec.Value() + '|' +
            Pg.Lines.WVariableText.Value() + '|' + Pg.Lines.WVariableInt.Value() + '|' + Pg.Lines.WVariableOpt.Value() + '|' + Pg.Lines.WVariableDec.Value() + '|' +
            Pg.Lines.WFlowText.Value() + '|' + Pg.Lines.WFlowInt.Value() + '|' + Pg.Lines.WFlowOpt.Value() + '|' + Pg.Lines.WFlowDec.Value() + '|' +
            Pg.Lines.WHiddenText.Value() + '|' + Pg.Lines.WHiddenInt.Value() + '|' + Pg.Lines.WHiddenOpt.Value() + '|' + Pg.Lines.WHiddenDec.Value() + '|' +
            Pg.Lines.WBlankInt.Value() + '|' + Pg.Lines.WBlankDec.Value());
    end;

    local procedure CardPartOfDocumentPlain(var Pg: TestPage "LT CPN Document Host"): Text
    begin
        exit(Pg.Cards.PFieldText.Value() + '|' + Pg.Cards.PFieldInt.Value() + '|' + Pg.Cards.PFieldOpt.Value() + '|' + Pg.Cards.PFieldDec.Value() + '|' +
            Pg.Cards.PVariableText.Value() + '|' + Pg.Cards.PVariableInt.Value() + '|' + Pg.Cards.PVariableOpt.Value() + '|' + Pg.Cards.PVariableDec.Value() + '|' +
            Pg.Cards.PFlowText.Value() + '|' + Pg.Cards.PFlowInt.Value() + '|' + Pg.Cards.PFlowOpt.Value() + '|' + Pg.Cards.PFlowDec.Value() + '|' +
            Pg.Cards.PHiddenText.Value() + '|' + Pg.Cards.PHiddenInt.Value() + '|' + Pg.Cards.PHiddenOpt.Value() + '|' + Pg.Cards.PHiddenDec.Value() + '|' +
            Pg.Cards.PBlankInt.Value() + '|' + Pg.Cards.PBlankDec.Value());
    end;

    local procedure CardPartOfDocumentWide(var Pg: TestPage "LT CPN Document Host"): Text
    begin
        exit(Pg.Cards.WFieldText.Value() + '|' + Pg.Cards.WFieldInt.Value() + '|' + Pg.Cards.WFieldOpt.Value() + '|' + Pg.Cards.WFieldDec.Value() + '|' +
            Pg.Cards.WVariableText.Value() + '|' + Pg.Cards.WVariableInt.Value() + '|' + Pg.Cards.WVariableOpt.Value() + '|' + Pg.Cards.WVariableDec.Value() + '|' +
            Pg.Cards.WFlowText.Value() + '|' + Pg.Cards.WFlowInt.Value() + '|' + Pg.Cards.WFlowOpt.Value() + '|' + Pg.Cards.WFlowDec.Value() + '|' +
            Pg.Cards.WHiddenText.Value() + '|' + Pg.Cards.WHiddenInt.Value() + '|' + Pg.Cards.WHiddenOpt.Value() + '|' + Pg.Cards.WHiddenDec.Value() + '|' +
            Pg.Cards.WBlankInt.Value() + '|' + Pg.Cards.WBlankDec.Value());
    end;

    local procedure ListPartOfDocumentPlain(var Pg: TestPage "LT CPN Document Host"): Text
    begin
        exit(Pg.Lines.PFieldText.Value() + '|' + Pg.Lines.PFieldInt.Value() + '|' + Pg.Lines.PFieldOpt.Value() + '|' + Pg.Lines.PFieldDec.Value() + '|' +
            Pg.Lines.PVariableText.Value() + '|' + Pg.Lines.PVariableInt.Value() + '|' + Pg.Lines.PVariableOpt.Value() + '|' + Pg.Lines.PVariableDec.Value() + '|' +
            Pg.Lines.PFlowText.Value() + '|' + Pg.Lines.PFlowInt.Value() + '|' + Pg.Lines.PFlowOpt.Value() + '|' + Pg.Lines.PFlowDec.Value() + '|' +
            Pg.Lines.PHiddenText.Value() + '|' + Pg.Lines.PHiddenInt.Value() + '|' + Pg.Lines.PHiddenOpt.Value() + '|' + Pg.Lines.PHiddenDec.Value() + '|' +
            Pg.Lines.PBlankInt.Value() + '|' + Pg.Lines.PBlankDec.Value());
    end;

    local procedure ListPartOfDocumentWide(var Pg: TestPage "LT CPN Document Host"): Text
    begin
        exit(Pg.Lines.WFieldText.Value() + '|' + Pg.Lines.WFieldInt.Value() + '|' + Pg.Lines.WFieldOpt.Value() + '|' + Pg.Lines.WFieldDec.Value() + '|' +
            Pg.Lines.WVariableText.Value() + '|' + Pg.Lines.WVariableInt.Value() + '|' + Pg.Lines.WVariableOpt.Value() + '|' + Pg.Lines.WVariableDec.Value() + '|' +
            Pg.Lines.WFlowText.Value() + '|' + Pg.Lines.WFlowInt.Value() + '|' + Pg.Lines.WFlowOpt.Value() + '|' + Pg.Lines.WFlowDec.Value() + '|' +
            Pg.Lines.WHiddenText.Value() + '|' + Pg.Lines.WHiddenInt.Value() + '|' + Pg.Lines.WHiddenOpt.Value() + '|' + Pg.Lines.WHiddenDec.Value() + '|' +
            Pg.Lines.WBlankInt.Value() + '|' + Pg.Lines.WBlankDec.Value());
    end;

    local procedure CardPartOfListPlain(var Pg: TestPage "LT CPN List Host"): Text
    begin
        exit(Pg.Cards.PFieldText.Value() + '|' + Pg.Cards.PFieldInt.Value() + '|' + Pg.Cards.PFieldOpt.Value() + '|' + Pg.Cards.PFieldDec.Value() + '|' +
            Pg.Cards.PVariableText.Value() + '|' + Pg.Cards.PVariableInt.Value() + '|' + Pg.Cards.PVariableOpt.Value() + '|' + Pg.Cards.PVariableDec.Value() + '|' +
            Pg.Cards.PFlowText.Value() + '|' + Pg.Cards.PFlowInt.Value() + '|' + Pg.Cards.PFlowOpt.Value() + '|' + Pg.Cards.PFlowDec.Value() + '|' +
            Pg.Cards.PHiddenText.Value() + '|' + Pg.Cards.PHiddenInt.Value() + '|' + Pg.Cards.PHiddenOpt.Value() + '|' + Pg.Cards.PHiddenDec.Value() + '|' +
            Pg.Cards.PBlankInt.Value() + '|' + Pg.Cards.PBlankDec.Value());
    end;

    local procedure CardPartOfListWide(var Pg: TestPage "LT CPN List Host"): Text
    begin
        exit(Pg.Cards.WFieldText.Value() + '|' + Pg.Cards.WFieldInt.Value() + '|' + Pg.Cards.WFieldOpt.Value() + '|' + Pg.Cards.WFieldDec.Value() + '|' +
            Pg.Cards.WVariableText.Value() + '|' + Pg.Cards.WVariableInt.Value() + '|' + Pg.Cards.WVariableOpt.Value() + '|' + Pg.Cards.WVariableDec.Value() + '|' +
            Pg.Cards.WFlowText.Value() + '|' + Pg.Cards.WFlowInt.Value() + '|' + Pg.Cards.WFlowOpt.Value() + '|' + Pg.Cards.WFlowDec.Value() + '|' +
            Pg.Cards.WHiddenText.Value() + '|' + Pg.Cards.WHiddenInt.Value() + '|' + Pg.Cards.WHiddenOpt.Value() + '|' + Pg.Cards.WHiddenDec.Value() + '|' +
            Pg.Cards.WBlankInt.Value() + '|' + Pg.Cards.WBlankDec.Value());
    end;

    local procedure ListPartOfListPlain(var Pg: TestPage "LT CPN List Host"): Text
    begin
        exit(Pg.Lines.PFieldText.Value() + '|' + Pg.Lines.PFieldInt.Value() + '|' + Pg.Lines.PFieldOpt.Value() + '|' + Pg.Lines.PFieldDec.Value() + '|' +
            Pg.Lines.PVariableText.Value() + '|' + Pg.Lines.PVariableInt.Value() + '|' + Pg.Lines.PVariableOpt.Value() + '|' + Pg.Lines.PVariableDec.Value() + '|' +
            Pg.Lines.PFlowText.Value() + '|' + Pg.Lines.PFlowInt.Value() + '|' + Pg.Lines.PFlowOpt.Value() + '|' + Pg.Lines.PFlowDec.Value() + '|' +
            Pg.Lines.PHiddenText.Value() + '|' + Pg.Lines.PHiddenInt.Value() + '|' + Pg.Lines.PHiddenOpt.Value() + '|' + Pg.Lines.PHiddenDec.Value() + '|' +
            Pg.Lines.PBlankInt.Value() + '|' + Pg.Lines.PBlankDec.Value());
    end;

    local procedure ListPartOfListWide(var Pg: TestPage "LT CPN List Host"): Text
    begin
        exit(Pg.Lines.WFieldText.Value() + '|' + Pg.Lines.WFieldInt.Value() + '|' + Pg.Lines.WFieldOpt.Value() + '|' + Pg.Lines.WFieldDec.Value() + '|' +
            Pg.Lines.WVariableText.Value() + '|' + Pg.Lines.WVariableInt.Value() + '|' + Pg.Lines.WVariableOpt.Value() + '|' + Pg.Lines.WVariableDec.Value() + '|' +
            Pg.Lines.WFlowText.Value() + '|' + Pg.Lines.WFlowInt.Value() + '|' + Pg.Lines.WFlowOpt.Value() + '|' + Pg.Lines.WFlowDec.Value() + '|' +
            Pg.Lines.WHiddenText.Value() + '|' + Pg.Lines.WHiddenInt.Value() + '|' + Pg.Lines.WHiddenOpt.Value() + '|' + Pg.Lines.WHiddenDec.Value() + '|' +
            Pg.Lines.WBlankInt.Value() + '|' + Pg.Lines.WBlankDec.Value());
    end;

    local procedure CardPartOfListPlusPlain(var Pg: TestPage "LT CPN ListPlus Host"): Text
    begin
        exit(Pg.Cards.PFieldText.Value() + '|' + Pg.Cards.PFieldInt.Value() + '|' + Pg.Cards.PFieldOpt.Value() + '|' + Pg.Cards.PFieldDec.Value() + '|' +
            Pg.Cards.PVariableText.Value() + '|' + Pg.Cards.PVariableInt.Value() + '|' + Pg.Cards.PVariableOpt.Value() + '|' + Pg.Cards.PVariableDec.Value() + '|' +
            Pg.Cards.PFlowText.Value() + '|' + Pg.Cards.PFlowInt.Value() + '|' + Pg.Cards.PFlowOpt.Value() + '|' + Pg.Cards.PFlowDec.Value() + '|' +
            Pg.Cards.PHiddenText.Value() + '|' + Pg.Cards.PHiddenInt.Value() + '|' + Pg.Cards.PHiddenOpt.Value() + '|' + Pg.Cards.PHiddenDec.Value() + '|' +
            Pg.Cards.PBlankInt.Value() + '|' + Pg.Cards.PBlankDec.Value());
    end;

    local procedure CardPartOfListPlusWide(var Pg: TestPage "LT CPN ListPlus Host"): Text
    begin
        exit(Pg.Cards.WFieldText.Value() + '|' + Pg.Cards.WFieldInt.Value() + '|' + Pg.Cards.WFieldOpt.Value() + '|' + Pg.Cards.WFieldDec.Value() + '|' +
            Pg.Cards.WVariableText.Value() + '|' + Pg.Cards.WVariableInt.Value() + '|' + Pg.Cards.WVariableOpt.Value() + '|' + Pg.Cards.WVariableDec.Value() + '|' +
            Pg.Cards.WFlowText.Value() + '|' + Pg.Cards.WFlowInt.Value() + '|' + Pg.Cards.WFlowOpt.Value() + '|' + Pg.Cards.WFlowDec.Value() + '|' +
            Pg.Cards.WHiddenText.Value() + '|' + Pg.Cards.WHiddenInt.Value() + '|' + Pg.Cards.WHiddenOpt.Value() + '|' + Pg.Cards.WHiddenDec.Value() + '|' +
            Pg.Cards.WBlankInt.Value() + '|' + Pg.Cards.WBlankDec.Value());
    end;

    local procedure ListPartOfListPlusPlain(var Pg: TestPage "LT CPN ListPlus Host"): Text
    begin
        exit(Pg.Lines.PFieldText.Value() + '|' + Pg.Lines.PFieldInt.Value() + '|' + Pg.Lines.PFieldOpt.Value() + '|' + Pg.Lines.PFieldDec.Value() + '|' +
            Pg.Lines.PVariableText.Value() + '|' + Pg.Lines.PVariableInt.Value() + '|' + Pg.Lines.PVariableOpt.Value() + '|' + Pg.Lines.PVariableDec.Value() + '|' +
            Pg.Lines.PFlowText.Value() + '|' + Pg.Lines.PFlowInt.Value() + '|' + Pg.Lines.PFlowOpt.Value() + '|' + Pg.Lines.PFlowDec.Value() + '|' +
            Pg.Lines.PHiddenText.Value() + '|' + Pg.Lines.PHiddenInt.Value() + '|' + Pg.Lines.PHiddenOpt.Value() + '|' + Pg.Lines.PHiddenDec.Value() + '|' +
            Pg.Lines.PBlankInt.Value() + '|' + Pg.Lines.PBlankDec.Value());
    end;

    local procedure ListPartOfListPlusWide(var Pg: TestPage "LT CPN ListPlus Host"): Text
    begin
        exit(Pg.Lines.WFieldText.Value() + '|' + Pg.Lines.WFieldInt.Value() + '|' + Pg.Lines.WFieldOpt.Value() + '|' + Pg.Lines.WFieldDec.Value() + '|' +
            Pg.Lines.WVariableText.Value() + '|' + Pg.Lines.WVariableInt.Value() + '|' + Pg.Lines.WVariableOpt.Value() + '|' + Pg.Lines.WVariableDec.Value() + '|' +
            Pg.Lines.WFlowText.Value() + '|' + Pg.Lines.WFlowInt.Value() + '|' + Pg.Lines.WFlowOpt.Value() + '|' + Pg.Lines.WFlowDec.Value() + '|' +
            Pg.Lines.WHiddenText.Value() + '|' + Pg.Lines.WHiddenInt.Value() + '|' + Pg.Lines.WHiddenOpt.Value() + '|' + Pg.Lines.WHiddenDec.Value() + '|' +
            Pg.Lines.WBlankInt.Value() + '|' + Pg.Lines.WBlankDec.Value());
    end;

    local procedure CardPartOfWorksheetPlain(var Pg: TestPage "LT CPN Worksheet Host"): Text
    begin
        exit(Pg.Cards.PFieldText.Value() + '|' + Pg.Cards.PFieldInt.Value() + '|' + Pg.Cards.PFieldOpt.Value() + '|' + Pg.Cards.PFieldDec.Value() + '|' +
            Pg.Cards.PVariableText.Value() + '|' + Pg.Cards.PVariableInt.Value() + '|' + Pg.Cards.PVariableOpt.Value() + '|' + Pg.Cards.PVariableDec.Value() + '|' +
            Pg.Cards.PFlowText.Value() + '|' + Pg.Cards.PFlowInt.Value() + '|' + Pg.Cards.PFlowOpt.Value() + '|' + Pg.Cards.PFlowDec.Value() + '|' +
            Pg.Cards.PHiddenText.Value() + '|' + Pg.Cards.PHiddenInt.Value() + '|' + Pg.Cards.PHiddenOpt.Value() + '|' + Pg.Cards.PHiddenDec.Value() + '|' +
            Pg.Cards.PBlankInt.Value() + '|' + Pg.Cards.PBlankDec.Value());
    end;

    local procedure CardPartOfWorksheetWide(var Pg: TestPage "LT CPN Worksheet Host"): Text
    begin
        exit(Pg.Cards.WFieldText.Value() + '|' + Pg.Cards.WFieldInt.Value() + '|' + Pg.Cards.WFieldOpt.Value() + '|' + Pg.Cards.WFieldDec.Value() + '|' +
            Pg.Cards.WVariableText.Value() + '|' + Pg.Cards.WVariableInt.Value() + '|' + Pg.Cards.WVariableOpt.Value() + '|' + Pg.Cards.WVariableDec.Value() + '|' +
            Pg.Cards.WFlowText.Value() + '|' + Pg.Cards.WFlowInt.Value() + '|' + Pg.Cards.WFlowOpt.Value() + '|' + Pg.Cards.WFlowDec.Value() + '|' +
            Pg.Cards.WHiddenText.Value() + '|' + Pg.Cards.WHiddenInt.Value() + '|' + Pg.Cards.WHiddenOpt.Value() + '|' + Pg.Cards.WHiddenDec.Value() + '|' +
            Pg.Cards.WBlankInt.Value() + '|' + Pg.Cards.WBlankDec.Value());
    end;

    local procedure ListPartOfWorksheetPlain(var Pg: TestPage "LT CPN Worksheet Host"): Text
    begin
        exit(Pg.Lines.PFieldText.Value() + '|' + Pg.Lines.PFieldInt.Value() + '|' + Pg.Lines.PFieldOpt.Value() + '|' + Pg.Lines.PFieldDec.Value() + '|' +
            Pg.Lines.PVariableText.Value() + '|' + Pg.Lines.PVariableInt.Value() + '|' + Pg.Lines.PVariableOpt.Value() + '|' + Pg.Lines.PVariableDec.Value() + '|' +
            Pg.Lines.PFlowText.Value() + '|' + Pg.Lines.PFlowInt.Value() + '|' + Pg.Lines.PFlowOpt.Value() + '|' + Pg.Lines.PFlowDec.Value() + '|' +
            Pg.Lines.PHiddenText.Value() + '|' + Pg.Lines.PHiddenInt.Value() + '|' + Pg.Lines.PHiddenOpt.Value() + '|' + Pg.Lines.PHiddenDec.Value() + '|' +
            Pg.Lines.PBlankInt.Value() + '|' + Pg.Lines.PBlankDec.Value());
    end;

    local procedure ListPartOfWorksheetWide(var Pg: TestPage "LT CPN Worksheet Host"): Text
    begin
        exit(Pg.Lines.WFieldText.Value() + '|' + Pg.Lines.WFieldInt.Value() + '|' + Pg.Lines.WFieldOpt.Value() + '|' + Pg.Lines.WFieldDec.Value() + '|' +
            Pg.Lines.WVariableText.Value() + '|' + Pg.Lines.WVariableInt.Value() + '|' + Pg.Lines.WVariableOpt.Value() + '|' + Pg.Lines.WVariableDec.Value() + '|' +
            Pg.Lines.WFlowText.Value() + '|' + Pg.Lines.WFlowInt.Value() + '|' + Pg.Lines.WFlowOpt.Value() + '|' + Pg.Lines.WFlowDec.Value() + '|' +
            Pg.Lines.WHiddenText.Value() + '|' + Pg.Lines.WHiddenInt.Value() + '|' + Pg.Lines.WHiddenOpt.Value() + '|' + Pg.Lines.WHiddenDec.Value() + '|' +
            Pg.Lines.WBlankInt.Value() + '|' + Pg.Lines.WBlankDec.Value());
    end;

    local procedure CardPartOfNavigatePagePlain(var Pg: TestPage "LT CPN NavigatePage Host"): Text
    begin
        exit(Pg.Cards.PFieldText.Value() + '|' + Pg.Cards.PFieldInt.Value() + '|' + Pg.Cards.PFieldOpt.Value() + '|' + Pg.Cards.PFieldDec.Value() + '|' +
            Pg.Cards.PVariableText.Value() + '|' + Pg.Cards.PVariableInt.Value() + '|' + Pg.Cards.PVariableOpt.Value() + '|' + Pg.Cards.PVariableDec.Value() + '|' +
            Pg.Cards.PFlowText.Value() + '|' + Pg.Cards.PFlowInt.Value() + '|' + Pg.Cards.PFlowOpt.Value() + '|' + Pg.Cards.PFlowDec.Value() + '|' +
            Pg.Cards.PHiddenText.Value() + '|' + Pg.Cards.PHiddenInt.Value() + '|' + Pg.Cards.PHiddenOpt.Value() + '|' + Pg.Cards.PHiddenDec.Value() + '|' +
            Pg.Cards.PBlankInt.Value() + '|' + Pg.Cards.PBlankDec.Value());
    end;

    local procedure CardPartOfNavigatePageWide(var Pg: TestPage "LT CPN NavigatePage Host"): Text
    begin
        exit(Pg.Cards.WFieldText.Value() + '|' + Pg.Cards.WFieldInt.Value() + '|' + Pg.Cards.WFieldOpt.Value() + '|' + Pg.Cards.WFieldDec.Value() + '|' +
            Pg.Cards.WVariableText.Value() + '|' + Pg.Cards.WVariableInt.Value() + '|' + Pg.Cards.WVariableOpt.Value() + '|' + Pg.Cards.WVariableDec.Value() + '|' +
            Pg.Cards.WFlowText.Value() + '|' + Pg.Cards.WFlowInt.Value() + '|' + Pg.Cards.WFlowOpt.Value() + '|' + Pg.Cards.WFlowDec.Value() + '|' +
            Pg.Cards.WHiddenText.Value() + '|' + Pg.Cards.WHiddenInt.Value() + '|' + Pg.Cards.WHiddenOpt.Value() + '|' + Pg.Cards.WHiddenDec.Value() + '|' +
            Pg.Cards.WBlankInt.Value() + '|' + Pg.Cards.WBlankDec.Value());
    end;

    local procedure ListPartOfNavigatePagePlain(var Pg: TestPage "LT CPN NavigatePage Host"): Text
    begin
        exit(Pg.Lines.PFieldText.Value() + '|' + Pg.Lines.PFieldInt.Value() + '|' + Pg.Lines.PFieldOpt.Value() + '|' + Pg.Lines.PFieldDec.Value() + '|' +
            Pg.Lines.PVariableText.Value() + '|' + Pg.Lines.PVariableInt.Value() + '|' + Pg.Lines.PVariableOpt.Value() + '|' + Pg.Lines.PVariableDec.Value() + '|' +
            Pg.Lines.PFlowText.Value() + '|' + Pg.Lines.PFlowInt.Value() + '|' + Pg.Lines.PFlowOpt.Value() + '|' + Pg.Lines.PFlowDec.Value() + '|' +
            Pg.Lines.PHiddenText.Value() + '|' + Pg.Lines.PHiddenInt.Value() + '|' + Pg.Lines.PHiddenOpt.Value() + '|' + Pg.Lines.PHiddenDec.Value() + '|' +
            Pg.Lines.PBlankInt.Value() + '|' + Pg.Lines.PBlankDec.Value());
    end;

    local procedure ListPartOfNavigatePageWide(var Pg: TestPage "LT CPN NavigatePage Host"): Text
    begin
        exit(Pg.Lines.WFieldText.Value() + '|' + Pg.Lines.WFieldInt.Value() + '|' + Pg.Lines.WFieldOpt.Value() + '|' + Pg.Lines.WFieldDec.Value() + '|' +
            Pg.Lines.WVariableText.Value() + '|' + Pg.Lines.WVariableInt.Value() + '|' + Pg.Lines.WVariableOpt.Value() + '|' + Pg.Lines.WVariableDec.Value() + '|' +
            Pg.Lines.WFlowText.Value() + '|' + Pg.Lines.WFlowInt.Value() + '|' + Pg.Lines.WFlowOpt.Value() + '|' + Pg.Lines.WFlowDec.Value() + '|' +
            Pg.Lines.WHiddenText.Value() + '|' + Pg.Lines.WHiddenInt.Value() + '|' + Pg.Lines.WHiddenOpt.Value() + '|' + Pg.Lines.WHiddenDec.Value() + '|' +
            Pg.Lines.WBlankInt.Value() + '|' + Pg.Lines.WBlankDec.Value());
    end;
}
