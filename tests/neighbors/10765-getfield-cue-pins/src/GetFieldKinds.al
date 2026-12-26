table 97701 "LT GFI Row"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[30]) { }
        field(3; "Unit Price"; Decimal) { }
        field(4; Note; Text[30]) { }
        field(5; Extra; Text[30]) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 97704 "LT GFI Card"
{
    PageType = Card;
    SourceTable = "LT GFI Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { }
                field(Name; Rec.Name) { }
                field("Unit Price"; Rec."Unit Price") { }
                field(MixedCaseNote; Rec.Note) { }
                field(GlobalText; GlobalText)
                {
                    Caption = 'Global Text';
                }
                field(HiddenName; Rec.Name)
                {
                    Visible = false;
                }
                label(InfoLabel)
                {
                    Caption = 'Info';
                }
                group(Inner)
                {
                    field(InnerName; Rec.Name) { }
                }
            }
            group(HiddenGroup)
            {
                Visible = false;
                field(InHiddenGroup; Rec.Name) { }
            }
            part(Lines; "LT GFI Lines Part") { }
        }
    }

    actions
    {
        area(Processing)
        {
            action(MarkIt)
            {
                trigger OnAction()
                begin
                    Rec.Note := 'marked';
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        GlobalText := 'G-' + Rec."No.";
    end;

    var
        GlobalText: Text[30];
}

page 97705 "LT GFI Lines Part"
{
    PageType = ListPart;
    SourceTable = "LT GFI Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(PartName; Rec.Name) { }
                field(PartNo; Rec."No.") { }
            }
        }
    }
}

pageextension 97706 "LT GFI Card Ext" extends "LT GFI Card"
{
    layout
    {
        addlast(General)
        {
            field(ExtExtra; Rec.Extra) { }
        }
    }
}

enum 97713 "LT GFI Cue Kind"
{
    Extensible = false;

    value(0; Alpha) { }
    value(1; Beta) { }
}

// The cuegroups of page 97712 on a CardPart page.

page 97685 "LT GFI Worksheet"
{
    PageType = Worksheet;
    SourceTable = "LT GFI Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
}

page 97786 "LT GFI Kind List"
{
    PageType = List;
    SourceTable = "LT GFI Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(KRowNo; Rec."No.") { }
            }
            group(General)
            {
                field(KName; Rec.Name) { }
                field(KPrice; Rec."Unit Price") { }
                field(KVar; VarText)
                {
                    Caption = 'Var Text';
                }
                label(KLabel)
                {
                    Caption = 'Info';
                }
                field(KHidden; Rec.Name)
                {
                    Visible = false;
                }
                group(Inner)
                {
                    field(KInner; Rec.Name) { }
                }
            }
            cuegroup(KCues)
            {
                field(KCueName; Rec.Name) { }
            }
            fixed(KFixed)
            {
                group(KFixedGroup)
                {
                    field(KFixedName; Rec.Name) { }
                }
            }
            grid(KGrid)
            {
                field(KGridName; Rec.Name) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(KAct) { }
        }
    }

    trigger OnAfterGetRecord()
    begin
        VarText := 'G-' + Rec."No.";
    end;

    var
        VarText: Text[30];
}

page 97787 "LT GFI Kind Doc"
{
    PageType = Document;
    SourceTable = "LT GFI Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(KName; Rec.Name) { }
                field(KPrice; Rec."Unit Price") { }
                field(KVar; VarText)
                {
                    Caption = 'Var Text';
                }
                label(KLabel)
                {
                    Caption = 'Info';
                }
                field(KHidden; Rec.Name)
                {
                    Visible = false;
                }
                group(Inner)
                {
                    field(KInner; Rec.Name) { }
                }
            }
            cuegroup(KCues)
            {
                field(KCueName; Rec.Name) { }
            }
            fixed(KFixed)
            {
                group(KFixedGroup)
                {
                    field(KFixedName; Rec.Name) { }
                }
            }
            grid(KGrid)
            {
                field(KGridName; Rec.Name) { }
            }
            part(Lines; "LT GFI Kind List Part") { }
        }
    }

    actions
    {
        area(Processing)
        {
            action(KAct) { }
        }
    }

    trigger OnAfterGetRecord()
    begin
        VarText := 'G-' + Rec."No.";
    end;

    var
        VarText: Text[30];
}

page 97789 "LT GFI Kind Card Part"
{
    PageType = CardPart;
    SourceTable = "LT GFI Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(KName; Rec.Name) { }
                field(KPrice; Rec."Unit Price") { }
                field(KVar; VarText)
                {
                    Caption = 'Var Text';
                }
                label(KLabel)
                {
                    Caption = 'Info';
                }
                field(KHidden; Rec.Name)
                {
                    Visible = false;
                }
                group(Inner)
                {
                    field(KInner; Rec.Name) { }
                }
            }
            cuegroup(KCues)
            {
                field(KCueName; Rec.Name) { }
            }
            fixed(KFixed)
            {
                group(KFixedGroup)
                {
                    field(KFixedName; Rec.Name) { }
                }
            }
            grid(KGrid)
            {
                field(KGridName; Rec.Name) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(KAct) { }
        }
    }

    trigger OnAfterGetRecord()
    begin
        VarText := 'G-' + Rec."No.";
    end;

    var
        VarText: Text[30];
}

page 97794 "LT GFI Kind List Part"
{
    PageType = ListPart;
    SourceTable = "LT GFI Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(KRowNo; Rec."No.") { }
            }
            group(General)
            {
                field(KName; Rec.Name) { }
                field(KPrice; Rec."Unit Price") { }
                field(KVar; VarText)
                {
                    Caption = 'Var Text';
                }
                label(KLabel)
                {
                    Caption = 'Info';
                }
                field(KHidden; Rec.Name)
                {
                    Visible = false;
                }
                group(Inner)
                {
                    field(KInner; Rec.Name) { }
                }
            }
            cuegroup(KCues)
            {
                field(KCueName; Rec.Name) { }
            }
            fixed(KFixed)
            {
                group(KFixedGroup)
                {
                    field(KFixedName; Rec.Name) { }
                }
            }
            grid(KGrid)
            {
                field(KGridName; Rec.Name) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(KAct) { }
        }
    }

    trigger OnAfterGetRecord()
    begin
        VarText := 'G-' + Rec."No.";
    end;

    var
        VarText: Text[30];
}

page 97795 "LT GFI Kind Host"
{
    PageType = Card;
    SourceTable = "LT GFI Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            part(Lines; "LT GFI Kind List Part") { }
        }
    }
}

pageextension 97786 "LT GFI Kind List Ext" extends "LT GFI Kind List"
{
    layout
    {
        addlast(General)
        {
            field(KExt; Rec.Name) { }
        }
    }
}

pageextension 97787 "LT GFI Kind Doc Ext" extends "LT GFI Kind Doc"
{
    layout
    {
        addlast(General)
        {
            field(KExt; Rec.Name) { }
        }
    }
}

pageextension 97789 "LT GFI Kind Card Part Ext" extends "LT GFI Kind Card Part"
{
    layout
    {
        addlast(General)
        {
            field(KExt; Rec.Name) { }
        }
    }
}

pageextension 97794 "LT GFI Kind List Part Ext" extends "LT GFI Kind List Part"
{
    layout
    {
        addlast(General)
        {
            field(KExt; Rec.Name) { }
        }
    }
}

// A field control in a cuegroup that shows no Normal field of the source table: a page variable of each type, an expression, a label, a
// FlowField, and an Integer and an Enum of up to four and more digits; on a Card (97796), a CardPart (97784), a List (97797), a
// Document (97798) and a ListPart (97799) opened as a TestPage of their own, and on the CardPart a Card (97783) shows.

enum 97803 "LT GFI Cue Big Kind"
{
    Extensible = false;

    value(0; None) { }
    value(12; Dozen) { }
    value(999; Top) { }
    value(1000; Big) { }
}

table 97803 "LT GFI Cue Source Row"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; BigKind; Enum "LT GFI Cue Big Kind") { }
        field(3; FlowText; Text[30])
        {
            FieldClass = FlowField;
            CalcFormula = lookup("LT GFI Row".Name where("No." = field("No.")));
        }
        field(4; FlowFlag; Boolean)
        {
            FieldClass = FlowField;
            CalcFormula = exist("LT GFI Row" where("No." = field("No.")));
        }
        field(5; FlowCount; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("LT GFI Row");
        }
        field(6; DozenKind; Enum "LT GFI Cue Big Kind") { }
        field(7; TopKind; Enum "LT GFI Cue Big Kind") { }
        field(8; Int12; Integer) { }
        field(9; Int999; Integer) { }
        field(10; Int1000; Integer) { }
        field(11; IntMillion; Integer) { }
        field(12; IntMinus5; Integer) { }
        field(13; IntMinus999; Integer) { }
        field(15; IntMinus99; Integer) { }
        field(16; IntMinus100; Integer) { }
        field(14; IntMinus1000; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 97796 "LT GFI Cue Source"
{
    PageType = Card;
    SourceTable = "LT GFI Cue Source Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                field(VarText; VarTextValue) { }
                field(VarCode; VarCodeValue) { }
                field(VarInt; VarIntValue) { }
                field(VarDec; VarDecValue) { }
                field(VarBool; VarBoolValue) { }
                field(VarDay; VarDayValue) { }
                field(VarBig; VarBigValue) { }
                field(VarOpt; VarOptValue) { }
                field(VarAt; VarAtValue) { }
                field(VarStamp; VarStampValue) { }
                field(VarGuid; VarGuidValue) { }
                field(VarKind; VarKindValue) { }
                field(VarSpan; VarSpanValue) { }
                field(ExprText; 'x' + Rec."No.") { }
                label(LabelText)
                {
                    Caption = 'Info';
                }
                field(FlowText; Rec.FlowText) { }
                field(FlowFlag; Rec.FlowFlag) { }
                field(FlowCount; Rec.FlowCount) { }
                field(DozenKind; Rec.DozenKind) { }
                field(TopKind; Rec.TopKind) { }
                field(BigKind; Rec.BigKind) { }
                field(Int12; Rec.Int12) { }
                field(Int999; Rec.Int999) { }
                field(Int1000; Rec.Int1000) { }
                field(IntMillion; Rec.IntMillion) { }
                field(IntMinus5; Rec.IntMinus5) { }
                field(IntMinus99; Rec.IntMinus99) { }
                field(IntMinus100; Rec.IntMinus100) { }
                field(IntMinus999; Rec.IntMinus999) { }
                field(IntMinus1000; Rec.IntMinus1000) { }
            }
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;

                field(WideVarText; VarTextValue) { }
                field(WideVarCode; VarCodeValue) { }
                field(WideVarInt; VarIntValue) { }
                field(WideVarDec; VarDecValue) { }
                field(WideVarBool; VarBoolValue) { }
                field(WideFlowText; Rec.FlowText) { }
                field(WideInt999; Rec.Int999) { }
                field(WideInt1000; Rec.Int1000) { }
                field(WideIntMinus1000; Rec.IntMinus1000) { }
                label(WideLabel)
                {
                    Caption = 'Info';
                }
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarTextValue := 'Alpha';
        VarCodeValue := 'R1';
        VarIntValue := 5;
        VarDecValue := 1.5;
        VarBoolValue := true;
        VarDayValue := DMY2Date(3, 3, 2026);
        VarBigValue := 77;
        VarOptValue := 1;
        VarAtValue := 103000T;
        VarStampValue := CreateDateTime(DMY2Date(3, 3, 2026), 103000T);
        VarGuidValue := '{0F2E7C52-6E0B-4F51-9C3A-1B2C3D4E5F60}';
        VarKindValue := "LT GFI Cue Kind"::Beta;
        VarSpanValue := 90000;
    end;

    var
        VarTextValue: Text[30];
        VarCodeValue: Code[10];
        VarIntValue: Integer;
        VarDecValue: Decimal;
        VarBoolValue: Boolean;
        VarDayValue: Date;
        VarBigValue: BigInteger;
        VarOptValue: Option Alpha,Beta;
        VarAtValue: Time;
        VarStampValue: DateTime;
        VarGuidValue: Guid;
        VarKindValue: Enum "LT GFI Cue Kind";
        VarSpanValue: Duration;
}

page 97784 "LT GFI Cue Source Part"
{
    PageType = CardPart;
    SourceTable = "LT GFI Cue Source Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                field(VarText; VarTextValue) { }
                field(VarCode; VarCodeValue) { }
                field(VarInt; VarIntValue) { }
                field(VarDec; VarDecValue) { }
                field(VarBool; VarBoolValue) { }
                field(VarDay; VarDayValue) { }
                field(VarBig; VarBigValue) { }
                field(VarOpt; VarOptValue) { }
                field(VarAt; VarAtValue) { }
                field(VarStamp; VarStampValue) { }
                field(VarGuid; VarGuidValue) { }
                field(VarKind; VarKindValue) { }
                field(VarSpan; VarSpanValue) { }
                field(ExprText; 'x' + Rec."No.") { }
                label(LabelText)
                {
                    Caption = 'Info';
                }
                field(FlowText; Rec.FlowText) { }
                field(FlowFlag; Rec.FlowFlag) { }
                field(FlowCount; Rec.FlowCount) { }
                field(DozenKind; Rec.DozenKind) { }
                field(TopKind; Rec.TopKind) { }
                field(BigKind; Rec.BigKind) { }
                field(Int12; Rec.Int12) { }
                field(Int999; Rec.Int999) { }
                field(Int1000; Rec.Int1000) { }
                field(IntMillion; Rec.IntMillion) { }
                field(IntMinus5; Rec.IntMinus5) { }
                field(IntMinus99; Rec.IntMinus99) { }
                field(IntMinus100; Rec.IntMinus100) { }
                field(IntMinus999; Rec.IntMinus999) { }
                field(IntMinus1000; Rec.IntMinus1000) { }
            }
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;

                field(WideVarText; VarTextValue) { }
                field(WideVarCode; VarCodeValue) { }
                field(WideVarInt; VarIntValue) { }
                field(WideVarDec; VarDecValue) { }
                field(WideVarBool; VarBoolValue) { }
                field(WideFlowText; Rec.FlowText) { }
                field(WideInt999; Rec.Int999) { }
                field(WideInt1000; Rec.Int1000) { }
                field(WideIntMinus1000; Rec.IntMinus1000) { }
                label(WideLabel)
                {
                    Caption = 'Info';
                }
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarTextValue := 'Alpha';
        VarCodeValue := 'R1';
        VarIntValue := 5;
        VarDecValue := 1.5;
        VarBoolValue := true;
        VarDayValue := DMY2Date(3, 3, 2026);
        VarBigValue := 77;
        VarOptValue := 1;
        VarAtValue := 103000T;
        VarStampValue := CreateDateTime(DMY2Date(3, 3, 2026), 103000T);
        VarGuidValue := '{0F2E7C52-6E0B-4F51-9C3A-1B2C3D4E5F60}';
        VarKindValue := "LT GFI Cue Kind"::Beta;
        VarSpanValue := 90000;
    end;

    var
        VarTextValue: Text[30];
        VarCodeValue: Code[10];
        VarIntValue: Integer;
        VarDecValue: Decimal;
        VarBoolValue: Boolean;
        VarDayValue: Date;
        VarBigValue: BigInteger;
        VarOptValue: Option Alpha,Beta;
        VarAtValue: Time;
        VarStampValue: DateTime;
        VarGuidValue: Guid;
        VarKindValue: Enum "LT GFI Cue Kind";
        VarSpanValue: Duration;
}

page 97797 "LT GFI Cue Source List"
{
    PageType = List;
    SourceTable = "LT GFI Cue Source Row";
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
                field(VarText; VarTextValue) { }
                field(VarCode; VarCodeValue) { }
                field(VarInt; VarIntValue) { }
                field(VarDec; VarDecValue) { }
                field(VarBool; VarBoolValue) { }
                field(VarDay; VarDayValue) { }
                field(VarBig; VarBigValue) { }
                field(VarOpt; VarOptValue) { }
                field(VarAt; VarAtValue) { }
                field(VarStamp; VarStampValue) { }
                field(VarGuid; VarGuidValue) { }
                field(VarKind; VarKindValue) { }
                field(VarSpan; VarSpanValue) { }
                field(ExprText; 'x' + Rec."No.") { }
                label(LabelText)
                {
                    Caption = 'Info';
                }
                field(FlowText; Rec.FlowText) { }
                field(FlowFlag; Rec.FlowFlag) { }
                field(FlowCount; Rec.FlowCount) { }
                field(DozenKind; Rec.DozenKind) { }
                field(TopKind; Rec.TopKind) { }
                field(BigKind; Rec.BigKind) { }
                field(Int12; Rec.Int12) { }
                field(Int999; Rec.Int999) { }
                field(Int1000; Rec.Int1000) { }
                field(IntMillion; Rec.IntMillion) { }
                field(IntMinus5; Rec.IntMinus5) { }
                field(IntMinus99; Rec.IntMinus99) { }
                field(IntMinus100; Rec.IntMinus100) { }
                field(IntMinus999; Rec.IntMinus999) { }
                field(IntMinus1000; Rec.IntMinus1000) { }
            }
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;

                field(WideVarText; VarTextValue) { }
                field(WideVarCode; VarCodeValue) { }
                field(WideVarInt; VarIntValue) { }
                field(WideVarDec; VarDecValue) { }
                field(WideVarBool; VarBoolValue) { }
                field(WideFlowText; Rec.FlowText) { }
                field(WideInt999; Rec.Int999) { }
                field(WideInt1000; Rec.Int1000) { }
                field(WideIntMinus1000; Rec.IntMinus1000) { }
                label(WideLabel)
                {
                    Caption = 'Info';
                }
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarTextValue := 'Alpha';
        VarCodeValue := 'R1';
        VarIntValue := 5;
        VarDecValue := 1.5;
        VarBoolValue := true;
        VarDayValue := DMY2Date(3, 3, 2026);
        VarBigValue := 77;
        VarOptValue := 1;
        VarAtValue := 103000T;
        VarStampValue := CreateDateTime(DMY2Date(3, 3, 2026), 103000T);
        VarGuidValue := '{0F2E7C52-6E0B-4F51-9C3A-1B2C3D4E5F60}';
        VarKindValue := "LT GFI Cue Kind"::Beta;
        VarSpanValue := 90000;
    end;

    var
        VarTextValue: Text[30];
        VarCodeValue: Code[10];
        VarIntValue: Integer;
        VarDecValue: Decimal;
        VarBoolValue: Boolean;
        VarDayValue: Date;
        VarBigValue: BigInteger;
        VarOptValue: Option Alpha,Beta;
        VarAtValue: Time;
        VarStampValue: DateTime;
        VarGuidValue: Guid;
        VarKindValue: Enum "LT GFI Cue Kind";
        VarSpanValue: Duration;
}

