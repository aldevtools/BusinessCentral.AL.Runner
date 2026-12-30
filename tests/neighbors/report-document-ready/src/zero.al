table 50120 "P Ready Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

// No test inserts a row: a run of these two reports has no dataset row.
report 50120 "P Zero Rdlc"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l1.rdlc';
    dataset { dataitem(Row; "P Ready Row") { column(TextC; Id) { } } }
}

report 50121 "P Zero Excel"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    dataset { dataitem(Row; "P Ready Row") { column(TextC; Id) { } column(Number; Id) { } } }
    rendering { layout(L) { Type = Excel; LayoutFile = 'src/l3.xlsx'; } }
}

report 50122 "P Post Error"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l1.rdlc';
    dataset { dataitem(Row; Integer) { DataItemTableView = sorting(Number) where(Number = const(1)); column(TextC; 'v') { } } }

    trigger OnPostReport()
    begin
        Error('POSTERR');
    end;
}

codeunit 50120 "P Ready Zero Tests"
{
    Subtype = Test;

    var
        Sub: Codeunit "P Ready Sub";

    local procedure Start(Mode: Integer)
    var
        Log: Codeunit "P Ready Log";
    begin
        Clear(Sub);
        BindSubscription(Sub);
        Log.Reset(Mode);
        ClearLastError();
    end;

    local procedure Check(var TempBlob: Codeunit "Temp Blob"; Calls: Integer; Output: Text; ErrorText: Text)
    var
        Log: Codeunit "P Ready Log";
        I: InStream;
        T: Text;
    begin
        UnbindSubscription(Sub);
        if GetLastErrorText() <> ErrorText then
            Error('error %1', GetLastErrorText());
        if Log.GetCalls() <> Calls then
            Error('calls %1', Log.GetCalls());
        case Output of
            '':
                if TempBlob.HasValue() then
                    Error('output is not empty');
            '*':
                if not TempBlob.HasValue() then
                    Error('output is empty');
            else begin
                TempBlob.CreateInStream(I);
                I.Read(T);
                if T <> Output then
                    Error('output %1', T);
            end;
        end;
    end;

    local procedure Empty(How: Integer)
    var
        TempBlob: Codeunit "Temp Blob";
    begin
        Start(0);
        asserterror
            case How of
                1: Report.Run(50120, false);
                2: Report.RunModal(50120, false);
                3: Report.Execute(50120, '');
            end;
        if GetLastErrorCode() <> 'ReportResultEmpty' then
            Error('code %1', GetLastErrorCode());
        Check(TempBlob, 0, '', GetLastErrorText());
    end;

    local procedure Save(Rep: Integer; Fmt: ReportFormat; Mode: Integer; Ok: Boolean; Calls: Integer; Output: Text; ErrorText: Text)
    var
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
    begin
        Start(Mode);
        TempBlob.CreateOutStream(O);
        if Report.SaveAs(Rep, '', Fmt, O) <> Ok then
            Error('answer');
        Check(TempBlob, Calls, Output, ErrorText);
    end;

    local procedure Statement(Rep: Integer; Mode: Integer; Output: Text; ErrorText: Text)
    var
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
    begin
        Start(Mode);
        TempBlob.CreateOutStream(O);
        asserterror Report.SaveAs(Rep, '', ReportFormat::Xml, O);
        Check(TempBlob, 1, Output, ErrorText);
    end;

    [Test] procedure Z_Run() begin Empty(1); end;
    [Test] procedure Z_RunModal() begin Empty(2); end;
    [Test] procedure Z_Execute() begin Empty(3); end;
    [Test] procedure Z_Rdlc_Pdf() begin Save(50120, ReportFormat::Pdf, 0, true, 0, '', ''); end;
    [Test] procedure Z_Excel_Excel() begin Save(50121, ReportFormat::Excel, 0, true, 1, '*', ''); end;

    [Test] procedure E_Xml_Stmt() begin Statement(50122, 0, '*', 'POSTERR'); end;
    [Test] procedure E_Xml_Used() begin Save(50122, ReportFormat::Xml, 0, false, 1, '*', 'POSTERR'); end;
    [Test] procedure E_Xml_Write() begin Save(50122, ReportFormat::Xml, 1, false, 1, '*', 'POSTERR'); end;
    [Test] procedure E_Xml_Success() begin Save(50122, ReportFormat::Xml, 2, false, 1, '', 'POSTERR'); end;
    [Test] procedure E_Xml_WriteSuccess() begin Save(50122, ReportFormat::Xml, 3, false, 1, 'SUB', 'POSTERR'); end;
    [Test] procedure E_Pdf_WriteSuccess() begin Save(50122, ReportFormat::Pdf, 3, false, 1, 'SUB', 'POSTERR'); end;
    [Test] procedure E_Xml_SubError_Stmt() begin Statement(50122, 6, '', 'SUBERR'); end;
    [Test] procedure E_Xml_SubError_Used() begin Save(50122, ReportFormat::Xml, 6, false, 1, '', 'SUBERR'); end;

    [Test] procedure S_Xml_SubError_Stmt() begin Statement(50111, 6, '', 'SUBERR'); end;
    [Test] procedure S_Pdf_SubError_Used() begin Save(50111, ReportFormat::Pdf, 6, false, 1, '', 'SUBERR'); end;

    [Test]
    procedure S_Run_SubError()
    var
        TempBlob: Codeunit "Temp Blob";
    begin
        Start(6);
        asserterror Report.Run(50111, false);
        Check(TempBlob, 1, '', 'SUBERR');
    end;

    // An OnPostReport error does not stop the document of a run either: the event is raised once, then the error.
    [Test] procedure E_Run() begin FailedRun(1); end;
    [Test] procedure E_RunModal() begin FailedRun(2); end;
    [Test] procedure E_Execute() begin FailedRun(3); end;

    local procedure FailedRun(How: Integer)
    var
        TempBlob: Codeunit "Temp Blob";
    begin
        Start(0);
        asserterror
            case How of
                1: Report.Run(50122, false);
                2: Report.RunModal(50122, false);
                3: Report.Execute(50122, '');
            end;
        Check(TempBlob, 1, '', 'POSTERR');
    end;

    // A rendered output of a failed save that no cell measures: expected NOT RUN.
    [Test] procedure Refused_E_Word() begin Save(50122, ReportFormat::Word, 0, false, 1, '*', 'POSTERR'); end;

    // A save and a run of an extended report whose OnPostReport fails, in the report or in the extension: no cell, expected
    // NOT RUN.
    [Test] procedure X_Base_Xml() begin Save(50123, ReportFormat::Xml, 0, false, 1, '*', 'POSTERR'); end;
    [Test] procedure X_Ext_Pdf() begin Save(50124, ReportFormat::Pdf, 0, false, 1, '*', 'EXTERR'); end;
    [Test] procedure X_Base_Run() begin ExtendedRun(50123, 1, 'POSTERR'); end;
    [Test] procedure X_Base_RunModal() begin ExtendedRun(50123, 2, 'POSTERR'); end;
    [Test] procedure X_Base_Execute() begin ExtendedRun(50123, 3, 'POSTERR'); end;
    [Test] procedure X_Ext_Run() begin ExtendedRun(50124, 1, 'EXTERR'); end;
    [Test] procedure X_Ext_RunModal() begin ExtendedRun(50124, 2, 'EXTERR'); end;
    [Test] procedure X_Ext_Execute() begin ExtendedRun(50124, 3, 'EXTERR'); end;
    // A run-event subscriber bound inside a trigger, then the OnPostReport error: expected NOT RUN, as without the error.
    [Test] procedure X_Rebound_Run() begin ExtendedRun(50125, 1, 'POSTERR'); end;

    local procedure ExtendedRun(Rep: Integer; How: Integer; ErrorText: Text)
    var
        TempBlob: Codeunit "Temp Blob";
        Printers: Codeunit "P Printer Sub"; // declared here so the test can see the subscriber the report binds
    begin
        Start(0);
        asserterror
            case How of
                1: Report.Run(Rep, false);
                2: Report.RunModal(Rep, false);
                3: Report.Execute(Rep, '');
            end;
        Check(TempBlob, 1, '', ErrorText);
    end;
}

