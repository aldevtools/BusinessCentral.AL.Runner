enum 78800 "FC Status"
{
    value(0; " ") { Caption = ' '; }
    value(1; Draft) { }
    value(2; Active) { }
    value(3; Closed) { }
    value(4; Archived) { }
}

table 78800 "FC Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; "Boolean Field"; Boolean) { }
        field(3; "Integer Field"; Integer) { }
        field(4; "BigInteger Field"; BigInteger) { }
        field(5; "Decimal Field"; Decimal) { }
        field(6; "Text Field"; Text[100]) { }
        field(7; "Code Field"; Code[20]) { }
        field(8; "Date Field"; Date) { }
        field(9; "Time Field"; Time) { }
        field(10; "DateTime Field"; DateTime) { }
        field(11; "Duration Field"; Duration) { }
        field(12; "Guid Field"; Guid) { }
        field(14; "Option Field"; Option) { OptionMembers = ,Draft,Active,Closed; }
        field(15; "Enum Field"; Enum "FC Status") { }
        field(21; "Named Option"; Option) { OptionMembers = " ","Größe","Level 1","A-1"; }
        field(20; "Integer Filter"; Integer) { FieldClass = FlowFilter; }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

tableextension 78800 "FC Row Ext" extends "FC Row"
{
    fields
    {
        field(78800; "Extension Date"; Date) { }
    }
}
