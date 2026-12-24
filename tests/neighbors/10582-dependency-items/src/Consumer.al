// One report extension for each shape: what it does with a data item the other app's extension adds.
reportextension 50850 "NB After Consumer" extends "NB After"
{
    dataset
    {
        modify(Added)
        {
            trigger OnBeforePreDataItem() begin Trace.Push('BeforePre'); end;
            trigger OnAfterPreDataItem() begin Trace.Push('AfterPre'); end;
            trigger OnBeforeAfterGetRecord() begin Trace.Push('BeforeAGR'); end;
            trigger OnAfterAfterGetRecord() begin Trace.Push('AfterAGR'); end;
            trigger OnBeforePostDataItem() begin Trace.Push('BeforePost'); end;
            trigger OnAfterPostDataItem() begin Trace.Push('AfterPost'); end;
        }
        add(Added)
        {
            column(ExtraNo; Added."No.") { }
        }
    }

    var
        Trace: Codeunit "NB Trace";
}

reportextension 50851 "NB Process Consumer" extends "NB Process"
{
    dataset
    {
        modify(Added)
        {
            trigger OnBeforePreDataItem() begin Trace.Push('BeforePre'); end;
            trigger OnAfterPreDataItem() begin Trace.Push('AfterPre'); end;
            trigger OnBeforeAfterGetRecord() begin Trace.Push('BeforeAGR'); end;
            trigger OnAfterAfterGetRecord() begin Trace.Push('AfterAGR'); end;
            trigger OnBeforePostDataItem() begin Trace.Push('BeforePost'); end;
            trigger OnAfterPostDataItem() begin Trace.Push('AfterPost'); end;
        }
    }

    var
        Trace: Codeunit "NB Trace";
}

reportextension 50852 "NB Before Consumer" extends "NB Before"
{
    dataset
    {
        add(Added)
        {
            column(ExtraNo; Added."No.") { }
        }
    }

    var
        Trace: Codeunit "NB Trace";
}

reportextension 50853 "NB Before Modify Consumer" extends "NB Before Modify"
{
    dataset
    {
        modify(Added)
        {
            trigger OnBeforePreDataItem() begin Trace.Push('BeforePre'); end;
            trigger OnAfterPreDataItem() begin Trace.Push('AfterPre'); end;
            trigger OnBeforeAfterGetRecord() begin Trace.Push('BeforeAGR'); end;
            trigger OnAfterAfterGetRecord() begin Trace.Push('AfterAGR'); end;
            trigger OnBeforePostDataItem() begin Trace.Push('BeforePost'); end;
            trigger OnAfterPostDataItem() begin Trace.Push('AfterPost'); end;
        }
    }

    var
        Trace: Codeunit "NB Trace";
}

reportextension 50854 "NB Item After Consumer" extends "NB Item After"
{
    dataset
    {
        addafter(Added)
        {
            dataitem(Extra; "NB Row")
            {
                DataItemTableView = where(Kind = const('NEST'));
            }
        }
    }

    var
        Trace: Codeunit "NB Trace";
}

reportextension 50855 "NB Item Before Consumer" extends "NB Item Before"
{
    dataset
    {
        addbefore(Added)
        {
            dataitem(Extra; "NB Row")
            {
                DataItemTableView = where(Kind = const('NEST'));
            }
        }
    }

    var
        Trace: Codeunit "NB Trace";
}

reportextension 50856 "NB Item Inside Consumer" extends "NB Item Inside"
{
    dataset
    {
        addlast(Added)
        {
            dataitem(Extra; "NB Row")
            {
                DataItemTableView = where(Kind = const('NEST'));
            }
        }
    }

    var
        Trace: Codeunit "NB Trace";
}

reportextension 50857 "NB Filter Fields Consumer" extends "NB Filter Fields"
{
    dataset
    {
        modify(Added)
        {
            RequestFilterFields = "No.";
            trigger OnBeforeAfterGetRecord() begin Trace.Push('BeforeAGR'); end;
        }
    }

    var
        Trace: Codeunit "NB Trace";
}

reportextension 50858 "NB Two Modifies Consumer" extends "NB Two Modifies"
{
    dataset
    {
        modify(Added)
        {
            trigger OnBeforeAfterGetRecord() begin Trace.Push('BeforeAGR'); end;
        }
        modify(Added)
        {
            trigger OnAfterAfterGetRecord() begin Trace.Push('AfterAGR'); end;
        }
    }

    var
        Trace: Codeunit "NB Trace";
}

reportextension 50859 "NB Child Consumer" extends "NB Child"
{
    dataset
    {
        modify(AddedChild)
        {
            trigger OnBeforeAfterGetRecord() begin Trace.Push('BeforeAGR'); end;
        }
    }

    var
        Trace: Codeunit "NB Trace";
}

reportextension 50860 "NB Parent Consumer" extends "NB Parent"
{
    dataset
    {
        modify(Added)
        {
            trigger OnBeforePreDataItem() begin Trace.Push('BeforePre'); end;
            trigger OnAfterPreDataItem() begin Trace.Push('AfterPre'); end;
            trigger OnBeforeAfterGetRecord() begin Trace.Push('BeforeAGR'); end;
            trigger OnAfterAfterGetRecord() begin Trace.Push('AfterAGR'); end;
            trigger OnBeforePostDataItem() begin Trace.Push('BeforePost'); end;
            trigger OnAfterPostDataItem() begin Trace.Push('AfterPost'); end;
        }
    }

    var
        Trace: Codeunit "NB Trace";
}

