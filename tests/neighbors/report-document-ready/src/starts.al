// One test per start for the cells of the end of a run: what is bound, what raises and what stays.
codeunit 50130 "P St Log"
{
    SingleInstance = true;

    var
        Steps: Text;
        PostMode: Option None,Quit,Fail,Bind;
        SubFails: Boolean;
        LateSub: Codeunit "P St Sub";
        LatePlatform: Codeunit "P St Platform Sub";

    procedure Reset(NewMode: Option None,Quit,Fail,Bind; NewSubFails: Boolean)
    begin
        Steps := '';
        PostMode := NewMode;
        SubFails := NewSubFails;
        Clear(LateSub);
        Clear(LatePlatform);
    end;

    procedure Add(Step: Text)
    begin
        Steps += Step + ',';
    end;

    procedure Get(): Text
    begin
        exit(Steps);
    end;

    procedure OnReady(Step: Text)
    begin
        Add(Step);
        if SubFails then
            Error('SUBERR');
    end;

    // True: the report has to Quit.
    procedure OnPost(Step: Text): Boolean
    begin
        Add(Step);
        case PostMode of
            1:
                exit(true);
            2:
                Error('POSTERR');
            3:
                begin
                    BindSubscription(LateSub);
                    BindSubscription(LatePlatform);
                end;
        end;
    end;
}

codeunit 50131 "P St Sub"
{
    EventSubscriberInstance = Manual;

    var
        Log: Codeunit "P St Log";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterDocumentReady', '', false, false)]
    local procedure Ready(ObjectId: Integer; ObjectPayload: JsonObject; DocumentStream: InStream; var TargetStream: OutStream; var Success: Boolean)
    begin
        Log.OnReady(StrSubstNo('Ready %1 %2', GlobalLanguage(), 1.5));
    end;
}

codeunit 50132 "P St Platform Sub"
{
    EventSubscriberInstance = Manual;

    var
        Log: Codeunit "P St Log";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'OnDocumentReady', '', false, false)]
    local procedure Ready(ObjectId: Integer; ObjectPayload: JsonObject; DocumentStream: InStream; var TargetStream: OutStream; var Success: Boolean)
    begin
        Log.OnReady('Platform');
    end;
}

report 50130 "P St Rdlc"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l1.rdlc';
    dataset { dataitem(Row; Integer) { DataItemTableView = sorting(Number) where(Number = const(1)); column(TextC; 'v') { } } }

    var
        Log: Codeunit "P St Log";

    trigger OnPostReport() begin if Log.OnPost('Post') then CurrReport.Quit(); end;
}

report 50131 "P St Extended"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l1.rdlc';
    dataset { dataitem(Row; Integer) { DataItemTableView = sorting(Number) where(Number = const(1)); column(TextC; 'v') { } } }

    var
        Log: Codeunit "P St Log";

    trigger OnPostReport() begin if Log.OnPost('Post') then CurrReport.Quit(); end;
}

reportextension 50131 "P St Ext" extends "P St Extended"
{
    trigger OnPostReport()
    var
        Log: Codeunit "P St Log";
    begin
        Log.Add('ExtPost');
    end;
}

report 50132 "P St Word"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = 'src/l2.docx';
    dataset { dataitem(Row; Integer) { DataItemTableView = sorting(Number) where(Number = const(1)); column(TextC; 'v') { } } }
}

report 50134 "P St Language"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = RDLC;
    RDLCLayout = 'src/l1.rdlc';
    dataset
    {
        dataitem(Row; Integer)
        {
            DataItemTableView = sorting(Number) where(Number = const(1));
            column(TextC; 'v') { }
            trigger OnAfterGetRecord() begin CurrReport.Language := 1031; end;
        }
    }

    var
        Log: Codeunit "P St Log";

    trigger OnPostReport() begin if Log.OnPost('Post') then CurrReport.Quit(); end;
}

report 50133 "P St Word Zero"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = 'src/l2.docx';
    dataset { dataitem(Row; "P Ready Row") { column(TextC; Id) { } } }
}

