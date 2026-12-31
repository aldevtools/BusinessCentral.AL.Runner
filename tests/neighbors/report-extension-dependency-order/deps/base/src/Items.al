report 61840 "NB Start"
{
    ProcessingOnly = true;
    dataset
    {
        dataitem(Head; Integer)
        {
            DataItemTableView = where(Number = const(1));
            dataitem(Line; Integer)
            {
                DataItemTableView = where(Number = const(1));
                trigger OnAfterGetRecord()
                begin
                    Log.Add('L');
                end;
            }
        }
    }
    var
        Log: Codeunit "NB Log";
}

report 61841 "NB Data"
{
    UsageCategory = None;
    dataset
    {
        dataitem(Head; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(HeadNo; Number) { }
            dataitem(Line; Integer)
            {
                DataItemTableView = where(Number = const(1));
                column(LineNo; Number) { }
            }
        }
    }
}

report 61842 "NB Skip"
{
    UsageCategory = None;
    dataset
    {
        dataitem(Head; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(HeadNo; Number) { }
            dataitem(Line; Integer)
            {
                DataItemTableView = where(Number = const(1));
                column(LineNo; Number) { }
            }
        }
    }
}

report 61843 "NB Break"
{
    UsageCategory = None;
    dataset
    {
        dataitem(Head; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(HeadNo; Number) { }
            dataitem(Line; Integer)
            {
                DataItemTableView = where(Number = const(1));
                column(LineNo; Number) { }
            }
        }
    }
}

report 61844 "NB First"
{
    UsageCategory = None;
    dataset
    {
        dataitem(Head; Integer)
        {
            DataItemTableView = where(Number = const(1));
            column(HeadNo; Number) { }
            dataitem(Line; Integer)
            {
                DataItemTableView = where(Number = const(1));
                column(LineNo; Number) { }
            }
        }
    }
}
