// One app: tables whose source field 3 is declared ObsoleteState = Removed and whose target field 3 is live. The Option's members are
// the enum's values (the shape of IC Outbox Transaction field 3 into Handled IC Outbox Trans. field 3, al-runner issue 10200).
enum 50700 "NOE Kind"
{
    value(0; " ") { }
    value(1; "Journal Line") { }
    value(2; "Sales Document") { }
    value(3; "Purchase Document") { }
}

enum 50701 "NOE Other Kind"
{
    value(0; " ") { }
    value(1; "Journal Line") { }
    value(2; "Other Document") { }
    value(3; "Purchase Document") { }
}

enum 50702 "NOE Extended Kind"
{
    value(0; " ") { }
    value(1; "Journal Line") { }
    value(2; "Sales Document") { }
    value(3; "Purchase Document") { }
}

enumextension 50703 "NOE Extended Kind Ext" extends "NOE Extended Kind"
{
    value(4; "Extra Document") { }
}

table 50700 "NOE OE Src"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(3; X3; Option) { OptionMembers = " ","Journal Line","Sales Document","Purchase Document"; ObsoleteState = Removed; ObsoleteReason = 'Neighbor: removed field'; ObsoleteTag = '29.0'; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50701 "NOE OE Tgt"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(3; X3; Enum "NOE Kind") { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50702 "NOE EO Src"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(3; X3; Enum "NOE Kind") { ObsoleteState = Removed; ObsoleteReason = 'Neighbor: removed field'; ObsoleteTag = '29.0'; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50703 "NOE EO Tgt"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(3; X3; Option) { OptionMembers = " ","Journal Line","Sales Document","Purchase Document"; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50704 "NOE OO Src"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(3; X3; Option) { OptionMembers = " ","Journal Line","Sales Document","Purchase Document"; ObsoleteState = Removed; ObsoleteReason = 'Neighbor: removed field'; ObsoleteTag = '29.0'; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50705 "NOE OO Tgt"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(3; X3; Option) { OptionMembers = " ","Journal Line","Sales Document","Purchase Document"; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50706 "NOE EE Src"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(3; X3; Enum "NOE Kind") { ObsoleteState = Removed; ObsoleteReason = 'Neighbor: removed field'; ObsoleteTag = '29.0'; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50707 "NOE EE Tgt"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(3; X3; Enum "NOE Kind") { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50708 "NOE OEDiffNames Src"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(3; X3; Option) { OptionMembers = " ","Journal Line","Sales Document","Purchase Document"; ObsoleteState = Removed; ObsoleteReason = 'Neighbor: removed field'; ObsoleteTag = '29.0'; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50709 "NOE OEDiffNames Tgt"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(3; X3; Enum "NOE Other Kind") { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50710 "NOE OEExt Src"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(3; X3; Option) { OptionMembers = " ","Journal Line","Sales Document","Purchase Document"; ObsoleteState = Removed; ObsoleteReason = 'Neighbor: removed field'; ObsoleteTag = '29.0'; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50711 "NOE OEExt Tgt"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(3; X3; Enum "NOE Extended Kind") { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}
