tableextension 50850 "NFI Ext Of App Two" extends "NFI Base Two Exts"
{
    fields
    {
        field(50852; "NFI Two B"; Integer) { }
        field(50851; "NFI Two A"; Integer) { }
    }

    keys
    {
        key(ByTwoA; "NFI Two A") { }
    }
}
