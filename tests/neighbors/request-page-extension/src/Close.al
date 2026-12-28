// Neighbors of the close errors and AssistEdit reruns of a report request page: reports without page extensions, a page
// with a source table whose extension alone declares the trigger, and SaveValues, which stays refused.
report 72240 "N10580 Close Err"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "N10580 Row") { } }
    requestpage
    {
        layout { area(Content) { field(F1; Opt) { ApplicationArea = All; } } }
        trigger OnClosePage()
        begin
            L.Add('close');
            Error('close boom');
        end;
    }
    trigger OnPreReport()
    begin
        L.Add('pre');
    end;

    var
        L: Codeunit "N10580 Log";
        Opt: Boolean;
}

report 72241 "N10580 Query Err"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "N10580 Row") { } }
    requestpage
    {
        layout { area(Content) { field(F1; Opt) { ApplicationArea = All; } } }
        trigger OnQueryClosePage(CloseAction: Action): Boolean
        begin
            L.Add('query');
            Error('query boom');
        end;

        trigger OnClosePage()
        begin
            L.Add('close');
        end;
    }
    trigger OnPreReport()
    begin
        L.Add('pre');
    end;

    var
        L: Codeunit "N10580 Log";
        Opt: Boolean;
}

report 72242 "N10580 Assist"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "N10580 Row") { } }
    requestpage
    {
        layout
        {
            area(Content)
            {
                field(F1; Opt)
                {
                    ApplicationArea = All;
                    trigger OnAssistEdit()
                    begin
                        L.Add('assist');
                    end;
                }
            }
        }
        trigger OnAfterGetCurrRecord()
        begin
            L.Add('cur');
        end;
    }

    var
        L: Codeunit "N10580 Log";
        Opt: Boolean;
}

report 72243 "N10580 Assist Src"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "N10580 Row") { } }
    requestpage
    {
        SourceTable = "N10580 Row";
        layout
        {
            area(Content)
            {
                field(F1; Opt)
                {
                    ApplicationArea = All;
                    trigger OnAssistEdit()
                    begin
                        L.Add('assist');
                    end;
                }
            }
        }
    }

    var
        L: Codeunit "N10580 Log";
        Opt: Boolean;
}

reportextension 72244 "N10580 Assist Src Ext" extends "N10580 Assist Src"
{
    requestpage
    {
        trigger OnAfterGetCurrRecord()
        begin
            L.Add('ext cur');
        end;
    }
    trigger OnPreReport()
    begin
    end;

    var
        L: Codeunit "N10580 Log";
}

report 72245 "N10580 Close Err Saved"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "N10580 Row") { } }
    requestpage
    {
        SaveValues = true;
        layout { area(Content) { field(F1; Opt) { ApplicationArea = All; } } }
        trigger OnClosePage()
        begin
            Error('close boom');
        end;
    }

    var
        Opt: Boolean;
}

report 72260 "N10580 Assist Add Control"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "N10580 Row") { } }
    requestpage
    {
        layout
        {
            area(Content)
            {
                field(F1; Opt)
                {
                    ApplicationArea = All;
                    trigger OnAssistEdit()
                    begin
                        L.Add('assist');
                    end;
                }
            }
        }
        trigger OnAfterGetCurrRecord()
        begin
            L.Add('cur');
        end;
    }

    var
        L: Codeunit "N10580 Log";
        Opt: Boolean;
}

reportextension 72261 "N10580 Assist Add Control Ext" extends "N10580 Assist Add Control"
{
    requestpage
    {
        layout { addlast(Content) { field(ExtF; ExtOpt) { ApplicationArea = All; } } }
    }

    var
        ExtOpt: Boolean;
}

