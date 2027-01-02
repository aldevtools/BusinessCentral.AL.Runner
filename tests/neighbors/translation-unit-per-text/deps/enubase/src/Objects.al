// This app ships an en-US file and no other one.
enum 52160 "TUT Enu Base Enum"
{
    Extensible = true;

    value(0; One) { Caption = 'Enu base one'; }
}

enum 52161 "TUT Enu Base Enum 2"
{
    Extensible = true;

    value(0; One) { Caption = 'Enu base two'; }
}

tableextension 52160 "TUT Two Ext Row E1" extends "TUT Two Ext Row"
{
    fields { field(52160; Declared; Code[10]) { Caption = 'Declared by one'; } }
}
