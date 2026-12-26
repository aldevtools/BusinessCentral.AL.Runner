table 97711 "LT GFI Cue Row"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; TextWord; Text[30]) { }
        field(3; TextNumber; Text[30]) { }
        field(4; CodeWord; Code[20]) { }
        field(5; CodeNumber; Code[20]) { }
        field(6; IntValue; Integer) { }
        field(7; IntZero; Integer) { }
        field(8; DecValue; Decimal) { }
        field(9; DecBig; Decimal) { }
        field(10; BoolValue; Boolean) { }
        field(11; DayValue; Date) { }
        field(12; BigValue; BigInteger) { }
        field(13; OptValue; Option) { OptionMembers = Alpha,Beta,Gamma; }
        field(14; AtValue; Time) { }
        field(15; StampValue; DateTime) { }
        field(16; GuidValue; Guid) { }
        field(17; KindValue; Enum "LT GFI Cue Kind") { }
        field(18; SpanValue; Duration) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

enum 97713 "LT GFI Cue Kind"
{
    Extensible = false;

    value(0; Alpha) { }
    value(1; Beta) { }
}

page 97712 "LT GFI Cue Types"
{
    PageType = Card;
    SourceTable = "LT GFI Cue Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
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
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;

                field(WideCodeWord; Rec.CodeWord) { }
                field(WideIntValue; Rec.IntValue) { }
            }
        }
    }
}

page 97680 "LT GFI Cue Part"
{
    PageType = CardPart;
    SourceTable = "LT GFI Cue Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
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
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;

                field(WideCodeWord; Rec.CodeWord) { }
                field(WideIntValue; Rec.IntValue) { }
            }
        }
    }
}

page 97681 "LT GFI Cue List Part"
{
    PageType = ListPart;
    SourceTable = "LT GFI Cue Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(RowNo; Rec."No.") { }
            }
            cuegroup(Cues)
            {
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
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;

                field(WideCodeWord; Rec.CodeWord) { }
                field(WideIntValue; Rec.IntValue) { }
            }
        }
    }
}

page 97682 "LT GFI Cue List"
{
    PageType = List;
    SourceTable = "LT GFI Cue Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(RowNo; Rec."No.") { }
            }
            cuegroup(Cues)
            {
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
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;

                field(WideCodeWord; Rec.CodeWord) { }
                field(WideIntValue; Rec.IntValue) { }
            }
        }
    }
}

page 97734 "LT GFI Cue Doc"
{
    PageType = Document;
    SourceTable = "LT GFI Cue Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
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
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;

                field(WideCodeWord; Rec.CodeWord) { }
                field(WideIntValue; Rec.IntValue) { }
            }
        }
    }
}

page 97735 "LT GFI Cue Part Host"
{
    PageType = Card;
    SourceTable = "LT GFI Cue Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            part(CuePart; "LT GFI Cue Part")
            {
                SubPageLink = "No." = field("No.");
            }
        }
    }
}