report 72262 "N10580 Assist Other Ext"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "N10580 Row") { } }
    requestpage
    {
        layout
        {
            area(Content)
            {
                field(F1; Opt)
                {
                    ApplicationArea = All;
                    trigger OnAssistEdit()
                    begin
                        L.Add('assist');
                    end;
                }
            }
        }
        trigger OnAfterGetCurrRecord()
        begin
            L.Add('cur');
        end;
    }

    var
        L: Codeunit "N10580 Log";
        Opt: Boolean;
}

reportextension 72263 "N10580 Assist Other Ext Ext" extends "N10580 Assist Other Ext"
{
    trigger OnPreReport()
    begin
    end;
}

// An added control with a field trigger has no measured cell: it keeps main's answer.
report 72264 "N10580 Assist Ext Field"
{
    ProcessingOnly = true;
    UsageCategory = None;
    dataset { dataitem(Row; "N10580 Row") { } }
    requestpage
    {
        layout
        {
            area(Content)
            {
                field(F1; Opt)
                {
                    ApplicationArea = All;
                    trigger OnAssistEdit()
                    begin
                        L.Add('assist');
                    end;
                }
            }
        }
        trigger OnAfterGetCurrRecord()
        begin
            L.Add('cur');
        end;
    }

    var
        L: Codeunit "N10580 Log";
        Opt: Boolean;
}

reportextension 72265 "N10580 Assist Ext Field Ext" extends "N10580 Assist Ext Field"
{
    requestpage
    {
        layout
        {
            addlast(Content)
            {
                field(ExtF; ExtOpt)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                    end;
                }
            }
        }
    }

    var
        ExtOpt: Boolean;
}

codeunit 72246 "N10580 Close Neighbors"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        L: Codeunit "N10580 Log";
        Messages: Text;

    local procedure Seed()
    var
        Row: Record "N10580 Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        L.Take();
        Messages := '';
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Actual <> Expected then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;

    [Test]
    [HandlerFunctions('LeaveCloseHandler')]
    procedure NoExt_OnClosePageError_LeftOpen()
    begin
        Seed();
        asserterror Report.RunModal(Report::"N10580 Close Err");
        if StrPos(GetLastErrorText(), 'close boom') = 0 then
            Error('unexpected error: %1', GetLastErrorText());
        Check('close;', L.Take());
    end;

    [Test]
    [HandlerFunctions('LeaveQueryHandler,MessageHandler')]
    procedure NoExt_QueryCloseError_LeftOpen()
    begin
        Seed();
        Report.RunModal(Report::"N10580 Query Err");
        Check('query;pre;', L.Take());
        Check('query boom;', Messages);
    end;

    [Test]
    [HandlerFunctions('AssistHandler')]
    procedure NoExt_AssistEdit_ReportTrigger()
    begin
        Seed();
        Report.RunModal(Report::"N10580 Assist", true);
        Check('cur;assist;cur;', L.Take());
    end;

    [Test]
    [HandlerFunctions('AddControlHandler')]
    procedure ExtAddsControl_AssistEdit_ReportTrigger()
    begin
        Seed();
        Report.RunModal(Report::"N10580 Assist Add Control", true);
        Check('cur;assist;cur;', L.Take());
    end;

    [Test]
    [HandlerFunctions('OtherExtHandler')]
    procedure ExtLeavesRequestPage_AssistEdit_ReportTrigger()
    begin
        Seed();
        Report.RunModal(Report::"N10580 Assist Other Ext", true);
        Check('cur;assist;cur;', L.Take());
    end;

    [RequestPageHandler]
    procedure AddControlHandler(var RP: TestRequestPage "N10580 Assist Add Control")
    begin
        RP.F1.AssistEdit();
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure OtherExtHandler(var RP: TestRequestPage "N10580 Assist Other Ext")
    begin
        RP.F1.AssistEdit();
        RP.OK().Invoke();
    end;

    [Test]
    [HandlerFunctions('AssistSrcHandler')]
    procedure ExtOnly_AssistEdit_SourceTable()
    var
        Seen: Text;
    begin
        Seed();
        Report.RunModal(Report::"N10580 Assist Src", true);
        Seen := L.Take();
        // Refused: a source-table page where the extension alone declares the trigger. BC on the 27 series never runs it.
        if (Seen <> 'ext cur;assist;ext cur;') and (Seen <> 'assist;') then
            Error('unexpected log: %1', Seen);
    end;

    [RequestPageHandler]
    procedure LeaveCloseHandler(var RP: TestRequestPage "N10580 Close Err")
    begin
    end;

    [RequestPageHandler]
    procedure LeaveQueryHandler(var RP: TestRequestPage "N10580 Query Err")
    begin
    end;

    [RequestPageHandler]
    procedure AssistHandler(var RP: TestRequestPage "N10580 Assist")
    begin
        RP.F1.AssistEdit();
        RP.OK().Invoke();
    end;

    [RequestPageHandler]
    procedure AssistSrcHandler(var RP: TestRequestPage "N10580 Assist Src")
    begin
        RP.F1.AssistEdit();
        RP.OK().Invoke();
    end;

    [MessageHandler]
    procedure MessageHandler(Message: Text[1024])
    begin
        Messages += Message + ';';
    end;
}