page 97798 "LT GFI Cue Source Doc"
{
    PageType = Document;
    SourceTable = "LT GFI Cue Source Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                field(VarText; VarTextValue) { }
                field(VarCode; VarCodeValue) { }
                field(VarInt; VarIntValue) { }
                field(VarDec; VarDecValue) { }
                field(VarBool; VarBoolValue) { }
                field(VarDay; VarDayValue) { }
                field(VarBig; VarBigValue) { }
                field(VarOpt; VarOptValue) { }
                field(VarAt; VarAtValue) { }
                field(VarStamp; VarStampValue) { }
                field(VarGuid; VarGuidValue) { }
                field(VarKind; VarKindValue) { }
                field(VarSpan; VarSpanValue) { }
                field(ExprText; 'x' + Rec."No.") { }
                label(LabelText)
                {
                    Caption = 'Info';
                }
                field(FlowText; Rec.FlowText) { }
                field(FlowFlag; Rec.FlowFlag) { }
                field(FlowCount; Rec.FlowCount) { }
                field(DozenKind; Rec.DozenKind) { }
                field(TopKind; Rec.TopKind) { }
                field(BigKind; Rec.BigKind) { }
                field(Int12; Rec.Int12) { }
                field(Int999; Rec.Int999) { }
                field(Int1000; Rec.Int1000) { }
                field(IntMillion; Rec.IntMillion) { }
                field(IntMinus5; Rec.IntMinus5) { }
                field(IntMinus99; Rec.IntMinus99) { }
                field(IntMinus100; Rec.IntMinus100) { }
                field(IntMinus999; Rec.IntMinus999) { }
                field(IntMinus1000; Rec.IntMinus1000) { }
            }
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;

                field(WideVarText; VarTextValue) { }
                field(WideVarCode; VarCodeValue) { }
                field(WideVarInt; VarIntValue) { }
                field(WideVarDec; VarDecValue) { }
                field(WideVarBool; VarBoolValue) { }
                field(WideFlowText; Rec.FlowText) { }
                field(WideInt999; Rec.Int999) { }
                field(WideInt1000; Rec.Int1000) { }
                field(WideIntMinus1000; Rec.IntMinus1000) { }
                label(WideLabel)
                {
                    Caption = 'Info';
                }
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarTextValue := 'Alpha';
        VarCodeValue := 'R1';
        VarIntValue := 5;
        VarDecValue := 1.5;
        VarBoolValue := true;
        VarDayValue := DMY2Date(3, 3, 2026);
        VarBigValue := 77;
        VarOptValue := 1;
        VarAtValue := 103000T;
        VarStampValue := CreateDateTime(DMY2Date(3, 3, 2026), 103000T);
        VarGuidValue := '{0F2E7C52-6E0B-4F51-9C3A-1B2C3D4E5F60}';
        VarKindValue := "LT GFI Cue Kind"::Beta;
        VarSpanValue := 90000;
    end;

    var
        VarTextValue: Text[30];
        VarCodeValue: Code[10];
        VarIntValue: Integer;
        VarDecValue: Decimal;
        VarBoolValue: Boolean;
        VarDayValue: Date;
        VarBigValue: BigInteger;
        VarOptValue: Option Alpha,Beta;
        VarAtValue: Time;
        VarStampValue: DateTime;
        VarGuidValue: Guid;
        VarKindValue: Enum "LT GFI Cue Kind";
        VarSpanValue: Duration;
}

page 97799 "LT GFI Cue Source Lines"
{
    PageType = ListPart;
    SourceTable = "LT GFI Cue Source Row";
    ApplicationArea = All;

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
                field(VarText; VarTextValue) { }
                field(VarCode; VarCodeValue) { }
                field(VarInt; VarIntValue) { }
                field(VarDec; VarDecValue) { }
                field(VarBool; VarBoolValue) { }
                field(VarDay; VarDayValue) { }
                field(VarBig; VarBigValue) { }
                field(VarOpt; VarOptValue) { }
                field(VarAt; VarAtValue) { }
                field(VarStamp; VarStampValue) { }
                field(VarGuid; VarGuidValue) { }
                field(VarKind; VarKindValue) { }
                field(VarSpan; VarSpanValue) { }
                field(ExprText; 'x' + Rec."No.") { }
                label(LabelText)
                {
                    Caption = 'Info';
                }
                field(FlowText; Rec.FlowText) { }
                field(FlowFlag; Rec.FlowFlag) { }
                field(FlowCount; Rec.FlowCount) { }
                field(DozenKind; Rec.DozenKind) { }
                field(TopKind; Rec.TopKind) { }
                field(BigKind; Rec.BigKind) { }
                field(Int12; Rec.Int12) { }
                field(Int999; Rec.Int999) { }
                field(Int1000; Rec.Int1000) { }
                field(IntMillion; Rec.IntMillion) { }
                field(IntMinus5; Rec.IntMinus5) { }
                field(IntMinus99; Rec.IntMinus99) { }
                field(IntMinus100; Rec.IntMinus100) { }
                field(IntMinus999; Rec.IntMinus999) { }
                field(IntMinus1000; Rec.IntMinus1000) { }
            }
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;

                field(WideVarText; VarTextValue) { }
                field(WideVarCode; VarCodeValue) { }
                field(WideVarInt; VarIntValue) { }
                field(WideVarDec; VarDecValue) { }
                field(WideVarBool; VarBoolValue) { }
                field(WideFlowText; Rec.FlowText) { }
                field(WideInt999; Rec.Int999) { }
                field(WideInt1000; Rec.Int1000) { }
                field(WideIntMinus1000; Rec.IntMinus1000) { }
                label(WideLabel)
                {
                    Caption = 'Info';
                }
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarTextValue := 'Alpha';
        VarCodeValue := 'R1';
        VarIntValue := 5;
        VarDecValue := 1.5;
        VarBoolValue := true;
        VarDayValue := DMY2Date(3, 3, 2026);
        VarBigValue := 77;
        VarOptValue := 1;
        VarAtValue := 103000T;
        VarStampValue := CreateDateTime(DMY2Date(3, 3, 2026), 103000T);
        VarGuidValue := '{0F2E7C52-6E0B-4F51-9C3A-1B2C3D4E5F60}';
        VarKindValue := "LT GFI Cue Kind"::Beta;
        VarSpanValue := 90000;
    end;

    var
        VarTextValue: Text[30];
        VarCodeValue: Code[10];
        VarIntValue: Integer;
        VarDecValue: Decimal;
        VarBoolValue: Boolean;
        VarDayValue: Date;
        VarBigValue: BigInteger;
        VarOptValue: Option Alpha,Beta;
        VarAtValue: Time;
        VarStampValue: DateTime;
        VarGuidValue: Guid;
        VarKindValue: Enum "LT GFI Cue Kind";
        VarSpanValue: Duration;
}

page 97782 "LT GFI Cue Source Sheet"
{
    PageType = Worksheet;
    SourceTable = "LT GFI Cue Source Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                field(VarText; VarTextValue) { }
                field(VarCode; VarCodeValue) { }
                field(VarInt; VarIntValue) { }
                field(VarDec; VarDecValue) { }
                field(VarBool; VarBoolValue) { }
                field(VarDay; VarDayValue) { }
                field(VarBig; VarBigValue) { }
                field(VarOpt; VarOptValue) { }
                field(VarAt; VarAtValue) { }
                field(VarStamp; VarStampValue) { }
                field(VarGuid; VarGuidValue) { }
                field(VarKind; VarKindValue) { }
                field(VarSpan; VarSpanValue) { }
                field(ExprText; 'x' + Rec."No.") { }
                label(LabelText)
                {
                    Caption = 'Info';
                }
                field(FlowText; Rec.FlowText) { }
                field(FlowFlag; Rec.FlowFlag) { }
                field(FlowCount; Rec.FlowCount) { }
                field(DozenKind; Rec.DozenKind) { }
                field(TopKind; Rec.TopKind) { }
                field(BigKind; Rec.BigKind) { }
                field(Int12; Rec.Int12) { }
                field(Int999; Rec.Int999) { }
                field(Int1000; Rec.Int1000) { }
                field(IntMillion; Rec.IntMillion) { }
                field(IntMinus5; Rec.IntMinus5) { }
                field(IntMinus99; Rec.IntMinus99) { }
                field(IntMinus100; Rec.IntMinus100) { }
                field(IntMinus999; Rec.IntMinus999) { }
                field(IntMinus1000; Rec.IntMinus1000) { }
            }
            cuegroup(WideCues)
            {
                CuegroupLayout = Wide;

                field(WideVarText; VarTextValue) { }
                field(WideVarCode; VarCodeValue) { }
                field(WideVarInt; VarIntValue) { }
                field(WideVarDec; VarDecValue) { }
                field(WideVarBool; VarBoolValue) { }
                field(WideFlowText; Rec.FlowText) { }
                field(WideInt999; Rec.Int999) { }
                field(WideInt1000; Rec.Int1000) { }
                field(WideIntMinus1000; Rec.IntMinus1000) { }
                label(WideLabel)
                {
                    Caption = 'Info';
                }
            }
        }
    }

    trigger OnOpenPage()
    begin
        VarTextValue := 'Alpha';
        VarCodeValue := 'R1';
        VarIntValue := 5;
        VarDecValue := 1.5;
        VarBoolValue := true;
        VarDayValue := DMY2Date(3, 3, 2026);
        VarBigValue := 77;
        VarOptValue := 1;
        VarAtValue := 103000T;
        VarStampValue := CreateDateTime(DMY2Date(3, 3, 2026), 103000T);
        VarGuidValue := '{0F2E7C52-6E0B-4F51-9C3A-1B2C3D4E5F60}';
        VarKindValue := "LT GFI Cue Kind"::Beta;
        VarSpanValue := 90000;
    end;

    var
        VarTextValue: Text[30];
        VarCodeValue: Code[10];
        VarIntValue: Integer;
        VarDecValue: Decimal;
        VarBoolValue: Boolean;
        VarDayValue: Date;
        VarBigValue: BigInteger;
        VarOptValue: Option Alpha,Beta;
        VarAtValue: Time;
        VarStampValue: DateTime;
        VarGuidValue: Guid;
        VarKindValue: Enum "LT GFI Cue Kind";
        VarSpanValue: Duration;
}

page 97783 "LT GFI Cue Source Host"
{
    PageType = Card;
    SourceTable = "LT GFI Cue Source Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            part(Lines; "LT GFI Cue Source Part") { }
            part(Rows; "LT GFI Cue Source Lines") { }
        }
    }
}

// An Integer in a cuegroup in other places: on a ListPlus (97770), a NavigatePage (97771), a StandardDialog (97772), a ConfirmationDialog
// (97773) and a page without PageType (97774), and in the CardPart and the ListPart of a Document (97775), a List (97776), a ListPlus
// (97777), a Worksheet (97778) and a NavigatePage (97779). Left out: a RoleCenter, whose parts show no row to a TestPage that only opens it.

page 97770 "LT GFI On ListPlus"
{
    PageType = ListPlus;
    SourceTable = "LT GFI Cue Source Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                field(Int999; Rec.Int999) { }
                field(Int1000; Rec.Int1000) { }
                field(IntMinus100; Rec.IntMinus100) { }
            }
        }
    }
}

page 97771 "LT GFI On NavigatePage"
{
    PageType = NavigatePage;
    SourceTable = "LT GFI Cue Source Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                field(Int999; Rec.Int999) { }
                field(Int1000; Rec.Int1000) { }
                field(IntMinus100; Rec.IntMinus100) { }
            }
        }
    }
}

page 97772 "LT GFI On StandardDialog"
{
    PageType = StandardDialog;
    SourceTable = "LT GFI Cue Source Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                field(Int999; Rec.Int999) { }
                field(Int1000; Rec.Int1000) { }
                field(IntMinus100; Rec.IntMinus100) { }
            }
        }
    }
}

page 97773 "LT GFI On ConfirmationDialog"
{
    PageType = ConfirmationDialog;
    SourceTable = "LT GFI Cue Source Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                field(Int999; Rec.Int999) { }
                field(Int1000; Rec.Int1000) { }
                field(IntMinus100; Rec.IntMinus100) { }
            }
        }
    }
}

page 97774 "LT GFI On NoPageType"
{
    SourceTable = "LT GFI Cue Source Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                field(Int999; Rec.Int999) { }
                field(Int1000; Rec.Int1000) { }
                field(IntMinus100; Rec.IntMinus100) { }
            }
        }
    }
}

page 97775 "LT GFI In Document"
{
    PageType = Document;
    SourceTable = "LT GFI Cue Source Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            part(CardLines; "LT GFI Cue Source Part") { }
            part(ListLines; "LT GFI Cue Source Lines") { }
        }
    }
}

page 97776 "LT GFI In List"
{
    PageType = List;
    SourceTable = "LT GFI Cue Source Row";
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
        }
        area(FactBoxes)
        {
            part(CardLines; "LT GFI Cue Source Part") { }
            part(ListLines; "LT GFI Cue Source Lines") { }
        }
    }
}

page 97777 "LT GFI In ListPlus"
{
    PageType = ListPlus;
    SourceTable = "LT GFI Cue Source Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            part(CardLines; "LT GFI Cue Source Part") { }
            part(ListLines; "LT GFI Cue Source Lines") { }
        }
    }
}

page 97778 "LT GFI In Worksheet"
{
    PageType = Worksheet;
    SourceTable = "LT GFI Cue Source Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            part(CardLines; "LT GFI Cue Source Part") { }
            part(ListLines; "LT GFI Cue Source Lines") { }
        }
    }
}

page 97779 "LT GFI In NavigatePage"
{
    PageType = NavigatePage;
    SourceTable = "LT GFI Cue Source Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            part(CardLines; "LT GFI Cue Source Part") { }
            part(ListLines; "LT GFI Cue Source Lines") { }
        }
    }
}

// A Text, an Enum and an Integer field a page extension adds to the cuegroup of the Card.

pageextension 97796 "LT GFI Cue Source Ext" extends "LT GFI Cue Source"
{
    layout
    {
        addlast(Cues)
        {
            field(ExtCode; Rec."No.") { ApplicationArea = All; }
            field(ExtKind; Rec.BigKind) { ApplicationArea = All; }
            field(ExtCount; Rec.FlowCount) { ApplicationArea = All; }
        }
    }
}

