// The main app (depends on apps A, B and C): live target fields, and the one-app tables.
table 50500 "NXA Tgt Bool"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Boolean) { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50501 "NXA Tgt Int"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Integer) { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50502 "NXA Tgt Code5"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Code[5]) { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50503 "NXA Tgt Code20"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Code[20]) { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50504 "NXA Tgt Code10"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Code[10]) { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50505 "NXA Tgt Ext No"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(50540; Flag; Boolean) { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50506 "NXA Tgt Main Ext No"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(50520; MainFlag; Boolean) { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50507 "NXA Src Bool"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Boolean) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50508 "NXA Src Live"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Boolean) { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

table 50509 "NXA Tgt Removed"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Boolean) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

// A removed field the main app adds to app A's table: the fields are of one app, the tables of two.
tableextension 50520 "NXA Main Ext Src" extends "NXA A Ext Src"
{
    fields
    {
        field(50520; "Main Removed Flag"; Boolean) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(50521; "Main Removed Int"; Integer) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
    }
}

// Live targets of the types.
table 50511 "NXA Tgt Dec"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Decimal) { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}
table 50512 "NXA Tgt Text30"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Text[30]) { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}
table 50513 "NXA Tgt Date"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Date) { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}
table 50514 "NXA Tgt DateTime"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; DateTime) { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}
table 50515 "NXA Tgt Option"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Option) { OptionMembers = None,Alpha,Beta; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}
table 50516 "NXA Tgt Enum"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Enum "NXA A Kind") { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

// Live fields the main app adds to host tables of app B and app C (a third app declares both fields).
tableextension 50521 "NXA Main Ext B Tgt" extends "NXA B Tgt Ext Host"
{
    fields { field(50521; "Main Live Int"; Integer) { } }
}

tableextension 50522 "NXA Main Ext C Tgt" extends "NXA C Tgt Ext Host"
{
    fields { field(50520; "Main Live Flag"; Boolean) { } }
}
