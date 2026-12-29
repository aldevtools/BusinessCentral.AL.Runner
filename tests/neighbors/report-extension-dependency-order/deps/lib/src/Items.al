reportextension 61870 "NB Lib Start" extends "NB Start"
{
    dataset
    {
        addlast(Line)
        {
            dataitem(Itm; Integer)
            {
                DataItemTableView = where(Number = filter(1 .. 3));
                trigger OnAfterGetRecord()
                begin
                    Log.Add('o' + Format(Itm.Number));
                end;
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

reportextension 61871 "NB Lib Data" extends "NB Data"
{
    dataset
    {
        addlast(Line)
        {
            dataitem(Itm; Integer)
            {
                DataItemTableView = where(Number = filter(1 .. 2));
                column(N; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Log.Add('o' + Format(Itm.Number));
                end;
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

reportextension 61872 "NB Lib Skip" extends "NB Skip"
{
    dataset
    {
        addlast(Line)
        {
            dataitem(Itm; Integer)
            {
                DataItemTableView = where(Number = filter(1 .. 3));
                column(N; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Log.Add('o' + Format(Itm.Number));
                end;

                dataitem(Sub; Integer)
                {
                    DataItemTableView = where(Number = const(1));
                    column(S; Number) { }
                    trigger OnAfterGetRecord()
                    begin
                        Log.Add('s');
                    end;
                }
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

reportextension 61873 "NB Lib Break" extends "NB Break"
{
    dataset
    {
        addlast(Line)
        {
            dataitem(Itm; Integer)
            {
                DataItemTableView = where(Number = filter(1 .. 3));
                column(N; Number) { }
                trigger OnPreDataItem()
                begin
                    Log.Add('o<');
                end;

                trigger OnAfterGetRecord()
                begin
                    Log.Add('o' + Format(Itm.Number));
                end;

                trigger OnPostDataItem()
                begin
                    Log.Add('o>');
                end;
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

reportextension 61874 "NB Lib First" extends "NB First"
{
    dataset
    {
        addfirst(Head)
        {
            dataitem(Itm; Integer)
            {
                DataItemTableView = where(Number = filter(1 .. 2));
                column(N; Number) { }
                trigger OnAfterGetRecord()
                begin
                    Log.Add('o' + Format(Itm.Number));
                end;
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}
