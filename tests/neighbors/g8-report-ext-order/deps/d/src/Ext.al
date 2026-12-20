reportextension 72400 "G8 Ext D1" extends "G8 Report 1"
{
    dataset
    {
        modify(Row)
        {
            trigger OnBeforePreDataItem() var Log: Codeunit "G8 Log"; begin Log.Add('D1'); end;
        }
    }
}
reportextension 72401 "G8 Ext D2" extends "G8 Report 2"
{
    dataset
    {
        modify(Row)
        {
            trigger OnBeforePreDataItem() var Log: Codeunit "G8 Log"; begin Log.Add('D2'); end;
        }
    }
}
reportextension 72402 "G8 Ext D3" extends "G8 Report 3"
{
    dataset
    {
        modify(Row)
        {
            trigger OnBeforePreDataItem() var Log: Codeunit "G8 Log"; begin Log.Add('D3'); end;
        }
    }
}