// Still refused: a report without page extensions with SaveValues, or run with a second argument of RunModal.
codeunit 72247 "N10580 Close Refusals"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('SavedCloseHandler')]
    procedure NoExt_OnClosePageError_LeftOpen_SaveValues()
    begin
        asserterror Report.RunModal(Report::"N10580 Close Err Saved");
    end;

    [Test]
    [HandlerFunctions('RequestWindowHandler')]
    procedure NoExt_OnClosePageError_LeftOpen_RunModalWithRequestWindow()
    begin
        asserterror Report.RunModal(Report::"N10580 Close Err", true);
    end;

    [RequestPageHandler]
    procedure RequestWindowHandler(var RP: TestRequestPage "N10580 Close Err")
    begin
    end;

    // BC runs the report after this RunRequestPage, which the runner does not do.
    [Test]
    [HandlerFunctions('LeaveQueryHandler,IgnoreMessage')]
    procedure NoExt_QueryCloseError_RunRequestPage()
    begin
        Report.RunRequestPage(Report::"N10580 Query Err");
    end;

    [RequestPageHandler]
    procedure LeaveQueryHandler(var RP: TestRequestPage "N10580 Query Err")
    begin
    end;

    [MessageHandler]
    procedure IgnoreMessage(Message: Text[1024])
    begin
    end;

    [RequestPageHandler]
    procedure SavedCloseHandler(var RP: TestRequestPage "N10580 Close Err Saved")
    begin
    end;

    [Test]
    [HandlerFunctions('SavedOkHandler')]
    procedure NoExt_OnClosePageError_Ok_SaveValues()
    begin
        asserterror Report.RunModal(Report::"N10580 Close Err Saved");
    end;

    [RequestPageHandler]
    procedure SavedOkHandler(var RP: TestRequestPage "N10580 Close Err Saved")
    begin
        RP.OK().Invoke();
    end;
}

// A codeunit of its own: no refused test runs before it, so main and head give the same clean result.
codeunit 72266 "N10580 Assist Unmeasured"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [HandlerFunctions('ExtFieldHandler')]
    procedure ExtFieldTrigger_AssistEdit_Unmeasured()
    var
        Row: Record "N10580 Row";
        L: Codeunit "N10580 Log";
        Seen: Text;
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        L.Take();
        Report.RunModal(Report::"N10580 Assist Ext Field", true);
        Seen := L.Take();
        if Seen <> 'cur;assist;' then
            Error('unexpected log: %1', Seen);
    end;

    [RequestPageHandler]
    procedure ExtFieldHandler(var RP: TestRequestPage "N10580 Assist Ext Field")
    begin
        RP.F1.AssistEdit();
        RP.OK().Invoke();
    end;
}
