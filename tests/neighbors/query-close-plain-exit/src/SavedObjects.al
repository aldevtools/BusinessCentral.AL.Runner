// SaveValues reports whose code sets a view on a data item that has not started for the last time yet. Each stored state has a
// report of its own: what one run stores stays for the next run of the same report.
table 61031 "QPS Row"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Grp; Code[10]) { }
        field(3; Amount; Integer) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(ByAmount; Amount) { }
    }
}

codeunit 61096 "QPS Log"
{
    SingleInstance = true;

    var
        Trace: Text;

    procedure Clear()
    begin
        Trace := '';
    end;

    procedure Log(Line: Text)
    begin
        Trace += Line + ';';
    end;

    procedure GetTrace(): Text
    begin
        exit(Trace);
    end;
}

report 61042 "QPS Earlier New"
{
    ProcessingOnly = true;
    UsageCategory = None;

    dataset
    {
        dataitem(First; Integer)
        {
            DataItemTableView = where(Number = const(1));

            trigger OnAfterGetRecord()
            begin
                Later.SetRange(Grp, 'X');
                Later.SetCurrentKey(Amount);
            end;
        }
        dataitem(Later; "QPS Row")
        {
            RequestFilterFields = "Entry No.";

            trigger OnPreDataItem()
            begin
                State.Log('pre[' + Later.GetFilters() + '|' + Later.CurrentKey() + ']');
            end;

            trigger OnAfterGetRecord()
            begin
                State.Log(Format(Later."Entry No."));
            end;
        }
    }

    requestpage
    {
        SaveValues = true;
    }

    var
        State: Codeunit "QPS Log";
}

report 61043 "QPS Earlier Kept"
{
    ProcessingOnly = true;
    UsageCategory = None;

    dataset
    {
        dataitem(First; Integer)
        {
            DataItemTableView = where(Number = const(1));

            trigger OnAfterGetRecord()
            begin
                Later.SetRange(Grp, 'X');
                Later.SetCurrentKey(Amount);
            end;
        }
        dataitem(Later; "QPS Row")
        {
            RequestFilterFields = "Entry No.";

            trigger OnPreDataItem()
            begin
                State.Log('pre[' + Later.GetFilters() + '|' + Later.CurrentKey() + ']');
            end;

            trigger OnAfterGetRecord()
            begin
                State.Log(Format(Later."Entry No."));
            end;
        }
    }

    requestpage
    {
        SaveValues = true;
    }

    var
        State: Codeunit "QPS Log";
}

report 61044 "QPS Nested New"
{
    ProcessingOnly = true;
    UsageCategory = None;

    dataset
    {
        dataitem(Par; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));

            dataitem(Child; "QPS Row")
            {
                RequestFilterFields = "Entry No.";

                trigger OnPreDataItem()
                begin
                    State.Log('pre' + Format(Par.Number) + '[' + Child.GetFilters() + '|' + Child.CurrentKey() + ']');
                    if Par.Number = 1 then begin
                        Child.SetRange(Grp, 'X');
                        Child.SetCurrentKey(Amount);
                    end;
                end;

                trigger OnAfterGetRecord()
                begin
                    State.Log(Format(Child."Entry No."));
                end;
            }
        }
    }

    requestpage
    {
        SaveValues = true;
    }

    var
        State: Codeunit "QPS Log";
}

report 61045 "QPS Nested Kept"
{
    ProcessingOnly = true;
    UsageCategory = None;

    dataset
    {
        dataitem(Par; Integer)
        {
            DataItemTableView = where(Number = filter(1 .. 2));

            dataitem(Child; "QPS Row")
            {
                RequestFilterFields = "Entry No.";

                trigger OnPreDataItem()
                begin
                    State.Log('pre' + Format(Par.Number) + '[' + Child.GetFilters() + '|' + Child.CurrentKey() + ']');
                    if Par.Number = 1 then begin
                        Child.SetRange(Grp, 'X');
                        Child.SetCurrentKey(Amount);
                    end;
                end;

                trigger OnAfterGetRecord()
                begin
                    State.Log(Format(Child."Entry No."));
                end;
            }
        }
    }

    requestpage
    {
        SaveValues = true;
    }

    var
        State: Codeunit "QPS Log";
}
