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

tableextension 52002 "NB 4A Second SIH Ext" extends "Sales Invoice Header"
{
    fields
    {
        field(52002; "NB 4A Second Field"; Text[30]) { Caption = 'Second'; DataClassification = CustomerContent; }
    }
}
