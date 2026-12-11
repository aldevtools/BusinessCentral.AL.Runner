// Another app's extension of the table, no `modify`, and its own nl-NL file.
tableextension 52020 "NB 4A Dep SIH Ext" extends "Sales Invoice Header"
{
    fields
    {
        field(52020; "NB 4A Dep Field"; Text[30]) { Caption = 'Dep'; DataClassification = CustomerContent; }
    }
}
