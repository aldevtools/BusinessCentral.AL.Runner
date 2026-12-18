// Neighbors of the request page whose OnQueryClosePage answers false (runner issue 8194, corpus PR 2319).
// Each report is the probe's report (one field with an OnValidate that raises on 0D, OnOpenPage, OnClosePage, OnQueryClosePage that
// answers false) except for the one fact its name gives.
codeunit 78500 "NB QCP Log"
{
    SingleInstance = true;

    var
        Events: Text;
        HandlerMode: Text;
        CloseRaises: Boolean;

    procedure Reset(NewMode: Text)
    begin
        Events := '';
        HandlerMode := NewMode;
        CloseRaises := false;
    end;

    procedure RaiseInQueryClose()
    begin
        CloseRaises := true;
    end;

    procedure Add(EventText: Text)
    begin
        if Events <> '' then
            Events += ' > ';
        Events += EventText;
    end;

    procedure GetEvents(): Text
    begin
        exit(Events);
    end;

    procedure Mode(): Text
    begin
        exit(HandlerMode);
    end;

    procedure Answer(): Boolean
    begin
        if CloseRaises then
            Error('QueryClose raised');
        exit(false);
    end;

    procedure Check(What: Text; Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('%1: expected [%2] but got [%3]', What, Expected, Actual);
    end;
}

report 78510 "NB QCP One"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(EndingDateField; EndingDate)
                {
                    Caption = 'Ending Date';
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB QCP Log";
                    begin
                        Log.Add('OnValidate');
                        if EndingDate = 0D then
                            Error('You must specify an ending date.');
                    end;
                }
            }
        }

        trigger OnOpenPage()
        var
            Log: Codeunit "NB QCP Log";
        begin
            Log.Add('OnOpenPage');
        end;

        trigger OnClosePage()
        var
            Log: Codeunit "NB QCP Log";
        begin
            Log.Add('OnClosePage');
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        var
            Log: Codeunit "NB QCP Log";
        begin
            Log.Add('OnQueryClosePage:' + Format(CloseAction));
            exit(Log.Answer());
        end;
    }

    trigger OnPreReport()
    var
        Log: Codeunit "NB QCP Log";
    begin
        Log.Add('OnPreReport');
    end;

    trigger OnPostReport()
    var
        Log: Codeunit "NB QCP Log";
    begin
        Log.Add('OnPostReport');
    end;

    var
        EndingDate: Date;
}

report 78511 "NB QCP NotPO"
{
    UsageCategory = None;
    dataset
    {
        dataitem(D; Integer)
        {
            DataItemTableView = where(Number = const(1));
        }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(EndingDateField; EndingDate)
                {
                    Caption = 'Ending Date';
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB QCP Log";
                    begin
                        Log.Add('OnValidate');
                        if EndingDate = 0D then
                            Error('You must specify an ending date.');
                    end;
                }
            }
        }

        trigger OnOpenPage()
        var
            Log: Codeunit "NB QCP Log";
        begin
            Log.Add('OnOpenPage');
        end;

        trigger OnClosePage()
        var
            Log: Codeunit "NB QCP Log";
        begin
            Log.Add('OnClosePage');
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        var
            Log: Codeunit "NB QCP Log";
        begin
            Log.Add('OnQueryClosePage:' + Format(CloseAction));
            exit(Log.Answer());
        end;
    }

    trigger OnPreReport()
    var
        Log: Codeunit "NB QCP Log";
    begin
        Log.Add('OnPreReport');
    end;

    trigger OnPostReport()
    var
        Log: Codeunit "NB QCP Log";
    begin
        Log.Add('OnPostReport');
    end;

    var
        EndingDate: Date;
}

report 78512 "NB QCP Two"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(EndingDateField; EndingDate)
                {
                    Caption = 'Ending Date';
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB QCP Log";
                    begin
                        Log.Add('OnValidate');
                        if EndingDate = 0D then
                            Error('You must specify an ending date.');
                    end;
                }
                field(OtherField; OtherDate)
                {
                    Caption = 'Other Date';
                    ApplicationArea = All;
                }
            }
        }

        trigger OnOpenPage()
        var
            Log: Codeunit "NB QCP Log";
        begin
            Log.Add('OnOpenPage');
        end;

        trigger OnClosePage()
        var
            Log: Codeunit "NB QCP Log";
        begin
            Log.Add('OnClosePage');
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        var
            Log: Codeunit "NB QCP Log";
        begin
            Log.Add('OnQueryClosePage:' + Format(CloseAction));
            exit(Log.Answer());
        end;
    }

    trigger OnPreReport()
    var
        Log: Codeunit "NB QCP Log";
    begin
        Log.Add('OnPreReport');
    end;

    trigger OnPostReport()
    var
        Log: Codeunit "NB QCP Log";
    begin
        Log.Add('OnPostReport');
    end;

    var
        EndingDate: Date;
        OtherDate: Date;
}