report 50123 "P Post Error Base"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l1.rdlc';
    dataset { dataitem(Row; Integer) { DataItemTableView = sorting(Number) where(Number = const(1)); column(TextC; 'v') { } } }

    trigger OnPostReport()
    begin
        Error('POSTERR');
    end;
}

reportextension 50123 "P Pre Ext" extends "P Post Error Base"
{
    trigger OnPreReport()
    begin
    end;
}

report 50124 "P Ext Error"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l1.rdlc';
    dataset { dataitem(Row; Integer) { DataItemTableView = sorting(Number) where(Number = const(1)); column(TextC; 'v') { } } }
}

reportextension 50124 "P Error Ext" extends "P Ext Error"
{
    trigger OnPostReport()
    begin
        Error('EXTERR');
    end;
}

codeunit 50121 "P Printer Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'SetupPrinters', '', false, false)]
    local procedure Setup(var Printers: Dictionary of [Text[250], JsonObject])
    begin
    end;
}

report 50125 "P Post Error Rebound"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l1.rdlc';
    dataset { dataitem(Row; Integer) { DataItemTableView = sorting(Number) where(Number = const(1)); column(TextC; 'v') { } } }

    var
        Printers: Codeunit "P Printer Sub";

    trigger OnPreReport()
    begin
        BindSubscription(Printers);
    end;

    trigger OnPostReport()
    begin
        Error('POSTERR');
    end;
}
