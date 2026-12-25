enum 50100 "Obs Xml Enum"
{
    value(0; Zero) { Caption = 'Nil'; }
    value(10; Ten) { Caption = 'The Ten'; }
}

table 50101 "Obs Xml Row"
{
    fields
    {
        field(1; PK; Integer) { }
        field(2; D; Date) { }
        field(3; O; Option) { OptionMembers = A,B,C; OptionCaption = 'x,y,z'; }
        field(4; Amt; Decimal) { DecimalPlaces = 2 : 5; }
        field(5; T; Text[30]) { }
    }
    keys { key(K; PK) { } }
}