codeunit 50133 "P St Tests"
{
    Subtype = Test;

    var
        Sub: Codeunit "P St Sub";
        Platform: Codeunit "P St Platform Sub";
        Log: Codeunit "P St Log";

    local procedure Start(Mode: Integer; SubFails: Boolean; After: Boolean; OnPlatform: Boolean)
    begin
        Clear(Sub);
        Clear(Platform);
        if After then
            BindSubscription(Sub);
        if OnPlatform then
            BindSubscription(Platform);
        Log.Reset(Mode, SubFails);
        ClearLastError();
    end;

    // Every test fails with what it saw unless it is the expected line: the two binaries are compared by it.
    local procedure Check(Expected: Text; Answer: Boolean; HasOutput: Boolean)
    var
        Saw: Text;
    begin
        Saw := StrSubstNo('%1|%2|%3|%4', Log.Get(), Answer, HasOutput, GetLastErrorText());
        if Saw <> Expected then
            Error('saw %1', Saw);
    end;

    // Start: 1 static, 2 variable, 3 static with parameters, 4 static with a record.
    local procedure Save(How: Integer; Rep: Integer; Fmt: ReportFormat; Expected: Text)
    var
        TempBlob: Codeunit "Temp Blob";
        Rdlc: Report "P St Rdlc";
        Ref: RecordRef;
        O: OutStream;
        Ok: Boolean;
        Language: Report "P St Language";
    begin
        TempBlob.CreateOutStream(O);
        case How of
            5:
                Ok := Language.SaveAs('', Fmt, O);
            1:
                Ok := Report.SaveAs(Rep, '', Fmt, O);
            2:
                Ok := Rdlc.SaveAs('', Fmt, O);
            3:
                Ok := Report.SaveAs(Rep, Parameters(), Fmt, O);
            4:
                begin
                    Ref.Open(Database::Integer);
                    Ok := Report.SaveAs(Rep, '', Fmt, O, Ref);
                end;
        end;
        Check(Expected, Ok, TempBlob.HasValue());
    end;

    local procedure Run(How: Integer; Rep: Integer; Expected: Text)
    begin
        asserterror begin
            case How of
                1:
                    Report.Run(Rep, false);
                2:
                    Report.RunModal(Rep, false);
                3:
                    Report.Execute(Rep, '');
            end;
            Error('DONE');
        end;
        Check(Expected, false, false);
    end;

    local procedure Parameters(): Text
    begin
        exit('<?xml version="1.0" standalone="yes"?><ReportParameters name="P St Rdlc" id="50130"><DataItems /></ReportParameters>');
    end;

    [Test] procedure Bound_Xml_Static() begin Start(3, false, false, false); Save(1, 50130, ReportFormat::Xml, 'Post,|Yes|Yes|'); end;
    [Test] procedure Bound_Xml_Variable() begin Start(3, false, false, false); Save(2, 50130, ReportFormat::Xml, 'Post,|Yes|Yes|'); end;
    [Test] procedure Bound_Xml_Parameters() begin Start(3, false, false, false); Save(3, 50130, ReportFormat::Xml, 'Post,Ready 1033 1.5,Platform,|Yes|Yes|'); end;
    // A language whose formats are not built: the raise after the run sees who was bound at the event's place.
    [Test] procedure Bound_Language_Static() begin Start(3, false, false, false); Save(1, 50134, ReportFormat::Xml, 'Post,|Yes|Yes|'); end;
    [Test] procedure Bound_Language_Variable() begin Start(3, false, false, false); Save(5, 50134, ReportFormat::Xml, 'Post,|Yes|Yes|'); end;
    [Test] procedure Bound_Language_AfterPlatform() begin Start(3, false, false, true); Save(1, 50134, ReportFormat::Xml, 'Post,Platform,|Yes|Yes|'); end;

    [Test] procedure SubError_Ext_Run() begin Start(0, true, true, false); Run(1, 50131, 'Ready 1033 1.5,|No|No|SUBERR'); end;
    [Test] procedure SubError_Ext_RunModal() begin Start(0, true, true, false); Run(2, 50131, 'Ready 1033 1.5,|No|No|SUBERR'); end;
    [Test] procedure SubError_Ext_Execute() begin Start(0, true, true, false); Run(3, 50131, 'Ready 1033 1.5,|No|No|SUBERR'); end;
    [Test] procedure SubError_Ext_Xml() begin Start(0, true, true, false); Save(1, 50131, ReportFormat::Xml, 'Ready 1033 1.5,|No|No|SUBERR'); end;
    [Test] procedure SubError_Ext_Pdf() begin Start(0, true, true, false); Save(1, 50131, ReportFormat::Pdf, 'Ready 1033 1.5,|No|No|SUBERR'); end;

    [Test] procedure Quit_Base_Xml() begin Start(1, false, true, false); Save(1, 50130, ReportFormat::Xml, 'Ready 1033 1.5,Post,|Yes|Yes|'); end;
    [Test] procedure Quit_Extended_Xml() begin Start(1, false, true, false); Save(1, 50131, ReportFormat::Xml, 'Ready 1033 1.5,Post,|Yes|Yes|'); end;
    [Test] procedure Extended_Xml() begin Start(0, false, true, false); Save(1, 50131, ReportFormat::Xml, 'Ready 1033 1.5,Post,ExtPost,|Yes|Yes|'); end;

    [Test]
    procedure Language_Xml()
    begin
        Start(0, false, true, false);
        GlobalLanguage(1030);
        Save(1, 50130, ReportFormat::Xml, 'Ready 1030 1,5,|Yes|Yes|');
        GlobalLanguage(1033);
    end;

    [Test] procedure Word_Run() begin Start(0, false, true, false); Run(1, 50132, 'Ready 1033 1.5,|No|No|DONE'); end;
    [Test] procedure Word_Execute() begin Start(0, false, true, false); Run(3, 50132, 'Ready 1033 1.5,|No|No|DONE'); end;
    [Test] procedure Word_Zero_Run() begin Start(0, false, true, false); Run(1, 50133, '|No|No|DONE'); end;

    [Test] procedure Platform_Xml() begin Start(0, false, false, true); Save(1, 50130, ReportFormat::Xml, 'Platform,Post,|Yes|Yes|'); end;
    [Test] procedure Platform_Error_Used() begin Start(0, true, false, true); Save(1, 50130, ReportFormat::Xml, 'Platform,|No|No|SUBERR'); end;
    // A language whose formats are not built in the run: main's place, after OnPostReport.
    [Test] procedure Platform_Language() begin Start(0, false, false, true); Save(1, 50134, ReportFormat::Xml, 'Post,Platform,|Yes|Yes|'); end;
    [Test] procedure Platform_Parameters() begin Start(0, false, false, true); Save(3, 50130, ReportFormat::Xml, 'Post,Platform,|Yes|Yes|'); end;
    [Test] procedure Platform_Record() begin Start(0, false, false, true); Save(4, 50130, ReportFormat::Xml, 'Post,Platform,|Yes|Yes|'); end;
    [Test] procedure Platform_Parameters_PostError() begin Start(2, false, false, true); Save(3, 50130, ReportFormat::Xml, 'Post,|No|No|POSTERR'); end;
    [Test] procedure Platform_Record_PostError() begin Start(2, false, false, true); Save(4, 50130, ReportFormat::Xml, 'Post,|No|No|POSTERR'); end;

    [Test] procedure PostError_Excel() begin Start(2, false, true, false); Save(1, 50130, ReportFormat::Excel, 'Ready 1033 1.5,Post,|No|No|POSTERR'); end;
    [Test] procedure PostError_Word_Rdlc() begin Start(2, false, true, false); Save(1, 50130, ReportFormat::Word, 'Ready 1033 1.5,Post,|No|Yes|POSTERR'); end;
}
