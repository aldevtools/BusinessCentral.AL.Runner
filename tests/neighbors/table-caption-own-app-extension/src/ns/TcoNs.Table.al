namespace TCO.Ns;

table 51854 "TCO Ns Ext"
{
    Caption = 'TCO Ns Ext';
    fields
    {
        field(1; "No."; Code[20]) { }
    }
    keys
    {
        key(PK; "No.") { }
    }
}

tableextension 51864 "TCO Ns Ext Ext" extends "TCO Ns Ext"
{
    fields
    {
        field(51864; Note; Text[30]) { }
    }
}
