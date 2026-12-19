table 51901 "TCO Foreign Base"
{
    Caption = 'TCO Foreign Base';
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No") { } }
}

table 51902 "TCO Mixed Base"
{
    Caption = 'TCO Mixed Base';
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No") { } }
}

tableextension 51910 "TCO Mixed Base Own Ext" extends "TCO Mixed Base"
{
}

table 51903 "TCO Two Foreign Base"
{
    Caption = 'TCO Two Foreign Base';
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No") { } }
}
