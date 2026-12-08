// App B (depends on app A): a removed field of a table extension of app A's table.
tableextension 50540 "NXA B Ext Src" extends "NXA A Ext Src"
{
    fields
    {
        field(50540; "B Removed Flag"; Boolean) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
    }
}

// Removed source fields of app B, which depends on app A.
table 50541 "NXA B Src Int"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Integer) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}
table 50542 "NXA B Src Bool"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; F2; Boolean) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}

tableextension 50543 "NXA B Ext Tgt" extends "NXA A Ext Tgt"
{
    fields { field(50540; "B Flag"; Boolean) { } }
}

tableextension 50544 "NXA B Ext Tgt5" extends "NXA A Ext Tgt5"
{
    fields { field(50540; "B Flag5"; Code[5]) { } }
}

// Host tables of app B and app C that the main app extends with a live field.
table 50545 "NXA B Tgt Ext Host"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(9; Keep; Integer) { }
    }
    keys { key(PK; "No.") { } }
}
