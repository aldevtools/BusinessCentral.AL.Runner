table 53520 "TCO Foreign Base"
{
    Caption = 'TCO Foreign Base';
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { } }
}

table 53521 "TCO Mixed Base"
{
    Caption = 'TCO Mixed Base';
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { } }
}

tableextension 53522 "TCO Mixed Base Own Ext" extends "TCO Mixed Base"
{
    fields { field(53522; Note53522; Text[30]) { } }
}

table 53523 "TCO Two Foreign Base"
{
    Caption = 'TCO Two Foreign Base';
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { } }
}

table 53500 "TCO Mixed Own First Base"
{
    Caption = 'TCO Mixed Own First Base';
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { } }
}

tableextension 53510 "TCO Mixed Own First Own Ext" extends "TCO Mixed Own First Base"
{
    fields { field(53510; Note53510; Text[30]) { } }
}

table 53501 "TCO Own And Two Foreign Base"
{
    Caption = 'TCO Own And Two Foreign Base';
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { } }
}

tableextension 53511 "TCO Own Two Foreign Own Ext" extends "TCO Own And Two Foreign Base"
{
    fields { field(53511; Note53511; Text[30]) { } }
}

table 53502 "TCO Three Own Ext Base"
{
    Caption = 'TCO Three Own Ext Base';
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { } }
}

tableextension 53512 "TCO Three Own Ext A" extends "TCO Three Own Ext Base"
{
    fields { field(53512; Note53512; Text[30]) { } }
}

tableextension 53513 "TCO Three Own Ext B" extends "TCO Three Own Ext Base"
{
    fields { field(53513; Note53513; Text[30]) { } }
}

tableextension 53514 "TCO Three Own Ext C" extends "TCO Three Own Ext Base"
{
    fields { field(53514; Note53514; Text[30]) { } }
}

table 53503 "TCO Three Foreign Two Apps"
{
    Caption = 'TCO Three Foreign Two Apps';
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { } }
}

table 53504 "TCO Four Foreign Two Apps Base"
{
    Caption = 'TCO Four Foreign Two Apps Base';
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { } }
}

table 53505 "TCO Three Foreign One App Base"
{
    Caption = 'TCO Three Foreign One App Base';
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { } }
}

table 53506 "TCO Two Apps Foreign First"
{
    Caption = 'TCO Two Apps Foreign First';
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { } }
}

table 53507 "TCO Two Apps Foreign Swap"
{
    Caption = 'TCO Two Apps Foreign Swap';
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { } }
}

table 53508 "TCO Mixed Two Foreign Base"
{
    Caption = 'TCO Mixed Two Foreign Base';
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { } }
}

tableextension 53515 "TCO Mixed Two Foreign Own Ext" extends "TCO Mixed Two Foreign Base"
{
    fields { field(53515; Note53515; Text[30]) { } }
}
