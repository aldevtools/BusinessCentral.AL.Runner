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
