// Request pages whose OnQueryClosePage refuses the close, by report start form and by owner of the trigger.
report 61020 "QPV Report"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(Num; Integer)
        {
            trigger OnPreDataItem()
            begin
                FilterGroup(2);
                SetRange(Number, 1, 2);
                FilterGroup(0);
            end;

            trigger OnAfterGetRecord()
            var
                State: Codeunit "QPE State";
            begin
                State.Log('R');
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

        trigger OnQueryClosePage(CloseAction: Action) Ok: Boolean
        var
            State: Codeunit "QPE State";
        begin
            State.Log('Q');
            if State.Form() = 'clear' then begin
                Ok := true;
                Clear(Ok);
            end else
                exit(false);
        end;

        trigger OnClosePage()
        var
            State: Codeunit "QPE State";
        begin
            State.Log('C');
        end;
    }

    trigger OnPreReport()
    var
        State: Codeunit "QPE State";
    begin
        State.Log('Pre');
    end;

    trigger OnPostReport()
    var
        State: Codeunit "QPE State";
    begin
        State.Log('Post');
    end;

    var
        Choice: Text;
}

report 61021 "QPV No Items"
{
    ProcessingOnly = true;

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

report 61022 "QPV Ext Report"
{
    ProcessingOnly = true;

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(ChoiceCtl; Choice) { ApplicationArea = All; }
            }
        }

        trigger OnClosePage()
        var
            State: Codeunit "QPE State";
        begin
            State.Log('C');
        end;
    }

    trigger OnPreReport()
    var
        State: Codeunit "QPE State";
    begin
        State.Log('Pre');
    end;

    var
        Choice: Text;
}

reportextension 61022 "QPV Ext Report Ext" extends "QPV Ext Report"
{
    requestpage
    {
        trigger OnQueryClosePage(CloseAction: Action): Boolean
        var
            State: Codeunit "QPE State";
        begin
            State.Log('X');
            if State.Ext() = 'raise' then
                Error('query boom');
            exit(State.Ext() = 'yes');
        end;
    }
}

// Not processing-only: the veto is not measured there.
report 61023 "QPV Printing"
{
    requestpage
    {
        layout
        {
            area(Content)
            {
                field(ChoiceCtl; Choice) { ApplicationArea = All; }
            }
        }

        trigger OnQueryClosePage(CloseAction: Action) Ok: Boolean
        var
            State: Codeunit "QPE State";
        begin
            State.Log('Q');
            Clear(Ok);
        end;
    }

    var
        Choice: Text;
}

report 61024 "QPV Source"
{
    ProcessingOnly = true;
}

codeunit 61092 "QPV Substitute"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'SubstituteReport', '', false, false)]
    local procedure OnSubstituteReport(ReportId: Integer; RunMode: Option Normal,ParametersOnly,Execute,Print,SaveAs,RunModal; RequestPageXml: Text; RecordRef: RecordRef; var NewReportId: Integer)
    begin
        if ReportId = Report::"QPV Source" then
            NewReportId := Report::"QPV Report";
    end;
}
