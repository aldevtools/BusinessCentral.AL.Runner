codeunit 50110 "P Ready Log"
{
    SingleInstance = true;
    var
        Calls: Integer;
        Mode: Integer;
        Seen: Text;

    procedure Reset(NewMode: Integer) begin Calls := 0; Seen := ''; Mode := NewMode; end;
    procedure Add(T: Text) begin Calls += 1; Seen += T; end;
    procedure GetCalls(): Integer begin exit(Calls); end;
    procedure GetSeen(): Text begin exit(Seen); end;
    procedure GetMode(): Integer begin exit(Mode); end;
}

report 50110 "P No Layout"
{
    UsageCategory = None;
    UseRequestPage = false;
    dataset { dataitem(Row; Integer) { DataItemTableView = sorting(Number) where(Number = const(1)); column(TextC; 'v') { } } }
}

report 50111 "P Rdlc"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    dataset { dataitem(Row; Integer) { DataItemTableView = sorting(Number) where(Number = const(1)); column(TextC; 'v') { } } }
    rendering { layout(L) { Type = RDLC; LayoutFile = 'src/l1.rdlc'; } }
}

report 50112 "P Word"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    dataset { dataitem(Row; Integer) { DataItemTableView = sorting(Number) where(Number = const(1)); column(TextC; 'v') { } } }
    rendering { layout(L) { Type = Word; LayoutFile = 'src/l2.docx'; } }
}

report 50113 "P Excel"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultRenderingLayout = L;
    dataset { dataitem(Row; Integer) { DataItemTableView = sorting(Number) where(Number = const(1)); column(TextC; 'v') { } } }
    rendering { layout(L) { Type = Excel; LayoutFile = 'src/l3.xlsx'; } }
}

report 50114 "P Processing"
{
    UsageCategory = None;
    UseRequestPage = false;
    ProcessingOnly = true;
    dataset { dataitem(Row; Integer) { DataItemTableView = sorting(Number) where(Number = const(1)); } }
}

codeunit 50111 "P Ready Sub"
{
    EventSubscriberInstance = Manual;

    // Mode: 0 count only, 1 write, 2 Success only, 3 write and Success, 4 write and Success false, 5 read DocumentStream
    [EventSubscriber(ObjectType::Codeunit, Codeunit::ReportManagement, 'OnAfterDocumentReady', '', false, false)]
    local procedure Ready(ObjectId: Integer; ObjectPayload: JsonObject; DocumentStream: InStream; var TargetStream: OutStream; var Success: Boolean)
    var
        Log: Codeunit "P Ready Log";
        T: Text;
    begin
        if Log.GetMode() = 5 then
            DocumentStream.Read(T);
        Log.Add(T);
        if Log.GetMode() in [1, 3, 4] then
            TargetStream.WriteText('SUB');
        if Log.GetMode() in [2, 3] then
            Success := true;
        if Log.GetMode() = 4 then
            Success := false;
    end;
}

