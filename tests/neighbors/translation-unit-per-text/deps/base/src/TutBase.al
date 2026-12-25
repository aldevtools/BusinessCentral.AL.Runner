// The app without a translation file: the app under test extends its table and its enums.
table 52130 "TUT Base Row"
{
    Caption = 'Base row caption';

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Plain; Text[30]) { Caption = 'Base plain caption'; }
    }
    keys { key(PK; "Entry No.") { } }
}

enum 52130 "TUT Base Enum"
{
    Extensible = true;

    value(0; One) { Caption = 'Base one'; }
}

enum 52131 "TUT Base Enum Unit"
{
    Extensible = true;

    value(0; One) { Caption = 'Base unit one'; }
}

table 52132 "TUT Empty Base Row"
{
    Caption = 'Empty base row caption';

    fields { field(1; "Entry No."; Integer) { } field(2; Plain; Text[30]) { Caption = 'Empty base plain'; } field(3; Changed; Text[30]) { Caption = 'Empty base changed'; } }
    keys { key(PK; "Entry No.") { } }
}

table 52133 "TUT Two Ext Row"
{
    fields { field(1; "Entry No."; Integer) { } }
    keys { key(PK; "Entry No.") { } }
}

page 52135 "TUT Cap None Card"
{
    PageType = Card;
    SourceTable = "TUT Base Row";
    Caption = 'Cap none card caption';

    layout { area(Content) { field(Plain; Rec.Plain) { ApplicationArea = All; } } }
}

page 52133 "TUT Own Cap Card"
{
    PageType = Card;
    SourceTable = "TUT Base Row";
    Caption = 'Own cap card caption';

    layout { area(Content) { field(Plain; Rec.Plain) { ApplicationArea = All; } } }
}

page 52137 "TUT Unit Cap Card"
{
    PageType = Card;
    SourceTable = "TUT Base Row";
    Caption = 'Unit cap card caption';
}

page 52134 "TUT Two Cap Card"
{
    PageType = Card;
    SourceTable = "TUT Base Row";
    Caption = 'Two cap card caption';

    layout { area(Content) { field("Entry No."; Rec."Entry No.") { ApplicationArea = All; } } }
}

page 52138 "TUT Close Card"
{
    PageType = Card;
    SourceTable = "TUT Base Row";

    layout { area(Content) { field("Entry No."; Rec."Entry No.") { ApplicationArea = All; } } }

    trigger OnNextRecord(Steps: Integer): Integer
    begin
        Error('next failed');
    end;
}

page 52139 "TUT Unread Ext Card"
{
    PageType = Card;
    SourceTable = "TUT Base Row";
    Caption = 'Unread ext card';
}
