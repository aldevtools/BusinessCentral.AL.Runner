// Neighbors of the request page whose OnQueryClosePage answers false (runner issue 8194, corpus PR 2319), review round 1 (bot review of runner PR 10885).
// Every report is the probe's report with one fact changed: a Text field, a value set in OnOpenPage, a state write in OnQueryClosePage,
// two fields, a dataset, a report extension. The expected values are what a local BC of each of the three newest majors gave (the same on all); a refused cell is a skip on main and head.

codeunit 78600 "OB Log"
{
    SingleInstance = true;

    var
        Events: Text;
        HandlerMode: Text;
        QcpState: Text;

    procedure Reset(NewMode: Text)
    begin
        Events := '';
        HandlerMode := NewMode;
        QcpState := '';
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

    procedure SetState(S: Text)
    begin
        QcpState := S;
    end;

    procedure State(): Text
    begin
        exit(QcpState);
    end;

    procedure Expect(Name: Text; Rows: Text; ExpectedEvents: Text; ExpectedCode: Text; ExpectedText: Text; ExpectedRows: Text)
    var
        LastText: Text;
    begin
        LastText := CopyStr(GetLastErrorText(), 1, 150);
        if (Events <> ExpectedEvents) or (GetLastErrorCode() <> ExpectedCode) or (LastText <> ExpectedText) or (Rows <> ExpectedRows) then
            Error('%1: expected events [%2] code [%3] text [%4] rows [%5] but got events [%6] code [%7] text [%8] rows [%9]',
                Name, ExpectedEvents, ExpectedCode, ExpectedText, ExpectedRows, Events, GetLastErrorCode(), LastText, Rows);
    end;
}

table 78601 "OB Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

report 78610 "OB Base"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(F1; EndingDate)
                {
                    Caption = 'F1';
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "OB Log";
                    begin
                        Log.Add('OnValidate:F1');
                        if EndingDate = 0D then
                            Error('You must specify a value.');
                    end;
                }
            }
        }

        trigger OnOpenPage()
        var
            Log: Codeunit "OB Log";
        begin
            Log.Add('OnOpenPage');
            
        end;

        trigger OnClosePage()
        var
            Log: Codeunit "OB Log";
        begin
            Log.Add('OnClosePage');
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        var
            Log: Codeunit "OB Log";
        begin
            Log.Add('OnQueryClosePage:' + Format(CloseAction));
            
            exit(false);
        end;
    }

    trigger OnPreReport()
    var
        Log: Codeunit "OB Log";
    begin
        Log.Add('OnPreReport');
        
    end;

    trigger OnPostReport()
    var
        Log: Codeunit "OB Log";
    begin
        Log.Add('OnPostReport');
    end;

    var
        EndingDate: Date;
}

report 78611 "OB Text"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(F1; NameText)
                {
                    Caption = 'F1';
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "OB Log";
                    begin
                        Log.Add('OnValidate:F1');
                        if NameText = '' then
                            Error('You must specify a value.');
                    end;
                }
            }
        }

        trigger OnOpenPage()
        var
            Log: Codeunit "OB Log";
        begin
            Log.Add('OnOpenPage');
            
        end;

        trigger OnClosePage()
        var
            Log: Codeunit "OB Log";
        begin
            Log.Add('OnClosePage');
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        var
            Log: Codeunit "OB Log";
        begin
            Log.Add('OnQueryClosePage:' + Format(CloseAction));
            
            exit(false);
        end;
    }

    trigger OnPreReport()
    var
        Log: Codeunit "OB Log";
    begin
        Log.Add('OnPreReport');
        
    end;

    trigger OnPostReport()
    var
        Log: Codeunit "OB Log";
    begin
        Log.Add('OnPostReport');
    end;

    var
        NameText: Text[30];
}

report 78612 "OB OpenSets"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(F1; EndingDate)
                {
                    Caption = 'F1';
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "OB Log";
                    begin
                        Log.Add('OnValidate:F1');
                        if EndingDate = 0D then
                            Error('You must specify a value.');
                    end;
                }
            }
        }

        trigger OnOpenPage()
        var
            Log: Codeunit "OB Log";
        begin
            Log.Add('OnOpenPage');
            EndingDate := DMY2Date(1, 1, 2026);
        end;

        trigger OnClosePage()
        var
            Log: Codeunit "OB Log";
        begin
            Log.Add('OnClosePage');
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        var
            Log: Codeunit "OB Log";
        begin
            Log.Add('OnQueryClosePage:' + Format(CloseAction));
            
            exit(false);
        end;
    }

    trigger OnPreReport()
    var
        Log: Codeunit "OB Log";
    begin
        Log.Add('OnPreReport');
        
    end;

    trigger OnPostReport()
    var
        Log: Codeunit "OB Log";
    begin
        Log.Add('OnPostReport');
    end;

    var
        EndingDate: Date;
}

