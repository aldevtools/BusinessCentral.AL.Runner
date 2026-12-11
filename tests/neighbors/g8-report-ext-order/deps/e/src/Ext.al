reportextension 72200 "G8 Ext E1" extends "G8 Report 1"
{
    dataset
    {
        modify(Row)
        {
            trigger OnBeforePreDataItem() var Log: Codeunit "G8 Log"; begin Log.Add('E1'); end;
        }
    }
}
reportextension 72201 "G8 Ext E4a" extends "G8 Report 4"
{
    dataset
    {
        modify(Row)
        {
            trigger OnBeforePreDataItem() var Log: Codeunit "G8 Log"; begin Log.Add('E4a'); end;
        }
    }
}
reportextension 72202 "G8 Ext E4b" extends "G8 Report 4"
{
    dataset
    {
        modify(Row)
        {
            trigger OnBeforePreDataItem() var Log: Codeunit "G8 Log"; begin Log.Add('E4b'); end;
        }
    }
}
