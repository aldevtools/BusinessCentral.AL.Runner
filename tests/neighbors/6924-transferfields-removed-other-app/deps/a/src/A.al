// App A: tables whose field 2 is declared ObsoleteState = Removed, and a plain table that app B and the main app extend.
table 50530 "NXA A Src Bool"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Boolean) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50531 "NXA A Src Int"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Integer) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50532 "NXA A Src Code"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Code[20]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

// App B and the main app each add a removed Boolean field to this table.
table 50533 "NXA A Ext Src"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

// A live Boolean field with the number of app B's removed extension field, in a table of app A.
table 50534 "NXA A Tgt Ext No"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(50540; Flag; Boolean) { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50535 "NXA A Tgt Removed"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Boolean) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

