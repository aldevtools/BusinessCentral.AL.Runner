reportextension 61833 "NB Dep Start" extends "NB Start"
{
    dataset
    {
        modify(Itm)
        {
            RequestFilterFields = Number;
            trigger OnBeforePreDataItem()
            begin
                Log.Add('a');
            end;

            trigger OnAfterPreDataItem()
            begin
                Log.Add('b[' + Itm.GetFilters() + ']');
            end;

            trigger OnAfterAfterGetRecord()
            begin
                Log.Add('d');
            end;

            trigger OnAfterPostDataItem()
            begin
                Log.Add('f');
            end;
        }
    }
    var
        Log: Codeunit "NB Log";
}

reportextension 61834 "NB Dep Data" extends "NB Data"
{
    dataset
    {
        modify(Itm)
        {
            trigger OnAfterAfterGetRecord()
            begin
                Log.Add('d');
            end;
        }
    }
    var
        Log: Codeunit "NB Log";
}

reportextension 61835 "NB Dep Skip" extends "NB Skip"
{
    dataset
    {
        modify(Itm)
        {
            trigger OnBeforeAfterGetRecord()
            begin
                Log.Add('c' + Format(Itm.Number));
                if Itm.Number = 2 then
                    CurrReport.Skip();
                Log.Add('c-');
            end;

            trigger OnAfterAfterGetRecord()
            begin
                Log.Add('d');
            end;
        }
    }
    var
        Log: Codeunit "NB Log";
}

reportextension 61836 "NB Dep Break" extends "NB Break"
{
    dataset
    {
        modify(Itm)
        {
            trigger OnBeforePreDataItem()
            begin
                Log.Add('a');
                CurrReport.Break();
            end;

            trigger OnAfterPreDataItem()
            begin
                Log.Add('b');
            end;

            trigger OnBeforePostDataItem()
            begin
                Log.Add('e');
            end;

            trigger OnAfterPostDataItem()
            begin
                Log.Add('f');
            end;
        }
    }
    var
        Log: Codeunit "NB Log";
}

reportextension 61837 "NB Dep First" extends "NB First"
{
    dataset
    {
        modify(Itm)
        {
            trigger OnAfterAfterGetRecord()
            begin
                Log.Add('d');
            end;
        }
    }
    var
        Log: Codeunit "NB Log";
}
