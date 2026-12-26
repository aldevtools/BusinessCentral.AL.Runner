// Reports for CurrReport.Break, Skip and Quit in the triggers of a modify, and for request page triggers of two apps.
report 50817 "NB Flow"
{
    ProcessingOnly = true;
    dataset
    {
        dataitem(Root; "NB Row")
        {
            DataItemTableView = where(Kind = const('ROOT'));
            column(RootNo; "No.") { }
            dataitem(Nested; "NB Row")
            {
                DataItemTableView = where(Kind = const('NEST'));
                column(NestedNo; "No.") { }
            }
        }
    }
}

reportextension 50833 "NB Flow Owner" extends "NB Flow"
{
    dataset
    {
        addafter(Nested)
        {
            dataitem(Added; "NB Row")
            {
                DataItemTableView = where(Kind = const('ADD'));

                trigger OnPreDataItem() begin Trace.Push('own.Pre'); end;
                trigger OnAfterGetRecord() begin Trace.Push('own.AGR'); end;
                trigger OnPostDataItem() begin Trace.Push('own.Post'); end;
            }
        }
    }

    var
        Trace: Codeunit "NB Trace";
}

report 50818 "NB Flow Child"
{
    ProcessingOnly = true;
    dataset
    {
        dataitem(Root; "NB Row")
        {
            DataItemTableView = where(Kind = const('ROOT'));
            column(RootNo; "No.") { }
            dataitem(Nested; "NB Row")
            {
                DataItemTableView = where(Kind = const('NEST'));
                column(NestedNo; "No.") { }
            }
        }
    }
}

reportextension 50834 "NB Flow Child Owner" extends "NB Flow Child"
{
    dataset
    {
        addafter(Nested)
        {
            dataitem(Added; "NB Row")
            {
                DataItemTableView = where(Kind = const('ADD'));

                dataitem(Kid; "NB Row")
                {
                    DataItemTableView = where(Kind = const('CHILD'));

                    trigger OnAfterGetRecord() begin Trace.Push('child.AGR'); end;
                }

                trigger OnPreDataItem() begin Trace.Push('own.Pre'); end;
                trigger OnAfterGetRecord() begin Trace.Push('own.AGR'); end;
                trigger OnPostDataItem() begin Trace.Push('own.Post'); end;
            }
        }
    }

    var
        Trace: Codeunit "NB Trace";
}

report 50820 "NB Flow Saved"
{
    dataset
    {
        dataitem(Root; "NB Row")
        {
            DataItemTableView = where(Kind = const('ROOT'));
            column(RootNo; "No.") { }
            dataitem(Nested; "NB Row")
            {
                DataItemTableView = where(Kind = const('NEST'));
                column(NestedNo; "No.") { }
            }
        }
    }
}

reportextension 50835 "NB Flow Saved Owner" extends "NB Flow Saved"
{
    dataset
    {
        addafter(Nested)
        {
            dataitem(Added; "NB Row")
            {
                DataItemTableView = where(Kind = const('ADD'));

                trigger OnPreDataItem() begin Trace.Push('own.Pre'); end;
                trigger OnAfterGetRecord() begin Trace.Push('own.AGR'); end;
                trigger OnPostDataItem() begin Trace.Push('own.Post'); end;
            }
        }
    }

    var
        Trace: Codeunit "NB Trace";
}

report 50819 "NB Inverted Page"
{
    dataset
    {
        dataitem(Root; "NB Row")
        {
            DataItemTableView = where(Kind = const('ROOT'));
            column(RootNo; "No.") { }
            dataitem(Nested; "NB Row")
            {
                DataItemTableView = where(Kind = const('NEST'));
                column(NestedNo; "No.") { }
            }
        }
    }
}

reportextension 50894 "NB Inverted Page Owner" extends "NB Inverted Page"
{
    dataset
    {
        addafter(Nested)
        {
            dataitem(Added; "NB Row")
            {
                DataItemTableView = where(Kind = const('ADD'));

                trigger OnPreDataItem() begin Trace.Push('own.Pre'); end;
                trigger OnAfterGetRecord() begin Trace.Push('own.AGR'); end;
                trigger OnPostDataItem() begin Trace.Push('own.Post'); end;
            }
        }
    }

    requestpage
    {
        trigger OnOpenPage() begin Trace.Push('owner.Open'); end;
    }

    var
        Trace: Codeunit "NB Trace";
}