report 78513 "NB QCP Save"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        SaveValues = true;
        layout
        {
            area(Content)
            {
                field(EndingDateField; EndingDate)
                {
                    Caption = 'Ending Date';
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB QCP Log";
                    begin
                        Log.Add('OnValidate');
                        if EndingDate = 0D then
                            Error('You must specify an ending date.');
                    end;
                }
            }
        }

        trigger OnOpenPage()
        var
            Log: Codeunit "NB QCP Log";
        begin
            Log.Add('OnOpenPage');
        end;

        trigger OnClosePage()
        var
            Log: Codeunit "NB QCP Log";
        begin
            Log.Add('OnClosePage');
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        var
            Log: Codeunit "NB QCP Log";
        begin
            Log.Add('OnQueryClosePage:' + Format(CloseAction));
            exit(Log.Answer());
        end;
    }

    trigger OnPreReport()
    var
        Log: Codeunit "NB QCP Log";
    begin
        Log.Add('OnPreReport');
    end;

    trigger OnPostReport()
    var
        Log: Codeunit "NB QCP Log";
    begin
        Log.Add('OnPostReport');
    end;

    var
        EndingDate: Date;
}

report 78514 "NB QCP Ext"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(EndingDateField; EndingDate)
                {
                    Caption = 'Ending Date';
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB QCP Log";
                    begin
                        Log.Add('OnValidate');
                        if EndingDate = 0D then
                            Error('You must specify an ending date.');
                    end;
                }
            }
        }

        trigger OnOpenPage()
        var
            Log: Codeunit "NB QCP Log";
        begin
            Log.Add('OnOpenPage');
        end;

        trigger OnClosePage()
        var
            Log: Codeunit "NB QCP Log";
        begin
            Log.Add('OnClosePage');
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        var
            Log: Codeunit "NB QCP Log";
        begin
            Log.Add('OnQueryClosePage:' + Format(CloseAction));
            exit(Log.Answer());
        end;
    }

    trigger OnPreReport()
    var
        Log: Codeunit "NB QCP Log";
    begin
        Log.Add('OnPreReport');
    end;

    trigger OnPostReport()
    var
        Log: Codeunit "NB QCP Log";
    begin
        Log.Add('OnPostReport');
    end;

    var
        EndingDate: Date;
}

report 78515 "NB QCP Sub"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(EndingDateField; EndingDate)
                {
                    Caption = 'Ending Date';
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "NB QCP Log";
                    begin
                        Log.Add('OnValidate');
                        if EndingDate = 0D then
                            Error('You must specify an ending date.');
                    end;
                }
            }
        }

        trigger OnOpenPage()
        var
            Log: Codeunit "NB QCP Log";
        begin
            Log.Add('OnOpenPage');
        end;

        trigger OnClosePage()
        var
            Log: Codeunit "NB QCP Log";
        begin
            Log.Add('OnClosePage');
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        var
            Log: Codeunit "NB QCP Log";
        begin
            Log.Add('OnQueryClosePage:' + Format(CloseAction));
            exit(Log.Answer());
        end;
    }

    trigger OnPreReport()
    var
        Log: Codeunit "NB QCP Log";
    begin
        Log.Add('OnPreReport');
    end;

    trigger OnPostReport()
    var
        Log: Codeunit "NB QCP Log";
    begin
        Log.Add('OnPostReport');
    end;

    [IntegrationEvent(false, false)]
    local procedure OnNeighborEvent()
    begin
    end;

    var
        EndingDate: Date;
}

reportextension 78516 "NB QCP Ext Page" extends "NB QCP Ext"
{
    requestpage
    {
        trigger OnOpenPage()
        var
            Log: Codeunit "NB QCP Log";
        begin
            Log.Add('ext OnOpenPage');
        end;
    }
}

codeunit 78517 "NB QCP Subscriber"
{
    [EventSubscriber(ObjectType::Report, Report::"NB QCP Sub", 'OnNeighborEvent', '', false, false)]
    local procedure OnNeighborEvent()
    begin
    end;
}
