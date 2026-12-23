table 51850 "TCO One Ext"
{
    Caption = 'TCO One Ext';
    fields
    {
        field(1; "No."; Code[20]) { }
    }
    keys
    {
        key(PK; "No.") { }
    }
}

tableextension 51860 "TCO One Ext Ext" extends "TCO One Ext"
{
    fields
    {
        field(51860; Note51860; Text[30]) { }
    }
}

table 51851 "TCO One No Field"
{
    Caption = 'TCO One No Field';
    fields
    {
        field(1; "No."; Code[20]) { }
    }
    keys
    {
        key(PK; "No.") { }
    }
}

tableextension 51861 "TCO One No Field Ext" extends "TCO One No Field"
{
}

table 51852 "TCO Two Ext"
{
    Caption = 'TCO Two Ext';
    fields
    {
        field(1; "No."; Code[20]) { }
    }
    keys
    {
        key(PK; "No.") { }
    }
}

tableextension 51862 "TCO Two Ext A" extends "TCO Two Ext"
{
    fields
    {
        field(51862; NoteA; Text[30]) { }
    }
}

tableextension 51863 "TCO Two Ext B" extends "TCO Two Ext"
{
}

table 51853 "TCO Plain"
{
    Caption = 'TCO Plain';
    fields
    {
        field(1; "No."; Code[20]) { }
    }
    keys
    {
        key(PK; "No.") { }
    }
}
