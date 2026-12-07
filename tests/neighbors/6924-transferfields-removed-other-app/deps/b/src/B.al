// App B (depends on app A): a removed field of a table extension of app A's table.
tableextension 50540 "NXA B Ext Src" extends "NXA A Ext Src"
{
    fields
    {
        field(50540; "B Removed Flag"; Boolean) { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
    }
}
