// Neighbors of issue 10221: the static SaveAs and Print shapes next to the reporter's, one fact changed per test.
report 50110 "N10221 NoLayout A"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Line; "Integer")
        {
            DataItemTableView = where(Number = const(1));
            column(Amount; AmountValue) { }

            trigger OnAfterGetRecord()
            begin
                AmountValue := 11;
            end;
        }
    }

    trigger OnInitReport()
    begin
        N10221Log.Add('A-init');
    end;

    var
        N10221Log: Codeunit "N10221 Log";
        AmountValue: Integer;
}

report 50111 "N10221 NoLayout B"
{
    UsageCategory = None;

    dataset
    {
        dataitem(Line; "Integer")
        {
            DataItemTableView = where(Number = const(1));
            column(Amount; AmountValue) { }

            trigger OnAfterGetRecord()
            begin
                AmountValue := 22;
            end;
        }
    }

    trigger OnInitReport()
    begin
        N10221Log.Add('B-init');
    end;

    var
        N10221Log: Codeunit "N10221 Log";
        AmountValue: Integer;
}

report 50112 "N10221 Print PA"
{
    UsageCategory = None;
    ProcessingOnly = true;
    UseSystemPrinter = true;

    dataset
    {
        dataitem(Line; "Integer")
        {
            DataItemTableView = where(Number = const(1));
        }
    }

    trigger OnPreReport()
    begin
        N10221Log.Add('PA-pre');
    end;

    var
        N10221Log: Codeunit "N10221 Log";
}

report 50113 "N10221 Print PB"
{
    UsageCategory = None;
    ProcessingOnly = true;
    UseSystemPrinter = true;

    dataset
    {
        dataitem(Line; "Integer")
        {
            DataItemTableView = where(Number = const(1));
        }
    }

    trigger OnPreReport()
    begin
        N10221Log.Add('PB-pre');
    end;

    var
        N10221Log: Codeunit "N10221 Log";
}

codeunit 50110 "N10221 Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        FromId: Integer;
        ToId: Integer;
        ReplaceDocument: Boolean;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take(): Text
    var
        R: Text;
    begin
        R := Entries;
        Entries := '';
        exit(R);
    end;

    procedure Swap(NewFrom: Integer; NewTo: Integer)
    begin
        FromId := NewFrom;
        ToId := NewTo;
        ReplaceDocument := false;
    end;

    procedure SetReplace(NewReplace: Boolean)
    begin
        ReplaceDocument := NewReplace;
    end;

    procedure Replace(): Boolean
    begin
        exit(ReplaceDocument);
    end;

    procedure SwapTo(ReportId: Integer): Integer
    begin
        if (FromId <> 0) and (ReportId = FromId) then
            exit(ToId);
        exit(-1);
    end;
}

codeunit 50111 "N10221 Subs"
{
    EventSubscriberInstance = Manual;

    var
        N10221Log: Codeunit "N10221 Log";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'SubstituteReport', '', false, false)]
    local procedure OnSubstitute(ReportId: Integer; RunMode: Option Normal,ParametersOnly,Execute,Print,SaveAs,RunModal; RequestPageXml: Text; RecordRef: RecordRef; var NewReportId: Integer)
    var
        Target: Integer;
    begin
        N10221Log.Add(StrSubstNo('Sub(%1,%2)', ReportId, RunMode));
        Target := N10221Log.SwapTo(ReportId);
        if Target <> -1 then
            NewReportId := Target;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'OnDocumentReady', '', false, false)]
    local procedure OnReady(ObjectId: Integer; ObjectPayload: JsonObject; DocumentStream: InStream; var TargetStream: OutStream; var Success: Boolean)
    begin
        N10221Log.Add(StrSubstNo('Ready(%1)', ObjectId));
        if N10221Log.Replace() then begin
            TargetStream.WriteText('replaced');
            Success := true;
        end;
    end;
}

