// What the run inside a vetoed RunRequestPage does, and what it leaves behind.
table 61030 "QPR Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Code[10]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(K2; Name) { }
    }
}

report 61030 "QPR Steps"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(Row; "QPR Row")
        {
            trigger OnPreDataItem()
            begin
                State.Log('k=' + Row.CurrentKey());
                Filters('item');
            end;

            trigger OnAfterGetRecord()
            begin
                State.Log(Format(Row.Id));
                if State.Form() = 'quit' then
                    CurrReport.Quit();
            end;
        }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(ChoiceCtl; Choice) { ApplicationArea = All; }
            }
        }

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        begin
            exit(false);
        end;
    }

    trigger OnPreReport()
    begin
        if State.Form() = 'quit-pre' then
            CurrReport.Quit();
        if State.Form() = 'language' then
            CurrReport.Language := 1031;
        if State.Form() in ['language', 'variable'] then
            State.Log(Format(CurrReport.Language()));
        Filters('pre');
    end;

    trigger OnPostReport()
    begin
        State.Log('Post');
        Filters('post');
    end;

    var
        State: Codeunit "QPE State";
        Choice: Text;

    local procedure Filters(Place: Text)
    begin
        case State.Form() of
            'range-' + Place:
                Row.SetRange(Id, 1);
            'group2-' + Place:
                begin
                    Row.FilterGroup(2);
                    Row.SetRange(Id, 1);
                    Row.FilterGroup(0);
                end;
            'key-' + Place:
                Row.SetCurrentKey(Name);
        end;
    end;
}

report 61031 "QPR Snapshot"
{
    ProcessingOnly = true;
    TransactionType = Snapshot;

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(ChoiceCtl; Choice) { ApplicationArea = All; }
            }
        }

        trigger OnInit()
        begin
            if State.Form() = 'init' then
                State.AddRow(6);
        end;

        trigger OnOpenPage()
        begin
            if State.Form() = 'page' then
                State.AddRow(7);
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        begin
            exit(false);
        end;
    }

    trigger OnPreReport()
    begin
        State.Log('Pre');
        if State.Form() = 'report' then
            State.AddRow(8);
    end;

    var
        State: Codeunit "QPE State";
        Choice: Text;
}

// A data item of a report extension has no cell.
report 61033 "QPR Added"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(Row; "QPR Row") { }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(ChoiceCtl; Choice) { ApplicationArea = All; }
            }
        }

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        begin
            exit(false);
        end;
    }

    var
        Choice: Text;
}

reportextension 61033 "QPR Added Ext" extends "QPR Added"
{
    dataset
    {
        addlast(Row)
        {
            dataitem(Second; "QPR Row") { }
        }
    }
}

// The nested data item has no cell.
report 61032 "QPR Nested"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(Outer; "QPR Row")
        {
            dataitem(Inner; "QPR Row")
            {
                DataItemLink = Id = field(Id);

                trigger OnAfterGetRecord()
                var
                    State: Codeunit "QPE State";
                begin
                    State.Log(Format(Inner.Id));
                end;
            }
        }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(ChoiceCtl; Choice) { ApplicationArea = All; }
            }
        }

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        begin
            exit(false);
        end;
    }

    var
        Choice: Text;
}
