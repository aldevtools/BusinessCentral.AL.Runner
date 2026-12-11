tableextension 52001 "LT R7144 SIH Ext" extends "Sales Invoice Header"
{
    fields
    {
        field(52001; "R7144 SIH Payment ID"; Text[30])
        {
            Caption = 'Payment ID';
            DataClassification = CustomerContent;
        }
    }
}
