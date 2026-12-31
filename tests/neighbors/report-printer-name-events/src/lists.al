// Changes of the subscriber list inside the name events, and runs whose rows are there but write no dataset row.
// The unbinders stand before the targets 50431 and 50432.
codeunit 50424 "PD Unbinder"
{
    EventSubscriberInstance = Manual;

    var
        Target: Codeunit "PD Name Target";

    procedure BindTarget()
    begin
        BindSubscription(Target);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'GetPrinterName', '', false, false)]
    local procedure OnName(var PrinterName: Text[250])
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('unbind');
        UnbindSubscription(Target);
    end;
}

codeunit 50425 "PD Forward Unbinder"
{
    EventSubscriberInstance = Manual;

    var
        Target: Codeunit "PD Forward Target";

    procedure BindTarget()
    begin
        BindSubscription(Target);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterGetPrinterName', '', false, false)]
    local procedure OnName(var PrinterName: Text[250])
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('unbind');
        UnbindSubscription(Target);
    end;
}

// A binder before 50428 that binds a second instance of it.
codeunit 50426 "PD Second Binder"
{
    EventSubscriberInstance = Manual;

    var
        Second: Codeunit "PD Twice Name";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'GetPrinterName', '', false, false)]
    local procedure OnName(var PrinterName: Text[250])
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('second');
        Second.SetTag('b');
        BindSubscription(Second);
    end;
}

codeunit 50427 "PD Twice Holder"
{
    var
        Name: Codeunit "PD Twice Name";
        Forward: Codeunit "PD Twice Forward";

    procedure BindName()
    begin
        Name.SetTag('2');
        BindSubscription(Name);
    end;

    procedure BindForward()
    begin
        Forward.SetTag('2');
        BindSubscription(Forward);
    end;
}

codeunit 50428 "PD Twice Name"
{
    EventSubscriberInstance = Manual;

    var
        Holder: Codeunit "PD Twice Holder";
        Tag: Text;

    procedure SetTag(NewTag: Text)
    begin
        Tag := NewTag;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'GetPrinterName', '', false, false)]
    local procedure OnName(var PrinterName: Text[250])
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('name ' + Tag);
        if Tag = '1' then
            Holder.BindName();
    end;
}

codeunit 50429 "PD Twice Forward"
{
    EventSubscriberInstance = Manual;

    var
        Holder: Codeunit "PD Twice Holder";
        Tag: Text;

    procedure SetTag(NewTag: Text)
    begin
        Tag := NewTag;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterGetPrinterName', '', false, false)]
    local procedure OnName(var PrinterName: Text[250])
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('forward ' + Tag);
        if Tag = '1' then
            Holder.BindForward();
    end;
}

report 50405 "PD Skip All"
{
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l.rdlc';
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "PN Row")
        {
            column(No; "No.") { }

            trigger OnAfterGetRecord()
            begin
                CurrReport.Skip();
            end;
        }
    }

    trigger OnPostReport()
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('POST');
    end;
}

report 50406 "PD Break Row"
{
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l.rdlc';
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "PN Row")
        {
            column(No; "No.") { }

            trigger OnAfterGetRecord()
            begin
                CurrReport.Break();
            end;
        }
    }

    trigger OnPostReport()
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('POST');
    end;
}

report 50407 "PD Break Item"
{
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l.rdlc';
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "PN Row")
        {
            column(No; "No.") { }

            trigger OnPreDataItem()
            begin
                CurrReport.Break();
            end;
        }
    }

    trigger OnPostReport()
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('POST');
    end;
}

report 50408 "PD View"
{
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l.rdlc';
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "PN Row")
        {
            DataItemTableView = sorting("No.") where("No." = const(-1));
            column(No; "No.") { }
        }
    }

    trigger OnPostReport()
    var
        Log: Codeunit "PN Log";
    begin
        Log.Add('POST');
    end;
}

codeunit 50454 "PD List Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "PN Log";

    local procedure Seed()
    var
        Row: Record "PN Row";
        Printer: Record "Printer Selection";
    begin
        Row.DeleteAll();
        Row."No." := 1;
        Row.Insert();
        Printer.DeleteAll();
        Log.Take();
    end;

    local procedure Same(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    // Cell Unbind_P_r2.
    [Test]
    procedure NameTarget_UnboundByALowerSubscriber()
    var
        Unbinder: Codeunit "PD Unbinder";
    begin
        Seed();
        BindSubscription(Unbinder);
        Unbinder.BindTarget();
        Report.Run(Report::"PD Post");
        Same('unbind;PRE;POST;', Log.Take());
    end;

    // Cell Unbind_F_r2.
    [Test]
    procedure ForwardTarget_UnboundByALowerSubscriber()
    var
        Unbinder: Codeunit "PD Forward Unbinder";
    begin
        Seed();
        BindSubscription(Unbinder);
        Unbinder.BindTarget();
        Report.Run(Report::"PD Post");
        Same('unbind;PRE;POST;', Log.Take());
    end;

    // Cell Second_binder_P_r2.
    [Test]
    procedure SecondInstance_BoundByALowerSubscriber()
    var
        Binder: Codeunit "PD Second Binder";
        First: Codeunit "PD Twice Name";
    begin
        Seed();
        First.SetTag('a');
        BindSubscription(Binder);
        BindSubscription(First);
        Report.Run(Report::"PD Post");
        Same('second;name a;name b;PRE;POST;', Log.Take());
    end;

    // Cell Second_self_P_r2.
    [Test]
    procedure SecondInstance_BoundByItsOwnCodeunit()
    var
        First: Codeunit "PD Twice Name";
    begin
        Seed();
        First.SetTag('1');
        BindSubscription(First);
        Report.Run(Report::"PD Post");
        Same('name 1;PRE;POST;', Log.Take());
    end;

    // Cell Second_self_F_r2.
    [Test]
    procedure SecondForwardInstance_BoundByItsOwnCodeunit()
    var
        First: Codeunit "PD Twice Forward";
    begin
        Seed();
        First.SetTag('1');
        BindSubscription(First);
        Report.Run(Report::"PD Post");
        Same('forward 1;PRE;POST;', Log.Take());
    end;

    local procedure NoDatasetRow(ReportId: Integer)
    var
        Forward: Codeunit "PD Forward Target";
    begin
        Seed();
        Commit();
        BindSubscription(Forward);
        asserterror Report.Run(ReportId);
        Same('The report couldn’t be generated, because it was empty. Adjust your filters and try again.', GetLastErrorText());
        Same('forward [];', Log.Take());
    end;

    // Cell Skip_run_fwd_r2.
    [Test]
    procedure EveryRowSkipped_Error()
    begin
        NoDatasetRow(Report::"PD Skip All");
    end;

    // Cell Break_run_fwd_r2.
    [Test]
    procedure BreakAtTheFirstRow_Error()
    begin
        NoDatasetRow(Report::"PD Break Row");
    end;

    // Cell PreBreak_run_fwd_r2.
    [Test]
    procedure BreakBeforeTheDataItem_Error()
    begin
        NoDatasetRow(Report::"PD Break Item");
    end;

    // Cell View_run_fwd_r2.
    [Test]
    procedure RowsFilteredByTheView_Error()
    begin
        NoDatasetRow(Report::"PD View");
    end;
}