reportextension 50861 "NB Top Consumer" extends "NB Top"
{
    dataset
    {
        modify(Added)
        {
            trigger OnBeforePreDataItem() begin Trace.Push('BeforePre'); end;
            trigger OnAfterPreDataItem() begin Trace.Push('AfterPre'); end;
            trigger OnBeforeAfterGetRecord() begin Trace.Push('BeforeAGR'); end;
            trigger OnAfterAfterGetRecord() begin Trace.Push('AfterAGR'); end;
            trigger OnBeforePostDataItem() begin Trace.Push('BeforePost'); end;
            trigger OnAfterPostDataItem() begin Trace.Push('AfterPost'); end;
        }
    }

    var
        Trace: Codeunit "NB Trace";
}

reportextension 50862 "NB Temporary Consumer" extends "NB Temporary"
{
    dataset
    {
        modify(Added)
        {
            trigger OnBeforePreDataItem() begin Trace.Push('BeforePre'); end;
            trigger OnAfterPreDataItem() begin Trace.Push('AfterPre'); end;
            trigger OnBeforeAfterGetRecord() begin Trace.Push('BeforeAGR'); end;
            trigger OnAfterAfterGetRecord() begin Trace.Push('AfterAGR'); end;
            trigger OnBeforePostDataItem() begin Trace.Push('BeforePost'); end;
            trigger OnAfterPostDataItem() begin Trace.Push('AfterPost'); end;
        }
    }

    var
        Trace: Codeunit "NB Trace";
}

reportextension 50863 "NB Inverted Apart Consumer" extends "NB Inverted Apart"
{
    dataset
    {
        modify(Added)
        {
            trigger OnBeforePreDataItem() begin Trace.Push('BeforePre'); end;
            trigger OnAfterPreDataItem() begin Trace.Push('AfterPre'); end;
            trigger OnBeforeAfterGetRecord() begin Trace.Push('BeforeAGR'); end;
            trigger OnAfterAfterGetRecord() begin Trace.Push('AfterAGR'); end;
            trigger OnBeforePostDataItem() begin Trace.Push('BeforePost'); end;
            trigger OnAfterPostDataItem() begin Trace.Push('AfterPost'); end;
        }
    }

    var
        Trace: Codeunit "NB Trace";
}

reportextension 50864 "NB Inverted Item Consumer" extends "NB Inverted Item"
{
    dataset
    {
        modify(Added)
        {
            trigger OnBeforePreDataItem() begin Trace.Push('BeforePre'); end;
            trigger OnAfterPreDataItem() begin Trace.Push('AfterPre'); end;
            trigger OnBeforeAfterGetRecord() begin Trace.Push('BeforeAGR'); end;
            trigger OnAfterAfterGetRecord() begin Trace.Push('AfterAGR'); end;
            trigger OnBeforePostDataItem() begin Trace.Push('BeforePost'); end;
            trigger OnAfterPostDataItem() begin Trace.Push('AfterPost'); end;
        }
        modify(Nested)
        {
            trigger OnAfterAfterGetRecord() begin Trace.Push('nested'); end;
        }
    }

    var
        Trace: Codeunit "NB Trace";
}

reportextension 50865 "NB Inverted Anchor Consumer" extends "NB Inverted Anchor"
{
    dataset
    {
        modify(Added)
        {
            trigger OnBeforePreDataItem() begin Trace.Push('BeforePre'); end;
            trigger OnAfterPreDataItem() begin Trace.Push('AfterPre'); end;
            trigger OnBeforeAfterGetRecord() begin Trace.Push('BeforeAGR'); end;
            trigger OnAfterAfterGetRecord() begin Trace.Push('AfterAGR'); end;
            trigger OnBeforePostDataItem() begin Trace.Push('BeforePost'); end;
            trigger OnAfterPostDataItem() begin Trace.Push('AfterPost'); end;
        }
        addafter(Nested)
        {
            dataitem(Extra; "NB Row")
            {
                DataItemTableView = where(Kind = const('NEST'));
            }
        }
    }

    var
        Trace: Codeunit "NB Trace";
}

reportextension 50866 "NB Inverted Trigger Consumer" extends "NB Inverted Trigger"
{
    dataset
    {
        modify(Added)
        {
            trigger OnBeforePreDataItem() begin Trace.Push('BeforePre'); end;
            trigger OnAfterPreDataItem() begin Trace.Push('AfterPre'); end;
            trigger OnBeforeAfterGetRecord() begin Trace.Push('BeforeAGR'); end;
            trigger OnAfterAfterGetRecord() begin Trace.Push('AfterAGR'); end;
            trigger OnBeforePostDataItem() begin Trace.Push('BeforePost'); end;
            trigger OnAfterPostDataItem() begin Trace.Push('AfterPost'); end;
        }
    }

    trigger OnPreReport() begin Trace.Push('PreReport'); end;

    var
        Trace: Codeunit "NB Trace";
}