report 78613 "OB QcpWrites"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(F1; EndingDate)
                {
                    Caption = 'F1';
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "OB Log";
                    begin
                        Log.Add('OnValidate:F1');
                        if EndingDate = 0D then
                            Error('You must specify a value.');
                    end;
                }
            }
        }

        trigger OnOpenPage()
        var
            Log: Codeunit "OB Log";
        begin
            Log.Add('OnOpenPage');
            
        end;

        trigger OnClosePage()
        var
            Log: Codeunit "OB Log";
        begin
            Log.Add('OnClosePage');
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        var
            Log: Codeunit "OB Log";
        begin
            Log.Add('OnQueryClosePage:' + Format(CloseAction));
            Log.SetState('qcp-ran-' + Format(CloseAction));
            exit(false);
        end;
    }

    trigger OnPreReport()
    var
        Log: Codeunit "OB Log";
    begin
        Log.Add('OnPreReport');
        Log.Add('state=' + Log.State());
    end;

    trigger OnPostReport()
    var
        Log: Codeunit "OB Log";
    begin
        Log.Add('OnPostReport');
    end;

    var
        EndingDate: Date;
}

report 78614 "OB Two"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(F1; EndingDate)
                {
                    Caption = 'F1';
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "OB Log";
                    begin
                        Log.Add('OnValidate:F1');
                        if EndingDate = 0D then
                            Error('You must specify a value.');
                    end;
                }
                field(F2; Other)
                {
                    Caption = 'F2';
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "OB Log";
                    begin
                        Log.Add('OnValidate:F2');

                    end;
                }
            }
        }

        trigger OnOpenPage()
        var
            Log: Codeunit "OB Log";
        begin
            Log.Add('OnOpenPage');
            
        end;

        trigger OnClosePage()
        var
            Log: Codeunit "OB Log";
        begin
            Log.Add('OnClosePage');
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        var
            Log: Codeunit "OB Log";
        begin
            Log.Add('OnQueryClosePage:' + Format(CloseAction));
            
            exit(false);
        end;
    }

    trigger OnPreReport()
    var
        Log: Codeunit "OB Log";
    begin
        Log.Add('OnPreReport');
        
    end;

    trigger OnPostReport()
    var
        Log: Codeunit "OB Log";
    begin
        Log.Add('OnPostReport');
    end;

    var
        EndingDate: Date;
        Other: Integer;
}

report 78615 "OB Data"
{
    ProcessingOnly = true;
    UsageCategory = None;

    dataset
    {
        dataitem(Int; Integer)
        {
            DataItemTableView = where(Number = const(1));

            trigger OnAfterGetRecord()
            var
                Log: Codeunit "OB Log";
            begin
                Log.Add('OnAfterGetRecord');
            end;
        }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(F1; EndingDate)
                {
                    Caption = 'F1';
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "OB Log";
                    begin
                        Log.Add('OnValidate:F1');
                        if EndingDate = 0D then
                            Error('You must specify a value.');
                    end;
                }
            }
        }

        trigger OnOpenPage()
        var
            Log: Codeunit "OB Log";
        begin
            Log.Add('OnOpenPage');
            
        end;

        trigger OnClosePage()
        var
            Log: Codeunit "OB Log";
        begin
            Log.Add('OnClosePage');
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        var
            Log: Codeunit "OB Log";
        begin
            Log.Add('OnQueryClosePage:' + Format(CloseAction));
            
            exit(false);
        end;
    }

    trigger OnPreReport()
    var
        Log: Codeunit "OB Log";
    begin
        Log.Add('OnPreReport');
        
    end;

    trigger OnPostReport()
    var
        Log: Codeunit "OB Log";
    begin
        Log.Add('OnPostReport');
    end;

    var
        EndingDate: Date;
}

report 78616 "OB RepExt"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(F1; EndingDate)
                {
                    Caption = 'F1';
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Log: Codeunit "OB Log";
                    begin
                        Log.Add('OnValidate:F1');
                        if EndingDate = 0D then
                            Error('You must specify a value.');
                    end;
                }
            }
        }

        trigger OnOpenPage()
        var
            Log: Codeunit "OB Log";
        begin
            Log.Add('OnOpenPage');
            
        end;

        trigger OnClosePage()
        var
            Log: Codeunit "OB Log";
        begin
            Log.Add('OnClosePage');
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        var
            Log: Codeunit "OB Log";
        begin
            Log.Add('OnQueryClosePage:' + Format(CloseAction));
            
            exit(false);
        end;
    }

    trigger OnPreReport()
    var
        Log: Codeunit "OB Log";
    begin
        Log.Add('OnPreReport');
        
    end;

    trigger OnPostReport()
    var
        Log: Codeunit "OB Log";
    begin
        Log.Add('OnPostReport');
    end;

    var
        EndingDate: Date;
}

reportextension 78617 "OB RepExt Ext" extends "OB RepExt"
{
    trigger OnPreReport()
    var
        Log: Codeunit "OB Log";
    begin
        Log.Add('ExtOnPreReport');
    end;
}