codeunit 97809 "LT GFI Other Kinds Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit Assert;
        Seen: Dictionary of [Text, Text];

    local procedure Initialize()
    var
        Row: Record "LT GFI Row";
        Source: Record "LT GFI Cue Source Row";
    begin
        Row.DeleteAll();
        Row."No." := 'R1';
        Row.Name := 'Alpha';
        Row."Unit Price" := 1.5;
        Row.Insert();
        Source.DeleteAll();
        Source."No." := 'R1';
        Source.BigKind := Source.BigKind::Big;
        Source.DozenKind := Source.DozenKind::Dozen;
        Source.TopKind := Source.TopKind::Top;
        Source.Int12 := 12;
        Source.Int999 := 999;
        Source.Int1000 := 1000;
        Source.IntMillion := 1234567;
        Source.IntMinus5 := -5;
        Source.IntMinus99 := -99;
        Source.IntMinus100 := -100;
        Source.IntMinus999 := -999;
        Source.IntMinus1000 := -1000;
        Source.Insert();
        Commit();
        Clear(Seen);
    end;

    local procedure Note(What: Text; Actual: Text)
    begin
        Seen.Set(What, Actual);
    end;

    local procedure Expect(What: Text; Expected: Text)
    begin
        Assert.AreEqual(Expected, Seen.Get(What), What);
    end;

    local procedure Failure(): Text
    begin
        exit('error ' + GetLastErrorCode() + ': ' + GetLastErrorText());
    end;

    [TryFunction]
    local procedure TryList(var Pg: TestPage "LT GFI Kind List"; Id: Integer; var Shown: Text)
    begin
        Shown := Pg.GetField(Id).Value();
    end;

    local procedure ReadList(var Pg: TestPage "LT GFI Kind List"; Id: Integer): Text
    var
        Shown: Text;
    begin
        ClearLastError();
        if TryList(Pg, Id, Shown) then
            exit(Shown);
        exit(Failure());
    end;

    // Every read-only call on the Decimal control, the label and the control bound to a page variable, by the id and by the name.
    [Test]
    procedure List_ReadsThroughGetField()
    var
        Pg: TestPage "LT GFI Kind List";
    begin
        Initialize();
        Pg.OpenEdit();
        Note('byid', Format(Pg.GetField(1397747292).Visible()) + '/' + Format(Pg.GetField(1397747292).Enabled()) + '/' + Format(Pg.GetField(1397747292).Editable()) + '/' +
          Format(Pg.GetField(1397747292).AsDecimal()) + '/' + Format(Pg.GetField(1397747292).HideValue()) + '/' + Format(Pg.GetField(1397747292).ShowMandatory()) + '/' +
          Format(Pg.GetField(1397747292).ValidationErrorCount()) + '/' + Pg.GetField(1397747292).Caption() + '/' + Pg.GetField(1397747292).Value() + '/' +
          Pg.GetField(1451208020).Caption() + '/' + Pg.GetField(1451208020).Value() + '/' + Format(Pg.GetField(1451208020).Editable()) + '/' +
          Pg.GetField(1299802103).Value() + '/' + Format(Pg.GetField(1299802103).Visible()));
        Note('direct', Format(Pg.KPrice.Visible()) + '/' + Format(Pg.KPrice.Enabled()) + '/' + Format(Pg.KPrice.Editable()) + '/' +
          Format(Pg.KPrice.AsDecimal()) + '/' + Format(Pg.KPrice.HideValue()) + '/' + Format(Pg.KPrice.ShowMandatory()) + '/' +
          Format(Pg.KPrice.ValidationErrorCount()) + '/' + Pg.KPrice.Caption() + '/' + Pg.KPrice.Value() + '/' +
          Pg.KVar.Caption() + '/' + Pg.KVar.Value() + '/' + Format(Pg.KVar.Editable()) + '/' +
          Pg.KLabel.Value() + '/' + Format(Pg.KLabel.Visible()));
        Pg.GetField(1397747292).AssertEquals(1.5);
        Pg.Close();
        Expect('byid', 'Yes/Yes/Yes/1.5/No/No/0/Unit Price/1.50/Var Text/G-R1/Yes/Info/Yes');
        Expect('direct', 'Yes/Yes/Yes/1.5/No/No/0/Unit Price/1.50/Var Text/G-R1/Yes/Info/Yes');
    end;

    // SetValue through GetField: the control by its name shows the value, and Close saves it.
    [Test]
    procedure List_SetValueThroughGetField()
    var
        Pg: TestPage "LT GFI Kind List";
        Row: Record "LT GFI Row";
    begin
        Initialize();
        Pg.OpenEdit();
        Pg.GetField(1577712242).SetValue('Zed');
        Note('shown', Pg.KName.Value() + '/' + Pg.GetField(1949032697).Value());
        Pg.Close();
        Row.Get('R1');
        Note('stored', Row.Name);
        Expect('shown', 'Zed/Zed');
        Expect('stored', 'Zed');
    end;

    // Fields in the containers, then the ids of the containers, a hidden field, groups, the repeater.
    [Test]
    procedure List_ContainersThroughGetField()
    var
        Pg: TestPage "LT GFI Kind List";
    begin
        Initialize();
        Pg.OpenView();
        Note('infixed', ReadList(Pg, 712528160));
        Note('ingrid', ReadList(Pg, 1625831114));
        Note('incues', ReadList(Pg, 935666581));
        Note('ininner', ReadList(Pg, 1949032697));
        Note('cues', ReadList(Pg, 331458217));
        Note('fixed', ReadList(Pg, 478238009));
        Note('grid', ReadList(Pg, 1334360017));
        Note('hidden', ReadList(Pg, 1147212005));
        Note('group', ReadList(Pg, 2047627828));
        Note('inner', ReadList(Pg, 343955212));
        Note('repeater', ReadList(Pg, 814239389));
        Pg.Close();
        Expect('infixed', 'Alpha');
        Expect('ingrid', 'Alpha');
        Expect('incues', '0');
        Expect('ininner', 'Alpha');
        Expect('cues', '');
        Expect('fixed', '');
        Expect('grid', '');
        Expect('hidden', 'error TestFieldNotFound: The field with ID = 1147212005 is not found on the page.');
        Expect('group', 'error TestFieldNotFound: The field with ID = 2047627828 is not found on the page.');
        Expect('inner', 'error TestFieldNotFound: The field with ID = 343955212 is not found on the page.');
        Expect('repeater', 'error TestFieldNotFound: The field with ID = 814239389 is not found on the page.');
    end;

    // Ids that find nothing: no control, an area, an action, an extension field by the id of the page, and a control of the host or of a part.
    [Test]
    procedure List_OtherIdsThroughGetField()
    var
        Pg: TestPage "LT GFI Kind List";
    begin
        Initialize();
        Pg.OpenView();
        Note('missing', ReadList(Pg, 690987317));
        Note('content', ReadList(Pg, 999227597));
        Note('action', ReadList(Pg, 1159009967));
        Note('extbase', ReadList(Pg, 875082432));
        Pg.Close();
        Expect('missing', 'error TestFieldNotFound: The field with ID = 690987317 is not found on the page.');
        Expect('content', 'error TestFieldNotFound: The field with ID = 999227597 is not found on the page.');
        Expect('action', 'error TestFieldNotFound: The field with ID = 1159009967 is not found on the page.');
        Expect('extbase', 'error TestFieldNotFound: The field with ID = 875082432 is not found on the page.');
    end;

    // A field a page extension adds without an ApplicationArea, by the extension's id: BC 27 finds it, BC 28 does not.
    [TryFunction]
    local procedure TryDocument(var Pg: TestPage "LT GFI Kind Doc"; Id: Integer; var Shown: Text)
    begin
        Shown := Pg.GetField(Id).Value();
    end;

    local procedure ReadDocument(var Pg: TestPage "LT GFI Kind Doc"; Id: Integer): Text
    var
        Shown: Text;
    begin
        ClearLastError();
        if TryDocument(Pg, Id, Shown) then
            exit(Shown);
        exit(Failure());
    end;

    // Every read-only call on the Decimal control, the label and the control bound to a page variable, by the id and by the name.
    [Test]
    procedure Document_ReadsThroughGetField()
    var
        Pg: TestPage "LT GFI Kind Doc";
    begin
        Initialize();
        Pg.OpenEdit();
        Note('byid', Format(Pg.GetField(458998437).Visible()) + '/' + Format(Pg.GetField(458998437).Enabled()) + '/' + Format(Pg.GetField(458998437).Editable()) + '/' +
          Format(Pg.GetField(458998437).AsDecimal()) + '/' + Format(Pg.GetField(458998437).HideValue()) + '/' + Format(Pg.GetField(458998437).ShowMandatory()) + '/' +
          Format(Pg.GetField(458998437).ValidationErrorCount()) + '/' + Pg.GetField(458998437).Caption() + '/' + Pg.GetField(458998437).Value() + '/' +
          Pg.GetField(1256202291).Caption() + '/' + Pg.GetField(1256202291).Value() + '/' + Format(Pg.GetField(1256202291).Editable()) + '/' +
          Pg.GetField(849739938).Value() + '/' + Format(Pg.GetField(849739938).Visible()));
        Note('direct', Format(Pg.KPrice.Visible()) + '/' + Format(Pg.KPrice.Enabled()) + '/' + Format(Pg.KPrice.Editable()) + '/' +
          Format(Pg.KPrice.AsDecimal()) + '/' + Format(Pg.KPrice.HideValue()) + '/' + Format(Pg.KPrice.ShowMandatory()) + '/' +
          Format(Pg.KPrice.ValidationErrorCount()) + '/' + Pg.KPrice.Caption() + '/' + Pg.KPrice.Value() + '/' +
          Pg.KVar.Caption() + '/' + Pg.KVar.Value() + '/' + Format(Pg.KVar.Editable()) + '/' +
          Pg.KLabel.Value() + '/' + Format(Pg.KLabel.Visible()));
        Pg.GetField(458998437).AssertEquals(1.5);
        Pg.Close();
        Expect('byid', 'Yes/Yes/Yes/1.5/No/No/0/Unit Price/1.50/Var Text/G-R1/Yes/Info/Yes');
        Expect('direct', 'Yes/Yes/Yes/1.5/No/No/0/Unit Price/1.50/Var Text/G-R1/Yes/Info/Yes');
    end;

    // SetValue through GetField: the control by its name shows the value, and Close saves it.
    [Test]
    procedure Document_SetValueThroughGetField()
    var
        Pg: TestPage "LT GFI Kind Doc";
        Row: Record "LT GFI Row";
    begin
        Initialize();
        Pg.OpenEdit();
        Pg.GetField(1598446625).SetValue('Zed');
        Note('shown', Pg.KName.Value() + '/' + Pg.GetField(1550870030).Value());
        Pg.Close();
        Row.Get('R1');
        Note('stored', Row.Name);
        Expect('shown', 'Zed/Zed');
        Expect('stored', 'Zed');
    end;

    // Fields in the containers, then the ids of the containers, a hidden field, groups and the part.
    [Test]
    procedure Document_ContainersThroughGetField()
    var
        Pg: TestPage "LT GFI Kind Doc";
    begin
        Initialize();
        Pg.OpenView();
        Note('infixed', ReadDocument(Pg, 1312168537));
        Note('ingrid', ReadDocument(Pg, 1108843833));
        Note('incues', ReadDocument(Pg, 1310403948));
        Note('ininner', ReadDocument(Pg, 1550870030));
        Note('cues', ReadDocument(Pg, 455588632));
        Note('fixed', ReadDocument(Pg, 2073297950));
        Note('grid', ReadDocument(Pg, 1494458272));
        Note('hidden', ReadDocument(Pg, 1074539638));
        Note('group', ReadDocument(Pg, 100368155));
        Note('inner', ReadDocument(Pg, 1193661485));
        Note('part', ReadDocument(Pg, 821003374));
        Pg.Close();
        Expect('infixed', 'Alpha');
        Expect('ingrid', 'Alpha');
        Expect('incues', '0');
        Expect('ininner', 'Alpha');
        Expect('cues', '');
        Expect('fixed', '');
        Expect('grid', '');
        Expect('hidden', 'error TestFieldNotFound: The field with ID = 1074539638 is not found on the page.');
        Expect('group', 'error TestFieldNotFound: The field with ID = 100368155 is not found on the page.');
        Expect('inner', 'error TestFieldNotFound: The field with ID = 1193661485 is not found on the page.');
        Expect('part', '');
    end;

    // Ids that find nothing: no control, an area, an action, an extension field by the id of the page, and a control of the host or of a part.
    [Test]
    procedure Document_OtherIdsThroughGetField()
    var
        Pg: TestPage "LT GFI Kind Doc";
    begin
        Initialize();
        Pg.OpenView();
        Note('missing', ReadDocument(Pg, 1617886884));
        Note('content', ReadDocument(Pg, 1580946306));
        Note('action', ReadDocument(Pg, 1844464970));
        Note('extbase', ReadDocument(Pg, 1015870137));
        Note('onhost', ReadDocument(Pg, 1518765365));
        Pg.Close();
        Expect('missing', 'error TestFieldNotFound: The field with ID = 1617886884 is not found on the page.');
        Expect('content', 'error TestFieldNotFound: The field with ID = 1580946306 is not found on the page.');
        Expect('action', 'error TestFieldNotFound: The field with ID = 1844464970 is not found on the page.');
        Expect('extbase', 'error TestFieldNotFound: The field with ID = 1015870137 is not found on the page.');
        Expect('onhost', 'error TestFieldNotFound: The field with ID = 1518765365 is not found on the page.');
    end;

    // A field a page extension adds without an ApplicationArea, by the extension's id: BC 27 finds it, BC 28 does not.
    [TryFunction]
    local procedure TryCardPart(var Pg: TestPage "LT GFI Kind Card Part"; Id: Integer; var Shown: Text)
    begin
        Shown := Pg.GetField(Id).Value();
    end;

    local procedure ReadCardPart(var Pg: TestPage "LT GFI Kind Card Part"; Id: Integer): Text
    var
        Shown: Text;
    begin
        ClearLastError();
        if TryCardPart(Pg, Id, Shown) then
            exit(Shown);
        exit(Failure());
    end;

    // Every read-only call on the Decimal control, the label and the control bound to a page variable, by the id and by the name.
    [Test]
    procedure CardPart_ReadsThroughGetField()
    var
        Pg: TestPage "LT GFI Kind Card Part";
    begin
        Initialize();
        Pg.OpenEdit();
        Note('byid', Format(Pg.GetField(1239345621).Visible()) + '/' + Format(Pg.GetField(1239345621).Enabled()) + '/' + Format(Pg.GetField(1239345621).Editable()) + '/' +
          Format(Pg.GetField(1239345621).AsDecimal()) + '/' + Format(Pg.GetField(1239345621).HideValue()) + '/' + Format(Pg.GetField(1239345621).ShowMandatory()) + '/' +
          Format(Pg.GetField(1239345621).ValidationErrorCount()) + '/' + Pg.GetField(1239345621).Caption() + '/' + Pg.GetField(1239345621).Value() + '/' +
          Pg.GetField(95875619).Caption() + '/' + Pg.GetField(95875619).Value() + '/' + Format(Pg.GetField(95875619).Editable()) + '/' +
          Pg.GetField(1996312080).Value() + '/' + Format(Pg.GetField(1996312080).Visible()));
        Note('direct', Format(Pg.KPrice.Visible()) + '/' + Format(Pg.KPrice.Enabled()) + '/' + Format(Pg.KPrice.Editable()) + '/' +
          Format(Pg.KPrice.AsDecimal()) + '/' + Format(Pg.KPrice.HideValue()) + '/' + Format(Pg.KPrice.ShowMandatory()) + '/' +
          Format(Pg.KPrice.ValidationErrorCount()) + '/' + Pg.KPrice.Caption() + '/' + Pg.KPrice.Value() + '/' +
          Pg.KVar.Caption() + '/' + Pg.KVar.Value() + '/' + Format(Pg.KVar.Editable()) + '/' +
          Pg.KLabel.Value() + '/' + Format(Pg.KLabel.Visible()));
        Pg.GetField(1239345621).AssertEquals(1.5);
        Pg.Close();
        Expect('byid', 'Yes/Yes/Yes/1.5/No/No/0/Unit Price/1.50/Var Text/G-R1/Yes/Info/Yes');
        Expect('direct', 'Yes/Yes/Yes/1.5/No/No/0/Unit Price/1.50/Var Text/G-R1/Yes/Info/Yes');
    end;

    // SetValue through GetField: the control by its name shows the value, and Close saves it.
    [Test]
    procedure CardPart_SetValueThroughGetField()
    var
        Pg: TestPage "LT GFI Kind Card Part";
        Row: Record "LT GFI Row";
    begin
        Initialize();
        Pg.OpenEdit();
        Pg.GetField(719694241).SetValue('Zed');
        Note('shown', Pg.KName.Value() + '/' + Pg.GetField(1850232912).Value());
        Pg.Close();
        Row.Get('R1');
        Note('stored', Row.Name);
        Expect('shown', 'Zed/Zed');
        Expect('stored', 'Zed');
    end;

    // Fields in the containers, then the ids of the containers, a hidden field, groups.
    [Test]
    procedure CardPart_ContainersThroughGetField()
    var
        Pg: TestPage "LT GFI Kind Card Part";
    begin
        Initialize();
        Pg.OpenView();
        Note('infixed', ReadCardPart(Pg, 108431831));
        Note('ingrid', ReadCardPart(Pg, 970507353));
        Note('incues', ReadCardPart(Pg, 1000734466));
        Note('ininner', ReadCardPart(Pg, 1850232912));
        Note('cues', ReadCardPart(Pg, 1162708922));
        Note('fixed', ReadCardPart(Pg, 374337392));
        Note('grid', ReadCardPart(Pg, 687042078));
        Note('hidden', ReadCardPart(Pg, 25968796));
        Note('group', ReadCardPart(Pg, 665169797));
        Note('inner', ReadCardPart(Pg, 1590624237));
        Pg.Close();
        Expect('infixed', 'Alpha');
        Expect('ingrid', 'Alpha');
        Expect('incues', '0');
        Expect('ininner', 'Alpha');
        Expect('cues', '');
        Expect('fixed', '');
        Expect('grid', '');
        Expect('hidden', 'error TestFieldNotFound: The field with ID = 25968796 is not found on the page.');
        Expect('group', 'error TestFieldNotFound: The field with ID = 665169797 is not found on the page.');
        Expect('inner', 'error TestFieldNotFound: The field with ID = 1590624237 is not found on the page.');
    end;

    // Ids that find nothing: no control, an area, an action, an extension field by the id of the page, and a control of the host or of a part.
    [Test]
    procedure CardPart_OtherIdsThroughGetField()
    var
        Pg: TestPage "LT GFI Kind Card Part";
    begin
        Initialize();
        Pg.OpenView();
        Note('missing', ReadCardPart(Pg, 1484731774));
        Note('content', ReadCardPart(Pg, 920690156));
        Note('action', ReadCardPart(Pg, 317781080));
        Note('extbase', ReadCardPart(Pg, 559794215));
        Pg.Close();
        Expect('missing', 'error TestFieldNotFound: The field with ID = 1484731774 is not found on the page.');
        Expect('content', 'error TestFieldNotFound: The field with ID = 920690156 is not found on the page.');
        Expect('action', 'error TestFieldNotFound: The field with ID = 317781080 is not found on the page.');
        Expect('extbase', 'error TestFieldNotFound: The field with ID = 559794215 is not found on the page.');
    end;

    // A field a page extension adds without an ApplicationArea, by the extension's id: BC 27 finds it, BC 28 does not.
    [TryFunction]
    local procedure TryListPart(var Pg: TestPage "LT GFI Kind List Part"; Id: Integer; var Shown: Text)
    begin
        Shown := Pg.GetField(Id).Value();
    end;

    local procedure ReadListPart(var Pg: TestPage "LT GFI Kind List Part"; Id: Integer): Text
    var
        Shown: Text;
    begin
        ClearLastError();
        if TryListPart(Pg, Id, Shown) then
            exit(Shown);
        exit(Failure());
    end;

    // Every read-only call on the Decimal control, the label and the control bound to a page variable, by the id and by the name.
    [Test]
    procedure ListPart_ReadsThroughGetField()
    var
        Pg: TestPage "LT GFI Kind List Part";
    begin
        Initialize();
        Pg.OpenEdit();
        Note('byid', Format(Pg.GetField(2096560225).Visible()) + '/' + Format(Pg.GetField(2096560225).Enabled()) + '/' + Format(Pg.GetField(2096560225).Editable()) + '/' +
          Format(Pg.GetField(2096560225).AsDecimal()) + '/' + Format(Pg.GetField(2096560225).HideValue()) + '/' + Format(Pg.GetField(2096560225).ShowMandatory()) + '/' +
          Format(Pg.GetField(2096560225).ValidationErrorCount()) + '/' + Pg.GetField(2096560225).Caption() + '/' + Pg.GetField(2096560225).Value() + '/' +
          Pg.GetField(387735831).Caption() + '/' + Pg.GetField(387735831).Value() + '/' + Format(Pg.GetField(387735831).Editable()) + '/' +
          Pg.GetField(1157212604).Value() + '/' + Format(Pg.GetField(1157212604).Visible()));
        Note('direct', Format(Pg.KPrice.Visible()) + '/' + Format(Pg.KPrice.Enabled()) + '/' + Format(Pg.KPrice.Editable()) + '/' +
          Format(Pg.KPrice.AsDecimal()) + '/' + Format(Pg.KPrice.HideValue()) + '/' + Format(Pg.KPrice.ShowMandatory()) + '/' +
          Format(Pg.KPrice.ValidationErrorCount()) + '/' + Pg.KPrice.Caption() + '/' + Pg.KPrice.Value() + '/' +
          Pg.KVar.Caption() + '/' + Pg.KVar.Value() + '/' + Format(Pg.KVar.Editable()) + '/' +
          Pg.KLabel.Value() + '/' + Format(Pg.KLabel.Visible()));
        Pg.GetField(2096560225).AssertEquals(1.5);
        Pg.Close();
        Expect('byid', 'Yes/Yes/Yes/1.5/No/No/0/Unit Price/1.50/Var Text/G-R1/Yes/Info/Yes');
        Expect('direct', 'Yes/Yes/Yes/1.5/No/No/0/Unit Price/1.50/Var Text/G-R1/Yes/Info/Yes');
    end;

    // SetValue through GetField: the control by its name shows the value, and Close saves it.
    [Test]
    procedure ListPart_SetValueThroughGetField()
    var
        Pg: TestPage "LT GFI Kind List Part";
        Row: Record "LT GFI Row";
    begin
        Initialize();
        Pg.OpenEdit();
        Pg.GetField(1518765365).SetValue('Zed');
        Note('shown', Pg.KName.Value() + '/' + Pg.GetField(410799780).Value());
        Pg.Close();
        Row.Get('R1');
        Note('stored', Row.Name);
        Expect('shown', 'Zed/Zed');
        Expect('stored', 'Zed');
    end;

    // Fields in the containers, then the ids of the containers, a hidden field, groups, the repeater.
    [Test]
    procedure ListPart_ContainersThroughGetField()
    var
        Pg: TestPage "LT GFI Kind List Part";
    begin
        Initialize();
        Pg.OpenView();
        Note('infixed', ReadListPart(Pg, 1534658077));
        Note('ingrid', ReadListPart(Pg, 2042983987));
        Note('incues', ReadListPart(Pg, 121750890));
        Note('ininner', ReadListPart(Pg, 410799780));
        Note('cues', ReadListPart(Pg, 797771218));
        Note('fixed', ReadListPart(Pg, 1186020988));
        Note('grid', ReadListPart(Pg, 861725878));
        Note('hidden', ReadListPart(Pg, 940135216));
        Note('group', ReadListPart(Pg, 180225809));
        Note('inner', ReadListPart(Pg, 148735559));
        Note('repeater', ReadListPart(Pg, 2135269392));
        Pg.Close();
        Expect('infixed', 'Alpha');
        Expect('ingrid', 'Alpha');
        Expect('incues', '0');
        Expect('ininner', 'Alpha');
        Expect('cues', '');
        Expect('fixed', '');
        Expect('grid', '');
        Expect('hidden', 'error TestFieldNotFound: The field with ID = 940135216 is not found on the page.');
        Expect('group', 'error TestFieldNotFound: The field with ID = 180225809 is not found on the page.');
        Expect('inner', 'error TestFieldNotFound: The field with ID = 148735559 is not found on the page.');
        Expect('repeater', 'error TestFieldNotFound: The field with ID = 2135269392 is not found on the page.');
    end;

    // Ids that find nothing: no control, an area, an action, an extension field by the id of the page, and a control of the host or of a part.
    [Test]
    procedure ListPart_OtherIdsThroughGetField()
    var
        Pg: TestPage "LT GFI Kind List Part";
    begin
        Initialize();
        Pg.OpenView();
        Note('missing', ReadListPart(Pg, 457585034));
        Note('content', ReadListPart(Pg, 1536843336));
        Note('action', ReadListPart(Pg, 1945463876));
        Note('extbase', ReadListPart(Pg, 1272606253));
        Pg.Close();
        Expect('missing', 'error TestFieldNotFound: The field with ID = 457585034 is not found on the page.');
        Expect('content', 'error TestFieldNotFound: The field with ID = 1536843336 is not found on the page.');
        Expect('action', 'error TestFieldNotFound: The field with ID = 1945463876 is not found on the page.');
        Expect('extbase', 'error TestFieldNotFound: The field with ID = 1272606253 is not found on the page.');
    end;

    // A field a page extension adds without an ApplicationArea, by the extension's id: BC 27 finds it, BC 28 does not.
    [TryFunction]
    local procedure TryListPartOfCard(var Pg: TestPage "LT GFI Kind Host"; Id: Integer; var Shown: Text)
    begin
        Shown := Pg.Lines.GetField(Id).Value();
    end;

    local procedure ReadListPartOfCard(var Pg: TestPage "LT GFI Kind Host"; Id: Integer): Text
    var
        Shown: Text;
    begin
        ClearLastError();
        if TryListPartOfCard(Pg, Id, Shown) then
            exit(Shown);
        exit(Failure());
    end;

    // Every read-only call on the Decimal control, the label and the control bound to a page variable, by the id and by the name.
    [Test]
    procedure ListPartOfCard_ReadsThroughGetField()
    var
        Pg: TestPage "LT GFI Kind Host";
    begin
        Initialize();
        Pg.OpenEdit();
        Note('byid', Format(Pg.Lines.GetField(2096560225).Visible()) + '/' + Format(Pg.Lines.GetField(2096560225).Enabled()) + '/' + Format(Pg.Lines.GetField(2096560225).Editable()) + '/' +
          Format(Pg.Lines.GetField(2096560225).AsDecimal()) + '/' + Format(Pg.Lines.GetField(2096560225).HideValue()) + '/' + Format(Pg.Lines.GetField(2096560225).ShowMandatory()) + '/' +
          Format(Pg.Lines.GetField(2096560225).ValidationErrorCount()) + '/' + Pg.Lines.GetField(2096560225).Caption() + '/' + Pg.Lines.GetField(2096560225).Value() + '/' +
          Pg.Lines.GetField(387735831).Caption() + '/' + Pg.Lines.GetField(387735831).Value() + '/' + Format(Pg.Lines.GetField(387735831).Editable()) + '/' +
          Pg.Lines.GetField(1157212604).Value() + '/' + Format(Pg.Lines.GetField(1157212604).Visible()));
        Note('direct', Format(Pg.Lines.KPrice.Visible()) + '/' + Format(Pg.Lines.KPrice.Enabled()) + '/' + Format(Pg.Lines.KPrice.Editable()) + '/' +
          Format(Pg.Lines.KPrice.AsDecimal()) + '/' + Format(Pg.Lines.KPrice.HideValue()) + '/' + Format(Pg.Lines.KPrice.ShowMandatory()) + '/' +
          Format(Pg.Lines.KPrice.ValidationErrorCount()) + '/' + Pg.Lines.KPrice.Caption() + '/' + Pg.Lines.KPrice.Value() + '/' +
          Pg.Lines.KVar.Caption() + '/' + Pg.Lines.KVar.Value() + '/' + Format(Pg.Lines.KVar.Editable()) + '/' +
          Pg.Lines.KLabel.Value() + '/' + Format(Pg.Lines.KLabel.Visible()));
        Pg.Lines.GetField(2096560225).AssertEquals(1.5);
        Pg.Close();
        Expect('byid', 'Yes/Yes/Yes/1.5/No/No/0/Unit Price/1.50/Var Text/G-R1/Yes/Info/Yes');
        Expect('direct', 'Yes/Yes/Yes/1.5/No/No/0/Unit Price/1.50/Var Text/G-R1/Yes/Info/Yes');
    end;

    // SetValue through GetField: the control by its name shows the value, and Close saves it.
    [Test]
    procedure ListPartOfCard_SetValueThroughGetField()
    var
        Pg: TestPage "LT GFI Kind Host";
        Row: Record "LT GFI Row";
    begin
        Initialize();
        Pg.OpenEdit();
        Pg.Lines.GetField(1518765365).SetValue('Zed');
        Note('shown', Pg.Lines.KName.Value() + '/' + Pg.Lines.GetField(410799780).Value());
        Pg.Close();
        Row.Get('R1');
        Note('stored', Row.Name);
        Expect('shown', 'Zed/Zed');
        Expect('stored', 'Zed');
    end;

    // Fields in the containers, then the ids of the containers, a hidden field, groups, the repeater.
    [Test]
    procedure ListPartOfCard_ContainersThroughGetField()
    var
        Pg: TestPage "LT GFI Kind Host";
    begin
        Initialize();
        Pg.OpenView();
        Note('infixed', ReadListPartOfCard(Pg, 1534658077));
        Note('ingrid', ReadListPartOfCard(Pg, 2042983987));
        Note('ininner', ReadListPartOfCard(Pg, 410799780));
        Note('cues', ReadListPartOfCard(Pg, 797771218));
        Note('fixed', ReadListPartOfCard(Pg, 1186020988));
        Note('grid', ReadListPartOfCard(Pg, 861725878));
        Note('hidden', ReadListPartOfCard(Pg, 940135216));
        Note('group', ReadListPartOfCard(Pg, 180225809));
        Note('inner', ReadListPartOfCard(Pg, 148735559));
        Note('repeater', ReadListPartOfCard(Pg, 2135269392));
        Pg.Close();
        Expect('infixed', 'Alpha');
        Expect('ingrid', 'Alpha');
        Expect('ininner', 'Alpha');
        Expect('cues', '');
        Expect('fixed', '');
        Expect('grid', '');
        Expect('hidden', 'error TestFieldNotFound: The field with ID = 940135216 is not found on the page.');
        Expect('group', 'error TestFieldNotFound: The field with ID = 180225809 is not found on the page.');
        Expect('inner', 'error TestFieldNotFound: The field with ID = 148735559 is not found on the page.');
        Expect('repeater', 'error TestFieldNotFound: The field with ID = 2135269392 is not found on the page.');
    end;

    [Test]
    procedure ListPartOfCard_CueFieldThroughGetField()
    var
        Pg: TestPage "LT GFI Kind Host";
    begin
        Initialize();
        Pg.OpenView();
        Note('incues', ReadListPartOfCard(Pg, 121750890));
        Pg.Close();
        Expect('incues', '0');
    end;

    // Ids that find nothing: no control, an area, an action, an extension field by the id of the page, and a control of the host or of a part.
    [Test]
    procedure ListPartOfCard_OtherIdsThroughGetField()
    var
        Pg: TestPage "LT GFI Kind Host";
    begin
        Initialize();
        Pg.OpenView();
        Note('missing', ReadListPartOfCard(Pg, 457585034));
        Note('content', ReadListPartOfCard(Pg, 1536843336));
        Note('action', ReadListPartOfCard(Pg, 1945463876));
        Note('extbase', ReadListPartOfCard(Pg, 1272606253));
        Note('onpart', ReadListPartOfCard(Pg, 1847369477));
        Pg.Close();
        Expect('missing', 'error TestFieldNotFound: The field with ID = 457585034 is not found on the page.');
        Expect('content', 'error TestFieldNotFound: The field with ID = 1536843336 is not found on the page.');
        Expect('action', 'error TestFieldNotFound: The field with ID = 1945463876 is not found on the page.');
        Expect('extbase', 'error TestFieldNotFound: The field with ID = 1272606253 is not found on the page.');
        Expect('onpart', 'error TestFieldNotFound: The field with ID = 1847369477 is not found on the page.');
    end;

    // A field a page extension adds without an ApplicationArea, by the extension's id: BC 27 finds it, BC 28 does not.
    [TryFunction]
    local procedure TryListPartOfDocument(var Pg: TestPage "LT GFI Kind Doc"; Id: Integer; var Shown: Text)
    begin
        Shown := Pg.Lines.GetField(Id).Value();
    end;

    local procedure ReadListPartOfDocument(var Pg: TestPage "LT GFI Kind Doc"; Id: Integer): Text
    var
        Shown: Text;
    begin
        ClearLastError();
        if TryListPartOfDocument(Pg, Id, Shown) then
            exit(Shown);
        exit(Failure());
    end;

    // Every read-only call on the Decimal control, the label and the control bound to a page variable, by the id and by the name.
    [Test]
    procedure ListPartOfDocument_ReadsThroughGetField()
    var
        Pg: TestPage "LT GFI Kind Doc";
    begin
        Initialize();
        Pg.OpenEdit();
        Note('byid', Format(Pg.Lines.GetField(2096560225).Visible()) + '/' + Format(Pg.Lines.GetField(2096560225).Enabled()) + '/' + Format(Pg.Lines.GetField(2096560225).Editable()) + '/' +
          Format(Pg.Lines.GetField(2096560225).AsDecimal()) + '/' + Format(Pg.Lines.GetField(2096560225).HideValue()) + '/' + Format(Pg.Lines.GetField(2096560225).ShowMandatory()) + '/' +
          Format(Pg.Lines.GetField(2096560225).ValidationErrorCount()) + '/' + Pg.Lines.GetField(2096560225).Caption() + '/' + Pg.Lines.GetField(2096560225).Value() + '/' +
          Pg.Lines.GetField(387735831).Caption() + '/' + Pg.Lines.GetField(387735831).Value() + '/' + Format(Pg.Lines.GetField(387735831).Editable()) + '/' +
          Pg.Lines.GetField(1157212604).Value() + '/' + Format(Pg.Lines.GetField(1157212604).Visible()));
        Note('direct', Format(Pg.Lines.KPrice.Visible()) + '/' + Format(Pg.Lines.KPrice.Enabled()) + '/' + Format(Pg.Lines.KPrice.Editable()) + '/' +
          Format(Pg.Lines.KPrice.AsDecimal()) + '/' + Format(Pg.Lines.KPrice.HideValue()) + '/' + Format(Pg.Lines.KPrice.ShowMandatory()) + '/' +
          Format(Pg.Lines.KPrice.ValidationErrorCount()) + '/' + Pg.Lines.KPrice.Caption() + '/' + Pg.Lines.KPrice.Value() + '/' +
          Pg.Lines.KVar.Caption() + '/' + Pg.Lines.KVar.Value() + '/' + Format(Pg.Lines.KVar.Editable()) + '/' +
          Pg.Lines.KLabel.Value() + '/' + Format(Pg.Lines.KLabel.Visible()));
        Pg.Lines.GetField(2096560225).AssertEquals(1.5);
        Pg.Close();
        Expect('byid', 'Yes/Yes/Yes/1.5/No/No/0/Unit Price/1.50/Var Text/G-R1/Yes/Info/Yes');
        Expect('direct', 'Yes/Yes/Yes/1.5/No/No/0/Unit Price/1.50/Var Text/G-R1/Yes/Info/Yes');
    end;

    // SetValue through GetField: the control by its name shows the value, and Close saves it.
    [Test]
    procedure ListPartOfDocument_SetValueThroughGetField()
    var
        Pg: TestPage "LT GFI Kind Doc";
        Row: Record "LT GFI Row";
    begin
        Initialize();
        Pg.OpenEdit();
        Pg.Lines.GetField(1518765365).SetValue('Zed');
        Note('shown', Pg.Lines.KName.Value() + '/' + Pg.Lines.GetField(410799780).Value());
        Pg.Close();
        Row.Get('R1');
        Note('stored', Row.Name);
        Expect('shown', 'Zed/Zed');
        Expect('stored', 'Zed');
    end;

    // Fields in the containers, then the ids of the containers, a hidden field, groups, the repeater.
    [Test]
    procedure ListPartOfDocument_ContainersThroughGetField()
    var
        Pg: TestPage "LT GFI Kind Doc";
    begin
        Initialize();
        Pg.OpenView();
        Note('infixed', ReadListPartOfDocument(Pg, 1534658077));
        Note('ingrid', ReadListPartOfDocument(Pg, 2042983987));
        Note('ininner', ReadListPartOfDocument(Pg, 410799780));
        Note('cues', ReadListPartOfDocument(Pg, 797771218));
        Note('fixed', ReadListPartOfDocument(Pg, 1186020988));
        Note('grid', ReadListPartOfDocument(Pg, 861725878));
        Note('hidden', ReadListPartOfDocument(Pg, 940135216));
        Note('group', ReadListPartOfDocument(Pg, 180225809));
        Note('inner', ReadListPartOfDocument(Pg, 148735559));
        Note('repeater', ReadListPartOfDocument(Pg, 2135269392));
        Pg.Close();
        Expect('infixed', 'Alpha');
        Expect('ingrid', 'Alpha');
        Expect('ininner', 'Alpha');
        Expect('cues', '');
        Expect('fixed', '');
        Expect('grid', '');
        Expect('hidden', 'error TestFieldNotFound: The field with ID = 940135216 is not found on the page.');
        Expect('group', 'error TestFieldNotFound: The field with ID = 180225809 is not found on the page.');
        Expect('inner', 'error TestFieldNotFound: The field with ID = 148735559 is not found on the page.');
        Expect('repeater', 'error TestFieldNotFound: The field with ID = 2135269392 is not found on the page.');
    end;

    [Test]
    procedure ListPartOfDocument_CueFieldThroughGetField()
    var
        Pg: TestPage "LT GFI Kind Doc";
    begin
        Initialize();
        Pg.OpenView();
        Note('incues', ReadListPartOfDocument(Pg, 121750890));
        Pg.Close();
        Expect('incues', '0');
    end;

    // Ids that find nothing: no control, an area, an action, an extension field by the id of the page, and a control of the host or of a part.
    [Test]
    procedure ListPartOfDocument_OtherIdsThroughGetField()
    var
        Pg: TestPage "LT GFI Kind Doc";
    begin
        Initialize();
        Pg.OpenView();
        Note('missing', ReadListPartOfDocument(Pg, 457585034));
        Note('content', ReadListPartOfDocument(Pg, 1536843336));
        Note('action', ReadListPartOfDocument(Pg, 1945463876));
        Note('extbase', ReadListPartOfDocument(Pg, 1272606253));
        Note('onpart', ReadListPartOfDocument(Pg, 1598446625));
        Pg.Close();
        Expect('missing', 'error TestFieldNotFound: The field with ID = 457585034 is not found on the page.');
        Expect('content', 'error TestFieldNotFound: The field with ID = 1536843336 is not found on the page.');
        Expect('action', 'error TestFieldNotFound: The field with ID = 1945463876 is not found on the page.');
        Expect('extbase', 'error TestFieldNotFound: The field with ID = 1272606253 is not found on the page.');
        Expect('onpart', 'error TestFieldNotFound: The field with ID = 1598446625 is not found on the page.');
    end;

    // A field a page extension adds without an ApplicationArea, by the extension's id: BC 27 finds it, BC 28 does not.
    // The setter form of Value on what GetField finds: a field of a Card, a field of a Worksheet, and the part of a Card.
    [TryFunction]
    local procedure TryAssignCard(var Pg: TestPage "LT GFI Card")
    begin
        Pg.GetField(201861513).Value := 'Zed';
    end;

    [Test]
    procedure Card_ValueAssignedThroughGetField()
    var
        Pg: TestPage "LT GFI Card";
        Row: Record "LT GFI Row";
    begin
        Initialize();
        Pg.OpenEdit();
        ClearLastError();
        if TryAssignCard(Pg) then
            Note('assigned', 'ok')
        else
            Note('assigned', Failure());
        Note('shown', Pg.Name.Value());
        Pg.Close();
        Row.Get('R1');
        Note('stored', Row.Name);
        Expect('assigned', 'ok');
        Expect('shown', 'Zed');
        Expect('stored', 'Zed');
    end;

    [TryFunction]
    local procedure TryAssignWorksheet(var Pg: TestPage "LT GFI Worksheet")
    begin
        Pg.GetField(2044414625).Value := 'Zed';
    end;

    [Test]
    procedure Worksheet_ValueAssignedThroughGetField()
    var
        Pg: TestPage "LT GFI Worksheet";
        Row: Record "LT GFI Row";
    begin
        Initialize();
        Pg.OpenEdit();
        ClearLastError();
        if TryAssignWorksheet(Pg) then
            Note('assigned', 'ok')
        else
            Note('assigned', Failure());
        Note('shown', Pg.Name.Value());
        Pg.Close();
        Row.Get('R1');
        Note('stored', Row.Name);
        Expect('assigned', 'ok');
        Expect('shown', 'Zed');
        Expect('stored', 'Zed');
    end;

    [TryFunction]
    local procedure TryAssignPartOfCard(var Pg: TestPage "LT GFI Card")
    begin
        Pg.GetField(2105193259).Value := 'Zed';
    end;

    [Test]
    procedure PartOfCard_ValueAssignedThroughGetField()
    var
        Pg: TestPage "LT GFI Card";
        Row: Record "LT GFI Row";
    begin
        Initialize();
        Pg.OpenEdit();
        ClearLastError();
        if TryAssignPartOfCard(Pg) then
            Note('assigned', 'ok')
        else
            Note('assigned', Failure());
        Note('shown', Pg.Name.Value());
        Pg.Close();
        Row.Get('R1');
        Note('stored', Row.Name);
        Expect('assigned', 'ok');
        Expect('shown', 'Alpha');
        Expect('stored', 'Alpha');
    end;

    [TryFunction]
    local procedure TrySourceCard(var Pg: TestPage "LT GFI Cue Source"; Id: Integer; var Shown: Text)
    begin
        Shown := Pg.GetField(Id).Value();
    end;

    local procedure ReadSourceCard(var Pg: TestPage "LT GFI Cue Source"; Id: Integer): Text
    var
        Shown: Text;
    begin
        ClearLastError();
        if TrySourceCard(Pg, Id, Shown) then
            exit(Shown);
        exit(Failure());
    end;

    // Each control by its name, then through GetField; the control bound to an expression in tests of its own.
    [Test]
    procedure CueSourcesCard_ValueByNameAndById()
    var
        Pg: TestPage "LT GFI Cue Source";
    begin
        Initialize();
        Pg.OpenView();
        Note('VarText', Pg.VarText.Value() + '|' + ReadSourceCard(Pg, 428954893));
        Note('VarCode', Pg.VarCode.Value() + '|' + ReadSourceCard(Pg, 2119789035));
        Note('VarInt', Pg.VarInt.Value() + '|' + ReadSourceCard(Pg, 269582525));
        Note('VarDec', Pg.VarDec.Value() + '|' + ReadSourceCard(Pg, 581147684));
        Note('VarBool', Pg.VarBool.Value() + '|' + ReadSourceCard(Pg, 72116656));
        Note('VarDay', Pg.VarDay.Value() + '|' + ReadSourceCard(Pg, 694610990));
        Note('VarBig', Pg.VarBig.Value() + '|' + ReadSourceCard(Pg, 2126379218));
        Note('VarOpt', Pg.VarOpt.Value() + '|' + ReadSourceCard(Pg, 380034187));
        Note('VarAt', Pg.VarAt.Value() + '|' + ReadSourceCard(Pg, 1517405523));
        Note('VarStamp', Pg.VarStamp.Value() + '|' + ReadSourceCard(Pg, 1260609613));
        Note('VarGuid', Pg.VarGuid.Value() + '|' + ReadSourceCard(Pg, 2102589615));
        Note('VarKind', Pg.VarKind.Value() + '|' + ReadSourceCard(Pg, 624875802));
        Note('VarSpan', Pg.VarSpan.Value() + '|' + ReadSourceCard(Pg, 197846522));
        Note('LabelText', Pg.LabelText.Value() + '|' + ReadSourceCard(Pg, 750891616));
        Note('FlowText', Pg.FlowText.Value() + '|' + ReadSourceCard(Pg, 1259123828));
        Note('FlowFlag', Pg.FlowFlag.Value() + '|' + ReadSourceCard(Pg, 923636453));
        Note('FlowCount', Pg.FlowCount.Value() + '|' + ReadSourceCard(Pg, 1675286998));
        Note('DozenKind', Pg.DozenKind.Value() + '|' + ReadSourceCard(Pg, 477625673));
        Note('TopKind', Pg.TopKind.Value() + '|' + ReadSourceCard(Pg, 1326965512));
        Note('BigKind', Pg.BigKind.Value() + '|' + ReadSourceCard(Pg, 1628441161));
        Note('Int12', Pg.Int12.Value() + '|' + ReadSourceCard(Pg, 1721809755));
        Note('Int999', Pg.Int999.Value() + '|' + ReadSourceCard(Pg, 1870856975));
        Note('Int1000', Pg.Int1000.Value() + '|' + ReadSourceCard(Pg, 1310453063));
        Note('IntMillion', Pg.IntMillion.Value() + '|' + ReadSourceCard(Pg, 849893396));
        Note('IntMinus5', Pg.IntMinus5.Value() + '|' + ReadSourceCard(Pg, 1290784999));
        Note('IntMinus99', Pg.IntMinus99.Value() + '|' + ReadSourceCard(Pg, 685931676));
        Note('IntMinus100', Pg.IntMinus100.Value() + '|' + ReadSourceCard(Pg, 287963885));
        Note('IntMinus999', Pg.IntMinus999.Value() + '|' + ReadSourceCard(Pg, 731234733));
        Note('IntMinus1000', Pg.IntMinus1000.Value() + '|' + ReadSourceCard(Pg, 813746523));
        Note('WideVarText', Pg.WideVarText.Value() + '|' + ReadSourceCard(Pg, 1231740692));
        Note('WideVarCode', Pg.WideVarCode.Value() + '|' + ReadSourceCard(Pg, 333896780));
        Note('WideVarInt', Pg.WideVarInt.Value() + '|' + ReadSourceCard(Pg, 637047438));
        Note('WideVarDec', Pg.WideVarDec.Value() + '|' + ReadSourceCard(Pg, 939809533));
        Note('WideVarBool', Pg.WideVarBool.Value() + '|' + ReadSourceCard(Pg, 1150444631));
        Note('WideFlowText', Pg.WideFlowText.Value() + '|' + ReadSourceCard(Pg, 324471221));
        Note('WideInt999', Pg.WideInt999.Value() + '|' + ReadSourceCard(Pg, 275131710));
        Note('WideInt1000', Pg.WideInt1000.Value() + '|' + ReadSourceCard(Pg, 2060213746));
        Note('WideIntMinus1000', Pg.WideIntMinus1000.Value() + '|' + ReadSourceCard(Pg, 229155482));
        Note('WideLabel', Pg.WideLabel.Value() + '|' + ReadSourceCard(Pg, 194362482));
        Note('ExtCode', Pg.ExtCode.Value());
        Note('ExtKind', Pg.ExtKind.Value());
        Note('ExtCount', Pg.ExtCount.Value());
        Pg.Close();
        Expect('VarText', '0|0');
        Expect('VarCode', '0|0');
        Expect('VarInt', '5|5');
        Expect('VarDec', '1.50|1.50');
        Expect('VarBool', '0|0');
        Expect('VarDay', '0|0');
        Expect('VarBig', '0|0');
        Expect('VarOpt', '1|1');
        Expect('VarAt', '0|0');
        Expect('VarStamp', '0|0');
        Expect('VarGuid', '0|0');
        Expect('VarKind', '1|1');
        Expect('VarSpan', '0|0');
        Expect('LabelText', 'Info|Info');
        Expect('FlowText', '0|0');
        Expect('FlowFlag', '0|0');
        Expect('FlowCount', '1|1');
        Expect('DozenKind', '12|12');
        Expect('TopKind', '999|999');
        Expect('BigKind', '999+|999+');
        Expect('Int12', '12|12');
        Expect('Int999', '999|999');
        Expect('Int1000', '999+|999+');
        Expect('IntMillion', '999+|999+');
        Expect('IntMinus5', '-5|-5');
        Expect('IntMinus99', '-99|-99');
        Expect('IntMinus100', '999+|999+');
        Expect('IntMinus999', '999+|999+');
        Expect('IntMinus1000', '999+|999+');
        Expect('WideVarText', '0|0');
        Expect('WideVarCode', '0|0');
        Expect('WideVarInt', '5|5');
        Expect('WideVarDec', '1.50|1.50');
        Expect('WideVarBool', '0|0');
        Expect('WideFlowText', '0|0');
        Expect('WideInt999', '999|999');
        Expect('WideInt1000', '999+|999+');
        Expect('WideIntMinus1000', '999+|999+');
        Expect('WideLabel', 'Info|Info');
        Expect('ExtCode', '0');
        Expect('ExtKind', '999+');
        Expect('ExtCount', '1');
    end;

    [Test]
    procedure CueSourcesCard_ExpressionByName()
    var
        Pg: TestPage "LT GFI Cue Source";
    begin
        Initialize();
        Pg.OpenView();
        Note('ExprText', Pg.ExprText.Value());
        Pg.Close();
        Expect('ExprText', '0');
    end;

    [Test]
    procedure CueSourcesCard_ExpressionById()
    var
        Pg: TestPage "LT GFI Cue Source";
    begin
        Initialize();
        Pg.OpenView();
        Note('ExprText', ReadSourceCard(Pg, 1660071535));
        Pg.Close();
        Expect('ExprText', '0');
    end;

    [TryFunction]
    local procedure TrySourceCPart(var Pg: TestPage "LT GFI Cue Source Part"; Id: Integer; var Shown: Text)
    begin
        Shown := Pg.GetField(Id).Value();
    end;

    local procedure ReadSourceCPart(var Pg: TestPage "LT GFI Cue Source Part"; Id: Integer): Text
    var
        Shown: Text;
    begin
        ClearLastError();
        if TrySourceCPart(Pg, Id, Shown) then
            exit(Shown);
        exit(Failure());
    end;

    // Each control by its name, then through GetField; the control bound to an expression in tests of its own.
    [Test]
    procedure CueSourcesCardPart_ValueByNameAndById()
    var
        Pg: TestPage "LT GFI Cue Source Part";
    begin
        Initialize();
        Pg.OpenView();
        Note('VarText', Pg.VarText.Value() + '|' + ReadSourceCPart(Pg, 1527468952));
        Note('VarCode', Pg.VarCode.Value() + '|' + ReadSourceCPart(Pg, 254905472));
        Note('VarInt', Pg.VarInt.Value() + '|' + ReadSourceCPart(Pg, 860524190));
        Note('VarDec', Pg.VarDec.Value() + '|' + ReadSourceCPart(Pg, 369476817));
        Note('VarBool', Pg.VarBool.Value() + '|' + ReadSourceCPart(Pg, 1962634677));
        Note('VarDay', Pg.VarDay.Value() + '|' + ReadSourceCPart(Pg, 1378938607));
        Note('VarBig', Pg.VarBig.Value() + '|' + ReadSourceCPart(Pg, 459590655));
        Note('VarOpt', Pg.VarOpt.Value() + '|' + ReadSourceCPart(Pg, 144579146));
        Note('VarAt', Pg.VarAt.Value() + '|' + ReadSourceCPart(Pg, 929211672));
        Note('VarStamp', Pg.VarStamp.Value() + '|' + ReadSourceCPart(Pg, 1830917502));
        Note('VarGuid', Pg.VarGuid.Value() + '|' + ReadSourceCPart(Pg, 732461898));
        Note('VarKind', Pg.VarKind.Value() + '|' + ReadSourceCPart(Pg, 377434157));
        Note('VarSpan', Pg.VarSpan.Value() + '|' + ReadSourceCPart(Pg, 859333711));
        Note('LabelText', Pg.LabelText.Value() + '|' + ReadSourceCPart(Pg, 79556885));
        Note('FlowText', Pg.FlowText.Value() + '|' + ReadSourceCPart(Pg, 24117863));
        Note('FlowFlag', Pg.FlowFlag.Value() + '|' + ReadSourceCPart(Pg, 1678809786));
        Note('FlowCount', Pg.FlowCount.Value() + '|' + ReadSourceCPart(Pg, 44268943));
        Note('DozenKind', Pg.DozenKind.Value() + '|' + ReadSourceCPart(Pg, 1705763730));
        Note('TopKind', Pg.TopKind.Value() + '|' + ReadSourceCPart(Pg, 1457469907));
        Note('BigKind', Pg.BigKind.Value() + '|' + ReadSourceCPart(Pg, 495854204));
        Note('Int12', Pg.Int12.Value() + '|' + ReadSourceCPart(Pg, 218397760));
        Note('Int999', Pg.Int999.Value() + '|' + ReadSourceCPart(Pg, 841828014));
        Note('Int1000', Pg.Int1000.Value() + '|' + ReadSourceCPart(Pg, 769191314));
        Note('IntMillion', Pg.IntMillion.Value() + '|' + ReadSourceCPart(Pg, 842297257));
        Note('IntMinus5', Pg.IntMinus5.Value() + '|' + ReadSourceCPart(Pg, 1206528878));
        Note('IntMinus99', Pg.IntMinus99.Value() + '|' + ReadSourceCPart(Pg, 722441185));
        Note('IntMinus100', Pg.IntMinus100.Value() + '|' + ReadSourceCPart(Pg, 1972362058));
        Note('IntMinus999', Pg.IntMinus999.Value() + '|' + ReadSourceCPart(Pg, 1718777750));
        Note('IntMinus1000', Pg.IntMinus1000.Value() + '|' + ReadSourceCPart(Pg, 1718802166));
        Note('WideVarText', Pg.WideVarText.Value() + '|' + ReadSourceCPart(Pg, 1853054289));
        Note('WideVarCode', Pg.WideVarCode.Value() + '|' + ReadSourceCPart(Pg, 896896953));
        Note('WideVarInt', Pg.WideVarInt.Value() + '|' + ReadSourceCPart(Pg, 1404772865));
        Note('WideVarDec', Pg.WideVarDec.Value() + '|' + ReadSourceCPart(Pg, 506701120));
        Note('WideVarBool', Pg.WideVarBool.Value() + '|' + ReadSourceCPart(Pg, 836693268));
        Note('WideFlowText', Pg.WideFlowText.Value() + '|' + ReadSourceCPart(Pg, 1730067128));
        Note('WideInt999', Pg.WideInt999.Value() + '|' + ReadSourceCPart(Pg, 1218472653));
        Note('WideInt1000', Pg.WideInt1000.Value() + '|' + ReadSourceCPart(Pg, 1957532795));
        Note('WideIntMinus1000', Pg.WideIntMinus1000.Value() + '|' + ReadSourceCPart(Pg, 287020281));
        Note('WideLabel', Pg.WideLabel.Value() + '|' + ReadSourceCPart(Pg, 1370312409));
        Pg.Close();
        Expect('VarText', '0|0');
        Expect('VarCode', '0|0');
        Expect('VarInt', '5|5');
        Expect('VarDec', '1.50|1.50');
        Expect('VarBool', '0|0');
        Expect('VarDay', '0|0');
        Expect('VarBig', '0|0');
        Expect('VarOpt', '1|1');
        Expect('VarAt', '0|0');
        Expect('VarStamp', '0|0');
        Expect('VarGuid', '0|0');
        Expect('VarKind', '1|1');
        Expect('VarSpan', '0|0');
        Expect('LabelText', 'Info|Info');
        Expect('FlowText', '0|0');
        Expect('FlowFlag', '0|0');
        Expect('FlowCount', '1|1');
        Expect('DozenKind', '12|12');
        Expect('TopKind', '999|999');
        Expect('BigKind', '999+|999+');
        Expect('Int12', '12|12');
        Expect('Int999', '999|999');
        Expect('Int1000', '999+|999+');
        Expect('IntMillion', '999+|999+');
        Expect('IntMinus5', '-5|-5');
        Expect('IntMinus99', '-99|-99');
        Expect('IntMinus100', '999+|999+');
        Expect('IntMinus999', '999+|999+');
        Expect('IntMinus1000', '999+|999+');
        Expect('WideVarText', '0|0');
        Expect('WideVarCode', '0|0');
        Expect('WideVarInt', '5|5');
        Expect('WideVarDec', '1.50|1.50');
        Expect('WideVarBool', '0|0');
        Expect('WideFlowText', '0|0');
        Expect('WideInt999', '999|999');
        Expect('WideInt1000', '999+|999+');
        Expect('WideIntMinus1000', '999+|999+');
        Expect('WideLabel', 'Info|Info');
    end;

    [Test]
    procedure CueSourcesCardPart_ExpressionByName()
    var
        Pg: TestPage "LT GFI Cue Source Part";
    begin
        Initialize();
        Pg.OpenView();
        Note('ExprText', Pg.ExprText.Value());
        Pg.Close();
        Expect('ExprText', '0');
    end;

    [Test]
    procedure CueSourcesCardPart_ExpressionById()
    var
        Pg: TestPage "LT GFI Cue Source Part";
    begin
        Initialize();
        Pg.OpenView();
        Note('ExprText', ReadSourceCPart(Pg, 2024441486));
        Pg.Close();
        Expect('ExprText', '0');
    end;

    [TryFunction]
    local procedure TrySourceList(var Pg: TestPage "LT GFI Cue Source List"; Id: Integer; var Shown: Text)
    begin
        Shown := Pg.GetField(Id).Value();
    end;

    local procedure ReadSourceList(var Pg: TestPage "LT GFI Cue Source List"; Id: Integer): Text
    var
        Shown: Text;
    begin
        ClearLastError();
        if TrySourceList(Pg, Id, Shown) then
            exit(Shown);
        exit(Failure());
    end;

    // Each control by its name, then through GetField; the control bound to an expression in tests of its own.
    [Test]
    procedure CueSourcesList_ValueByNameAndById()
    var
        Pg: TestPage "LT GFI Cue Source List";
    begin
        Initialize();
        Pg.OpenView();
        Note('VarText', Pg.VarText.Value() + '|' + ReadSourceList(Pg, 1397998782));
        Note('VarCode', Pg.VarCode.Value() + '|' + ReadSourceList(Pg, 1608434342));
        Note('VarInt', Pg.VarInt.Value() + '|' + ReadSourceList(Pg, 939351276));
        Note('VarDec', Pg.VarDec.Value() + '|' + ReadSourceList(Pg, 1536260443));
        Note('VarBool', Pg.VarBool.Value() + '|' + ReadSourceList(Pg, 1558170785));
        Note('VarDay', Pg.VarDay.Value() + '|' + ReadSourceList(Pg, 1608147045));
        Note('VarBig', Pg.VarBig.Value() + '|' + ReadSourceList(Pg, 269888053));
        Note('VarOpt', Pg.VarOpt.Value() + '|' + ReadSourceList(Pg, 1013522588));
        Note('VarAt', Pg.VarAt.Value() + '|' + ReadSourceList(Pg, 728566306));
        Note('VarStamp', Pg.VarStamp.Value() + '|' + ReadSourceList(Pg, 266767140));
        Note('VarGuid', Pg.VarGuid.Value() + '|' + ReadSourceList(Pg, 170080160));
        Note('VarKind', Pg.VarKind.Value() + '|' + ReadSourceList(Pg, 1180785479));
        Note('VarSpan', Pg.VarSpan.Value() + '|' + ReadSourceList(Pg, 277865077));
        Note('LabelText', Pg.LabelText.Value() + '|' + ReadSourceList(Pg, 885469761));
        Note('FlowText', Pg.FlowText.Value() + '|' + ReadSourceList(Pg, 555344909));
        Note('FlowFlag', Pg.FlowFlag.Value() + '|' + ReadSourceList(Pg, 311974796));
        Note('FlowCount', Pg.FlowCount.Value() + '|' + ReadSourceList(Pg, 1009755045));
        Note('DozenKind', Pg.DozenKind.Value() + '|' + ReadSourceList(Pg, 953426120));
        Note('TopKind', Pg.TopKind.Value() + '|' + ReadSourceList(Pg, 926283687));
        Note('BigKind', Pg.BigKind.Value() + '|' + ReadSourceList(Pg, 716137818));
        Note('Int12', Pg.Int12.Value() + '|' + ReadSourceList(Pg, 1120778102));
        Note('Int999', Pg.Int999.Value() + '|' + ReadSourceList(Pg, 1783287656));
        Note('Int1000', Pg.Int1000.Value() + '|' + ReadSourceList(Pg, 1486358600));
        Note('IntMillion', Pg.IntMillion.Value() + '|' + ReadSourceList(Pg, 386614589));
        Note('IntMinus5', Pg.IntMinus5.Value() + '|' + ReadSourceList(Pg, 2031941304));
        Note('IntMinus99', Pg.IntMinus99.Value() + '|' + ReadSourceList(Pg, 44512923));
        Note('IntMinus100', Pg.IntMinus100.Value() + '|' + ReadSourceList(Pg, 1160163092));
        Note('IntMinus999', Pg.IntMinus999.Value() + '|' + ReadSourceList(Pg, 1947758268));
        Note('IntMinus1000', Pg.IntMinus1000.Value() + '|' + ReadSourceList(Pg, 2103640636));
        Note('WideVarText', Pg.WideVarText.Value() + '|' + ReadSourceList(Pg, 1855975573));
        Note('WideVarCode', Pg.WideVarCode.Value() + '|' + ReadSourceList(Pg, 1719268019));
        Note('WideVarInt', Pg.WideVarInt.Value() + '|' + ReadSourceList(Pg, 420960747));
        Note('WideVarDec', Pg.WideVarDec.Value() + '|' + ReadSourceList(Pg, 1039372822));
        Note('WideVarBool', Pg.WideVarBool.Value() + '|' + ReadSourceList(Pg, 544510186));
        Note('WideFlowText', Pg.WideFlowText.Value() + '|' + ReadSourceList(Pg, 1496901918));
        Note('WideInt999', Pg.WideInt999.Value() + '|' + ReadSourceList(Pg, 1746787527));
        Note('WideInt1000', Pg.WideInt1000.Value() + '|' + ReadSourceList(Pg, 2059995103));
        Note('WideIntMinus1000', Pg.WideIntMinus1000.Value() + '|' + ReadSourceList(Pg, 269137709));
        Note('WideLabel', Pg.WideLabel.Value() + '|' + ReadSourceList(Pg, 1938901939));
        Pg.Close();
        Expect('VarText', '0|0');
        Expect('VarCode', '0|0');
        Expect('VarInt', '5|5');
        Expect('VarDec', '1.50|1.50');
        Expect('VarBool', '0|0');
        Expect('VarDay', '0|0');
        Expect('VarBig', '0|0');
        Expect('VarOpt', '1|1');
        Expect('VarAt', '0|0');
        Expect('VarStamp', '0|0');
        Expect('VarGuid', '0|0');
        Expect('VarKind', '1|1');
        Expect('VarSpan', '0|0');
        Expect('LabelText', 'Info|Info');
        Expect('FlowText', '0|0');
        Expect('FlowFlag', '0|0');
        Expect('FlowCount', '1|1');
        Expect('DozenKind', '12|12');
        Expect('TopKind', '999|999');
        Expect('BigKind', '999+|999+');
        Expect('Int12', '12|12');
        Expect('Int999', '999|999');
        Expect('Int1000', '999+|999+');
        Expect('IntMillion', '999+|999+');
        Expect('IntMinus5', '-5|-5');
        Expect('IntMinus99', '-99|-99');
        Expect('IntMinus100', '999+|999+');
        Expect('IntMinus999', '999+|999+');
        Expect('IntMinus1000', '999+|999+');
        Expect('WideVarText', '0|0');
        Expect('WideVarCode', '0|0');
        Expect('WideVarInt', '5|5');
        Expect('WideVarDec', '1.50|1.50');
        Expect('WideVarBool', '0|0');
        Expect('WideFlowText', '0|0');
        Expect('WideInt999', '999|999');
        Expect('WideInt1000', '999+|999+');
        Expect('WideIntMinus1000', '999+|999+');
        Expect('WideLabel', 'Info|Info');
    end;

    [Test]
    procedure CueSourcesList_ExpressionByName()
    var
        Pg: TestPage "LT GFI Cue Source List";
    begin
        Initialize();
        Pg.OpenView();
        Note('ExprText', Pg.ExprText.Value());
        Pg.Close();
        Expect('ExprText', '0');
    end;

    [Test]
    procedure CueSourcesList_ExpressionById()
    var
        Pg: TestPage "LT GFI Cue Source List";
    begin
        Initialize();
        Pg.OpenView();
        Note('ExprText', ReadSourceList(Pg, 1524352840));
        Pg.Close();
        Expect('ExprText', '0');
    end;

    [TryFunction]
    local procedure TrySourceDoc(var Pg: TestPage "LT GFI Cue Source Doc"; Id: Integer; var Shown: Text)
    begin
        Shown := Pg.GetField(Id).Value();
    end;

    local procedure ReadSourceDoc(var Pg: TestPage "LT GFI Cue Source Doc"; Id: Integer): Text
    var
        Shown: Text;
    begin
        ClearLastError();
        if TrySourceDoc(Pg, Id, Shown) then
            exit(Shown);
        exit(Failure());
    end;

    // Each control by its name, then through GetField; the control bound to an expression in tests of its own.
    [Test]
    procedure CueSourcesDocument_ValueByNameAndById()
    var
        Pg: TestPage "LT GFI Cue Source Doc";
    begin
        Initialize();
        Pg.OpenView();
        Note('VarText', Pg.VarText.Value() + '|' + ReadSourceDoc(Pg, 433645165));
        Note('VarCode', Pg.VarCode.Value() + '|' + ReadSourceDoc(Pg, 216167365));
        Note('VarInt', Pg.VarInt.Value() + '|' + ReadSourceDoc(Pg, 756471219));
        Note('VarDec', Pg.VarDec.Value() + '|' + ReadSourceDoc(Pg, 1826646510));
        Note('VarBool', Pg.VarBool.Value() + '|' + ReadSourceDoc(Pg, 1507121618));
        Note('VarDay', Pg.VarDay.Value() + '|' + ReadSourceDoc(Pg, 1754759908));
        Note('VarBig', Pg.VarBig.Value() + '|' + ReadSourceDoc(Pg, 1023113444));
        Note('VarOpt', Pg.VarOpt.Value() + '|' + ReadSourceDoc(Pg, 81462245));
        Note('VarAt', Pg.VarAt.Value() + '|' + ReadSourceDoc(Pg, 303209827));
        Note('VarStamp', Pg.VarStamp.Value() + '|' + ReadSourceDoc(Pg, 1160875827));
        Note('VarGuid', Pg.VarGuid.Value() + '|' + ReadSourceDoc(Pg, 1326181425));
        Note('VarKind', Pg.VarKind.Value() + '|' + ReadSourceDoc(Pg, 974483384));
        Note('VarSpan', Pg.VarSpan.Value() + '|' + ReadSourceDoc(Pg, 188499532));
        Note('LabelText', Pg.LabelText.Value() + '|' + ReadSourceDoc(Pg, 887135262));
        Note('FlowText', Pg.FlowText.Value() + '|' + ReadSourceDoc(Pg, 775731962));
        Note('FlowFlag', Pg.FlowFlag.Value() + '|' + ReadSourceDoc(Pg, 905257141));
        Note('FlowCount', Pg.FlowCount.Value() + '|' + ReadSourceDoc(Pg, 38801708));
        Note('DozenKind', Pg.DozenKind.Value() + '|' + ReadSourceDoc(Pg, 568774679));
        Note('TopKind', Pg.TopKind.Value() + '|' + ReadSourceDoc(Pg, 1102037990));
        Note('BigKind', Pg.BigKind.Value() + '|' + ReadSourceDoc(Pg, 401779705));
        Note('Int12', Pg.Int12.Value() + '|' + ReadSourceDoc(Pg, 1974364891));
        Note('Int999', Pg.Int999.Value() + '|' + ReadSourceDoc(Pg, 922642721));
        Note('Int1000', Pg.Int1000.Value() + '|' + ReadSourceDoc(Pg, 972896825));
        Note('IntMillion', Pg.IntMillion.Value() + '|' + ReadSourceDoc(Pg, 1109022694));
        Note('IntMinus5', Pg.IntMinus5.Value() + '|' + ReadSourceDoc(Pg, 783050217));
        Note('IntMinus99', Pg.IntMinus99.Value() + '|' + ReadSourceDoc(Pg, 661241758));
        Note('IntMinus100', Pg.IntMinus100.Value() + '|' + ReadSourceDoc(Pg, 189939139));
        Note('IntMinus999', Pg.IntMinus999.Value() + '|' + ReadSourceDoc(Pg, 1929495379));
        Note('IntMinus1000', Pg.IntMinus1000.Value() + '|' + ReadSourceDoc(Pg, 1680291499));
        Note('WideVarText', Pg.WideVarText.Value() + '|' + ReadSourceDoc(Pg, 469280570));
        Note('WideVarCode', Pg.WideVarCode.Value() + '|' + ReadSourceDoc(Pg, 925269746));
        Note('WideVarInt', Pg.WideVarInt.Value() + '|' + ReadSourceDoc(Pg, 489629884));
        Note('WideVarDec', Pg.WideVarDec.Value() + '|' + ReadSourceDoc(Pg, 999817357));
        Note('WideVarBool', Pg.WideVarBool.Value() + '|' + ReadSourceDoc(Pg, 454871929));
        Note('WideFlowText', Pg.WideFlowText.Value() + '|' + ReadSourceDoc(Pg, 1735489563));
        Note('WideInt999', Pg.WideInt999.Value() + '|' + ReadSourceDoc(Pg, 1200164304));
        Note('WideInt1000', Pg.WideInt1000.Value() + '|' + ReadSourceDoc(Pg, 2122915424));
        Note('WideIntMinus1000', Pg.WideIntMinus1000.Value() + '|' + ReadSourceDoc(Pg, 1531228716));
        Note('WideLabel', Pg.WideLabel.Value() + '|' + ReadSourceDoc(Pg, 2077287828));
        Pg.Close();
        Expect('VarText', '0|0');
        Expect('VarCode', '0|0');
        Expect('VarInt', '5|5');
        Expect('VarDec', '1.50|1.50');
        Expect('VarBool', '0|0');
        Expect('VarDay', '0|0');
        Expect('VarBig', '0|0');
        Expect('VarOpt', '1|1');
        Expect('VarAt', '0|0');
        Expect('VarStamp', '0|0');
        Expect('VarGuid', '0|0');
        Expect('VarKind', '1|1');
        Expect('VarSpan', '0|0');
        Expect('LabelText', 'Info|Info');
        Expect('FlowText', '0|0');
        Expect('FlowFlag', '0|0');
        Expect('FlowCount', '1|1');
        Expect('DozenKind', '12|12');
        Expect('TopKind', '999|999');
        Expect('BigKind', '999+|999+');
        Expect('Int12', '12|12');
        Expect('Int999', '999|999');
        Expect('Int1000', '999+|999+');
        Expect('IntMillion', '999+|999+');
        Expect('IntMinus5', '-5|-5');
        Expect('IntMinus99', '-99|-99');
        Expect('IntMinus100', '999+|999+');
        Expect('IntMinus999', '999+|999+');
        Expect('IntMinus1000', '999+|999+');
        Expect('WideVarText', '0|0');
        Expect('WideVarCode', '0|0');
        Expect('WideVarInt', '5|5');
        Expect('WideVarDec', '1.50|1.50');
        Expect('WideVarBool', '0|0');
        Expect('WideFlowText', '0|0');
        Expect('WideInt999', '999|999');
        Expect('WideInt1000', '999+|999+');
        Expect('WideIntMinus1000', '999+|999+');
        Expect('WideLabel', 'Info|Info');
    end;

    [Test]
    procedure CueSourcesDocument_ExpressionByName()
    var
        Pg: TestPage "LT GFI Cue Source Doc";
    begin
        Initialize();
        Pg.OpenView();
        Note('ExprText', Pg.ExprText.Value());
        Pg.Close();
        Expect('ExprText', '0');
    end;

    [Test]
    procedure CueSourcesDocument_ExpressionById()
    var
        Pg: TestPage "LT GFI Cue Source Doc";
    begin
        Initialize();
        Pg.OpenView();
        Note('ExprText', ReadSourceDoc(Pg, 770092369));
        Pg.Close();
        Expect('ExprText', '0');
    end;

    [TryFunction]
    local procedure TrySourceLPart(var Pg: TestPage "LT GFI Cue Source Lines"; Id: Integer; var Shown: Text)
    begin
        Shown := Pg.GetField(Id).Value();
    end;

    local procedure ReadSourceLPart(var Pg: TestPage "LT GFI Cue Source Lines"; Id: Integer): Text
    var
        Shown: Text;
    begin
        ClearLastError();
        if TrySourceLPart(Pg, Id, Shown) then
            exit(Shown);
        exit(Failure());
    end;

    // Each control by its name, then through GetField; the control bound to an expression in tests of its own.
    [Test]
    procedure CueSourcesListPart_ValueByNameAndById()
    var
        Pg: TestPage "LT GFI Cue Source Lines";
    begin
        Initialize();
        Pg.OpenView();
        Note('VarText', Pg.VarText.Value() + '|' + ReadSourceLPart(Pg, 955520804));
        Note('VarCode', Pg.VarCode.Value() + '|' + ReadSourceLPart(Pg, 1219862100));
        Note('VarInt', Pg.VarInt.Value() + '|' + ReadSourceLPart(Pg, 1458543850));
        Note('VarDec', Pg.VarDec.Value() + '|' + ReadSourceLPart(Pg, 1029539355));
        Note('VarBool', Pg.VarBool.Value() + '|' + ReadSourceLPart(Pg, 1824218335));
        Note('VarDay', Pg.VarDay.Value() + '|' + ReadSourceLPart(Pg, 1101425957));
        Note('VarBig', Pg.VarBig.Value() + '|' + ReadSourceLPart(Pg, 670291893));
        Note('VarOpt', Pg.VarOpt.Value() + '|' + ReadSourceLPart(Pg, 535906718));
        Note('VarAt', Pg.VarAt.Value() + '|' + ReadSourceLPart(Pg, 479578508));
        Note('VarStamp', Pg.VarStamp.Value() + '|' + ReadSourceLPart(Pg, 648751370));
        Note('VarGuid', Pg.VarGuid.Value() + '|' + ReadSourceLPart(Pg, 1994201538));
        Note('VarKind', Pg.VarKind.Value() + '|' + ReadSourceLPart(Pg, 293964487));
        Note('VarSpan', Pg.VarSpan.Value() + '|' + ReadSourceLPart(Pg, 1099433797));
        Note('LabelText', Pg.LabelText.Value() + '|' + ReadSourceLPart(Pg, 514748513));
        Note('FlowText', Pg.FlowText.Value() + '|' + ReadSourceLPart(Pg, 649351917));
        Note('FlowFlag', Pg.FlowFlag.Value() + '|' + ReadSourceLPart(Pg, 1309246318));
        Note('FlowCount', Pg.FlowCount.Value() + '|' + ReadSourceLPart(Pg, 1859346341));
        Note('DozenKind', Pg.DozenKind.Value() + '|' + ReadSourceLPart(Pg, 1285389830));
        Note('TopKind', Pg.TopKind.Value() + '|' + ReadSourceLPart(Pg, 885985767));
        Note('BigKind', Pg.BigKind.Value() + '|' + ReadSourceLPart(Pg, 1604286072));
        Note('Int12', Pg.Int12.Value() + '|' + ReadSourceLPart(Pg, 1384166516));
        Note('Int999', Pg.Int999.Value() + '|' + ReadSourceLPart(Pg, 1766185926));
        Note('Int1000', Pg.Int1000.Value() + '|' + ReadSourceLPart(Pg, 196387910));
        Note('IntMillion', Pg.IntMillion.Value() + '|' + ReadSourceLPart(Pg, 1975852707));
        Note('IntMinus5', Pg.IntMinus5.Value() + '|' + ReadSourceLPart(Pg, 478316506));
        Note('IntMinus99', Pg.IntMinus99.Value() + '|' + ReadSourceLPart(Pg, 85654187));
        Note('IntMinus100', Pg.IntMinus100.Value() + '|' + ReadSourceLPart(Pg, 1176945790));
        Note('IntMinus999', Pg.IntMinus999.Value() + '|' + ReadSourceLPart(Pg, 1801561630));
        Note('IntMinus1000', Pg.IntMinus1000.Value() + '|' + ReadSourceLPart(Pg, 1544531966));
        Note('WideVarText', Pg.WideVarText.Value() + '|' + ReadSourceLPart(Pg, 2044911099));
        Note('WideVarCode', Pg.WideVarCode.Value() + '|' + ReadSourceLPart(Pg, 1939433651));
        Note('WideVarInt', Pg.WideVarInt.Value() + '|' + ReadSourceLPart(Pg, 43474613));
        Note('WideVarDec', Pg.WideVarDec.Value() + '|' + ReadSourceLPart(Pg, 1461177108));
        Note('WideVarBool', Pg.WideVarBool.Value() + '|' + ReadSourceLPart(Pg, 1453476056));
        Note('WideFlowText', Pg.WideFlowText.Value() + '|' + ReadSourceLPart(Pg, 145605668));
        Note('WideInt999', Pg.WideInt999.Value() + '|' + ReadSourceLPart(Pg, 1707767399));
        Note('WideInt1000', Pg.WideInt1000.Value() + '|' + ReadSourceLPart(Pg, 680396783));
        Note('WideIntMinus1000', Pg.WideIntMinus1000.Value() + '|' + ReadSourceLPart(Pg, 145679981));
        Note('WideLabel', Pg.WideLabel.Value() + '|' + ReadSourceLPart(Pg, 2008062029));
        Pg.Close();
        Expect('VarText', '0|0');
        Expect('VarCode', '0|0');
        Expect('VarInt', '5|5');
        Expect('VarDec', '1.50|1.50');
        Expect('VarBool', '0|0');
        Expect('VarDay', '0|0');
        Expect('VarBig', '0|0');
        Expect('VarOpt', '1|1');
        Expect('VarAt', '0|0');
        Expect('VarStamp', '0|0');
        Expect('VarGuid', '0|0');
        Expect('VarKind', '1|1');
        Expect('VarSpan', '0|0');
        Expect('LabelText', 'Info|Info');
        Expect('FlowText', '0|0');
        Expect('FlowFlag', '0|0');
        Expect('FlowCount', '1|1');
        Expect('DozenKind', '12|12');
        Expect('TopKind', '999|999');
        Expect('BigKind', '999+|999+');
        Expect('Int12', '12|12');
        Expect('Int999', '999|999');
        Expect('Int1000', '999+|999+');
        Expect('IntMillion', '999+|999+');
        Expect('IntMinus5', '-5|-5');
        Expect('IntMinus99', '-99|-99');
        Expect('IntMinus100', '999+|999+');
        Expect('IntMinus999', '999+|999+');
        Expect('IntMinus1000', '999+|999+');
        Expect('WideVarText', '0|0');
        Expect('WideVarCode', '0|0');
        Expect('WideVarInt', '5|5');
        Expect('WideVarDec', '1.50|1.50');
        Expect('WideVarBool', '0|0');
        Expect('WideFlowText', '0|0');
        Expect('WideInt999', '999|999');
        Expect('WideInt1000', '999+|999+');
        Expect('WideIntMinus1000', '999+|999+');
        Expect('WideLabel', 'Info|Info');
    end;

    [Test]
    procedure CueSourcesListPart_ExpressionByName()
    var
        Pg: TestPage "LT GFI Cue Source Lines";
    begin
        Initialize();
        Pg.OpenView();
        Note('ExprText', Pg.ExprText.Value());
        Pg.Close();
        Expect('ExprText', '0');
    end;

    [Test]
    procedure CueSourcesListPart_ExpressionById()
    var
        Pg: TestPage "LT GFI Cue Source Lines";
    begin
        Initialize();
        Pg.OpenView();
        Note('ExprText', ReadSourceLPart(Pg, 1605672858));
        Pg.Close();
        Expect('ExprText', '0');
    end;

    [TryFunction]
    local procedure TrySourceHost(var Pg: TestPage "LT GFI Cue Source Host"; Id: Integer; var Shown: Text)
    begin
        Shown := Pg.Lines.GetField(Id).Value();
    end;

    local procedure ReadSourceHost(var Pg: TestPage "LT GFI Cue Source Host"; Id: Integer): Text
    var
        Shown: Text;
    begin
        ClearLastError();
        if TrySourceHost(Pg, Id, Shown) then
            exit(Shown);
        exit(Failure());
    end;

    // Each control by its name, then through GetField; the control bound to an expression in tests of its own.
    [Test]
    procedure CueSourcesCardPartOfCard_ValueByNameAndById()
    var
        Pg: TestPage "LT GFI Cue Source Host";
    begin
        Initialize();
        Pg.OpenView();
        Note('VarText', Pg.Lines.VarText.Value() + '|' + ReadSourceHost(Pg, 1527468952));
        Note('VarCode', Pg.Lines.VarCode.Value() + '|' + ReadSourceHost(Pg, 254905472));
        Note('VarInt', Pg.Lines.VarInt.Value() + '|' + ReadSourceHost(Pg, 860524190));
        Note('VarDec', Pg.Lines.VarDec.Value() + '|' + ReadSourceHost(Pg, 369476817));
        Note('VarBool', Pg.Lines.VarBool.Value() + '|' + ReadSourceHost(Pg, 1962634677));
        Note('VarDay', Pg.Lines.VarDay.Value() + '|' + ReadSourceHost(Pg, 1378938607));
        Note('VarBig', Pg.Lines.VarBig.Value() + '|' + ReadSourceHost(Pg, 459590655));
        Note('VarOpt', Pg.Lines.VarOpt.Value() + '|' + ReadSourceHost(Pg, 144579146));
        Note('VarAt', Pg.Lines.VarAt.Value() + '|' + ReadSourceHost(Pg, 929211672));
        Note('VarStamp', Pg.Lines.VarStamp.Value() + '|' + ReadSourceHost(Pg, 1830917502));
        Note('VarGuid', Pg.Lines.VarGuid.Value() + '|' + ReadSourceHost(Pg, 732461898));
        Note('VarKind', Pg.Lines.VarKind.Value() + '|' + ReadSourceHost(Pg, 377434157));
        Note('VarSpan', Pg.Lines.VarSpan.Value() + '|' + ReadSourceHost(Pg, 859333711));
        Note('LabelText', Pg.Lines.LabelText.Value() + '|' + ReadSourceHost(Pg, 79556885));
        Note('FlowText', Pg.Lines.FlowText.Value() + '|' + ReadSourceHost(Pg, 24117863));
        Note('FlowFlag', Pg.Lines.FlowFlag.Value() + '|' + ReadSourceHost(Pg, 1678809786));
        Note('FlowCount', Pg.Lines.FlowCount.Value() + '|' + ReadSourceHost(Pg, 44268943));
        Note('DozenKind', Pg.Lines.DozenKind.Value() + '|' + ReadSourceHost(Pg, 1705763730));
        Note('TopKind', Pg.Lines.TopKind.Value() + '|' + ReadSourceHost(Pg, 1457469907));
        Note('BigKind', Pg.Lines.BigKind.Value() + '|' + ReadSourceHost(Pg, 495854204));
        Note('Int12', Pg.Lines.Int12.Value() + '|' + ReadSourceHost(Pg, 218397760));
        Note('Int999', Pg.Lines.Int999.Value() + '|' + ReadSourceHost(Pg, 841828014));
        Note('Int1000', Pg.Lines.Int1000.Value() + '|' + ReadSourceHost(Pg, 769191314));
        Note('IntMillion', Pg.Lines.IntMillion.Value() + '|' + ReadSourceHost(Pg, 842297257));
        Note('IntMinus5', Pg.Lines.IntMinus5.Value() + '|' + ReadSourceHost(Pg, 1206528878));
        Note('IntMinus99', Pg.Lines.IntMinus99.Value() + '|' + ReadSourceHost(Pg, 722441185));
        Note('IntMinus100', Pg.Lines.IntMinus100.Value() + '|' + ReadSourceHost(Pg, 1972362058));
        Note('IntMinus999', Pg.Lines.IntMinus999.Value() + '|' + ReadSourceHost(Pg, 1718777750));
        Note('IntMinus1000', Pg.Lines.IntMinus1000.Value() + '|' + ReadSourceHost(Pg, 1718802166));
        Note('WideVarText', Pg.Lines.WideVarText.Value() + '|' + ReadSourceHost(Pg, 1853054289));
        Note('WideVarCode', Pg.Lines.WideVarCode.Value() + '|' + ReadSourceHost(Pg, 896896953));
        Note('WideVarInt', Pg.Lines.WideVarInt.Value() + '|' + ReadSourceHost(Pg, 1404772865));
        Note('WideVarDec', Pg.Lines.WideVarDec.Value() + '|' + ReadSourceHost(Pg, 506701120));
        Note('WideVarBool', Pg.Lines.WideVarBool.Value() + '|' + ReadSourceHost(Pg, 836693268));
        Note('WideFlowText', Pg.Lines.WideFlowText.Value() + '|' + ReadSourceHost(Pg, 1730067128));
        Note('WideInt999', Pg.Lines.WideInt999.Value() + '|' + ReadSourceHost(Pg, 1218472653));
        Note('WideInt1000', Pg.Lines.WideInt1000.Value() + '|' + ReadSourceHost(Pg, 1957532795));
        Note('WideIntMinus1000', Pg.Lines.WideIntMinus1000.Value() + '|' + ReadSourceHost(Pg, 287020281));
        Note('WideLabel', Pg.Lines.WideLabel.Value() + '|' + ReadSourceHost(Pg, 1370312409));
        Pg.Close();
        Expect('VarText', '0|0');
        Expect('VarCode', '0|0');
        Expect('VarInt', '5|5');
        Expect('VarDec', '1.50|1.50');
        Expect('VarBool', '0|0');
        Expect('VarDay', '0|0');
        Expect('VarBig', '0|0');
        Expect('VarOpt', '1|1');
        Expect('VarAt', '0|0');
        Expect('VarStamp', '0|0');
        Expect('VarGuid', '0|0');
        Expect('VarKind', '1|1');
        Expect('VarSpan', '0|0');
        Expect('LabelText', 'Info|Info');
        Expect('FlowText', '0|0');
        Expect('FlowFlag', '0|0');
        Expect('FlowCount', '1|1');
        Expect('DozenKind', '12|12');
        Expect('TopKind', '999|999');
        Expect('BigKind', '999+|999+');
        Expect('Int12', '12|12');
        Expect('Int999', '999|999');
        Expect('Int1000', '999+|999+');
        Expect('IntMillion', '999+|999+');
        Expect('IntMinus5', '-5|-5');
        Expect('IntMinus99', '-99|-99');
        Expect('IntMinus100', '999+|999+');
        Expect('IntMinus999', '999+|999+');
        Expect('IntMinus1000', '999+|999+');
        Expect('WideVarText', '0|0');
        Expect('WideVarCode', '0|0');
        Expect('WideVarInt', '5|5');
        Expect('WideVarDec', '1.50|1.50');
        Expect('WideVarBool', '0|0');
        Expect('WideFlowText', '0|0');
        Expect('WideInt999', '999|999');
        Expect('WideInt1000', '999+|999+');
        Expect('WideIntMinus1000', '999+|999+');
        Expect('WideLabel', 'Info|Info');
    end;

    [Test]
    procedure CueSourcesCardPartOfCard_ExpressionByName()
    var
        Pg: TestPage "LT GFI Cue Source Host";
    begin
        Initialize();
        Pg.OpenView();
        Note('ExprText', Pg.Lines.ExprText.Value());
        Pg.Close();
        Expect('ExprText', '0');
    end;

    [Test]
    procedure CueSourcesCardPartOfCard_ExpressionById()
    var
        Pg: TestPage "LT GFI Cue Source Host";
    begin
        Initialize();
        Pg.OpenView();
        Note('ExprText', ReadSourceHost(Pg, 2024441486));
        Pg.Close();
        Expect('ExprText', '0');
    end;

    [TryFunction]
    local procedure TrySourceSheet(var Pg: TestPage "LT GFI Cue Source Sheet"; Id: Integer; var Shown: Text)
    begin
        Shown := Pg.GetField(Id).Value();
    end;

    local procedure ReadSourceSheet(var Pg: TestPage "LT GFI Cue Source Sheet"; Id: Integer): Text
    var
        Shown: Text;
    begin
        ClearLastError();
        if TrySourceSheet(Pg, Id, Shown) then
            exit(Shown);
        exit(Failure());
    end;

    // Each control by its name, then through GetField; the control bound to an expression in tests of its own.
    [Test]
    procedure CueSourcesWorksheet_ValueByNameAndById()
    var
        Pg: TestPage "LT GFI Cue Source Sheet";
    begin
        Initialize();
        Pg.OpenView();
        Note('VarText', Pg.VarText.Value() + '|' + ReadSourceSheet(Pg, 17154226));
        Note('VarCode', Pg.VarCode.Value() + '|' + ReadSourceSheet(Pg, 1747987354));
        Note('VarInt', Pg.VarInt.Value() + '|' + ReadSourceSheet(Pg, 1117112792));
        Note('VarDec', Pg.VarDec.Value() + '|' + ReadSourceSheet(Pg, 1200687655));
        Note('VarBool', Pg.VarBool.Value() + '|' + ReadSourceSheet(Pg, 464865581));
        Note('VarDay', Pg.VarDay.Value() + '|' + ReadSourceSheet(Pg, 1804437145));
        Note('VarBig', Pg.VarBig.Value() + '|' + ReadSourceSheet(Pg, 1064178153));
        Note('VarOpt', Pg.VarOpt.Value() + '|' + ReadSourceSheet(Pg, 542348800));
        Note('VarAt', Pg.VarAt.Value() + '|' + ReadSourceSheet(Pg, 357226398));
        Note('VarStamp', Pg.VarStamp.Value() + '|' + ReadSourceSheet(Pg, 1519527128));
        Note('VarGuid', Pg.VarGuid.Value() + '|' + ReadSourceSheet(Pg, 441972756));
        Note('VarKind', Pg.VarKind.Value() + '|' + ReadSourceSheet(Pg, 1834412715));
        Note('VarSpan', Pg.VarSpan.Value() + '|' + ReadSourceSheet(Pg, 1463165559));
        Note('LabelText', Pg.LabelText.Value() + '|' + ReadSourceSheet(Pg, 611923981));
        Note('FlowText', Pg.FlowText.Value() + '|' + ReadSourceSheet(Pg, 945192945));
        Note('FlowFlag', Pg.FlowFlag.Value() + '|' + ReadSourceSheet(Pg, 414160624));
        Note('FlowCount', Pg.FlowCount.Value() + '|' + ReadSourceSheet(Pg, 1150386825));
        Note('DozenKind', Pg.DozenKind.Value() + '|' + ReadSourceSheet(Pg, 1307479020));
        Note('TopKind', Pg.TopKind.Value() + '|' + ReadSourceSheet(Pg, 999460309));
        Note('BigKind', Pg.BigKind.Value() + '|' + ReadSourceSheet(Pg, 983169350));
        Note('Int12', Pg.Int12.Value() + '|' + ReadSourceSheet(Pg, 540369402));
        Note('Int999', Pg.Int999.Value() + '|' + ReadSourceSheet(Pg, 1800893052));
        Note('Int1000', Pg.Int1000.Value() + '|' + ReadSourceSheet(Pg, 1631620788));
        Note('IntMillion', Pg.IntMillion.Value() + '|' + ReadSourceSheet(Pg, 365637503));
        Note('IntMinus5', Pg.IntMinus5.Value() + '|' + ReadSourceSheet(Pg, 122572524));
        Note('IntMinus99', Pg.IntMinus99.Value() + '|' + ReadSourceSheet(Pg, 529914089));
        Note('IntMinus100', Pg.IntMinus100.Value() + '|' + ReadSourceSheet(Pg, 346287856));
        Note('IntMinus999', Pg.IntMinus999.Value() + '|' + ReadSourceSheet(Pg, 278327984));
        Note('IntMinus1000', Pg.IntMinus1000.Value() + '|' + ReadSourceSheet(Pg, 192648000));
        Note('WideVarText', Pg.WideVarText.Value() + '|' + ReadSourceSheet(Pg, 525052151));
        Note('WideVarCode', Pg.WideVarCode.Value() + '|' + ReadSourceSheet(Pg, 771333151));
        Note('WideVarInt', Pg.WideVarInt.Value() + '|' + ReadSourceSheet(Pg, 1164519927));
        Note('WideVarDec', Pg.WideVarDec.Value() + '|' + ReadSourceSheet(Pg, 2058174506));
        Note('WideVarBool', Pg.WideVarBool.Value() + '|' + ReadSourceSheet(Pg, 1800345162));
        Note('WideFlowText', Pg.WideFlowText.Value() + '|' + ReadSourceSheet(Pg, 79878078));
        Note('WideInt999', Pg.WideInt999.Value() + '|' + ReadSourceSheet(Pg, 1872710821));
        Note('WideInt1000', Pg.WideInt1000.Value() + '|' + ReadSourceSheet(Pg, 2138010461));
        Note('WideIntMinus1000', Pg.WideIntMinus1000.Value() + '|' + ReadSourceSheet(Pg, 2061756271));
        Note('WideLabel', Pg.WideLabel.Value() + '|' + ReadSourceSheet(Pg, 1857168481));
        Pg.Close();
        Expect('VarText', '0|0');
        Expect('VarCode', '0|0');
        Expect('VarInt', '5|5');
        Expect('VarDec', '1.50|1.50');
        Expect('VarBool', '0|0');
        Expect('VarDay', '0|0');
        Expect('VarBig', '0|0');
        Expect('VarOpt', '1|1');
        Expect('VarAt', '0|0');
        Expect('VarStamp', '0|0');
        Expect('VarGuid', '0|0');
        Expect('VarKind', '1|1');
        Expect('VarSpan', '0|0');
        Expect('LabelText', 'Info|Info');
        Expect('FlowText', '0|0');
        Expect('FlowFlag', '0|0');
        Expect('FlowCount', '1|1');
        Expect('DozenKind', '12|12');
        Expect('TopKind', '999|999');
        Expect('BigKind', '999+|999+');
        Expect('Int12', '12|12');
        Expect('Int999', '999|999');
        Expect('Int1000', '999+|999+');
        Expect('IntMillion', '999+|999+');
        Expect('IntMinus5', '-5|-5');
        Expect('IntMinus99', '-99|-99');
        Expect('IntMinus100', '999+|999+');
        Expect('IntMinus999', '999+|999+');
        Expect('IntMinus1000', '999+|999+');
        Expect('WideVarText', '0|0');
        Expect('WideVarCode', '0|0');
        Expect('WideVarInt', '5|5');
        Expect('WideVarDec', '1.50|1.50');
        Expect('WideVarBool', '0|0');
        Expect('WideFlowText', '0|0');
        Expect('WideInt999', '999|999');
        Expect('WideInt1000', '999+|999+');
        Expect('WideIntMinus1000', '999+|999+');
        Expect('WideLabel', 'Info|Info');
    end;

    [Test]
    procedure CueSourcesWorksheet_ExpressionByName()
    var
        Pg: TestPage "LT GFI Cue Source Sheet";
    begin
        Initialize();
        Pg.OpenView();
        Note('ExprText', Pg.ExprText.Value());
        Pg.Close();
        Expect('ExprText', '0');
    end;

    [Test]
    procedure CueSourcesWorksheet_ExpressionById()
    var
        Pg: TestPage "LT GFI Cue Source Sheet";
    begin
        Initialize();
        Pg.OpenView();
        Note('ExprText', ReadSourceSheet(Pg, 286433572));
        Pg.Close();
        Expect('ExprText', '0');
    end;

    // The Integers by their names alone: the runner refuses the other types there.
    [Test]
    procedure CueSourcesWorksheet_IntegersByName()
    var
        Pg: TestPage "LT GFI Cue Source Sheet";
    begin
        Initialize();
        Pg.OpenView();
        Note('Int12', Pg.Int12.Value());
        Note('Int999', Pg.Int999.Value());
        Note('Int1000', Pg.Int1000.Value());
        Note('IntMillion', Pg.IntMillion.Value());
        Note('IntMinus5', Pg.IntMinus5.Value());
        Note('IntMinus99', Pg.IntMinus99.Value());
        Note('IntMinus100', Pg.IntMinus100.Value());
        Note('IntMinus999', Pg.IntMinus999.Value());
        Note('IntMinus1000', Pg.IntMinus1000.Value());
        Pg.Close();
        Expect('Int12', '12');
        Expect('Int999', '999');
        Expect('Int1000', '999+');
        Expect('IntMillion', '999+');
        Expect('IntMinus5', '-5');
        Expect('IntMinus99', '-99');
        Expect('IntMinus100', '999+');
        Expect('IntMinus999', '999+');
        Expect('IntMinus1000', '999+');
    end;

    [TryFunction]
    local procedure TrySourceLHost(var Pg: TestPage "LT GFI Cue Source Host"; Id: Integer; var Shown: Text)
    begin
        Shown := Pg.Rows.GetField(Id).Value();
    end;

    local procedure ReadSourceLHost(var Pg: TestPage "LT GFI Cue Source Host"; Id: Integer): Text
    var
        Shown: Text;
    begin
        ClearLastError();
        if TrySourceLHost(Pg, Id, Shown) then
            exit(Shown);
        exit(Failure());
    end;

    // Each control by its name, then through GetField; the control bound to an expression in tests of its own.
    [Test]
    procedure CueSourcesListPartOfCard_ValueByNameAndById()
    var
        Pg: TestPage "LT GFI Cue Source Host";
    begin
        Initialize();
        Pg.OpenView();
        Note('VarText', Pg.Rows.VarText.Value() + '|' + ReadSourceLHost(Pg, 955520804));
        Note('VarCode', Pg.Rows.VarCode.Value() + '|' + ReadSourceLHost(Pg, 1219862100));
        Note('VarInt', Pg.Rows.VarInt.Value() + '|' + ReadSourceLHost(Pg, 1458543850));
        Note('VarDec', Pg.Rows.VarDec.Value() + '|' + ReadSourceLHost(Pg, 1029539355));
        Note('VarBool', Pg.Rows.VarBool.Value() + '|' + ReadSourceLHost(Pg, 1824218335));
        Note('VarDay', Pg.Rows.VarDay.Value() + '|' + ReadSourceLHost(Pg, 1101425957));
        Note('VarBig', Pg.Rows.VarBig.Value() + '|' + ReadSourceLHost(Pg, 670291893));
        Note('VarOpt', Pg.Rows.VarOpt.Value() + '|' + ReadSourceLHost(Pg, 535906718));
        Note('VarAt', Pg.Rows.VarAt.Value() + '|' + ReadSourceLHost(Pg, 479578508));
        Note('VarStamp', Pg.Rows.VarStamp.Value() + '|' + ReadSourceLHost(Pg, 648751370));
        Note('VarGuid', Pg.Rows.VarGuid.Value() + '|' + ReadSourceLHost(Pg, 1994201538));
        Note('VarKind', Pg.Rows.VarKind.Value() + '|' + ReadSourceLHost(Pg, 293964487));
        Note('VarSpan', Pg.Rows.VarSpan.Value() + '|' + ReadSourceLHost(Pg, 1099433797));
        Note('LabelText', Pg.Rows.LabelText.Value() + '|' + ReadSourceLHost(Pg, 514748513));
        Note('FlowText', Pg.Rows.FlowText.Value() + '|' + ReadSourceLHost(Pg, 649351917));
        Note('FlowFlag', Pg.Rows.FlowFlag.Value() + '|' + ReadSourceLHost(Pg, 1309246318));
        Note('FlowCount', Pg.Rows.FlowCount.Value() + '|' + ReadSourceLHost(Pg, 1859346341));
        Note('DozenKind', Pg.Rows.DozenKind.Value() + '|' + ReadSourceLHost(Pg, 1285389830));
        Note('TopKind', Pg.Rows.TopKind.Value() + '|' + ReadSourceLHost(Pg, 885985767));
        Note('BigKind', Pg.Rows.BigKind.Value() + '|' + ReadSourceLHost(Pg, 1604286072));
        Note('Int12', Pg.Rows.Int12.Value() + '|' + ReadSourceLHost(Pg, 1384166516));
        Note('Int999', Pg.Rows.Int999.Value() + '|' + ReadSourceLHost(Pg, 1766185926));
        Note('Int1000', Pg.Rows.Int1000.Value() + '|' + ReadSourceLHost(Pg, 196387910));
        Note('IntMillion', Pg.Rows.IntMillion.Value() + '|' + ReadSourceLHost(Pg, 1975852707));
        Note('IntMinus5', Pg.Rows.IntMinus5.Value() + '|' + ReadSourceLHost(Pg, 478316506));
        Note('IntMinus99', Pg.Rows.IntMinus99.Value() + '|' + ReadSourceLHost(Pg, 85654187));
        Note('IntMinus100', Pg.Rows.IntMinus100.Value() + '|' + ReadSourceLHost(Pg, 1176945790));
        Note('IntMinus999', Pg.Rows.IntMinus999.Value() + '|' + ReadSourceLHost(Pg, 1801561630));
        Note('IntMinus1000', Pg.Rows.IntMinus1000.Value() + '|' + ReadSourceLHost(Pg, 1544531966));
        Note('WideVarText', Pg.Rows.WideVarText.Value() + '|' + ReadSourceLHost(Pg, 2044911099));
        Note('WideVarCode', Pg.Rows.WideVarCode.Value() + '|' + ReadSourceLHost(Pg, 1939433651));
        Note('WideVarInt', Pg.Rows.WideVarInt.Value() + '|' + ReadSourceLHost(Pg, 43474613));
        Note('WideVarDec', Pg.Rows.WideVarDec.Value() + '|' + ReadSourceLHost(Pg, 1461177108));
        Note('WideVarBool', Pg.Rows.WideVarBool.Value() + '|' + ReadSourceLHost(Pg, 1453476056));
        Note('WideFlowText', Pg.Rows.WideFlowText.Value() + '|' + ReadSourceLHost(Pg, 145605668));
        Note('WideInt999', Pg.Rows.WideInt999.Value() + '|' + ReadSourceLHost(Pg, 1707767399));
        Note('WideInt1000', Pg.Rows.WideInt1000.Value() + '|' + ReadSourceLHost(Pg, 680396783));
        Note('WideIntMinus1000', Pg.Rows.WideIntMinus1000.Value() + '|' + ReadSourceLHost(Pg, 145679981));
        Note('WideLabel', Pg.Rows.WideLabel.Value() + '|' + ReadSourceLHost(Pg, 2008062029));
        Pg.Close();
        Expect('VarText', '0|0');
        Expect('VarCode', '0|0');
        Expect('VarInt', '5|5');
        Expect('VarDec', '1.50|1.50');
        Expect('VarBool', '0|0');
        Expect('VarDay', '0|0');
        Expect('VarBig', '0|0');
        Expect('VarOpt', '1|1');
        Expect('VarAt', '0|0');
        Expect('VarStamp', '0|0');
        Expect('VarGuid', '0|0');
        Expect('VarKind', '1|1');
        Expect('VarSpan', '0|0');
        Expect('LabelText', 'Info|Info');
        Expect('FlowText', '0|0');
        Expect('FlowFlag', '0|0');
        Expect('FlowCount', '1|1');
        Expect('DozenKind', '12|12');
        Expect('TopKind', '999|999');
        Expect('BigKind', '999+|999+');
        Expect('Int12', '12|12');
        Expect('Int999', '999|999');
        Expect('Int1000', '999+|999+');
        Expect('IntMillion', '999+|999+');
        Expect('IntMinus5', '-5|-5');
        Expect('IntMinus99', '-99|-99');
        Expect('IntMinus100', '999+|999+');
        Expect('IntMinus999', '999+|999+');
        Expect('IntMinus1000', '999+|999+');
        Expect('WideVarText', '0|0');
        Expect('WideVarCode', '0|0');
        Expect('WideVarInt', '5|5');
        Expect('WideVarDec', '1.50|1.50');
        Expect('WideVarBool', '0|0');
        Expect('WideFlowText', '0|0');
        Expect('WideInt999', '999|999');
        Expect('WideInt1000', '999+|999+');
        Expect('WideIntMinus1000', '999+|999+');
        Expect('WideLabel', 'Info|Info');
    end;

    [Test]
    procedure CueSourcesListPartOfCard_ExpressionByName()
    var
        Pg: TestPage "LT GFI Cue Source Host";
    begin
        Initialize();
        Pg.OpenView();
        Note('ExprText', Pg.Rows.ExprText.Value());
        Pg.Close();
        Expect('ExprText', '0');
    end;

    [Test]
    procedure CueSourcesListPartOfCard_ExpressionById()
    var
        Pg: TestPage "LT GFI Cue Source Host";
    begin
        Initialize();
        Pg.OpenView();
        Note('ExprText', ReadSourceLHost(Pg, 1605672858));
        Pg.Close();
        Expect('ExprText', '0');
    end;

    // The Integers by their names alone: the runner refuses the other types there.
    [Test]
    procedure CueSourcesListPartOfCard_IntegersByName()
    var
        Pg: TestPage "LT GFI Cue Source Host";
    begin
        Initialize();
        Pg.OpenView();
        Note('Int12', Pg.Rows.Int12.Value());
        Note('Int999', Pg.Rows.Int999.Value());
        Note('Int1000', Pg.Rows.Int1000.Value());
        Note('IntMillion', Pg.Rows.IntMillion.Value());
        Note('IntMinus5', Pg.Rows.IntMinus5.Value());
        Note('IntMinus99', Pg.Rows.IntMinus99.Value());
        Note('IntMinus100', Pg.Rows.IntMinus100.Value());
        Note('IntMinus999', Pg.Rows.IntMinus999.Value());
        Note('IntMinus1000', Pg.Rows.IntMinus1000.Value());
        Pg.Close();
        Expect('Int12', '12');
        Expect('Int999', '999');
        Expect('Int1000', '999+');
        Expect('IntMillion', '999+');
        Expect('IntMinus5', '-5');
        Expect('IntMinus99', '-99');
        Expect('IntMinus100', '999+');
        Expect('IntMinus999', '999+');
        Expect('IntMinus1000', '999+');
    end;

    // An Integer in a cuegroup in the other places, by its name.
    [Test]
    procedure CueInteger_OnListPlus()
    var
        Pg: TestPage "LT GFI On ListPlus";
    begin
        Initialize();
        Pg.OpenView();
        Note('Int999', Pg.Int999.Value());
        Note('Int1000', Pg.Int1000.Value());
        Note('IntMinus100', Pg.IntMinus100.Value());
        Pg.Close();
        Expect('Int999', '999');
        Expect('Int1000', '999+');
        Expect('IntMinus100', '999+');
    end;

    [Test]
    procedure CueInteger_OnNavigatePage()
    var
        Pg: TestPage "LT GFI On NavigatePage";
    begin
        Initialize();
        Pg.OpenView();
        Note('Int999', Pg.Int999.Value());
        Note('Int1000', Pg.Int1000.Value());
        Note('IntMinus100', Pg.IntMinus100.Value());
        Pg.Close();
        Expect('Int999', '999');
        Expect('Int1000', '999+');
        Expect('IntMinus100', '999+');
    end;

    [Test]
    procedure CueInteger_OnStandardDialog()
    var
        Pg: TestPage "LT GFI On StandardDialog";
    begin
        Initialize();
        Pg.OpenView();
        Note('Int999', Pg.Int999.Value());
        Note('Int1000', Pg.Int1000.Value());
        Note('IntMinus100', Pg.IntMinus100.Value());
        Pg.Close();
        Expect('Int999', '999');
        Expect('Int1000', '999+');
        Expect('IntMinus100', '999+');
    end;

    [Test]
    procedure CueInteger_OnConfirmationDialog()
    var
        Pg: TestPage "LT GFI On ConfirmationDialog";
    begin
        Initialize();
        Pg.OpenView();
        Note('Int999', Pg.Int999.Value());
        Note('Int1000', Pg.Int1000.Value());
        Note('IntMinus100', Pg.IntMinus100.Value());
        Pg.Close();
        Expect('Int999', '999');
        Expect('Int1000', '999+');
        Expect('IntMinus100', '999+');
    end;

    [Test]
    procedure CueInteger_OnNoPageType()
    var
        Pg: TestPage "LT GFI On NoPageType";
    begin
        Initialize();
        Pg.OpenView();
        Note('Int999', Pg.Int999.Value());
        Note('Int1000', Pg.Int1000.Value());
        Note('IntMinus100', Pg.IntMinus100.Value());
        Pg.Close();
        Expect('Int999', '999');
        Expect('Int1000', '999+');
        Expect('IntMinus100', '999+');
    end;

    [Test]
    procedure CueInteger_InCardPartOfDocument()
    var
        Pg: TestPage "LT GFI In Document";
    begin
        Initialize();
        Pg.OpenView();
        Note('Int999', Pg.CardLines.Int999.Value());
        Note('Int1000', Pg.CardLines.Int1000.Value());
        Note('IntMinus100', Pg.CardLines.IntMinus100.Value());
        Pg.Close();
        Expect('Int999', '999');
        Expect('Int1000', '999+');
        Expect('IntMinus100', '999+');
    end;

    [Test]
    procedure CueInteger_InListPartOfDocument()
    var
        Pg: TestPage "LT GFI In Document";
    begin
        Initialize();
        Pg.OpenView();
        Note('Int999', Pg.ListLines.Int999.Value());
        Note('Int1000', Pg.ListLines.Int1000.Value());
        Note('IntMinus100', Pg.ListLines.IntMinus100.Value());
        Pg.Close();
        Expect('Int999', '999');
        Expect('Int1000', '999+');
        Expect('IntMinus100', '999+');
    end;

    [Test]
    procedure CueInteger_InCardPartOfList()
    var
        Pg: TestPage "LT GFI In List";
    begin
        Initialize();
        Pg.OpenView();
        Note('Int999', Pg.CardLines.Int999.Value());
        Note('Int1000', Pg.CardLines.Int1000.Value());
        Note('IntMinus100', Pg.CardLines.IntMinus100.Value());
        Pg.Close();
        Expect('Int999', '999');
        Expect('Int1000', '999+');
        Expect('IntMinus100', '999+');
    end;

    [Test]
    procedure CueInteger_InListPartOfList()
    var
        Pg: TestPage "LT GFI In List";
    begin
        Initialize();
        Pg.OpenView();
        Note('Int999', Pg.ListLines.Int999.Value());
        Note('Int1000', Pg.ListLines.Int1000.Value());
        Note('IntMinus100', Pg.ListLines.IntMinus100.Value());
        Pg.Close();
        Expect('Int999', '999');
        Expect('Int1000', '999+');
        Expect('IntMinus100', '999+');
    end;

    [Test]
    procedure CueInteger_InCardPartOfListPlus()
    var
        Pg: TestPage "LT GFI In ListPlus";
    begin
        Initialize();
        Pg.OpenView();
        Note('Int999', Pg.CardLines.Int999.Value());
        Note('Int1000', Pg.CardLines.Int1000.Value());
        Note('IntMinus100', Pg.CardLines.IntMinus100.Value());
        Pg.Close();
        Expect('Int999', '999');
        Expect('Int1000', '999+');
        Expect('IntMinus100', '999+');
    end;

    [Test]
    procedure CueInteger_InListPartOfListPlus()
    var
        Pg: TestPage "LT GFI In ListPlus";
    begin
        Initialize();
        Pg.OpenView();
        Note('Int999', Pg.ListLines.Int999.Value());
        Note('Int1000', Pg.ListLines.Int1000.Value());
        Note('IntMinus100', Pg.ListLines.IntMinus100.Value());
        Pg.Close();
        Expect('Int999', '999');
        Expect('Int1000', '999+');
        Expect('IntMinus100', '999+');
    end;

    [Test]
    procedure CueInteger_InCardPartOfWorksheet()
    var
        Pg: TestPage "LT GFI In Worksheet";
    begin
        Initialize();
        Pg.OpenView();
        Note('Int999', Pg.CardLines.Int999.Value());
        Note('Int1000', Pg.CardLines.Int1000.Value());
        Note('IntMinus100', Pg.CardLines.IntMinus100.Value());
        Pg.Close();
        Expect('Int999', '999');
        Expect('Int1000', '999+');
        Expect('IntMinus100', '999+');
    end;

    [Test]
    procedure CueInteger_InListPartOfWorksheet()
    var
        Pg: TestPage "LT GFI In Worksheet";
    begin
        Initialize();
        Pg.OpenView();
        Note('Int999', Pg.ListLines.Int999.Value());
        Note('Int1000', Pg.ListLines.Int1000.Value());
        Note('IntMinus100', Pg.ListLines.IntMinus100.Value());
        Pg.Close();
        Expect('Int999', '999');
        Expect('Int1000', '999+');
        Expect('IntMinus100', '999+');
    end;

    [Test]
    procedure CueInteger_InCardPartOfNavigatePage()
    var
        Pg: TestPage "LT GFI In NavigatePage";
    begin
        Initialize();
        Pg.OpenView();
        Note('Int999', Pg.CardLines.Int999.Value());
        Note('Int1000', Pg.CardLines.Int1000.Value());
        Note('IntMinus100', Pg.CardLines.IntMinus100.Value());
        Pg.Close();
        Expect('Int999', '999');
        Expect('Int1000', '999+');
        Expect('IntMinus100', '999+');
    end;

    [Test]
    procedure CueInteger_InListPartOfNavigatePage()
    var
        Pg: TestPage "LT GFI In NavigatePage";
    begin
        Initialize();
        Pg.OpenView();
        Note('Int999', Pg.ListLines.Int999.Value());
        Note('Int1000', Pg.ListLines.Int1000.Value());
        Note('IntMinus100', Pg.ListLines.IntMinus100.Value());
        Pg.Close();
        Expect('Int999', '999');
        Expect('Int1000', '999+');
        Expect('IntMinus100', '999+');
    end;

}