codeunit 50112 "N10221 Tests"
{
    Subtype = Test;

    var
        N10221Log: Codeunit "N10221 Log";

    local procedure Start(var Subs: Codeunit "N10221 Subs"; FromId: Integer; ToId: Integer)
    begin
        N10221Log.Take();
        N10221Log.Swap(FromId, ToId);
        BindSubscription(Subs);
    end;

    local procedure SaveXml(Id: Integer; Parameters: Text): Text
    var
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
        InStr: InStream;
        Xml: Text;
    begin
        TempBlob.CreateOutStream(OutStr);
        Report.SaveAs(Id, Parameters, ReportFormat::Xml, OutStr);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        InStr.Read(Xml);
        exit(Xml);
    end;

    local procedure Check(Xml: Text; Value: Text; Expected: Text)
    begin
        if not Xml.Contains(Value) then
            Error('dataset without %1: %2', Value, CopyStr(Xml, 1, 300));
        CheckLog(Expected);
    end;

    local procedure CheckLog(Expected: Text)
    var
        Actual: Text;
    begin
        Actual := N10221Log.Take();
        if Actual <> Expected then
            Error('log: %1', Actual);
    end;

    [Test]
    procedure Xml_NoLayout_NoSwap_SubscriberSeesTheCall()
    var
        Subs: Codeunit "N10221 Subs";
        Xml: Text;
    begin
        // Measured by the probe: Sub raised for a report with no layout, Ready after the dataset.
        Start(Subs, 0, 0);
        Xml := SaveXml(Report::"N10221 NoLayout A", '');
        Check(Xml, '>11<', 'Sub(50110,SaveAs);A-init;Ready(50110);');
    end;

    [Test]
    procedure Xml_NoLayout_Swap_TargetRuns()
    var
        Subs: Codeunit "N10221 Subs";
        Xml: Text;
    begin
        Start(Subs, Report::"N10221 NoLayout A", Report::"N10221 NoLayout B");
        Xml := SaveXml(Report::"N10221 NoLayout A", '');
        Check(Xml, '>22<', 'Sub(50110,SaveAs);B-init;Ready(50111);');
    end;

    [Test]
    procedure Xml_NoLayout_WithParameters_NoEvent()
    var
        Subs: Codeunit "N10221 Subs";
        Xml: Text;
    begin
        // Request parameters with no layout: not measured, the runtime raises nothing (as before).
        Start(Subs, 0, 0);
        Xml := SaveXml(Report::"N10221 NoLayout A", '<?xml version="1.0" standalone="yes"?><ReportParameters name="N10221 NoLayout A" id="50110"><Options></Options></ReportParameters>');
        Check(Xml, '>11<', 'A-init;');
    end;

    [Test]
    procedure Xml_NoLayout_WithRecord_NoEvent()
    var
        Subs: Codeunit "N10221 Subs";
        TempBlob: Codeunit "Temp Blob";
        Int: Record "Integer";
        RecRef: RecordRef;
        OutStr: OutStream;
    begin
        Start(Subs, 0, 0);
        Int.SetRange(Number, 1);
        RecRef.GetTable(Int);
        TempBlob.CreateOutStream(OutStr);
        Report.SaveAs(Report::"N10221 NoLayout A", '', ReportFormat::Xml, OutStr, RecRef);
        CheckLog('A-init;');
    end;

    [Test]
    procedure Xml_Variable_NoLayout_Ready()
    var
        Subs: Codeunit "N10221 Subs";
        Rep: Report "N10221 NoLayout A";
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
    begin
        Start(Subs, Report::"N10221 NoLayout A", Report::"N10221 NoLayout B");
        TempBlob.CreateOutStream(OutStr);
        Rep.SaveAs('', ReportFormat::Xml, OutStr);
        CheckLog('A-init;Ready(50110);');
    end;

    [Test]
    procedure Pdf_NoLayout_Swap_TargetLayoutError()
    var
        Subs: Codeunit "N10221 Subs";
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
    begin
        Start(Subs, Report::"N10221 NoLayout A", Report::"N10221 NoLayout B");
        TempBlob.CreateOutStream(OutStr);
        asserterror Report.SaveAs(Report::"N10221 NoLayout A", '', ReportFormat::Pdf, OutStr);
        if GetLastErrorText() <> 'Report 50111 does not have a valid layout. Valid layout types are: Word, RDLC, Excel, and Custom.' then
            Error('error %1', GetLastErrorText());
        CheckLog('Sub(50110,SaveAs);B-init;');
    end;

    [Test]
    procedure Pdf_NoLayout_WithParameters_NoEvent()
    var
        Subs: Codeunit "N10221 Subs";
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
    begin
        Start(Subs, 0, 0);
        TempBlob.CreateOutStream(OutStr);
        asserterror Report.SaveAs(Report::"N10221 NoLayout A", '<?xml version="1.0" standalone="yes"?><ReportParameters name="N10221 NoLayout A" id="50110"><Options></Options></ReportParameters>', ReportFormat::Pdf, OutStr);
        CheckLog('A-init;');
    end;

    [Test]
    procedure Print_ProcessingOnly_Swap_TargetRuns()
    var
        Subs: Codeunit "N10221 Subs";
    begin
        Start(Subs, Report::"N10221 Print PA", Report::"N10221 Print PB");
        Report.Print(Report::"N10221 Print PA", '');
        CheckLog('Sub(50112,Print);PB-pre;');
    end;

    [Test]
    procedure Execute_NoLayout_Swap_AsBefore()
    var
        Subs: Codeunit "N10221 Subs";
    begin
        Start(Subs, Report::"N10221 Print PA", Report::"N10221 Print PB");
        Report.Execute(Report::"N10221 Print PA", '');
        CheckLog('Sub(50112,Execute);PB-pre;');
    end;

    [Test]
    procedure Xml_NoLayout_ReadyReplaces()
    var
        Subs: Codeunit "N10221 Subs";
        Xml: Text;
    begin
        // A subscriber that sets Success saves its TargetStream instead of the dataset (PeVTests.al:513 for RDLC).
        Start(Subs, 0, 0);
        N10221Log.SetReplace(true);
        Xml := SaveXml(Report::"N10221 NoLayout A", '');
        if Xml <> 'replaced' then
            Error('saved: %1', CopyStr(Xml, 1, 300));
        CheckLog('Sub(50110,SaveAs);A-init;Ready(50110);');
    end;

    [Test]
    procedure Xml_Variable_NoLayout_ReadyReplaces()
    var
        Subs: Codeunit "N10221 Subs";
        Rep: Report "N10221 NoLayout A";
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
        InStr: InStream;
        Xml: Text;
    begin
        Start(Subs, 0, 0);
        N10221Log.SetReplace(true);
        TempBlob.CreateOutStream(OutStr);
        Rep.SaveAs('', ReportFormat::Xml, OutStr);
        TempBlob.CreateInStream(InStr, TextEncoding::UTF8);
        InStr.Read(Xml);
        if Xml <> 'replaced' then
            Error('saved: %1', CopyStr(Xml, 1, 300));
        CheckLog('A-init;Ready(50110);');
    end;

    [Test]
    procedure Print_ProcessingOnly_SwapToRenderingReport_Refused()
    var
        Subs: Codeunit "N10221 Subs";
    begin
        Start(Subs, Report::"N10221 Print PA", Report::"N10221 NoLayout B");
        Report.Print(Report::"N10221 Print PA", '');
    end;
}
