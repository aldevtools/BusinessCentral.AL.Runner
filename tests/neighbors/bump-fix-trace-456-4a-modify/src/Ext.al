// A `modify` of the caption of the field another app's extension adds.
tableextension 52002 "NB 4A Modify SIH Ext" extends "Sales Invoice Header"
{
    fields
    {
        modify("R7144 SIH Payment ID") { Caption = 'Pay'; }
    }
}
