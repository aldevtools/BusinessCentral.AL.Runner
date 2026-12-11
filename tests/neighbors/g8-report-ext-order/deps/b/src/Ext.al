reportextension 72300 "G8 Ext B1" extends "G8 Report 1"
{
    dataset
    {
        modify(Row)
        {
            trigger OnBeforePreDataItem() var Log: Codeunit "G8 Log"; begin Log.Add('B1'); end;
        }
    }
}
reportextension 72301 "G8 Ext B2" extends "G8 Report 2"
{
    dataset
    {
        modify(Row)
        {
            trigger OnBeforePreDataItem() var Log: Codeunit "G8 Log"; begin Log.Add('B2'); end;
        }
    }
}
reportextension 72302 "G8 Ext B3a" extends "G8 Report 3"
{
    dataset
    {
        modify(Row)
        {
            trigger OnBeforePreDataItem() var Log: Codeunit "G8 Log"; begin Log.Add('B3a'); end;
        }
    }
}
reportextension 72303 "G8 Ext B3b" extends "G8 Report 3"
{
    dataset
    {
        modify(Row)
        {
            trigger OnBeforePreDataItem() var Log: Codeunit "G8 Log"; begin Log.Add('B3b'); end;
        }
    }
}
