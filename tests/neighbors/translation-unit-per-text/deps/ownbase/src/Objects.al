// The de-DE file of this app is regular and has units of `Two` and `Mb` only.
enum 52180 "TUT Own Base Enum"
{
    Extensible = true;

    value(0; One) { Caption = 'Own base one'; }
    value(1; Two) { Caption = 'Own base two'; }
}

// The de-AT file of this app has a unit of `Ma`.
enum 52181 "TUT Own Sibling Enum"
{
    value(0; Ma) { Caption = 'Sibling one'; }
    value(1; Mb) { Caption = 'Sibling two'; }
}

table 52180 "TUT Own Base Row"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Plain; Text[30]) { Caption = 'Own base plain'; }
        field(3; Changed; Text[30]) { Caption = 'Own base changed'; }
    }
    keys { key(PK; "Entry No.") { } }
}
