reportextension 72500 "G8 Ext F4" extends "G8 Report 4"
{
    dataset
    {
        modify(Row)
        {
            trigger OnBeforePreDataItem() var Log: Codeunit "G8 Log"; begin Log.Add('F4'); end;
        }
    }
}
