// Reports, and the data items this app's own report extensions add to them.
table 50800 "NB Row"
{
    fields { field(1; Kind; Code[10]) { } field(2; "No."; Integer) { } field(3; Data; Blob) { } }
    keys { key(PK; Kind, "No.") { } }
}

codeunit 50800 "NB Trace"
{
    SingleInstance = true;

    var
        Events: Text;
        CurrentMode: Text;

    procedure Push(Value: Text)
    begin
        if Events <> '' then
            Events += '|';
        Events += Value;
    end;

    procedure Read(): Text
    begin
        exit(Events);
    end;

    procedure Restart()
    begin
        Events := '';
        CurrentMode := '';
    end;

    /// <summary>The call the consumer's modify triggers make: its name, a blank and the trigger.</summary>
    procedure SetMode(NewMode: Text)
    begin
        CurrentMode := NewMode;
    end;

    procedure Mode(): Text
    begin
        exit(CurrentMode);
    end;
}

report 50800 "NB After"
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

reportextension 50820 "NB After Owner" extends "NB After"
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

report 50801 "NB Process"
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

reportextension 50821 "NB Process Owner" extends "NB Process"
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

report 50802 "NB Before"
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

reportextension 50822 "NB Before Owner" extends "NB Before"
{
    dataset
    {
        addbefore(Nested)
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

report 50803 "NB Before Modify"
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

reportextension 50823 "NB Before Modify Owner" extends "NB Before Modify"
{
    dataset
    {
        addbefore(Nested)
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

report 50804 "NB Item After"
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

reportextension 50824 "NB Item After Owner" extends "NB Item After"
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

report 50805 "NB Item Before"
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

reportextension 50825 "NB Item Before Owner" extends "NB Item Before"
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

report 50806 "NB Item Inside"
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

reportextension 50826 "NB Item Inside Owner" extends "NB Item Inside"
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

report 50807 "NB Filter Fields"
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

reportextension 50827 "NB Filter Fields Owner" extends "NB Filter Fields"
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

report 50808 "NB Two Modifies"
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

reportextension 50828 "NB Two Modifies Owner" extends "NB Two Modifies"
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

report 50809 "NB Child"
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

reportextension 50829 "NB Child Owner" extends "NB Child"
{
    dataset
    {
        addafter(Nested)
        {
            dataitem(Added; "NB Row")
            {
                DataItemTableView = where(Kind = const('ADD'));
                dataitem(AddedChild; "NB Row")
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

report 50810 "NB Parent"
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

reportextension 50830 "NB Parent Owner" extends "NB Parent"
{
    dataset
    {
        addafter(Nested)
        {
            dataitem(Added; "NB Row")
            {
                DataItemTableView = where(Kind = const('ADD'));
                dataitem(AddedChild; "NB Row")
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

report 50811 "NB Top"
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

reportextension 50831 "NB Top Owner" extends "NB Top"
{
    dataset
    {
        addafter(Root)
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

report 50812 "NB Temporary"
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

reportextension 50832 "NB Temporary Owner" extends "NB Temporary"
{
    dataset
    {
        addafter(Nested)
        {
            dataitem(Added; "NB Row")
            {
                DataItemTableView = where(Kind = const('ADD'));
                UseTemporary = true;

                trigger OnPreDataItem() begin Trace.Push('own.Pre'); end;
                trigger OnAfterGetRecord() begin Trace.Push('own.AGR'); end;
                trigger OnPostDataItem() begin Trace.Push('own.Post'); end;
            }
        }
    }

    var
        Trace: Codeunit "NB Trace";
}

report 50813 "NB Inverted Apart"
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

reportextension 50890 "NB Inverted Apart Owner" extends "NB Inverted Apart"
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

report 50814 "NB Inverted Item"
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

reportextension 50891 "NB Inverted Item Owner" extends "NB Inverted Item"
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
        modify(Nested)
        {
            trigger OnAfterAfterGetRecord() begin Trace.Push('owner.nested'); end;
        }
    }

    var
        Trace: Codeunit "NB Trace";
}

report 50815 "NB Inverted Anchor"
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

reportextension 50892 "NB Inverted Anchor Owner" extends "NB Inverted Anchor"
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

report 50816 "NB Inverted Trigger"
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

reportextension 50893 "NB Inverted Trigger Owner" extends "NB Inverted Trigger"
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

    trigger OnPreReport() begin Trace.Push('owner.PreReport'); end;

    var
        Trace: Codeunit "NB Trace";
}
