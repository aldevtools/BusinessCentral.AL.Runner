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


// Removed source fields of more types, and a live target of app A.
table 50536 "NXA A Src Dec"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Decimal) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}
table 50537 "NXA A Src Code10"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Code[10]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}
table 50538 "NXA A Src Text30"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Text[30]) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}
table 50539 "NXA A Src Date"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Date) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}
table 50560 "NXA A Src DateTime"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; DateTime) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}
table 50561 "NXA A Src Option"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Option) { OptionMembers = None,Alpha,Beta; ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}
enum 50562 "NXA A Kind" { Extensible = false; value(0; None) { } value(1; Alpha) { } value(2; Beta) { } }
table 50563 "NXA A Src Enum"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Enum "NXA A Kind") { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}
table 50564 "NXA A Tgt Int"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Integer) { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}
table 50565 "NXA A Tgt Bool"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Boolean) { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

// Tables of app A whose live target field is a field of an extension of app B (round 1 of PR 10431).
table 50566 "NXA A Ext Tgt"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}
table 50567 "NXA A Ext Tgt5"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

// A table whose primary key is the field with the number of the removed source field.
table 50568 "NXA A Tgt PkBool"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Boolean) { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; F2) { } }
}
