tableextension 52031 "LT R7144 SIH Ext" extends "Sales Invoice Header"
{
    fields
    {
        field(52031; "R7144 SIH Payment ID"; Text[30])
        {
            Caption = 'Payment ID';
            DataClassification = CustomerContent;
        }
    }
}
