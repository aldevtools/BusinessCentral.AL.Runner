table 130440 "NB LEF Row"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Name; Text[50]) { }
        field(3; Amount; Decimal) { }
        field(4; Line; Integer) { }
    }
    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 130442 "NB LEF Removed Key"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; Kind; Option) { OptionMembers = " ",One; }
    }
    keys
    {
        key(PK; "Code") { Clustered = true; }
        key(Old; Kind) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
    }
}

table 130443 "NB LEF Removed By Ext"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
    }
    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

tableextension 130444 "NB LEF Removed Ext" extends "NB LEF Removed By Ext"
{
    fields
    {
        field(130444; "Old Field"; Integer) { }
    }
    keys
    {
        key(Old; "Old Field") { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
    }
}

table 130446 "NB LEF No Keys"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
    }
}

tableextension 130447 "NB LEF No Keys Ext" extends "NB LEF No Keys"
{
    fields
    {
        field(130447; "Old Field"; Integer) { }
    }
    keys
    {
        key(Old; "Old Field") { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
    }
}
