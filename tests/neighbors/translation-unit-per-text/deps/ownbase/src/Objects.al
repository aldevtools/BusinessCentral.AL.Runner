// The de-DE file of this app is regular and has no unit for the texts below.
enum 52180 "TUT Own Base Enum"
{
    Extensible = true;

    value(0; One) { Caption = 'Own base one'; }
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
