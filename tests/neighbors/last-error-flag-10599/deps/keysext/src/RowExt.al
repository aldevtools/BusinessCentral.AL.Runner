tableextension 130448 "NB LEF Dep Row Ext" extends "NB LEF Dep Row"
{
    fields
    {
        field(130448; "Old Field"; Integer) { }
    }
    keys
    {
        key(Old; "Old Field") { ObsoleteState = Removed; ObsoleteReason = 'x'; ObsoleteTag = '1.0'; }
    }
}