codeunit 50112 "P Ready Tests"
{
    Subtype = Test;

    // Saves report Rep and checks the answer, the number of calls and the output: '' = nothing, '*' = its own, else the text.
    local procedure Check(Rep: Integer; Fmt: ReportFormat; Mode: Integer; Ok: Boolean; Calls: Integer; Output: Text)
    var
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
    begin
        Start(Mode);
        TempBlob.CreateOutStream(O);
        Finish(Report.SaveAs(Rep, '', Fmt, O), TempBlob, Ok, Calls, Output);
    end;

    local procedure Start(Mode: Integer)
    var
        Log: Codeunit "P Ready Log";
    begin
        Clear(Sub);
        BindSubscription(Sub);
        Log.Reset(Mode);
    end;

    local procedure Finish(Got: Boolean; var TempBlob: Codeunit "Temp Blob"; Ok: Boolean; Calls: Integer; Output: Text)
    var
        Log: Codeunit "P Ready Log";
        I: InStream;
        T: Text;
    begin
        UnbindSubscription(Sub);
        if Got <> Ok then
            Error('answer %1', Got);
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
        if Log.GetMode() = 5 then begin
            TempBlob.CreateInStream(I, TextEncoding::UTF8);
            I.Read(T);
            if (T = '') or (T <> Log.GetSeen()) then
                Error('seen %1, saved %2', Log.GetSeen(), T);
        end;
    end;

    local procedure CheckRun(Mode: Integer; How: Integer)
    var
        Log: Codeunit "P Ready Log";
    begin
        Start(Mode);
        case How of
            1: Report.Run(50111, false);
            2: Report.RunModal(50111, false);
            3: Report.Execute(50111, '');
        end;
        UnbindSubscription(Sub);
        if Log.GetCalls() <> 1 then
            Error('calls %1', Log.GetCalls());
    end;

    [Test] procedure R_NoLayout_Xml() begin Check(50110, ReportFormat::Xml, 5, true, 1, '*'); end;
    [Test] procedure R_Rdlc_Xml() begin Check(50111, ReportFormat::Xml, 5, true, 1, '*'); end;
    [Test] procedure R_Word_Xml() begin Check(50112, ReportFormat::Xml, 5, true, 1, '*'); end;
    [Test] procedure R_Excel_Xml() begin Check(50113, ReportFormat::Xml, 5, true, 1, '*'); end;
    [Test] procedure R_Processing_Xml() begin Check(50114, ReportFormat::Xml, 0, false, 0, ''); end;

    [Test]
    procedure R_NoLayout_Var_Xml()
    var
        TempBlob: Codeunit "Temp Blob";
        NoLayout: Report "P No Layout";
        O: OutStream;
    begin
        Start(5);
        TempBlob.CreateOutStream(O);
        Finish(NoLayout.SaveAs('', ReportFormat::Xml, O), TempBlob, true, 1, '*');
    end;

    [Test]
    procedure R_Rdlc_Var_Xml()
    var
        TempBlob: Codeunit "Temp Blob";
        Rdlc: Report "P Rdlc";
        O: OutStream;
    begin
        Start(5);
        TempBlob.CreateOutStream(O);
        Finish(Rdlc.SaveAs('', ReportFormat::Xml, O), TempBlob, true, 1, '*');
    end;

    [Test] procedure R_Rdlc_Pdf() begin Check(50111, ReportFormat::Pdf, 0, true, 1, '*'); end;
    [Test] procedure R_Rdlc_Word() begin Check(50111, ReportFormat::Word, 0, true, 1, '*'); end;
    [Test] procedure R_Rdlc_Excel() begin Check(50111, ReportFormat::Excel, 0, true, 1, '*'); end;
    [Test] procedure R_Rdlc_Html() begin Check(50111, ReportFormat::Html, 0, false, 0, ''); end;
    [Test] procedure R_Word_Pdf() begin Check(50112, ReportFormat::Pdf, 0, true, 1, '*'); end;
    [Test] procedure R_Word_Word() begin Check(50112, ReportFormat::Word, 0, true, 1, '*'); end;
    [Test] procedure R_Word_Html() begin Check(50112, ReportFormat::Html, 0, true, 1, '*'); end;
    [Test] procedure R_Excel_Excel() begin Check(50113, ReportFormat::Excel, 0, true, 1, '*'); end;
    [Test] procedure R_Excel_Pdf() begin Check(50113, ReportFormat::Pdf, 0, false, 0, ''); end;
    [Test] procedure R_NoLayout_Pdf() begin Check(50110, ReportFormat::Pdf, 0, false, 0, ''); end;
    [Test] procedure R_NoLayout_Word() begin Check(50110, ReportFormat::Word, 0, false, 0, ''); end;
    [Test] procedure R_Rdlc_Run() begin CheckRun(0, 1); end;
    [Test] procedure R_Rdlc_RunModal() begin CheckRun(0, 2); end;
    [Test] procedure R_Rdlc_Execute() begin CheckRun(0, 3); end;
    [Test] procedure W2_Rdlc_RunSuccess() begin CheckRun(2, 1); end;
    [Test] procedure W1_NoLayout_Write() begin Check(50110, ReportFormat::Xml, 1, true, 1, '*'); end;
    [Test] procedure W2_NoLayout_Success() begin Check(50110, ReportFormat::Xml, 2, true, 1, ''); end;
    [Test] procedure W3_NoLayout_WriteSuccess() begin Check(50110, ReportFormat::Xml, 3, true, 1, 'SUB'); end;
    [Test] procedure W4_NoLayout_WriteFalse() begin Check(50110, ReportFormat::Xml, 4, true, 1, '*'); end;
    [Test] procedure W1_Rdlc_Write() begin Check(50111, ReportFormat::Xml, 1, true, 1, '*'); end;
    [Test] procedure W2_Rdlc_Success() begin Check(50111, ReportFormat::Xml, 2, true, 1, ''); end;
    [Test] procedure W3_Rdlc_WriteSuccess() begin Check(50111, ReportFormat::Xml, 3, true, 1, 'SUB'); end;
    [Test] procedure W1_Rdlc_PdfWrite() begin Check(50111, ReportFormat::Pdf, 1, true, 1, '*'); end;
    [Test] procedure W2_Rdlc_PdfSuccess() begin Check(50111, ReportFormat::Pdf, 2, true, 1, ''); end;
    [Test] procedure W3_Rdlc_PdfWriteSuccess() begin Check(50111, ReportFormat::Pdf, 3, true, 1, 'SUB'); end;
    [Test] procedure W3_Rdlc_WordWriteSuccess() begin Check(50111, ReportFormat::Word, 3, true, 1, 'SUB'); end;
    [Test] procedure W3_Word_Word() begin Check(50112, ReportFormat::Word, 3, true, 1, 'SUB'); end;
    [Test] procedure W3_Excel_Excel() begin Check(50113, ReportFormat::Excel, 3, true, 1, 'SUB'); end;

    // The content of a rendered document stays refused: expected NOT RUN.
    [Test] procedure Refused_Rdlc_Pdf_Read() begin Check(50111, ReportFormat::Pdf, 5, true, 1, '*'); end;

    var
        Sub: Codeunit "P Ready Sub";
}
